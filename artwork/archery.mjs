import {ink,wood,oak,sun,light,round,cos,sin} from './yard.mjs'

export const crimson=0xc43525,red=0x86232a,linen=0xffeecc,reed=0xc57836
export const add=([x,y],[a,b])=>[x+a,y+b]
export const polar=(p,r,a)=>add(p,[r*cos(a),r*sin(a)])
export const pix=p=>p.map(x=>round(2*x))
export const mark=(s,p,q,c)=>s.line(...pix(p),...pix(q),c)

// Hold a blunt arrow with a leather cap. The narrow end remains at the
// fingers until the string lets go, then the cap flies into a marked ring.
export function arrow(s,tip,angle){
  s.fine(()=>{
    const at=(d,h=0)=>polar(polar(tip,-d,angle),h,angle+Math.PI/2)
    for(const k of [-.5,0,.5])mark(s,at(0,k),at(16,k),k?ink:light)
    for(const k of [-1,1]){
      s.poly([at(11),at(13,1.3*k),at(16,1.5*k),at(15)].map(pix),k>0?linen:crimson,ink)
      mark(s,at(12,.5*k),at(15,k),k>0?linen:crimson)
    }
    const [x,y]=pix(tip)
    s.ellipse(x,y,3,3,ink);s.ellipse(x,y-1,2,2,wood)
    s.line(x-1,y-2,x+1,y-2,sun)
  })
}

export function bow(s,grip,string,pull,tilt=0){
  s.fine(()=>{
    for(const side of [-1,1]){
      let a=grip
      const limb=[[1,4],[1,8],[3+pull,12],[4+pull*2,15]]
      for(const [x,y] of limb){
        const h=side*y*(1-pull*.12)
        const b=add(grip,[x*cos(tilt)-h*sin(tilt),x*sin(tilt)+h*cos(tilt)])
        for(const k of [-1,-.5,0,.5,1])mark(s,add(a,[k,0]),add(b,[k,0]),Math.abs(k)==1?ink:k<0?light:oak)
        a=b
      }
      mark(s,a,string,ink);mark(s,add(a,[.5,0]),add(string,[.5,0]),linen)
      mark(s,add(a,[-1,0]),add(a,[1,0]),light)
    }
    const [x,y]=pix(grip)
    s.rect(x-2,y-6,5,12,ink)
    for(let i=-5;i<5;i++)s.line(x-1,y+i,x+1,y+i,i%2?wood:reed)
  })
}
