// Work out on the land with both hands: splitting granite, reaping, sowing,
// angling and testing the rock for ore. The movement of the hands comes first,
// and the tool follows them (SPEC.md, "Outdoor work").
import {appendFileSync} from 'node:fs'
import {Stage,worker,grip,poses,complexion} from './stage.mjs'
import {actor,ink,wood,oak,sun,light,iron,steel,silver,shine,mix,ease,round,sin,cos,tau} from './yard.mjs'
import {cultures,staged} from './identity.mjs'
import {kinds} from './carriers/wardrobe.mjs'

const FRAMES=160,HIT=15
const s=new Stage(88,80,16,FRAMES*cultures/16,[42,64])
const straw=0xe9b13e,ripe=0xffe07a,husk=0x9c5f25

// The values between two keys: [frame, ...values].
function track(keys,f){
  const i=Math.max(1,keys.findIndex(k=>k[0]>=f)),a=keys[i-1],b=keys[i]
  const t=(f-a[0])/(b[0]-a[0])
  return a.slice(1).map((v,j)=>mix(v,b[j+1],t))
}
// A tool lies along u from the nearer hand, v to its cutting side.
function along([x,y],degrees){
  const a=degrees*Math.PI/180
  return (u,v=0)=>[x+u*cos(a)-v*sin(a),y+u*sin(a)+v*cos(a)]
}
const fine=p=>p.map(n=>2*n)
const shape=(p,path,c,rim=ink)=>s.fine(()=>s.poly(path.map(q=>fine(p(...q))),c,rim))
const line=(p,a,b,c)=>s.fine(()=>s.line(...fine(p(...a)),...fine(p(...b)),c))
function handle(p,a,b){
  shape(p,[[a,-.95],[b,-.95],[b,.95],[a,.95]],wood)
  line(p,[a+.5,-.4],[b-.5,-.4],light)
  line(p,[a+.5,.15],[b-.5,.15],sun)
}

// Both fists slide apart on the way up and close for the blow. The point
// comes down on the boulder in front of the feet.
const blow=[
  [0,7,-15,-62,8,2,2],[4,5,-19,-84,11,1,1],[8,2,-24,-118,12,0,0],[11,1,-26,-134,11,-1,-1],
  [13,6,-22,-72,8,2,1],[HIT,9,-19,-28,6,4,3],[17,9,-19,-27,6,4,3],[20,8,-18,-42,7,3,2],[24,7,-15,-62,8,2,2]
]
function pick(p){
  handle(p,-3,18)
  shape(p,[[17,1],[20,1],[19.4,4.6],[16,9.6],[16.9,4.6]],steel)
  shape(p,[[17,-1],[20,-1],[19.4,-4.6],[16.6,-8.4],[16.9,-4.6]],iron)
  line(p,[19.3,1.4],[17.2,7.8],shine);line(p,[19.2,-1.6],[18,-5.8],silver)
  shape(p,[[16.7,-1.6],[20.3,-1.6],[20.3,1.6],[16.7,1.6]],iron)
}
function split(n,f){
  const [x,y,angle,spread,lean,dip]=track(blow,f)
  const p=along([x,y],angle)
  actor(s,n,kinds.quarry[1],f>>1,[0,0],{near:p(0),far:p(spread),lean,dip,nod:Math.min(1,dip),grips:2},()=>pick(p))
  return p(16,9.6)
}

