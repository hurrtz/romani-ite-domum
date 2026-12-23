import {add,polar,mark,pix,reed} from './archery.mjs'
import {shooting,count,seconds,release,flight,rings,BUTT,RELEASE} from './shooting.mjs'
import {appendFileSync} from 'node:fs'
import {actor,at,sheet,ink,wood,oak,sun,light,shine,steel,iron,tau,round,sin,cos,ease,mix,point,clamp} from './yard.mjs'

// A supervised drill takes one full recruitment. Times below are in
// simulation seconds. Share the actual contact frames with the soundscape.
// Eight pictures a real second. Both classes stand on the open ground before
// the house, where the butt and the fencers have room (2026-12-23).
const ground=[2,40]
const volleys=release.map(t=>t+flight)
const strikes=[3.78,5.86,7.94,10.02,12.10,14.18,16.26]
const cycle=f=>(f-1)*seconds/(count-2)
const index=t=>round(t*(count-2)/seconds)+1
const shots=release.map(t=>cycle(index(t))),hits=volleys.map(t=>cycle(index(t)))
const blows=strikes.map(t=>cycle(index(t)))
const leaving=index(18.9)
const chalk=0xf2dda4
const colours=[0xbd3423,0x353892,0x21768a,0xd6312a]
const pulse=(a,b,c,t)=>ease(a,b,t)-ease(b,c,t)
const rack=[-10,-12],swords=[31,-16],archer=[2,3],rest=[23,-3]
const shieldPoint=[-8,-10],boss=[-3,-10]

function shield(s,centre,n){
  at(s,...centre,()=>s.fine(()=>{
    s.ellipse(0,0,13,22,ink)
    s.ellipse(-1,0,11,20,wood)
    s.ellipse(1,0,11,20,reed)
    s.ellipse(2,0,10,19,light)
    s.ellipse(2,0,9,17,wood)
    for(let y=-15;y<=15;y++){
      const l=round(8*Math.sqrt(1-y*y/256))
      for(let x=-l;x<=l;x++)
        s.dot(x+2,y,Math.abs(y)<3||Math.abs(x)<2?colours[n]:[oak,reed,sun,wood][(x+y*5+32)%4])
    }
    for(let k=0;k<8;k++)s.ellipse(round(10*cos(k*tau/8))+1,round(18*sin(k*tau/8)),1,1,ink)
    s.ellipse(3,0,5,8,ink);s.ellipse(4,-1,4,6,iron);s.ellipse(5,-2,3,4,steel)
    s.line(4,-5,6,-5,shine)
  }))
}

function sword(s,p,angle,tip){
  s.fine(()=>{
    const at=(d,h=0)=>polar(polar(p,d,angle),h,angle+Math.PI/2)
    const length=Math.hypot(tip[0]-p[0],tip[1]-p[1])
    s.poly([at(1,-2),at(length-2,-1.5),tip,at(length-2,1.5),at(1,2)].map(pix),sun,ink)
    mark(s,at(2,-.5),at(length-2,-.5),oak)
    mark(s,at(2,.5),at(length-2,.5),shine)
    for(const d of [1,1.5,2,2.5,3])mark(s,at(d,-4),at(d,4),d==1||d==3?ink:d==2?light:oak)
    for(const k of [-1,-.5,0,.5,1])mark(s,at(-4,k),at(1,k),Math.abs(k)==1?ink:k<0?sun:wood)
    s.ellipse(...pix(at(-4)),3,3,ink);s.ellipse(...pix(at(-4)),2,2,light)
  })
}

function yard(s){
  s.fine(()=>{
    // Chalk guide marks are behind both fencers.
    for(const [x,y] of [[-19,7],[17,7],[2,3]]){
      const X=2*x,Y=2*y
      s.line(X-4,Y+5,X+8,Y-3,wood,128)
      s.line(X-4,Y+4,X+7,Y-3,chalk,209)
      s.line(X-5,Y+4,X-12,Y,chalk,162)
    }
    for(const [x,y] of [rack,swords]){
      s.ellipse(2*x,2*y+31,13,3,ink,110)
      for(let k=-2;k<=2;k++)s.line(x*2+k,y*2-3,x*2+k,y*2+30,[ink,sun,reed,wood,ink][k+2])
      s.rect(x*2-9,y*2-2,18,5,ink);s.rect(x*2-8,y*2-1,16,2,reed)
      s.line(2*x-7,y*2-1,2*x+5,y*2-1,light)
    }
  })
}
// The games stance leaves both hands free of the marching kit. Bring
// the boots forward in turn for the short walk and the lunge.
function exercise(s,n,role,f,foot,arms,held){
  const boots=[0,4].map(beat=>{
    const a=tau*(beat+f)/8,u=Math.max(0,sin(a))
    return [round(5*cos(a))+(beat?2:-2),round(-2*u)-(beat?1:0),u]
  })
  actor(s,n,role,f,foot,{playing:true,boots:arms.step?boots:null,...arms},held)
}

