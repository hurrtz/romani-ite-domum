import {actor,at,rivet,sheet,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,ease,mix} from './yard.mjs'
import {table,plank,toolstroke,tap,flecks} from './shopfloor.mjs'
import {chair,cask} from './trade-props.mjs'

// A pair of hands at each end. The working edge and the object are
// positioned before calculating the arm poses on each side.
function carry(s,n,f,t,role,helper,u,v,draw,width=18){
  const shift=ease(u,v,t)
  const rise=ease(u,u+.03,t)-ease(v-.055,v,t)
  const x=round(shift*28),y=round(-11+shift*12-rise*2)
  const a=x-width,b=x+width
  const p=round(2+shift*3+sin(shift*tau)*2)
  actor(s,n,helper,f,[b,p-3],{near:[x+8,y-5],far:[x+5,y-7],step:true,lean:2,left:true,dip:5*shift,nod:1})
  actor(s,n,role,f,[a,p],{near:[x-7,y-5],far:[x-4,y-8],step:true,lean:3,dip:5*shift,nod:1},()=>{
    at(s,x,y,()=>draw(s))
  })
}

function joiner(s,n,f,t){
  for(let i=0;i<3;i++)plank(s,-46+i,-1-4*i,17)
  table(s,0,-10,17,12)
  if(!f)return
  if(t>.85){
    carry(s,n,f,t,8,10,.85,1,chair)
    return
  }
  if(t<.4){
    const enter=ease(0,.105,t)
    const x=round(-20+enter*5),y=round(-19+enter*6)
    const q=(t-.1)*tau*4/.3
    const u=round(-4+(t>.1?sin(q)*6:0)),v=y-7
    const px=round(-17+sin(q)*5)
    if(t<.105){
      const offset=round(4*(1-enter))
      actor(s,n,10,f,[x+41,-2-offset],{near:[x+31,y-1],far:[x+29,y-4],lean:2,dip:2*enter,left:true,step:true,nod:1})
      actor(s,n,8,f,[x-7,1-offset],{near:[x+2,y-2],far:[x+5,y-3],lean:2,dip:enter*2,step:true,nod:1},()=>{
        plank(s,x,y,31)
      })
      return
    }
    const progress=ease(.105,.18,t)
    actor(s,n,10,f,[26,0],{near:[x+31,y-1],far:[x+28,y-2],lean:3,dip:2+sin(q),left:true,nod:1})
    actor(s,n,8,f,[px,4],{near:[u-3,v+1],far:[u+3,v],lean:4+2*sin(q),dip:2+cos(q),nod:1,step:progress<1,grips:2},()=>{
      plank(s,x,y,31)
      s.rect(u-7,v,15,4,ink);s.rect(u-6,v+1,13,2,oak)
      s.line(u-4,v+2,u+6,v+2,light)
      s.line(u-1,v-3,u+1,v+2,iron);s.line(u,v-3,u+2,v+2,silver)
      if(t>.1&&cos(q)>.1){
        flecks(s,6,[u+3,v+1],t*10,8,6,[light,shine,sun])
        s.line(u+5,v,u+7,v-2,shine)
      }
    })
    return
  }
  const stage=t<.49?0:t<.61?1:t<.75?2:3
  const m=toolstroke([-5,stage<2?-25:-17],t*17)
  const y=stage<2?-25:-18
  // The assistant holds the protruding rail until its mortise is seated.
  const hold=round(5+(1-ease(.4,.55,t))*5)
  actor(s,n,10,f,[20,0],{near:[hold+3,y+1],far:[hold,y-2],left:true,dip:stage>1?2:0,lean:2+sin(t*tau*4),nod:1})
  actor(s,n,8,f,[-20,4],{near:m.wrist,far:[-9,y+3],lean:1+m.down*2,dip:2*m.down,nod:1},()=>{
    at(s,0,-11,()=>chair(s,stage))
    if(stage===0)plank(s,hold-12,-26,15)
    tap(s,m)
  })
}

function cooper(s,n,f,t){
  s.ellipse(-31,0,13,4,ink);s.ellipse(-31,-1,12,3,steel)
  s.ellipse(-31,-1,10,2,iron)
  table(s,0,-10,14,12)
  if(!f)return
  if(t>.85){
    carry(s,n,f,t,8,12,.85,1,cask)
    return
  }
  const bend=sin(t*tau*5)
  const hoop=t<.36?0:t<.61?1:2
  const y=hoop<1?-16:hoop<2?-22:-24
  const sink=ease(.18,.37,t)-ease(.39,.42,t)+ease(.45,.6,t)
  const height=round(-31+(hoop===0?13:7)*sink)
  const engaged=t>.17&&t<.79
  const wrist=[9,round(t<.65?height+1:-24+bend)]
  actor(s,n,12,f,[20,-1],{near:wrist,far:[6,round(t<.65?height-1:-27)],left:true,lean:2,dip:2-2*bend,nod:1})
  const m=toolstroke([-5,y],t*15+.3)
  const x=round(-24+ease(.02,.18,t)*5)
  actor(s,n,8,f,[x,3],{near:engaged?m.wrist:[x+8,-17],far:[-9,-22],lean:2+2*m.down,dip:2*m.down,nod:1},()=>{
    if(t<.18){
      for(let j=0;j<9;j++){
        const a=j*2-8
        const reach=(1-ease(0,.18,t))*a
        s.line(a,-12,a+reach,-28,ink)
        s.line(a+1,-13,a+reach+1,-27,j%2?oak:sun)
        s.dot(a+reach+1,-27,light)
      }
      s.ellipse(0,-14,9,2,iron);s.line(-7,-13,6,-13,silver)
    }else{
      at(s,0,-11,()=>cask(s,hoop,t>.75))
    }
    if(t<.61){
      s.line(-9,height,9,height,ink);s.line(-8,height+1,8,height+1,silver)
      s.line(-7,height+2,7,height+2,iron);rivet(s,-4,height+2)
    }else if(t<.76){
      const cover=round(-34+ease(.62,.76,t)*7)
      s.ellipse(1,cover,8,3,ink);s.ellipse(1,cover,7,2,light)
      s.line(0,cover-1,4,cover+1,oak)
    }
    if(engaged)tap(s,m)
  })
}
sheet('chairs',160,joiner)
sheet('casks',144,cooper)