// Reach round the stalks, hold them, draw the blade through low above the
// ground, then lay the cut bunch down.
const reaping=[
  [0,7,-13,-20,11,-12,3,3],[5,13,-13,-25,14,-15,5,4],[9,14,-9,0,14,-15,5,5],[HIT,4,-8,4,13,-14,4,6],
  [18,3,-11,-15,12,-17,3,4],[21,5,-12,-25,14,-9,4,5],[24,7,-13,-20,11,-12,3,3]
]
function bunch([x,y],foot,cut){
  s.fine(()=>{
    for(let i=0;i<7;i++){
      const w=i-3,top=[2*x+w*2.3,2*y-17+Math.abs(w)]
      s.line(2*foot[0]+w*1.3,2*foot[1],2*x+w*.7,2*y,i%2?husk:straw)
      s.line(2*x+w*.7,2*y,...top,i%2?straw:husk)
      s.line(top[0],top[1],top[0]+w*.4,top[1]-5,i%2?ripe:straw)
      s.dot(top[0]+1,top[1]-3,husk);s.dot(top[0]-1,top[1]-1,ripe)
    }
    if(cut)s.line(2*foot[0]-4,2*foot[1],2*foot[0]+4,2*foot[1],ripe)
  })
}
function sickle(p){
  handle(p,-2,4)
  // The blade: a crescent, broad in the middle, open towards the reaper.
  const outer=[],inner=[]
  for(let i=0;i<=12;i++){
    const a=-1.9+i*.27,w=2.5*sin(Math.PI*Math.min(1,.12+i/13))
    outer.push([9.4+6.1*cos(a),1.6+6.1*sin(a)]);inner.push([9.4+(6.1-w)*cos(a),1.6+(6.1-w)*sin(a)])
  }
  shape(p,[[3.6,-.8],...outer,...inner.reverse(),[3.6,.8]],steel)
  for(let i=1;i<11;i++)line(p,outer[i],outer[i+1],i%3?silver:shine)
}
function reap(n,f){
  const [x,y,angle,u,v,lean,dip]=track(reaping,f)
  const p=along([x,y],angle),cut=f>HIT
  const foot=cut?[u+mix(0,-1,(f-HIT)/9),Math.min(0,v+14)]:[15,0]
  if(f>4&&f<23)bunch([u,v],foot,cut)
  actor(s,n,kinds.farm[1],f>>1,[0,0],{near:[x,y],far:[u,v],lean,dip,nod:1,grips:2},()=>sickle(p))
}

// One hand on the seed basket. The other dips in and casts in a wide arc.
const casting=[[0,7,-13,2,1],[3,7,-12,2,2],[6,3,-15,1,1],[9,14,-19,2,0],[11,18,-16,3,0],[13,13,-13,2,1],[16,7,-13,2,1]]
function sow(n,f){
  const [x,y,lean,dip]=track(casting,f)
  const hold=[6,-11]
  actor(s,n,kinds.farm[1],f>>1,[0,0],{near:[x,y],far:hold,lean,dip,nod:1,grips:1},()=>{
    s.fine(()=>{
      s.ellipse(14,-21,10,5,ink);s.ellipse(14,-21,9,4,ripe)
      for(let i=0;i<9;i++)s.dot(8+i*1.5,-22+i%3,i%2?husk:light)
      s.poly([[4,-20],[24,-20],[20,-10],[8,-10]],oak,ink)
      for(let i=0;i<4;i++)s.line(7+i,-18+i*2,21-i,-18+i*2,i%2?sun:light)
    })
  })
  s.fine(()=>{
    for(let i=0;i<12;i++){
      const age=(f-8-i%4*.5)/6
      if(age<=0||age>1)continue
      const a=[2*14,-2*19],reach=16+i*2.2
      s.dot(a[0]+reach*age,a[1]-14*sin(age*2.4)+age*(38-i),i%2?ripe:light)
    }
  })
}

// Cast from over the shoulder, wait, and lift the catch out of the water.
const throwing=[[0,5,-17,-112,-1,0],[4,2,-22,-140,-2,0],[8,7,-22,-78,1,0],[11,10,-17,-22,3,1],[15,8,-15,-34,1,1]]
const lifting=[[0,8,-15,-34,1,1],[3,9,-14,-27,3,2],[8,7,-17,-58,0,1],[12,5,-19,-74,-2,0],[15,5,-19,-78,-2,0]]
const TIPS=[]
function angler(n,f,rear){
  const cast=f<16,wait=f>=16&&f<24
  const t=wait?(f-16)*tau/8:0
  const [x,y,angle,lean,dip]=cast?track(throwing,f):wait?[8,-15+.4*sin(t),-34+sin(t),1,1+.3*sin(t)]:track(lifting,f-24)
  const p=along([x,y],angle)
  // A taut line bends the rod while the fish still fights.
  const pull=cast?(f>7&&f<12?-3:0):wait?.8:5*sin(Math.PI*Math.min(1,(f-23)/14))
  const bend=u=>pull*(u/28)**2
  const rod=()=>s.fine(()=>{
    for(const [w,c] of [[1,ink],[0,null]])for(let u=-5;u<28;u+=.5){
      const [i,j]=fine(p(u,bend(u)))
      if(w){if(u<20)s.rect(i-1,j-1,3,3,c);else{s.dot(i-1,j,c);s.dot(i+1,j,c);s.dot(i,j-1,c);s.dot(i,j+1,c)}}
      else s.dot(i,j,u<2?wood:round(u*2)%9===0?oak:u<20?sun:light)
    }
  })
  const hands={near:p(0),far:p(6,bend(6)),lean,dip,nod:rear?0:1}
  if(rear){
    s.ellipse(0,0,9,2,0x291e34,115)
    rod()
    worker(s,n,kinds.pier[1],2,poses.stir,f%8,false,{...hands,raised:true})
  }else actor(s,n,kinds.pier[1],f%8,[0,0],{...hands,grips:2},rod)
  return p(28,bend(28))
}

