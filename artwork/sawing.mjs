import {actor,shaft,sheet,ink,oak,sun,light,shine,tau,round,sin,ease,mix} from './yard.mjs'
import {bench,blade,log as trunk,board as plank} from './sawbench.mjs'

function sawyer(s,n,f,t,paused=false){
  const cutting=t>=.2&&t<=.765
  const feed=ease(.19,.775,t),rise=ease(.08,.2,t)
  const motion=11*feed
  const edge=7, tail=round(mix(-26,edge,feed)-7*(1-rise))
  const lift=round(2*sin(rise*Math.PI))
  const y=round(-18+5*(1-rise)-lift)
  const transfer=ease(.82,.98,t)
  const x=round(edge+6*transfer),z=round(-21+transfer*12-2*sin(transfer*Math.PI))
  if(f&&!paused){
    // One person at either end. The assistant checks the rolling bed,
    // walks round the gable, then takes the far end of both planks.
    const a=ease(0,.27,t)
    const b=ease(.56,.78,t)
    const px=round(40+5*a+4*b+4*transfer),py=round(-7+7*a+4*b)
    const v=round(mix(-17+sin(motion*tau)*2,z+5,b))
    actor(s,n,10,f,[px,py],{near:[px-7,v],far:[px-11,v+2],left:true,lean:2*a,step:a<1||b>0&&b<1,dip:2*transfer})
  }
  bench(s,n,motion)
  if(!f){blade(s,edge,0);return}
  // The infeed rollers bear the log even before it reaches the blade.
  // The log and the two board ends share one moving cross-section.
  if(t>=.2&&t<.78)trunk(s,tail,y,Math.min(33,Math.max(1,edge-tail)))
  const boards=round(33*feed)
  for(const i of [1,0])plank(s,x,z+i*5,boards,!i)
  blade(s,edge,motion)
  if(paused){
    if(t<.2)trunk(s,tail,y,33)
    return
  }
  if(cutting){
    for(let i=0;i<9;i++){
      const u=(f*.13+i/9)%1
      const x=edge+round((4+i)*u+1),y=round(-16+9*u-9*sin(Math.PI*u))
      s.line(x,y,x+i%2,y,i%3?shine:sun)
    }
  }
  if(t<.20){
    // Step out from the timber stack, lift, and set it on the rollers.
    const a=ease(0,.1,t)
    const p=[round(-30-5*a),round(-4+7*a)]
    actor(s,n,8,f,p,{near:[tail+3,y+2],far:[tail+9,y+1],step:a<1,lean:2*rise,dip:2-lift/2,nod:1},()=>{
      trunk(s,tail,y,33)
    })
  }else if(t<.77){
    // Follow the feed with both hands against a shoe behind the timber.
    const px=round(-36+feed*24),py=5
    const grip=round(mix(-29,-4,feed)),height=round(-12+Math.sin(motion*Math.PI)*1.1)
    actor(s,n,8,f,[px,py],{near:[grip-3,height+1],far:[grip+2,height-1],lean:2+sin(motion),dip:sin(motion),nod:1,step:feed>.07&&feed<.94,grips:2},a=>{
      shaft(s,a,[tail-2,-17],0x874329,light)
      s.rect(tail-4,-23,4,11,ink)
      s.rect(tail-3,-22,2,9,oak);s.line(tail-2,-22,tail-2,-16,light)
    })
  }else{
    // At the outfeed the saw stops and the pair slides onto the low rack.
    const a=ease(.77,.87,t)
    const px=round(-12+15*a+5*transfer)
    const wrist=round(mix(-13,z+4,a))
    actor(s,n,8,f,[px,5],{near:[px+6,wrist+1],far:[px+11,wrist],lean:2,dip:3*transfer,nod:1,step:a<1},()=>{})
  }
}

sheet('sawing',80,sawyer,(s,f,t,n)=>sawyer(s,n,f,t,true),true)
