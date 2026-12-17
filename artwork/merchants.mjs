import {actor,at,sheet,shaft,ink,wood,oak,sun,light,steel,shine,tau,round,sin,ease,mix} from './yard.mjs'
import {table,toolstroke} from './shopfloor.mjs'
import {vessel} from './harvest.mjs'
import {cured,cask} from './trade-props.mjs'
const paper=0xfff3cf,seal=0xe13930

function bag(s,x,y,t){
  at(s,x,y,()=>{
    const h=round(-10-4*ease(0,1,t))
    s.poly([[-7,-1],[-9,-7],[-7,h],[6,h],[9,-7],[7,-1],[0,0]],wood,ink)
    s.poly([[-6,-2],[-8,-7],[-6,h+1],[4,h+1],[5,-7],[4,-2]],oak)
    for(let i=0;i<5;i++){
      s.line(-6+2*i,h+2,-7+2*i,-5,i<2?sun:0xd67439)
    }
    s.line(-7,-5,7,-5,wood);s.line(-7,-6,7,-6,light)
    if(t<.78){
      s.ellipse(0,h,7,3,ink);s.ellipse(0,h,6,2,sun);s.ellipse(0,h,5,1,wood)
      return
    }
    s.line(-7,h+1,-1,h-3,ink);s.line(0,h-3,7,h+1,ink)
    s.line(-6,h+1,-1,h-2,light);s.line(-1,h-2,5,h,sun)
    s.line(-1,h-2,-1,-1,wood);s.line(-2,h-2,-2,-2,light)
    s.rect(-5,-9,10,5,ink);s.rect(-4,-8,8,3,0x317581)
    s.rect(-2,-9,4,5,ink);s.rect(-1,-8,2,3,light);s.dot(0,-8,shine)
  })
}

function loaf(s,x,y){
  s.ellipse(x,y,7,4,ink);s.ellipse(x,y-1,6,3,sun)
  s.line(x-4,y-2,x+4,y-2,light)
  for(let i=0;i<3;i++)s.line(x-4+3*i,y-3,x-3+3*i,y,oak)
  s.dot(x-5,y-2,shine)
}

function packs(s,n,f,t){
  at(s,-34,4,()=>cask(s,2,false))
  table(s,0,-10,17,13)
  if(!f)return
  // Five packs at each table on two successive turns of the shift.
  const part=t>=1?1:t*2%1
  const p=ease(.01,.13,part)-ease(.14,.24,part)
  const u=ease(.26,.41,part)
  const v=ease(.44,.57,part)
  const bind=ease(.58,.696,part)
  const out=ease(.696,.818,part)
  const back=ease(.818,1,part)
  const step=sin(part*tau*12)
  const food=part>.23&&part<.46
  const x=round(-16+(food?u:p)*12)
  const y=round(-17-1*(food?u:p)-2*sin((food?u:p)*Math.PI))
  const joint=[x,y]
  const jar=[round(19-10*v),round(-9-6*v)]
  const a=round((part<.46?x-15:-18)+out*26-39*back)
  const b=round(30-v*7-4*bind+out*26-15*back)
  const px=round(out*26),py=round(-11+out*6-4*sin(out*Math.PI))
  const folding=part>.6
  if(t>.5)for(let i=0;i<3;i++)bag(s,27+i*8,1+i*3,1)
  const l=part<.46?[x-5,y-1]:[px-8+step*2-39*back,py-7+step*2-6*back]
  const r=folding?[px+9-step*2-12*back,py-7-step*2-8*back]:[jar[0]+5,jar[1]-7]
  actor(s,n,14,f,[b,0],{near:r,far:[r[0]-5,r[1]-3],left:true,dip:1+sin(t*tau*9),lean:3,nod:1,step:out>0||v>0&&v<1,grips:2},()=>{
    if(!folding){
      vessel(s,...jar,5,true)
      if(v>.2)for(let k=0;k<6;k++){
        const d=(t*8+k*.15)%1
        s.dot(mix(jar[0]-3,1,d),jar[1]-12+d*5,light)
      }
    }
  })
  actor(s,n,10,f,[a,4],{near:l,far:[l[0]+4,l[1]-3],lean:3,dip:2+sin(t*tau*7),nod:1,step:out>0||food&&u<1||p<1,grips:2},()=>{
    if(part<.24)at(s,...joint,()=>cured(s))
    else if(food)loaf(s,x,y-3)
    bag(s,px,py,Math.min(part*1.12,1))
    if(part>.55&&part<.696){
      s.line(l[0],l[1],0,-18,shine)
      s.line(r[0],r[1],0,-18,shine)
      s.dot(-2,-18,light)
    }
  })
}

function letter(s,x,y,stamp){
  at(s,x,y,()=>{
    s.poly([[-9,-4],[5,-4],[11,2],[-4,2]],paper,ink)
    s.line(-6,-3,1,0,oak);s.line(1,0,5,-3,oak)
    s.line(-3,1,0,-1,sun)
    if(stamp){
      s.ellipse(1,0,3,2,wood)
      s.ellipse(1,-1,2,1,seal);s.dot(1,-2,shine)
    }
  })
}

function trader(s,n,f,t){
  table(s,-1,-9,21,12)
  if(!f)return
  const beat=sin(t*tau*7)
  const x=round(-2-ease(.85,.99,t)*17)
  const y=round(-12-10*ease(.85,.99,t))
  const weighing=t<.71
  // The permanent balance is part of the trading house elevation. Leave
  // room on the near pan for the goods from the actual merchant order.
  const shift=ease(.1,.45,t)
  const p=round(-30+2*shift+6*ease(.66,.735,t)-10*ease(.85,.99,t))
  const left=weighing?[round(-18+beat*2),round(-23+beat*3)]:[x-6,y-1]
  const right=weighing?[round(17+beat*2),round(-24+beat*2)]:[round(9+beat),-20]
  const stamp=toolstroke([0,-14],(t-.68)*8)
  const lead=weighing?right:t<.82?[6,stamp.wrist[1]]:[13,-18]
  actor(s,n,1,f,[p,3],{near:left,far:[left[0]+3,left[1]-3],lean:2,dip:2+beat,nod:1,step:t>.86},()=>{
    letter(s,x,y,t>.782)
    if(weighing){
      s.line(-11,-17,-17+beat*2,-25,ink)
      s.line(-10,-17,-16+beat*2,-25,shine)
      s.line(-15,-22,-12,-23,steel)
    }
  })
  const pos=round(26-ease(.63,.75,t)*9+ease(.81,.98,t)*8)
  actor(s,n,15,f,[pos,1],{near:lead,far:[lead[0]-3,lead[1]+3],left:true,lean:2,dip:2+beat,nod:1},()=>{
    for(let i=0;i<round(t*9);i++){
      const a=10+i%3*3,b=-13-(i-i%3)
      s.ellipse(a,b,3,2,wood);s.ellipse(a,b-1,3,1,light);s.dot(a-1,b-2,shine)
    }
    if(weighing){
      for(let j=0;j<4;j++){
        s.line(9,-26-j,13,-26-j,j%2?light:sun)
      }
      shaft(s,[11,-29],lead,wood,sun)
    }else if(t<.82){
      const h=round(-20+6*ease(.745,.78,t))
      shaft(s,lead,[0,h])
      s.rect(-4,h-1,9,4,ink);s.rect(-3,h,7,2,seal);s.line(-2,h,3,h,light)
    }
  })
}
sheet('expeditions',192,packs)
sheet('weighing',128,trader)