// Down on one knee: two short taps, a full blow, and a look at the splinter.
const tapping=[
  [0,9,-12,-60,5,6],[2,11,-8,8,5,6],[4,9,-12,-60,5,6],[6,11,-8,8,5,6],[9,6,-20,-105,3,4],[11,11,-8,10,5,7],[13,11,-8,8,5,7],[16,9,-12,-60,5,6]
]
function sound(n,f){
  const [x,y,angle,lean,dip]=track(tapping,f)
  const p=along([x,y],angle)
  s.fine(()=>{
    s.poly([[25,1],[27,-7],[33,-11],[41,-9],[45,-2],[43,2]],0x8b7f76,ink)
    s.poly([[28,-6],[33,-10],[38,-8],[34,-4]],0xc9bfae)
    s.line(33,-10,38,-8,0xf3ead4);s.line(36,-3,40,1,0x5c4b4a)
    s.dot(37,-6,0xf0b63c);s.dot(35,-7,0xf0b63c)
  })
  actor(s,n,kinds.geologist[1],f>>1,[0,0],{near:[x,y],far:[14,-6],lean,dip,nod:1,grips:2},()=>{
    handle(p,-2,8)
    shape(p,[[6.6,-3.2],[9.6,-3.2],[9.6,3.4],[6.6,3.4]],iron)
    line(p,[9,-2.6],[9,2.8],shine);line(p,[7.4,-2.6],[7.4,2.8],steel)
  })
  for(const hit of [2,6,11])if(f>=hit&&f<hit+3)s.fine(()=>{
    const age=f-hit
    for(let i=0;i<5;i++)s.dot(34+(i-2)*(2+age*2),-11-age*3+(i%2)*2+age*age*2,i%2?0xffe6a5:0xc9bfae)
  })
}

const scenes=[['QUARRY',24,split,'mason'],['REAP',24,reap,'farmer'],['SOW',16,sow,'farmer'],
  ['ANGLE',40,(n,f)=>angler(n,f,false),'fisher'],['ANGLE_REAR',40,(n,f)=>angler(n,f,true),'fisher'],['HAMMER',16,sound,'geologist']]
const first={},marks={}
let total=0
for(const [name,count] of scenes){first[name]=total;total+=count}
if(total!==FRAMES)throw Error('Uneven outdoor work: '+total)
for(let slot=0;slot<cultures;slot++){
  const n=staged(slot)
  for(const [name,count,draw,trade] of scenes){
    s.trade=trade
    for(let f=0;f<count;f++){
      s.frame(slot*FRAMES+first[name]+f)
      const mark=draw(n,f)
      if(slot===0&&mark)(marks[name]??=[]).push('Vector2('+mark.map(v=>v.toFixed(2)).join(',')+')')
    }
  }
}
s.save('fieldwork')
appendFileSync('game/art/fieldwork_atlas.gd','\nconst EACH := '+FRAMES+'\n'+
  Object.entries(first).map(([name,at])=>'const '+name+' := '+at).join('\n')+
  '\n# Where the point of the pick and the end of the rod are, from the feet.\nconst POINT := ['+marks.QUARRY.join(',')+']\n'+
  'const ROD := ['+marks.ANGLE.join(',')+']\nconst ROD_REAR := ['+marks.ANGLE_REAR.join(',')+']\n')
