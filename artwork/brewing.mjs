import {actor,rivet,shaft,sheet,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,ease,mix,point} from './yard.mjs'

const brass=0xed8d39,gleam=0xffefa4,amber=0xe6921e,water=0x5bcde3,cream=0xffffd6
const rim=-22

function kettle(s,heated,t){
  const high=0xffaf55,red=0xcd5e24,deep=0x853323
  s.ellipse(4,2,23,5,0x231e37,104)
  // Arch over a banked fire.
  s.ellipse(4,-2,16,6,ink)
  for(const [x,y,w] of [[-12,-4,8],[12,-4,8],[-11,-8,29]]){
    s.rect(x,y,w,6,ink);s.rect(x+1,y+1,w-2,4,iron)
    s.line(x+1,y+1,x+w-2,y+1,steel)
    s.dot(x+1,y+2,silver)
  }
  if(heated){
    for(let i=0;i<7;i++){
      const x=-2+2*i,y=-1+round(sin(i*tau/12)),h=2+round(sin(i*1.03+t*tau*44)*2)
      s.line(x,y,x+1,y-h-1,red);s.line(x+1,y,x+2,y-h-2,0xf84b26)
      s.line(x,y,x+1,y-h,brass);s.dot(x,y,gleam)
    }
  }
  // Hammered copper, dark belly, flat riveted band, rolled lip.
  for(const [x,d] of [[-15,-1],[22,1]]){
    s.ellipse(x,-17,5,4,ink);s.ellipse(x,-17,4,3,brass)
    s.ellipse(x,-17,3,2,ink);s.line(x-2,-20,x+1,-20,gleam)
    s.dot(x+d*5,-17,high)
  }
  s.ellipse(4,-19,18,14,ink);s.ellipse(4,-19,17,13,deep)
  s.ellipse(1,-19,14,12,red);s.ellipse(-3,-19,10,10,brass)
  s.line(-11,-17,-10,-14,high);s.line(-8,-16,-6,-12,light)
  s.line(-7,-16,-5,-14,gleam);s.line(-4,-10,5,-8,red)
  for(let i=-16;i<17;i++){
    const y=round(-11-i*i*.015)
    s.line(4+i,y,4+i,y+2,deep)
    s.dot(4+i,y,i<0?high:brass)
    if(i%5===0)s.dot(4+i,y+1,i<0?gleam:high)
  }
  s.ellipse(4,rim,19,7,ink);s.ellipse(4,rim-1,18,6,high)
  s.ellipse(4,rim-1,16,5,deep);s.ellipse(4,rim-1,15,4,ink)
  s.line(-10,rim+2,-4,rim+4,light);s.line(-6,rim+4,3,rim+5,gleam)
  // Draw tap and valve under the nearest handle.
  shaft(s,[-5,-12],[-15,-10],brass,light);rivet(s,-6,-12)
  s.rect(-16,-11,4,5,ink);s.line(-15,-10,-15,-8,brass);s.dot(-14,-9,gleam)
  const open=(t>.807 && t<.858)||(t>.88&&t<.937)
  s.line(-11,-13,-11,-16,ink)
  if(open)s.line(-11,-13,-10,-16,sun)
  else s.line(-13,-15,-9,-15,sun)
}

function surface(s,t,f){
  const filling=ease(.135,.21,t),drained=ease(.812,.937,t)
  const angle=t*tau*10.4
  if(t>.064&&t<.958){
    const height=round(rim+1-2*filling+drained*2)
    const a=round((.68+.32*filling-.3*drained)*14)
    s.ellipse(4,height,a,round(a/4),t<.21?0xb56a29:0xde7821)
    for(let i=0;i<23;i++){
      const r=a*(.4+.55*(i%4)/3)
      const x=round(4+r*cos(angle+2.7*i)),y=round(height+r*.245*sin(angle+2.7*i))
      s.line(x,y,x+1,y,i%3?amber:i%2?light:gleam)
      if(i%7===0&&f%4===0)s.dot(x,y-1,cream)
    }
  }
  if(t>.23&&t<.86){
    for(let i=0;i<9;i++){
      const age=((f+7*i)%25)/25
      const x=round(2+sin(43*i)*10+age*7+sin(age*8+i*12)*2),y=round(rim-7-16*age)
      s.ellipse(x,y,round(1+age*3),round(1+age*4),0xfff7da,round(105*(1-age)))
    }
  }
}

