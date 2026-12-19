import {Sheet} from './pixels.mjs'
import {pack} from './atlas.mjs'
import {pennant} from './heraldry.mjs'
import {cultures,look} from './identity.mjs'

// Mark a little space downwind of each pole. Painting a roof, a turret
// or a second bay later cancels that mark at just the pixels it covers.
const RESERVED=128
const ink=0x392937,wood=0xb56839,sun=0xebad5b,light=0xffef92

export class Standards {
  constructor(){
    this.canvas=new Sheet(56,48,8,128,[4,40])
    this.textile=new Sheet(56,48,8,cultures,[4,70])
    for(let n=0;n<cultures;n++)for(let f=0;f<8;f++)pennant(this.textile.frame(8*n+f),look(n),f)
    this.pending=[]
    this.masts=new Map()
    this.row=0
  }
  mark(s,x,y){
    if(s.flip!==1 || !Number.isInteger(x+y))throw new Error('Unaligned standard')
    s.rect(x,y-17,2,19,ink)
    s.stroke(x+.5,y-16,x+.5,y,wood)
    s.stroke(x,y-16,x,y,sun)
    for(const z of [-16,-7,-1]){
      s.rect(x-.5,y+z,2.5,1.5,ink)
      s.stroke(x,y+z,x+2,y+z,light)
    }
    s.ellipse(x+.5,y-18,1.5,1.5,ink)
    s.ellipse(x+.5,y-18,1,1,sun)
    s.speck(x,y-18.5,light)
    if(s.rear)return // The same masts and cloth serve both elevations.
    const id=s.x/s.w+s.y/s.h*s.cols
    const px=x*2+s.pivot[0]-4,py=y*2+s.pivot[1]-40
    this.pending.push({id,x,y,px,py})
    for(let v=0;v<48;v++)for(let u=0;u<56;u++){
      if(px+u<0 || px+u>=s.w || py+v<0 || py+v>=s.h)continue
      const k=(s.y+py+v)*s.width+s.x+px+u
      s.layer[k]|=RESERVED
    }
  }
  collect(s,n,stride){
    const src=this.textile
    for(const {id,x,y,px,py} of this.pending){
      const site=n*stride+id
      const counts=[]
      s.frame(id)
      for(let f=0;f<8;f++){
        src.frame(n*8+f)
        const dest=this.canvas.frame(this.row*8+f)
        let count=0
        for(let v=0;v<48;v++)for(let u=0;u<56;u++){
          const i=(src.y+v)*src.stride+(src.x+u)*4+1
          if(!src.data[i+3])continue
          if(px+u<=0 || px+u>=s.w-1 || py+v<=0 || py+v>=s.h-1)
            throw new Error('Flutter beyond elevation '+site)
          const k=(s.y+py+v)*s.width+s.x+px+u
          if(!(s.layer[k]&RESERVED))continue
          dest.dot(u-4,v-40,src.data.readUIntBE(i,3))
          count++
        }
        counts.push(count)
      }
      if(!Math.max(...counts))continue
      if(!Math.min(...counts))throw new Error('Intermittent pennant at '+site)
      if(!this.masts.has(site))this.masts.set(site,[])
      this.masts.get(site).push([x,y,this.row++])
    }
    this.pending=[]
    for(let i=0;i<s.layer.length;i++)s.layer[i]&=~RESERVED
  }
  save(){
    this.canvas.rows=this.row
    pack(this.canvas,'standards',2)
    const rows=[]
    for(const [key,locations] of this.masts){
      const v=locations.map(xyz=>'Vector3i('+xyz.join(', ')+')')
      rows.push('\t'+key+': ['+v.join(', ')+'],')
    }
    return 'const MASTS := {\n'+rows.join('\n')+'\n}\n'
  }
}
