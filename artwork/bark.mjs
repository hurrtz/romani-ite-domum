import {Sheet,palette} from './pixels.mjs'
import {pack} from './atlas.mjs'

const {sin,cos,sqrt,round,hypot,abs,atan2}=Math
const sixty=sqrt(.75)
const core=palette('341d2b 482127 753125 9a4324 bf6028 ea9c48 ffc863 ffe289 fff1af')
const bark=palette('301f2a 46202c 61282c 823728 9c482a b4642d ce8040 e8a148 fffd91')
const fibre=palette('351d2b 4a2129 723928 96552a ca8a3c f0bc5b ffd986 fff4ae ffffc0')
const clamp=n=>Math.min(7,Math.max(1,n))
const phase=i=>sin(i*31.1+3.46)*.84+sin(i*14.7+1)*.43

// Project a cut cylinder through a 2:1 view. A camera ray meets either
// the bark or a sawn end. All texture coordinates are in wood space, so
// the knots stay with the trunk during a turn and rings foreshorten.
export function bole(s,x,y,u,v,r,tie=false){
  const a=(u-x)*.5,b=v-y
  const mx=x+a,my=y+b*.5
  const h=hypot(a,b),ca=a/h,sa=b/h
  const front=sa*sixty, side=ca*sixty, q=.25+side*side
  const margin=r+2
  for(let j=Math.floor(my-abs(b)*.5-margin);j<=my+abs(b)*.5+margin;j++){
    for(let i=Math.floor(mx-abs(a)-margin);i<=mx+abs(a)+margin;i++){
      const dx=i-mx,dy=j-my
      const w=ca*dy*.5-sa*dx,z=-sixty*dy
      const lon=ca*dx+sa*dy*.5
      const p=side*w+.5*z,c=w*w+z*z-r*r
      const delta=p*p-q*c
      if(delta<0)continue
      let t=(sqrt(delta)-p)/q
      let l=lon+t*front
      if(abs(l)>h){
        if(abs(front)<.00001 || l*front<0)continue
        t=(Math.sign(front)*h-lon)/front
        const across=w+side*t,up=z+.5*t
        const radius=hypot(across,up)
        if(radius>r)continue
        const ring=hypot(across+.3,up-.5)
        const light=up*.13-across*Math.sign(front)*.08
        const split=radius>r*.38&&abs(across-up*.4+1)<.7&&up<0
        const c=radius>r-.9?0:radius>r-1.6?2:
          split||ring<1?2:round(5.4+.98*sin(ring*2.7)+light)
        s.dot(i,j,core[Math.min(8,c)])
        continue
      }
      const across=(w+side*t)/r, up=(z+.5*t)/r, angle=atan2(up,across)
      const normal=sqrt(delta)/r
      const sun=up*.76+across*(.32*sa-.35*ca)
      const height=r*angle+.75*sin(l*.115)
      const fissure=sin(height*2.3+phase(Math.floor(l*.05)))+.7*cos(.35*l+height)
      const surface=normal<.32||abs(l)>h-.7
      let value=surface?0:clamp(round(3.55+sun*3.1+fissure*.6+(fissure<-1.12?-1:0)))
      let color=bark[value]
      if(!surface){
        for(const portion of [-.54,-.22,.39]){
          const xx=l-h*portion,yy=r*(angle-(portion<-.3?2.36:.46))
          const knot=hypot(.7*xx,yy)
          if(knot<2.8)color=knot<.95?core[6]:knot<1.6?core[4]:bark[1]
        }
        if(tie){
          const at=abs(h-abs(l)-r*1.6+across*.9)
          if(at<r*.42){
            const ridge=sin(2.4*at+angle*.6)
            color=at>r*.32?fibre[0]:fibre[clamp(round(4+sun*2.1+ridge*1.9))]
          }
        }
      }
      s.dot(i,j,color)
    }
  }
}

export function timber(){
  const s=new Sheet(128,80,16,8,[64,40])
  for(let n=0;n<128;n++){
    const angle=n*Math.PI/64
    const a=45*cos(angle),b=22.5*sin(angle)
    bole(s.frame(n),-a,-b,a,b,8)
    s.rim(0xffe6a3,94)
  }
  pack(s,'stockwood',2)
}