// A vessel rotates around the upper grip. The source of the stream and
// the second hand are projected through the very same local transform.
function tip(s,n,f,t,bucket){
  const sign=bucket?-1:1,rate=bucket?t-.075:t
  const enter=ease(0,.068,rate),out=ease(.139,.177,rate)
  const lift=ease(.036,.077,rate)-out
  const tilt=ease(.06,.099,rate)-ease(.137,.172,rate)
  const x=bucket?39-9*enter+5*out:-38+10*enter-1*out
  const y=round(-6+8*enter)
  const a=tilt*1.69
  const pos=(u,v)=>[round(x+sign*(7+lift*3+u*cos(a)-v*sin(a))),round(y-13-19*lift+v*cos(a)+u*sin(a))]
  const near=pos(-4,3),far=pos(5,0),lip=pos(4,-6)
  actor(s,n,bucket?6:9,f,[x,y],{near,far,left:bucket,lean:2*lift,step:enter<1||out>0,grips:2},()=>{
    if(tilt>.48){
      for(let j=0;j<20;j++){
        const u=(f*.13+j/20)%1
        const dx=round(mix(lip[0],bucket?9:-2,u)),dy=round(mix(lip[1],rim,u**2))
        if(bucket){
          s.line(dx,dy,dx+1,dy,water);s.dot(dx,dy-1,0xa9ffff)
        }else s.dot(dx+j%3,dy,j%2?light:sun)
      }
    }
    const corners=bucket?[[-5,-6],[5,-6],[4,6],[-4,6]]:[[-2,-6],[2,-6],[6,1],[5,6],[-5,6],[-6,1]]
    s.poly(corners.map(p=>pos(...p)),bucket?oak:0xe9a853,ink)
    for(const i of [-3,-1,2])s.line(...pos(i,-3),...pos(i,4),i===-1?light:bucket?wood:sun)
    for(const v of bucket?[-5,3]:[-5])s.line(...pos(-4,v),...pos(4,v),bucket?steel:wood)
    if(bucket)s.line(...pos(-4,-6),...pos(4,-6),water)
    else s.line(...pos(-3,-6),...pos(3,-6),gleam)
  })
}

function mash(s,n,f,t){
  const u=ease(.17,.24,t),v=ease(.712,.774,t),phase=t*10.4*tau
  const stir=u-v
  const x=round(-29+7*u+v*-2+sin(phase)*stir*1.6),y=round(3+8*v)
  const tip=[round(mix(-18,3+cos(phase)*10,stir)),round(mix(-1,rim+sin(phase)*3,stir))]
  const grip=[round(x+6+stir*2+cos(phase)*2*stir),round(-19-(8+sin(phase)*2)*stir)]
  const forward=point(grip,tip,.38)
  actor(s,n,9,f,[x,y],{near:grip,far:forward,lean:2*stir,step:stir<1,dip:1+sin(phase)*stir,nod:1,grips:2},a=>{
    shaft(s,point(a,tip,-.22),tip,sun,light)
    s.ellipse(tip[0],tip[1],3,1,oak)
    if(u===1&&v===0)for(let i=0;i<5;i++){
      const q=phase+i*tau/5
      s.dot(tip[0]+4*cos(q),tip[1]+2*sin(q),gleam)
    }
  })
}

