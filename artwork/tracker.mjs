import {appendFileSync} from 'node:fs'
import {arrow,bow} from './archery.mjs'
import {palette} from './pixels.mjs'
import {Stage,worker,complexion,poses} from './stage.mjs'
import {tau,sin,cos,ease,mix,round,point,at,actor,ink,oak,sun,light,wood} from './yard.mjs'

const length=176,snap=27,posesForBow=32
const s=new Stage(80,64,16,4*length/16,[40,49])
const cape=palette('16332e 174a32 318049 6fa431 a9cb54 ecd354')
const canvas=palette('4d3241 9d6561 cb9172 f6cd92 ffe9b2 fff8dc')
const role=15

function parcel(x,y,tied=1,rolled=1,surface=s){
  const s=surface
  const u=round(x),v=round(y)
  at(s,u,v,()=>{
    s.poly([[-7,-1],[-5,-5],[4,-6],[8,-1],[6,4],[-6,4]],canvas[1],ink)
    s.poly([[-6,-1],[-4,-4],[4,-5],[6,-2],[4,2],[-5,2]],canvas[3])
    s.line(-5,-1,3,-4,canvas[4]);s.line(-4,1,-1,0,canvas[2])
    s.line(4,-2,3,1,canvas[2]);s.dot(4,-4,canvas[5])
    const shift=round((1-rolled)*7),f=round(-6+(1-rolled)*6)
    // A curled hide atop the waxed parcel.
    for(let i=12;i>=0;i--){
      const k=i===12||i===0?ink:wood
      s.ellipse(i-6+shift,f-round(i/5),3,3,k)
      if(i<12&&i>0){
        s.ellipse(i-6+shift,f-round(i/5),2,2,oak)
        s.line(i-6+shift,f-2-round(i/5),i-6+shift,f-1-round(i/5),sun)
      }
    }
    s.line(-5+shift,f-2,6+shift,f-4,sun)
    s.line(-3+shift,f-3,5+shift,f-4,light)
    s.line(-2+shift,f,6+shift,f-1,oak)
    s.ellipse(-6+shift,f,2,2,light)
    s.ellipse(-6+shift,f,1,1,wood)
    s.dot(-5+shift,f,sun)
    for(const side of [-1,1]){
      const x=side*4,y=mix(2,f-3,tied)
      s.line(x,3,x-1,y,ink);s.line(x+1,3,x,y,canvas[4])
      if(tied>.8)s.dot(x,y,canvas[5])
    }
    if(tied>.6){
      s.line(-4,-2,3,-3,wood);s.line(-3,-3,3,-4,light)
      s.ellipse(-1,-3,1,1,oak);s.dot(-1,-4,canvas[5])
    }
  })
}

function hood(x,y,f,back){
  const flutter=round(1.34*sin(tau*f/8))
  at(s,x,y-1,()=>{
    s.poly([[-7,1],[-6,-5],[-3,-7],[3,-7],[6,-3],[3,-1],[-2,-1],[-3,5],[-7,5]],cape[1],ink)
    s.poly([[-6,1],[-5,-4],[-3,-6],[2,-6],[4,-3],[0,-3],[-4,1],[-5,3]],cape[3])
    s.line(-5,-4,-1,-6,cape[4]);s.line(-5,-1,4,-3,cape[2])
    if(back){
      s.poly([[-4,-2],[5,-2],[5,3],[2,5],[-5,4]],cape[2])
      s.line(-5,-1,0,2,cape[3]);s.line(-3,4,2,4,cape[1])
    }
    s.line(-5,-1,-9,-9+flutter,ink)
    s.line(-6,-1,-10,-8+flutter,0xe47529)
    s.line(-7,-3,-11,-8+flutter,light)
    s.dot(-5,-1,light)
    s.line(-5,-5,-1,-6,cape[5]);s.line(-4,0,1,-1,sun)
  })
}

// The same bow that left the Hall rests over the pack between shots.
function sling(side=0,dip=0){
  at(s,0,dip,()=>bow(s,[-10,-18],[-5,-20],0,-.415),side%2===1)
}

function walk(n,d,f,carrying){
  const dip=round(.7*cos(f*tau/4))
  const skin=complexion(n,role),near=[5,-14+dip],far=[13,-16+dip]
  s.ellipse(0,0,9,2,ink,115)
  sling(d,dip)
  if(carrying){
    worker(s,n,role,d,poses.laden,f,false,{near,far,lean:0,dip,nod:0,raised:true})
    hood(0,-29+dip,f,d>1)
    parcel(10,-14+dip)
    s.ellipse(...near,2,2,ink);s.ellipse(...near,1,1,skin[3]);s.dot(5,near[1]-1,skin[4])
    s.line(14,far[1]+1,15,far[1],skin[3])
  }else{
    worker(s,n,role,d,poses.walk,f)
    hood(0,-29-Number(f%4===2),f,d>1)
  }
}

