import {Sheet,palette} from './pixels.mjs'
import {pack} from './atlas.mjs'

const candle=palette('cd5226 ec7430 f99634 ffaf40 ffc957 ffe781 fff1a6 fff4c9')
const forge=palette('cc4021 e0441e f45c21 ff7121 ff8f22 ffa52b ffd247 ffe688')

// The last painter of each pixel wins. The outer light can be a halo,
// but the hot centre belongs behind the grille, the sill and the people.
export class Lamplight {
  constructor(count,width,height,pivot){
    this.entries=[]
    this.masks=new Sheet(2*width,2*height,1,count,pivot.map(n=>2*n))
  }
  collect(s,site,id,anchors){
    s.frame(id)
    const n=this.entries.length
    const out=this.masks.frame(n)
    const at=(x,y)=>(s.y+y)*s.width+s.x+x
    // Glass is 2 and open fire 3. A crag (4) holds snow and gives no light.
    const lit=layer=>layer===2||layer===3
    let visible=0
    for(let y=0;y<s.h;y++)for(let x=0;x<s.w;x++){
      const layer=s.layer[at(x,y)]
      if(!lit(layer))continue
      const k=(s.y+y)*s.stride+(s.x+x)*4+1
      if(s.data[k+3]<216)throw new Error('Light outside a solid pane in '+site)
      const l=.47*s.data[k]+.45*s.data[k+1]+.08*s.data[k+2]
      const color=layer===3?forge:candle
      // Lit glass glows at least orange, also where the pane is painted dark.
      const band=Math.max(layer===2?2:0,Math.min(7,Math.round((l-57)/28)))
      out.dot(x-s.pivot[0],y-s.pivot[1],color[band],Math.min(255,144+Math.round(.53*l)))
      visible++
    }
    const points=[]
    // Anchor the gentle halo to the nearest surviving pane. The original
    // centre may have been covered by a later overhang or a curtain.
    for(const [x,y] of anchors){
      let best=82,centre
      for(let dx=-9;dx<=9;dx++)for(let dy=-9;dy<=9;dy++){
        const d=dx*dx+dy*dy
        if(d>=best || !lit(s.layer[at(s.pivot[0]+x*2+dx,s.pivot[1]+y*2+dy)]))continue
        centre=[x+dx*.5,y+dy*.5]
        best=d
      }
      if(centre)points.push(centre)
    }
    if(visible)this.entries.push([site,n])
    if(points.length && !visible)throw new Error('Unlit halo in '+site)
    return points
  }
  save(){
    this.masks.rows=this.entries.length
    pack(this.masks,'lamplight',2)
    return 'const LAMPS := {\n'+this.entries.map(([id,n])=>'\t'+id+': '+n+',').join('\n')+'\n}\n'
  }
}
