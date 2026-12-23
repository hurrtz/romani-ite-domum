import {Sheet} from './pixels.mjs'
import {pack} from './atlas.mjs'
import {citizen} from './citizen.mjs'
import {knuckles} from './folk.mjs'
export {complexion,poses} from './identity.mjs'

// A workshop's tools, joints and pivots use world units. The fabric,
// moving fingers and faces between them use a finer two-to-one grid.
export class Stage extends Sheet {
  constructor(w,h,cols,rows,pivot){
    super(w*2,h*2,cols,rows,pivot)
    this.detail=false
  }
  fine(draw){
    if(this.detail)return draw()
    const own=this.pivot
    this.pivot=own.map(n=>n*2)
    this.detail=true
    const result=draw()
    this.detail=false
    this.pivot=own
    return result
  }
  dot(x,y,c,a=255){
    if(this.detail)return super.dot(x,y,c,a)
    x=2*(Math.round(x)*this.flip+this.pivot[0])
    y=2*(Math.round(y)+this.pivot[1])
    if(x<0||y<0||x>=this.w||y>=this.h)return
    const pixel=((c<<8)|a)>>>0
    const top=(this.y+y)*this.stride+1+(this.x+x)*4
    this.data.writeUInt32BE(pixel,top)
    this.data.writeUInt32BE(pixel,top+4)
    this.data.writeUInt32BE(pixel,top+this.stride)
    this.data.writeUInt32BE(pixel,top+this.stride+4)
  }
  frame(n){
    this.index=n
    return super.frame(n)
  }
  // The faint patch of shade under a thing says where it stands. Keep it, in
  // pixels of the cell, so that each thing throws its own shadow (grounds()).
  ellipse(x,y,rx,ry,c,a=255){
    if(a>59&&a<140&&[16,8,0].every(n=>((c>>n)&255)<0x40))this.stand(x,y,rx)
    super.ellipse(x,y,rx,ry,c,a)
  }
  // Something without such a patch: an animal, a rack, a trough. What only
  // lies there, a pit or a bed of brine, throws no shadow.
  stand(x,y,rx,flat=false){
    const k=this.detail?1:2,row=(this.stands??=[])[this.index]??=[]
    row.push([k*(Math.round(x)*this.flip+this.pivot[0]),k*(Math.round(y)+this.pivot[1]),k*rx,flat])
  }
  save(name,banks,retired){
    this.fine(()=>pack(this,name,2,banks,retired))
  }
}

export function worker(s,...args){
  return s.fine(()=>citizen(s,...args))
}

export function grip(s,[x,y],skin,near=true){
  const u=Math.round(x)*2,v=Math.round(y)*2
  s.fine(()=>knuckles(s,u,v,skin,near))
}
