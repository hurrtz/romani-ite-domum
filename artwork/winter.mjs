// Top half of a sheet is the usual island. The lower half is its winter
// counterpart. Both banks share the same silhouettes, anchors and gutters.
import {Sheet, palette} from './pixels.mjs'

// Blue in the shade, nearly white in the sun, as the snow on the ground.
const snow = palette('4b5a83 6478a6 8298c3 a2b7d9 c0d2e8 dae6f2 eff4f7 fffef6')
// Dead grass and the stalks of flowers above the snow.
const straw = palette('3f4038 5f5c4b 807a62 a19a7f c0baa1 dad8c9 eef0ea')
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

// The snow on the roofs of one frame. It is as light as the slope it lies
// on, thick and rounded at the ridge, and ends above the eave in a lip with
// a shaded underside. Here and there it has slid off the lowest courses.
// Returns the tone of each roof pixel from 0 to 1, or -1 for bare roof.
function blanket({w,h,exposed,bright,density,key,offset}) {
  const tone=new Float32Array(w*h).fill(-1),light=new Float32Array(w*h)
  const roof=new Uint8Array(w*h)
  for(let y=1;y<h-1;y++)for(let x=1;x<w-1;x++)if(exposed(x,y)){roof[y*w+x]=1;light[y*w+x]=bright(x,y)}
  // Mean light of the slope around a pixel, without joints and outlines.
  const total=new Float64Array((w+1)*(h+1)),count=new Float64Array((w+1)*(h+1))
  for(let y=0;y<h;y++)for(let x=0;x<w;x++){
    const n=y*w+x,at=(y+1)*(w+1)+x+1,use=roof[n]&&light[n]>.13
    total[at]=(use?light[n]:0)+total[at-1]+total[at-w-1]-total[at-w-2]
    count[at]=(use?1:0)+count[at-1]+count[at-w-1]-count[at-w-2]
  }
  const mean=(x,y,r)=>{
    const a=Math.max(0,x-r),b=Math.min(w,x+r+1),c=Math.max(0,y-r)*(w+1),d=Math.min(h,y+r+1)*(w+1)
    const n=count[d+b]-count[d+a]-count[c+b]+count[c+a]
    return n?(total[d+b]-total[d+a]-total[c+b]+total[c+a])/n:0
  }
  // Every roof has its own colour: compare its slopes with each other.
  const part=new Int32Array(w*h).fill(-1),top=[]
  for(let start=0;start<w*h;start++){
    if(!roof[start]||part[start]>=0)continue
    const id=top.length,todo=[start],values=[]
    part[start]=id
    while(todo.length){
      const n=todo.pop()
      values.push(mean(n%w,(n-n%w)/w,4*density))
      for(const next of [n-1,n+1,n-w,n+w])if(roof[next]&&part[next]<0){part[next]=id;todo.push(next)}
    }
    values.sort((a,b)=>a-b)
    top.push(Math.max(.05,values[Math.floor(values.length*.9)]))
  }
  for(let x=1;x<w-1;x++)for(let y=1;y<h-1;y++){
    if(!roof[y*w+x]||roof[(y-1)*w+x])continue
    let end=y
    while(roof[(end+1)*w+x])end++
    const u=(x+offset[0])/density,v=(end+offset[1])/density,deep=(end-y+1)/density
    // How much of the lowest courses is bare.
    const wave=cloud(u/5,key*3,key+5),slide=cloud(u/14+v*.02,key*7,key+9)
    let reach=clamp(1.1+wave*2.6,0,2.6)
    if(slide>.17)reach+=Math.min(1,(slide-.17)*14)*deep*(.16+.3*(cloud(u/3,1,key)+.5))
    reach=Math.min(reach,deep*.45)
    for(let j=y;j<=end;j++){
      const n=j*w+x,d=(j-y)/density,below=(end-j)/density
      if(below<reach&&d>=1.4)continue
      const near=mean(x,j,2*density),slope=mean(x,j,4*density)/top[part[n]]
      let value=.33+.62*clamp((slope-.52)/.44,0,1)
      // Courses of tiles show through as faint folds.
      value+=clamp((light[n]-near)*.75,-.10,.09)
      value+=cloud((x+offset[0])/density/11,(j+offset[1])/density/5,key)*.17
      if(d<1.5)value+=.24
      else if(d<3)value+=.08
      else if(d<5)value-=.05
      const rim=below-reach
      if(d>=1.4){
        if(rim<.55)value=Math.min(value-.42,.26)
        else if(rim<1.6)value+=.14
      }
      tone[n]=clamp(value,.02,1)
    }
  }
  return tone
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
  // Icicles hang from the eaves in front of the wall, in uneven groups.
  icicles(split,index,exposed,layer,density,key,offset) {
    for(let x=1;x<this.w-1;x++)for(let y=2;y<this.h-10;y++){
      if(!exposed(x,y)||exposed(x,y+1))continue
      const u=x+offset[0],group=cloud(u/(9*density),y/(30*density),key+13)
      if(group<-.02||(u+key*5&1)||knot(u,3,key)<.42)continue
      const long=Math.round(density*(1+3.2*knot(u,7,key)*(.6+group)))+1
      let from=y+1
      // Start below the dark outline of the eave.
      for(let j=1;j<=2;j++)if(this.data[index(x,from)+3]>=216&&this.data[index(x,from)]+this.data[index(x,from)+1]<110)from++
      for(let j=from;j<from+long;j++){
        const k=index(x,j)
        if(this.data[k+3]<216||layer(x,j)>0)break
        this.data.writeUIntBE(snow[j-from<long*.5?6:4],k+split*this.stride,3)
      }
    }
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
      const withered = kind==='nature' && !foliage && !rock
      if(!foliage && !rock && !withered && (kind!=='scaffold'&&(kind!=='house'||mast)))continue
      const first=new Int16Array(this.w).fill(this.h)
      const index=(x,y)=>(top+y)*this.stride+(left+x)*4+1
      const exposed=(x,y)=>this.layer[(top+y)*this.width+left+x]===1
      const bright=(x,y)=>{
        const k=index(x,y)
        return (.36*this.data[k]+.55*this.data[k+1]+.09*this.data[k+2])/255
      }
      const steps=kind==='timber'?id%16:0
      const roofed=!foliage&&!rock&&!withered
      const key=kind==='granite'?[6,7,16,17,18,19,20,21][id%8]:(species?.id ?? id)
      const offset=[snowOrigin[0]-this.pivot[0],snowOrigin[1]-this.pivot[1]]
      const tones=roofed?blanket({w:this.w,h:this.h,exposed,bright,density,key,offset}):null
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
        if(withered){
          color=straw[clamp(Math.floor(light*7+speckle*2+(above?.9:0)),0,6)]
        }else if(rock){
          // The grass at the foot of a boulder withers like any other.
          if(this.data[k+1]>this.data[k]*1.12&&this.data[k+1]>this.data[k+2]*1.12)color=straw[clamp(Math.floor(light*7+speckle*2+(above?.9:0)),0,6)]
          else if(light<.63 || light+drift*.14+speckle*.2<.77)continue
          else color=snow[clamp(Math.floor(2+4.5*light+speckle),3,7)]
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
            const value=tones[y*this.w+x]
            if(value<0)continue
            // The dark line at the rim of a roof stays as its contour. Inside
            // the blanket a ridge or hip shows as a soft crease, and a lone
            // joint between tiles is covered.
            let crease=0
            if(light<.16){
              let rim=false,run=0
              for(let j=-2;j<=2;j++)for(let i=-2;i<=2;i++){
                if(!exposed(x+i,y+j)){
                  if(Math.abs(i)<2&&Math.abs(j)<2)rim=true
                }else if(bright(x+i,y+j)<.16)run++
              }
              if(rim)continue
              crease=run>=6?.25:0
            }
            color=snow[clamp(Math.floor((value-crease)*8+speckle*.5),0,7)]
          }
        }
        this.data.writeUIntBE(color,k+split*this.stride,3)
      }
      if(roofed)this.icicles(split,index,exposed,(x,y)=>this.layer[(top+y)*this.width+left+x],density,key,offset)
    }
  }
}
