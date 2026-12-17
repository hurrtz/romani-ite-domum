import {Sheet} from './pixels.mjs'
import {citizen,complexion,poses} from './figure.mjs'

export const ink=0x342333,wood=0x6a2f2c,oak=0xa95532,sun=0xe99648,light=0xffdb86
export const iron=0x4c4557,steel=0x918894,silver=0xd6d2c3,shine=0xfff0b5
export const tau=Math.PI*2
export const {round,sin,cos}=Math
export const clamp=x=>Math.max(0,Math.min(1,x))
export function ease(a,b,t){
  const u=clamp((t-a)/(b-a))
  return u*u*(3-2*u)
}
export const mix=(a,b,t)=>a+(b-a)*t
export const point=(a,b,t)=>[mix(a[0],b[0],t),mix(a[1],b[1],t)]

// One small coordinate system per worker, object or machine part.
export function at(s,x,y,draw,flip=false){
  const pivot=s.pivot,sign=s.flip
  s.pivot=[pivot[0]+round(x)*sign,pivot[1]+round(y)]
  s.flip=flip?-sign:sign
  draw()
  s.flip=sign
  s.pivot=pivot
}

export function shaft(s,a,b,body=oak,top=light,edge=ink){
  const [x,y]=a,[u,v]=b
  const dx=Math.abs(x-u)<Math.abs(y-v)?1:0,dy=1-dx
  for(const z of [-2,-1,0,1])s.line(x+dx*z,y+dy*z,u+dx*z,v+dy*z,edge)
  s.line(x,y,u,v,body);s.line(x-dx,y-dy,u-dx,v-dy,top)
}

export function rivet(s,x,y){
  s.ellipse(x,y,1,1,ink);s.dot(x,y,steel);s.dot(x-1,y-1,silver)
}

// Draw the subject and pass the same pair of hand coordinates to the
// held prop. The nearer fingers overlap the prop on the final pass.
export function actor(s,nation,role,frame,xy,joints,held=null){
  const {near,far,lean=0,dip=0,nod=0,left=false,step=false,grips=1,sit=false}=joints
  const [x,y]=xy.map(round),skin=complexion(nation,role)
  const local=([u,v])=>[round(u-x)*(left?-1:1),round(v-y)]
  const grip=([u,v])=>{
    s.ellipse(u,v,2,2,ink);s.ellipse(u,v,1,1,skin[3])
    s.line(u-1,v-1,u+1,v-1,skin[4]);s.dot(u+1,v+1,skin[1])
  }
  s.ellipse(x,y,9,2,0x291e34,115)
  at(s,x,y,()=>citizen(s,nation,role,left!==(s.flip<0)?1:0,step?poses.walk:poses.stir,frame%8,false,{
    lean:round(lean),dip:round(dip),nod:round(nod),near:local(near),far:local(far),raised:true,sit
  }))
  if(held){
    held(near,far)
    if(grips>1)grip(far)
    if(grips>0)grip(near)
  }
}

export function beam(s,x,y,w,h){
  s.rect(x,y-h,w,h,ink);s.rect(x+1,y-h+1,w-2,h-2,oak)
  s.line(x+1,y-h+1,x+1,y-2,sun)
  s.line(x+w-2,y-h+3,x+w-2,y-2,wood)
  rivet(s,x+2,y-h+3)
}

export function sheet(name,frames,draw){
  // Idle is row zero's first frame. The timing comes from the recipe.
  const s=new Sheet(128,72,16,frames*4/16,[64,53])
  for(let n=0;n<4;n++)for(let f=0;f<frames;f++){
    s.frame(n*frames+f)
    draw(s,n,f,(f-1)/(frames-2))
    s.rim(0xffdf8f,101)
  }
  s.save(name)
}
