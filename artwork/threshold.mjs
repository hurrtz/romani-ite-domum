import {Sheet,tint,palette} from './pixels.mjs'
import {pack} from './atlas.mjs'

const DOOR=64
const oak=palette('231d2b 321f2a 482932 613039 874732 af6438 f0a351 ffda85')

function paintRoom(t,z,n){
  const u=Math.floor(t*2),v=Math.floor(z*2)
  // The floor continues into the room, across a bar of afternoon light.
  if(z<9.5-t*.13){
    if(z<4.2)return oak[2]
    const course=Math.round(z*2+t)%5
    let level=course===1?2:course===2?4:3
    if(t>0 && z<6+t*.36)level+=1
    return oak[level]
  }
  if(Math.abs(t)>6.4 || z>26)return oak[0]
  if(z<14 && t<-2.5)return oak[(v===26 || u%4===0)?3:2]
  if(z<14.5 && t<-2.5)return oak[4]
  if(z>15 && z<19 && u>=-11 && u<=-8)return oak[u===-10?5:3]
  if(z<21 && z>19 && u===-10)return oak[7]
  if(z>10 && z<24 && t>3.5)return oak[2+Number(v%9===0)]
  return oak[(v+n)%16===0?2:1]
}

// Swing the leaves about the two jambs. Projecting one unit back into
// the room shifts its image also sideways by a unit and lifts the toe.
function door(leaf,t,z,step){
  const {w,nation:n}=leaf
  let side=0,u,v=z,shade,edge=false
  if(leaf.id===36||leaf.id===37){
    const local=(w-Math.abs(t))/Math.cos(1.412*step)
    if(local>=w){
      if(z<12){
        const stone=Math.floor((z+t*.1)*.7)
        if((2*z+Math.round(.1*t))%4===0)return oak[2]
        return oak[(stone%2?3:4)+(t>4?1:0)]
      }
      if(z<21&&Math.abs(t)<5){
        if(z<14)return oak[1]
        return Math.abs(t-2.5)<.51&&z<18?oak[5]:oak[2]
      }
      return oak[0]
    }
    const depth=Math.sin(1.412*step)*local
    u=(w-local)*Math.sign(t)
    v=z-depth*.5
    edge=local>w-.75
    shade=depth*4+step*17
  }else if(n===3){
    u=t-Math.sign(t)*w*step
    if(t===0 || u*t<0)return paintRoom(t,z,n)
    edge=Math.abs(u)<.6
    shade=8*step
  }else{
    const angle=step*2.08
    for(const d of [-1,1]){
      const scale=Math.cos(angle)-d*Math.sin(angle)
      if(scale<=0)continue
      const local=(w-t*d)/scale
      if(local>w)continue
      const depth=Math.sin(angle)*local
      side=d
      u=(w-local)*d
      v=z-depth
      edge=local>w-.6
      shade=(depth*4+step*17)
    }
    if(!side || v<3.5)return paintRoom(t,z,n)
  }
  if(edge)return oak[1]
  if(v<4.2)return oak[0]
  const x=Math.round(u*2),y=Math.round(v*2)
  const c=leaf.image.get(x*100+y)
  return c===undefined?oak[1]:tint(c,-Math.round(shade))
}

export class Entrances {
  constructor(sites){
    this.canvas=new Sheet(48,100,8,sites,[24,84])
    this.sites=new Map()
    this.row=0
    this.pending=[]
  }
  register(s,at,w,cap,nation,id){
    const [u,v]=at(0,0)
    const x=Math.round(u*s.flip),y=Math.round(v)
    const width=w-1.5
    const pixels=[]
    const image=new Map()
    for(let i=-width;i<=width;i+=.5){
      for(let z=3.5;z<=cap(i)-.5;z+=.5){
        const [tx,py]=at(i,z)
        const a=Math.round(2*tx)*s.flip+s.pivot[0], b=Math.round(2*py)+s.pivot[1]
        const index=(s.y+b)*s.width+s.x+a
        const base=(s.y+b)*s.stride+1+(s.x+a)*4
        image.set(Math.round(i*2)*100+Math.round(z*2),s.data.readUIntBE(base,3))
        pixels.push([index,a-s.pivot[0]-x*2,b-s.pivot[1]-y*2,i,z])
        s.layer[index]|=DOOR
      }
    }
    this.pending.push({x,y,id,nation,w:width,pixels,image})
  }
  collect(s,nation,stride){
    for(const leaf of this.pending){
      const site=nation*stride+leaf.id
      const parts=leaf.pixels.filter(([k])=>s.layer[k]&DOOR)
      if(parts.length<leaf.pixels.length*.38)continue
      if(!this.sites.has(site))this.sites.set(site,[])
      this.sites.get(site).push([leaf.x,leaf.y,this.row])
      for(let f=0;f<8;f++){
        const dest=this.canvas.frame(this.row*8+f)
        for(const [k,x,y,t,z] of parts){
          if(s.layer[k]&1)throw new Error('Door opens through a roof in '+site)
          dest.dot(x,y,door(leaf,t,z,(f+1)/8))
        }
      }
      this.row++
    }
    this.pending=[]
    for(let i=0;i<s.layer.length;i++)s.layer[i]&=~DOOR
  }
  save(){
    this.canvas.rows=this.row
    pack(this.canvas,'doors',2)
    const rows=[]
    for(const [key,locations] of this.sites){
      const v=locations.map(xyz=>'Vector3i('+xyz.join(', ')+')')
      rows.push('\t'+key+': ['+v.join(', ')+'],')
    }
    return 'const DOORS := {\n'+rows.join('\n')+'\n}\n'
  }
}