function inspect(n,u,f){
  const squat=ease(.03,.25,u)-ease(.48,.75,u)
  const look=ease(.51,.76,u)-ease(.9,1,u)
  const lean=round(squat*5+look*2),dip=round(squat*8)
  const fing=round(2*sin(u*tau*2))
  const near=point([0,-15],[8+fing,-2],squat)
  const far=point(point([6,-13],[13,-6],squat),[8,-31],look)
  sling(0,dip/3)
  actor(s,n,role,f,[0,0],{near,far,lean,dip,nod:1,grips:2},()=>{})
  hood(lean+1,-29+dip,f,false)
  if(look>.7)s.line(6,-31,10,-31,complexion(n,role)[3])
}
function wrap(n,u,f,arrive){
  const lower=arrive?ease(.04,.5,u):1-ease(.68,1,u)
  const press=sin(u*tau*2)
  const tie=arrive?1:ease(.23,.68,u)
  const lean=round(lower*5),dip=round(lower*(6+.7*press))
  const x=mix(10,14,lower),y=mix(-14,-4,lower)
  const near=[x-6+4*lower*(1-tie),y+press*2-2*lower]
  const far=[x+5+5*lower*(1-tie),y-6-2*press]
  const back=arrive?ease(.53,.92,u):0
  sling(0,dip/3)
  actor(s,n,role,f,[0,0],{near:point(near,[1,-15],back),far:point(far,[6,-13],back),lean:lean*(1-back),dip:dip*(1-back),nod:lower,grips:2},()=>{
    parcel(x,y,tie,arrive?1:ease(.1,.45,u))
    if(!arrive&&u<.65){
      s.line(...near,14,-3,wood);s.line(...far,15,-3,light)
    }
  })
  hood(lean*(1-back)+lower,-29+dip*(1-back),f,false)
}
const nock=[1,-21],grip=[13,-21]
// A hand and string separate on the release frame. The arrow after
// release uses its own ground projection and the exact same tip drawing.
function drawBow(n,f){
  const u=Math.min(1,f/(snap-1))
  const raise=ease(.03,.46,u),pull=ease(.37,.88,u)
  const relax=ease(snap-1,posesForBow-1,f)
  const hand=point(point([9,-13],grip,raise),[8,-14],relax)
  const elbow=point([hand[0]-4,hand[1]],nock,pull)
  const string=point(elbow,[hand[0]-4,hand[1]],ease(snap-1,snap+1,f))
  const fingers=point(elbow,[-1,-13],relax)
  const lean=round(2*raise-pull)
  actor(s,n,role,f,[0,0],{near:fingers,far:hand,lean,grips:2,dip:1-raise},()=>{
    at(s,0,0,()=>bow(s,[-hand[0],hand[1]],[-string[0],string[1]],pull*(1-relax)),true)
    if(f<snap)arrow(s,[elbow[0]+16,elbow[1]],0)
  })
  hood(lean+1,-29,f,false)
}

for(let n=0;n<4;n++)for(let f=0;f<length;f++){
  s.frame(n*length+f)
  if(f<64)walk(n,Math.floor(f%32/8),f%8,f>=32)
  else if(f<88)inspect(n,(f-64)/23,f-64)
  else if(f<120)wrap(n,(f-88)/31,f-88,false)
  else if(f<144)wrap(n,(f-120)/23,f-120,true)
  else drawBow(n,f-144)
  s.rim(0xffdf8f,123)
}
s.save('tracker')
appendFileSync('game/art/tracker_atlas.gd','\nconst STAGES := '+length+'\nconst DRAW := 144\nconst RELEASE := '+snap+
  '\nconst HAND := Vector2('+grip+')\nconst TIP := Vector2('+(nock[0]+16)+','+nock[1]+')\n')
const dart=new Stage(28,16,1,1,[20,8])
dart.frame(0);arrow(dart,[0,0],0);dart.rim(0xffdf8f,123);dart.save('flight')

// If the shift ends while wrapping, leave the same parcel on the
// ground with the hide rolled as far as the hunter actually got.
const rest=new Stage(40,24,8,4,[17,19])
for(let i=0;i<32;i++){
  const u=i/31
  rest.frame(i)
  rest.ellipse(0,0,9,2,ink,96)
  parcel(0,-4,ease(.23,.68,u),ease(.1,.45,u),rest)
  rest.rim(0xffdf8f,123)
}
rest.save('held_catch')