const line=([x,y],[a,b])=>Math.atan2(b-y,a-x)
// The instructor steps into the ring with the shield.
function master(s,n,f,t){
  const walk=ease(.08,1.58,t),turn=ease(1.58,2.38,t),back=ease(17.31,18.86,t)
  const recoil=blows.reduce((u,v)=>u+pulse(v,v+.13,v+.53,t),0)
  const guard=add([-19,6],[-4*recoil,recoil])
  const p=point(point(point(rest,[-19,-4],walk),guard,turn),rest,back)
  const step=(walk>0&&walk<1)||(turn>0&&turn<1)||(back>0&&back<1)
  const face=t<1.6||t>18.89
  const held=add(p,[face?9:11,-16])
  const shieldHand=point(held,shieldPoint,turn*(1-back))
  shieldHand[0]-=4*recoil
  let hand=add(p,[-6,-15])
  if(!face)hand=add(p,[6,-12])
  else hand[1]-=7*pulse(.2,.48,1.,t)
  const stride=round(8*(50*walk+14*turn+43*back)/38)
  exercise(s,n,11,step?stride:f,p,{near:hand,far:shieldHand,step,lean:step?1:2-4*recoil,dip:recoil,nod:recoil,left:face},()=>shield(s,shieldHand,n))
}

function practice(s,n,f,t){
  const approach=ease(.24,.94,t),recover=ease(17.94,18.73,t)
  const ready=ease(1.48,2.26,t)-ease(16.81,17.37,t)
  const lunge=blows.reduce((a,v)=>a+pulse(v-.41,v,v+.72,t),0)
  const wind=blows.reduce((a,v)=>a+pulse(v-1.09,v-.35,v,t),0)
  const advance=blows.reduce((a,v)=>a+pulse(v-.32,v,v+.46,t),0)
  const p=point(point(archer,[21,5],approach),archer,recover)
  p[0]+=2*wind-5*lunge;p[1]+=lunge
  const step=approach>0&&approach<1||lunge>0&&lunge<1||recover>0&&recover<1
  const strike=blows.findIndex(v=>Math.abs(t-v)<.78)
  const impact=add(boss,[0,[-5,4,0][strike%3]??0])
  const hand=point(point(swords,add(p,[-7,-18]),ready),add(p,[-2,-25]),wind)
  const near=point(hand,add(p,[-5,-15]),advance)
  const contact=line(near,impact)
  const angle=mix(-Math.PI/2-.62*ready+1.62*wind,contact,advance)
  const end=point(polar(near,15,angle),impact,advance)
  const carrying=t>=1.13&&t<=17.55
  const offer=point(add(p,[7,-13]),near,ease(.81,1.13,t)-ease(17.55,17.84,t))
  const other=point(add(p,[-6,-13]),add(near,[2,1]),ready)
  const left=t>1.79&&t<16.99||t>17.91
  const salute=pulse(18.37,18.73,19.15,t)
  offer[1]-=9*salute
  if(!carrying)sword(s,swords,-Math.PI/2,add(swords,[0,-15]))
  if(f>=leaving)return
  const stride=round((19*approach+19*recover+5*lunge)*8/38)
  exercise(s,n,18,step?stride:f,p,{near:offer,far:other,left,step,
    lean:1+3*lunge-2*wind,nod:lunge,dip:2*lunge,grips:carrying?1:0},()=>{
    if(carrying)sword(s,near,angle,end)
  })
}

function exerciseSheet(name,range){
  sheet(name,count,(s,n,f,phase)=>{
    const t=phase*seconds
    if(range)return shooting(s,n,f,t,leaving)
    yard(s)
    if(!f)return sword(s,swords,-Math.PI/2,add(swords,[0,-15]))
    const cover=t>=2.38&&t<=17.5
    if(!cover)master(s,n,f,t)
    practice(s,n,f,t)
    if(cover)master(s,n,f,t)
  })
  const contacts=range?shots.flatMap((t,i)=>[[t,'bow'],[hits[i],'straw']]):blows.map(t=>[t,'shield'])
  const sounds=contacts.map(([t,id])=>'["'+id+'",'+(t/seconds).toFixed(8)+']')
  appendFileSync('game/art/'+name+'_atlas.gd',[
    '', 'const LEAVING := '+leaving,
    'const LINE := Vector2('+ground.join(',')+')',
    'const RELEASE := Vector2('+RELEASE.join(',')+')',
    'const IMPACT := Vector2('+boss.join(',')+')',
    'const BUTT := Vector2('+BUTT.join(',')+')',
    'const RINGS := ['+rings.map(p=>'Vector2('+p.join(',')+')').join(',')+']',
    'const CUES := ['+sounds.join(',')+']',''
  ].join('\n'))
}

exerciseSheet('drilling',false)
exerciseSheet('archery',true)
