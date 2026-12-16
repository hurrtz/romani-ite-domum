import {actor,beam,rivet,shaft,sheet,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,ease,mix} from './yard.mjs'

function spindle(s,x,y,t){
  const turn=t*tau
  s.ellipse(x,y,10,10,ink)
  s.ellipse(x,y,9,9,wood)
  s.ellipse(x,y,8,8,0xb36a37)
  s.ellipse(x,y,7,7,iron)
  for(let j=0;j<6;j++){
    const a=turn+j*tau/6
    const u=x+round(8*cos(a)),v=y+round(8*sin(a))
    s.line(x,y,u,v,sun);s.line(x-1,y,u-1,v,oak)
    s.dot(u,v,light)
  }
  s.ellipse(x,y,3,3,ink);s.ellipse(x,y,2,2,sun)
  rivet(s,x,y)
}

function deck(s,motion){
  s.ellipse(6,1,39,5,0x2a2332,112)
  for(const x of [-26,-15,21,32])beam(s,x,2,5,15)
  for(let i=0;i<3;i++){
    const y=-14+i*2
    s.rect(-27+i*3,y,61,5,ink);s.rect(-26+i*3,y+1,59,3,oak)
    s.line(-26+i*3,y+1,32+i*3,y+1,sun)
  }
  // Roller ends, moving highlights and a fixed guide.
  for(let x=-18;x<=35;x+=10){
    s.ellipse(x,-8,3,3,ink);s.ellipse(x,-8,2,2,steel)
    s.dot(x,-8,iron);s.dot(x+round(cos(motion*tau)),-8+round(sin(motion*tau)),silver)
  }
  beam(s,11,-6,5,33)
  shaft(s,[14,-32],[25,-15])
  spindle(s,23,-25,motion/2)
  beam(s,1,-6,5,30)
  s.rect(-2,-41,22,6,ink);s.rect(-1,-40,20,3,sun);s.line(-1,-40,17,-40,light)
  s.line(0,-37,17,-37,oak)
  rivet(s,1,-38);rivet(s,16,-38)
  const a=motion*Math.PI
  const head=-30+round(4*cos(a))
  shaft(s,[23+round(cos(a)*6),-25+round(sin(a)*6)],[8,head],steel,silver)
  s.rect(4,head-3,9,6,ink);s.rect(5,head-2,7,4,iron)
  s.line(5,head-2,11,head-2,silver)
  rivet(s,8,head)
}

function runners(s,x,y,f){
  const saw=-26+round(4*cos(f*Math.PI))
  s.rect(x-2,saw,5,-5-saw,ink)
  s.rect(x-1,saw,3,-7-saw,steel)
  s.line(x-1,saw,x-1,-8,silver)
  for(let j=0;j<6;j++){
    const v=saw+3*j
    if(v>-10)break
    s.line(x+1,v,x+3,v+1,iron);s.dot(x+2,v,shine)
  }
  s.rect(x-5,y+5,10,5,ink);s.rect(x-4,y+6,8,2,iron);s.line(x-4,y+6,x+2,y+6,silver)
  for(const dx of [-3,3])s.dot(x+dx,y+7,light)
}

function trunk(s,x,y,length){
  const u=x+length
  for(const [dy,c] of [ink,light,sun,0xc37836,0xb35d29,0x9b492b,oak,wood,wood,ink].entries()){
    s.line(x,y+dy-5,u,y+dy-5,c)
  }
  for(let j=6;j<length;j+=8){
    s.line(x+j,y-4,x+j-1,y-2,oak)
    s.line(x+j-1,y-1,x+j+1,y+1,wood)
    s.line(x+j+1,y+2,x+Math.min(length,j+5),y+1,0x8c4126)
  }
  s.ellipse(x,y,4,5,ink);s.ellipse(x,y,3,4,light)
  s.ellipse(x,y,2,3,0xba642e);s.ellipse(x,y,1,2,sun);s.dot(x,y,wood)
  s.line(x-2,y-2,x-1,y-3,shine)
}

function plank(s,x,y,w,c=sun){
  if(w<2)return
  const a=x+Math.min(3,w),u=x+w
  s.poly([[x,y],[u-2,y],[u,y+2],[u,y+4],[a,y+4],[x,y+2]],wood,ink)
  s.poly([[x+1,y],[u-2,y],[u,y+2],[a,y+2]],c)
  s.line(x+1,y,u-2,y,shine)
  if(w>12)s.line(x+7,y+1,u-3,y+1,light)
  s.dot(a,y+3,oak);s.dot(a-1,y+2,light)
}

function sawyer(s,n,f,t){
  const cutting=t>=.2&&t<=.765
  const feed=ease(.19,.775,t),rise=ease(.08,.2,t)
  const motion=11*feed
  const edge=7, tail=round(mix(-26,edge,feed)-7*(1-rise))
  const lift=round(2*sin(rise*Math.PI))
  const y=round(-18+5*(1-rise)-lift)
  const transfer=ease(.82,.98,t)
  const x=round(edge+6*transfer),z=round(-21+transfer*12-2*sin(transfer*Math.PI))
  if(f){
    // One person at either end. The assistant checks the rolling bed,
    // walks round the gable, then takes the far end of both planks.
    const a=ease(0,.27,t)
    const b=ease(.56,.78,t)
    const px=round(40+5*a+4*b+4*transfer),py=round(-7+7*a+4*b)
    const v=round(mix(-17+sin(motion*tau)*2,z+5,b))
    actor(s,n,10,f,[px,py],{near:[px-7,v],far:[px-11,v+2],left:true,lean:2*a,step:a<1||b>0&&b<1,dip:2*transfer})
  }
  deck(s,motion)
  if(!f){runners(s,edge,-15,0);return}
  // The infeed rollers bear the log even before it reaches the blade.
  // The log and the two board ends share one moving cross-section.
  if(t>=.2&&t<.78)trunk(s,tail,y,Math.min(33,Math.max(1,edge-tail)))
  const boards=round(33*feed)
  for(const i of [1,0])plank(s,x,z+i*5,boards,i?sun:0xfab75b)
  runners(s,edge,-15,motion)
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

sheet('sawing',80,sawyer)
