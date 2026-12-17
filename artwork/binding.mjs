import {actor,at,rivet,sheet,shaft,beam,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,ease,point} from './yard.mjs'
import {table} from './shopfloor.mjs'
import {cured} from './trade-props.mjs'

const linen=0xfffff9
function salt(s,x,y){
  s.ellipse(x,y-2,7,3,ink)
  s.ellipse(x,y-4,9,4,ink);s.ellipse(x,y-4,8,3,0xb85a43)
  s.ellipse(x,y-5,8,3,sun);s.ellipse(x,y-5,7,2,wood)
  s.ellipse(x,y-6,6,2,silver);s.ellipse(x-2,y-7,3,2,linen);s.dot(x+3,y-7,linen)
}

function salting(s,n,f,t){
  table(s,0,-12,18,14)
  salt(s,11,-13)
  beam(s,28,1,6,37)
  shaft(s,[17,-26],[29,-15])
  shaft(s,[13,-34],[37,-34])
  for(let a of [17,27]){
    s.line(a,-35,a,-26,ink);s.line(a+1,-33,a+1,-26,steel)
    s.line(a,-26,a-3,-26,steel);s.dot(a-3,-27,silver)
  }
  if(!f)return
  const enter=ease(0,.15,t)
  const x=round(-17+enter*13),y=round(-17+enter*3)
  if(t<.15){
    actor(s,n,21,f,[x-13,3],{near:[x-3,y-2],far:[x+2,y-3],lean:2,dip:enter*2,nod:1,step:true},()=>{
      at(s,x,y,()=>cured(s,0))
    })
    return
  }
  if(t<.52){
    const u=((t-.15)/.37*3)%1
    const scoop=ease(.06,.24,u)-(t<.42?ease(.71,.99,u):0)
    const back=ease(.58,.69,u)
    const hand=[round(-2-scoop*12+back*3),round(-19-scoop*10+2*cos(t*tau*17))]
    const a=round(-17-5*scoop)
    actor(s,n,21,f,[a,4],{near:hand,far:[-9,-16],lean:3-2*scoop,dip:3-3*scoop,nod:1,step:Math.abs(cos(u*tau))<.5},()=>{
      at(s,x,y,()=>cured(s,0))
      const spoon=[hand[0]+7,hand[1]+round(2-3*scoop)]
      shaft(s,hand,spoon)
      s.ellipse(...spoon,3,2,ink);s.ellipse(...spoon,2,1,u<.66?linen:oak)
      if(u>.215&&u<.72)for(let i=0;i<10;i++){
        const v=(u*4+i*.372)%1
        s.dot(spoon[0]+3*sin(i)+v*2,spoon[1]+2+v*10,linen)
      }
      for(let j=0;j<(t-.15)*40;j++)s.dot(-9+(j*7)%11,-21+j%5,linen)
    })
    return
  }
  if(t<.8){
    const step=(t-.52)/.28*4
    const strand=Math.min(3,Math.floor(step))
    const pull=step%1
    const hand=[round(-11+2*strand-4*sin(pull*tau)),round(-22-4*cos(pull*tau))]
    actor(s,n,21,f,[-19+strand*2,4],{near:hand,far:[-7+strand,-18],lean:2+sin(pull*tau),dip:2+sin(pull*tau),nod:1},()=>{
      at(s,x,y,()=>cured(s,strand+1))
      s.line(hand[0],hand[1],x-5+strand*3,-23,shine)
      s.dot(hand[0]+1,hand[1]-1,linen)
    })
    return
  }
  // Loop the tied joint over the first peg.
  const hang=ease(.8,.96,t)
  const load=[round(-4+hang*20),round(-14-hang*1-4*sin(hang*Math.PI))]
  const away=ease(.965,1,t)*6
  actor(s,n,21,f,[load[0]-14-away*.5+5*(1-ease(.8,.838,t)),5],{near:[load[0]-4-away,load[1]-6],far:[load[0]-away,load[1]-9],lean:1,dip:1,nod:-1,step:true},()=>{
    s.line(load[0]-4,load[1]-9,load[0],load[1]-12,shine)
    s.line(load[0],load[1]-12,load[0]+1,load[1]-8,light)
    at(s,...load,()=>cured(s))
  })
}

