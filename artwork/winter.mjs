// Top half of a sheet is the usual island. The lower half is its winter
// counterpart. Both banks share the same silhouettes, anchors and gutters.
import {Sheet, palette} from './pixels.mjs'

const snow = palette('495968 5b7586 7791a1 93abba b2c9d0 d1e2e4 ebf7ef ffffe9')
const grove = palette('172635 1e3741 304952 455e64 5b766f 798878 899580 92a290')
const clamp = (x,lo,hi) => Math.min(hi,Math.max(lo,x))
// Broad drifts without a repeat. A sum of waves would dot the roofs.
const knot=(i,j,key)=>{
  let n=Math.imul(i*374761393+j*668265263+Math.round(key*977)|0,1274126177)
  n^=n>>>15
  return ((Math.imul(n,2246822519)>>>0)%10007)/10007
}
const ease=t=>t*t*(3-2*t)
function cloud(x,y,key){
  const i=Math.floor(x),j=Math.floor(y),fx=ease(x-i),fy=ease(y-j)
  const a=knot(i,j,key),b=knot(i+1,j,key),c=knot(i,j+1,key),d=knot(i+1,j+1,key)
  return a+(b-a)*fx+(c-a)*fy+(a-b-c+d)*fx*fy-.5
}

export class Seasonal extends Sheet {
  constructor(w,h,cols,rows,pivot){
    super(w,h,cols,rows*2,pivot)
    this.layer = new Uint8Array(this.width*this.height/2)
  }
  frame(n) {
    this.exposed=false
    return super.frame(n)
  }
  dot(x,y,c,a=255) {
    super.dot(x,y,c,a)
    x=Math.round(x)*this.flip+this.pivot[0];y=Math.round(y)+this.pivot[1]
    if(x>=0 && y>=0 && x<this.w && y<this.h)
      this.layer[(y+this.y)*this.width+x+this.x]=Number(this.exposed)
  }
  winter(kind,density=1,plant=null,snowOrigin=this.pivot) {
    const split=this.height/2
    this.data.copy(this.data,this.stride*split,0,this.stride*split)
    for(let id=0;id<this.cols*this.rows/2;id++){
      const left=(id%this.cols)*this.w
      const top=Math.floor(id/this.cols)*this.h
      const species = plant?.(id)
      const conifer = species?.needle
      const foliage = !!species
      const rock = kind==='granite' || kind==='nature' && [6,7,16,17,18,19,20,21,11,22].includes(id)
      const mast = kind==='house' && [14,15,17,18,19].includes(id)
      if(!foliage && !rock && (kind!=='scaffold'&&(kind!=='house'||mast)))continue
      const first=new Int16Array(this.w).fill(this.h)
      const last=new Int16Array(this.w).fill(this.h)
      const index=(x,y)=>(top+y)*this.stride+(left+x)*4+1
      const exposed=(x,y)=>this.layer[(top+y)*this.width+left+x]===1
      const bright=(x,y)=>{
        const k=index(x,y)
        return (.36*this.data[k]+.55*this.data[k+1]+.09*this.data[k+2])/255
      }
      const steps=kind==='timber'?id%16:0
      const key=kind==='granite'?[6,7,16,17,18,19,20,21][id%8]:(species?.id ?? id)
      for(let y=1;y<this.h-1;y++) for(let x=1;x<this.w-1;x++){
        const k=index(x,y)
        if(this.data[k+3]<216)continue
        const localY=(y-this.pivot[1])/density
        const above=this.data[k-this.stride+3]<216
        const light=bright(x,y)
        // Keep the drifts on their own roof when transparent margins grow.
        const u=x-this.pivot[0]+snowOrigin[0]
        const v=y-this.pivot[1]+snowOrigin[1]
        const soft=Math.sin(u*.31-v*.21+key)+Math.cos(u*.17+v*.45+key*2.7)
        const drift=soft+.62*Math.sin(u*.9+v*.73+key*.69)
        const speckle=Math.sin(Math.floor(u*.5)*18+v*31+key*27)*.23
        let color
        if(rock){
          if(light<.63 || light+drift*.14+speckle*.2<.77)continue
          color=snow[clamp(Math.floor(2+4.5*light+speckle),3,7)]
        } else if (foliage) {
          // Colour only the crown. Bark, wood and cut ends keep their colour.
          if(!exposed(x,y))continue
          if(above)first[x]=y
          const depth=(y-first[x])/density
          const ridge = light-bright(x,y+1)
          const fringe = depth < 1+2.7*light+.66*drift
          const b=light+(conifer?.135:0)+drift*.077+speckle*.2
          if(steps < 12 && ((fringe && b>.31) || (b+ridge*.25)>(conifer?.55:.612)+steps*.023)){
            color=snow[clamp(Math.floor(.58+6.6*b+ridge*2.0+(fringe?1:0)),1,7)]
          } else {
            color=grove[clamp(Math.floor(8.2*light+speckle),0,7)]
          }
        }else if(this.layer[(top+y)*this.width+left+x]===4){
          // Bare rock beside a building: snow settles on the lit ledges.
          const ledge=light-bright(x,y+1)
          if(light+ledge*.6+cloud(u/11,v/7,key)*.34+speckle*.2<.5)continue
          color=snow[clamp(Math.floor(3.4+4.2*light+ledge*3+speckle),3,7)]
        }else{
          // A mapped roof carries snow at any height. Unmarked ledges
          // near the ground stay clear.
          if(!exposed(x,y)){
            if(localY>-6)continue
            // A narrow dusting on unmarked sills, fences and stone lintels.
            if(!above || this.data[k+7]<230 || this.data[k-1]<230 || light<.32 || drift<.12)continue
            color=snow[5]
          }else{
            if(!exposed(x,y-1)){
              first[x]=y
              let end=y
              while(end+1<this.h-1&&exposed(x,end+1))end++
              last[x]=end
            }
            const d=(y-first[x])/density
            const lip=d<1.6+drift*.55
            // One blanket from ridge to eave. The roof shows only where the
            // snow has slipped from the lowest courses, never in patches.
            const slope=(last[x]-first[x])/density
            const reach=Math.min(slope*.2,1.2+drift*.5+speckle*1.6)
            const below=(last[x]-y)/density
            if(!lip && below<reach) continue
            // A dark line at the rim of a roof stays as its contour. Inside
            // the blanket a ridge or hip shows as a soft crease, and a lone
            // joint between tiles is covered.
            let crease=0
            if(!lip && light<.16){
              let rim=false,run=0
              for(let j=-2;j<=2;j++)for(let i=-2;i<=2;i++){
                if(!exposed(x+i,y+j)){
                  if(Math.abs(i)<2&&Math.abs(j)<2)rim=true
                }else if(bright(x+i,y+j)<.16)run++
              }
              if(rim)continue
              crease=run>=6?2:0
            }
            const edge=below<reach+1.1
            const level=5.05+light*.5+cloud(u/19,v/12,key)*2.5+cloud(u/7,v/5,key+3)*.9+speckle*.2+(lip?1.2:0)-(edge?1.5:0)
            color=snow[clamp(Math.floor(level)-crease,2,7)]
          }
        }
        this.data.writeUIntBE(color,k+split*this.stride,3)
      }
    }
  }
}
