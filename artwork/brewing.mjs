import {mug} from './tableware.mjs'
import {actor,rivet,shaft,sheet,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,ease,mix,point} from './yard.mjs'

const brass=0xed8d39,gleam=0xffefa4,amber=0xe6921e,water=0x5bcde3,cream=0xffffd6
const rim=-22

function kettle(s,heated,t){
  // A low masonry hearth, open in the middle for the stoker. Build
  // its arch from the same dressed stone or clay as the local chimney.
  const stone=[
    [0x312320,0x684239,0x996953,0xd19c71],
    [0x3e2018,0x71412c,0xa7653a,0xe29d63],
    [0x282123,0x50443e,0x837364,0xb7aa96],
    [0x26202a,0x4d4244,0x78605c,0xb19179]
  ][s.joinery]
  s.fine(()=>{
    const [outline,shade,block,sill]=stone
    s.ellipse(8,3,47,10,0x291e1a,100)
    s.ellipse(8,-5,34,11,outline)
    for(const [x,y,w] of [[-25,-6,12],[-12,-5,10],[19,-5,12],[32,-6,11],
      [-24,-13,15],[-8,-12,9],[17,-12,9],[27,-13,14]]){
      s.rect(x,y,w,8,outline);s.rect(x+1,y+1,w-2,6,x>18?shade:block)
      s.line(x+1,y+1,x+w-2,y+1,sill);s.line(x+2,y+6,x+w-2,y+6,shade)
      s.dot(x+3,y+3,shade)
    }
    for(let i=0;i<9;i++){
      const a=i*Math.PI/9,b=(i+1)*Math.PI/9
      const pt=(t,r)=>[8+round(r*cos(t)),1-round(r*sin(t))]
      s.poly([pt(a,9),pt(b,9),pt(b,15),pt(a,15)],i%2?sill:block,outline)
    }
    if(heated){
      for(let i=0;i<13;i++){
        const x=2+i,y=round(2-i%2),h=round((4+3*sin(i*.88+t*tau*44))*sin(i*Math.PI/12))
        s.line(x,y,x-1,y-h-1,0xc43e15);s.line(x,y,x,y-h+1,0xfc7f28)
        s.dot(x,y,0xffcf4d)
        if(h>4)s.dot(x,y-2,gleam)
      }
    }
    // A wide, burnished copper pan with hammered facets, thin rolled
    // seams and two iron ring handles. The bright band follows the lip.
    for(const x of [-30,46]){
      s.ellipse(x,-34,10,7,0x34211c);s.ellipse(x,-35,8,5,0xa3673e)
      s.ellipse(x,-35,6,4,0x382019);s.line(x-6,-39,x-1,-40,0xffcf84)
    }
    const copper=[0x34201b,0x552c20,0x793623,0x994526,0xb85b2e,0xd0743d,0xe79654,0xffc97e,0xffffb0]
    for(let i=-35;i<=35;i++){
      const x=8+i,edge=Math.sqrt(1-(i/35)**2),base=round(-37+26*edge)
      const band=round(-37+17*edge)
      for(let y=-44;y<=base;y++){
        const glitter=.36*sin(x*11+y*15)+.15*cos(x*3-y*7)
        const light=4.2+1.9*Math.cos((i+16)*.083)+1.2*Math.cos((i+19)*.28)+glitter
        const c=round(light-2*Math.pow((y+42)/31,2))
        s.dot(x,y,copper[y===base||!edge?0:Math.min(7,Math.max(1,c))])
      }
      s.line(x,band,x,band+2,copper[1])
      s.dot(x,band-1,copper[i<0?6:4])
      if(i%8===0){
        s.ellipse(x,band,2,2,copper[1])
        s.dot(x-1,band-1,copper[7]);s.dot(x,band,copper[5])
      }
    }
    for(const [rx,ry,c] of [[38,14,0],[36,13,5],[35,12,7],[33,11,2],[31,9,1],[29,7,0]])
      s.ellipse(8,-45,rx,ry,copper[c])
    s.line(-18,-35,-6,-32,copper[7]);s.line(-6,-32,7,-31,copper[8])
    s.line(4,-32,23,-33,copper[7])
    // Short spigot, bronze ferrule and stopcock.
    s.ellipse(-10,-24,5,5,copper[0]);s.ellipse(-10,-24,4,4,copper[6])
    for(let j=-3;j<=3;j++)s.line(-10,-24+j,-30,-20+j,copper[[0,7,6,5,3,2,0][j+3]])
    s.rect(-33,-23,7,10,copper[0]);s.rect(-32,-22,5,8,copper[4])
    s.line(-31,-22,-31,-15,copper[7])
  })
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

sheet('brewing',160,draw,stored,true)