function assistant(s,n,f,t){
  // Feed the fire and clean out a pair of earthen mugs.
  const a=ease(.25,.36,t),b=ease(.57,.69,t)
  const px=round(34-6*a+8*b),py=round(2+7*a-5*b)
  const r=t*tau*5,tilt=sin(r)
  const hand=[px-6,round(-10-3*tilt-7*b)]
  const coals=[round(12+4*b+4*tilt),-2+round(cos(r)*2)]
  const both=point(hand,coals,.42)
  actor(s,n,6,f,[px,py],{near:hand,far:both,lean:3-2*b,dip:3-2*b,nod:1,left:true,grips:2,step:a<1||b>0&&b<1},a=>{
    if(t<.68){
      shaft(s,a,coals,iron,silver)
      for(let j=0;j<4;j++){
        const u=(f/12+j*.2)%1
        s.dot(coals[0]+u*6,coals[1]-8*sin(u*3.1),j%2?light:0xf57521)
      }
    }else{
      mug(s,hand[0],hand[1]+4,0)
      s.ellipse(hand[0]-3,hand[1]-4,3,2,cream)
      s.dot(hand[0]-4,hand[1]-3,0xd3874c)
    }
  })
}

function mug(s,x,y,fill){
  s.ellipse(x+4,y-4,2,3,ink);s.ellipse(x+4,y-4,1,2,light)
  s.rect(x-4,y-8,8,9,ink);s.rect(x-3,y-7,6,7,oak)
  s.line(x-2,y-6,x-2,y-1,sun);s.line(x-1,y-5,x-1,y-1,brass)
  s.line(x-3,y-2,x+2,y-2,steel);s.dot(x-2,y-2,shine)
  s.line(x-3,y-7,x+2,y-7,silver)
  if(fill>.14){
    s.ellipse(x,y-7,3,1,amber)
    if(fill>.66){
      s.ellipse(x-1,y-8,3,2,gleam);s.ellipse(x+2,y-8,2,1,cream)
      s.line(x-3,y-8,x-3,y-5,cream);s.dot(x+1,y-10,cream)
    }
  }
}

function serve(s,n,f,t){
  const a=ease(.764,.808,t),b=ease(.86,.88,t),c=ease(.945,1,t)
  const px=round(-24+4*a-6*b-9*c),py=round(11+1*a-9*c)
  const spout=-15,x=spout+round(10*(1-b)-2*(1-a)-13*c),y=round(-1+7*a-14*c)
  const grip=[x-11,y+1]
  actor(s,n,9,f,[px,py],{near:grip,far:[x-3,y],lean:3-3*c,dip:(4+2*a)*(1-c),grips:1,step:a<1||(b>0&&b<1)||c>0},()=>{
    shaft(s,[x-16,y+1],[x+5,y+1])
    if(t>.807&&t<.858||t>.88&&t<.937){
      s.line(spout,-7,spout,y-7,amber);s.line(spout+1,-7,spout+1,y-7,light)
      s.dot(spout,-7+f%5,cream)
    }
    mug(s,x-10,y,ease(.807,.856,t));mug(s,x,y,ease(.88,.937,t))
  })
}
function draw(s,n,f,t){
  kettle(s,f&&t>.08&&t<.81,t)
  if(!f)return
  surface(s,t,f)
  if(t<.251)tip(s,n,f,t,true)
  else assistant(s,n,f,t)
  if(t<.176)tip(s,n,f,t,false)
  else if(t<.768)mash(s,n,f,t)
  else serve(s,n,f,t)
}

function stored(s,f,t){
  kettle(s,false,0)
  // Bank the fire, rest the paddle across the rim and set the tray
  // beside the spout. Nothing bubbles or pours without the brewers.
  if(t>.064&&t<.958){
    const fill=ease(.135,.21,t)-ease(.812,.937,t)
    s.ellipse(4,rim,14,3,amber)
    s.ellipse(4,rim,13,2,0xce641f)
    for(let i=0;i<9;i++)s.dot(i-4,rim+1,fill>.5?gleam:light)
    if(t<.768)shaft(s,[-14,rim+2],[22,rim-4])
  }
  if(t>=.768){
    shaft(s,[-35,3],[-13,3])
    mug(s,-30,2,ease(.807,.856,t));mug(s,-19,2,ease(.88,.937,t))
  }
}

sheet('brewing',160,draw,stored)