function collar(s,progress){
  for(const d of [-1,1]){
    const a=[0,-16],b=[d*7,-13],c=[d*8,-7],e=[d*4,-1]
    shaft(s,a,b,oak,sun)
    shaft(s,b,c,wood,sun)
    shaft(s,c,e,wood,0xd26439)
    shaft(s,e,[0,0],wood,oak)
    if(progress>.6){
      s.rect(d*7-2,-11,5,4,ink)
      s.rect(d*7-1,-10,3,2,light)
      s.dot(d*7,-10,oak)
    }
  }
  for(let i=0;i<11*progress;i++)s.dot(-7+1.4*i,-12-round(3*Math.sin(i*Math.PI/10)),shine)
  if(progress>.83){
    s.rect(-4,-4,8,6,ink);s.rect(-3,-3,6,4,light)
    s.rect(-2,-2,4,2,wood);s.line(-1,-1,2,-1,sun)
    s.dot(-3,-3,shine)
  }
}

function saddler(s,n,f,t){
  table(s,0,-10,17,13)
  for(const x of [21,29]){
    s.rect(x,-12,8,14,ink);s.rect(x+1,-10,6,11,x===21?oak:0xab3240)
    s.line(x+2,-10,x+2,0,x===21?sun:0xff6556)
    s.ellipse(x+3,-11,4,2,ink);s.ellipse(x+3,-11,3,1,light);s.dot(x+3,-11,wood)
  }
  s.ellipse(0,-22,5,5,ink);s.rect(-5,-22,11,11,ink)
  s.rect(-4,-22,9,10,wood);s.ellipse(0,-22,4,4,oak)
  s.line(-3,-24,-3,-14,sun)
  s.ellipse(12,-14,3,3,ink);s.ellipse(12,-14,2,2,shine);s.dot(12,-15,wood)
  if(!f)return
  if(t<.17){
    const v=ease(0,.17,t)
    const end=round(-20+v*11)
    const h=round(-18-9*v)
    actor(s,n,8,f,[end-10,5],{near:[end-3,h+1],far:[end+3,h-2],lean:1,dip:1+sin(v*Math.PI),step:true,grips:2},()=>{
      for(let d of [1,-1])shaft(s,[end+d*4,h+1],[end+d*6,h+13],wood,sun)
      shaft(s,[end-4,h],[end+4,h],oak,light)
      s.line(end+3,h+1,end+9,h+11,0xfe8159)
    })
    return
  }
  const done=ease(.84,.99,t)
  const lift=ease(.8,.87,t)
  const target=[round(25*done),round(-12-7*lift+4*done)]
  const q=t*tau*14
  const v=ease(.17,.57,t)
  const edge=[round(-7+v*9),round(-24-3*sin(v*Math.PI))]
  const neck=round(-18+v*8+23*done)
  const dip=round(2+sin(q))
  // Stitch, repeat on the far edge and fit the brass plates.
  const pull=(1+sin(q))*.5
  const sewing=t<.72
  const grip=sewing?[edge[0]-round(pull*9),edge[1]+round(pull*10)]:[target[0]-4,target[1]-4]
  const hold=sewing?[edge[0]+1,edge[1]+3]:[target[0]-7,target[1]-9]
  actor(s,n,8,f,[neck,4],{near:grip,far:hold,lean:1+cos(q),dip,nod:1,step:done>0||v>0&&v<1&&f%12>9,grips:2},()=>{
    at(s,...target,()=>collar(s,(t-.17)/.63))
    if(sewing){
      const a=point(grip,edge,.24)
      s.line(...grip,...a,silver)
      s.line(...a,...edge,linen)
      s.dot(...edge,shine)
      s.line(10,-14,4,-15,light)
    }
  })
}
sheet('salting',128,salting)
sheet('saddles',144,saddler)
