// Two soldiers fight it out as in Settlers II: one strikes, the other
// wards the blow off or is hit, then they change about. Every clip is one
// exchange of eight frames, so a stroke and its answer meet on frame four.
import {appendFileSync} from 'node:fs'
import {Stage} from './stage.mjs'
import {Sheet} from './pixels.mjs'
import {packSeparate} from './atlas.mjs'
import {banks,look} from './identity.mjs'
import {actor,at,ink,wood,oak,sun,light,shine,steel,iron,silver,round,cos,sin} from './yard.mjs'
import {add,polar,pix,mark,bow,arrow,reed,linen} from './archery.mjs'

export const roles=[18,11,20,19]
const deg=Math.PI/180
const FRAMES=8
// Each frame: how far the body has moved, the sword hand, the angle of the
// blade, the shield hand, lean, dip, nod and both boots (rear, front).
// x points to the opponent, hands are measured from between the feet.
const rear=[-5,0,0],front=[5,-1,0]
const stand=(sword,angle,shield,more={})=>({x:0,sword,angle,shield,lean:1,dip:2,nod:0,boots:[rear,front],...more})
const ward=[9,-16]
const step=(n,up=0)=>[rear,[5+n,-1-up,up/3]]
const clips={
  // Shifting their weight, eyes on each other.
  ready:[
    stand([2,-13],-50,ward),stand([2,-13],-52,ward,{dip:2.5}),stand([2,-12],-54,[9,-15],{dip:3}),stand([2,-12],-52,[9,-15],{dip:3}),
    stand([2,-13],-50,ward,{dip:2.5}),stand([1,-13],-48,ward),stand([1,-13],-47,[9,-17],{dip:1.5}),stand([2,-13],-49,[9,-17],{dip:1.5})
  ],
  // Over the shoulder and down on the other's shield.
  chop:[
    stand([-1,-17],-80,ward,{lean:0}),stand([-4,-24],-118,[8,-16],{lean:-1.5,dip:1}),stand([-3,-29],-140,[7,-16],{lean:-2,dip:.5,boots:step(1,3)}),
    stand([6,-28],-62,[6,-14],{x:3,lean:2,dip:1,boots:step(3,1)}),stand([13,-20],-4,[5,-13],{x:5,lean:5,dip:3,nod:1,boots:step(3)}),
    stand([13,-17],12,[5,-13],{x:5,lean:5,dip:3.5,nod:1,boots:step(3)}),stand([8,-14],-18,[7,-14],{x:3,lean:3,dip:3,boots:step(1,1)}),stand([3,-13],-44,ward,{x:1})
  ],
  // Back at the hip, then the whole arm behind the point.
  thrust:[
    stand([-1,-13],-28,ward),stand([-6,-14],-10,[9,-16],{lean:-1,dip:2}),stand([-8,-15],-6,[10,-16],{lean:-1.5,dip:2.5,boots:step(1,2)}),
    stand([4,-17],-5,[7,-14],{x:3,lean:3,dip:3,boots:step(4,1)}),stand([15,-18],-3,[4,-13],{x:6,lean:6,dip:4.5,nod:1,boots:step(5)}),
    stand([14,-18],-2,[4,-13],{x:6,lean:5,dip:4.5,nod:1,boots:step(5)}),stand([6,-15],-14,[7,-14],{x:3,lean:2,dip:3,boots:step(2,1)}),stand([2,-13],-40,ward,{x:1})
  ],
  // A wide cut from behind, level with the ribs.
  sweep:[
    stand([-2,-15],-60,ward,{lean:0}),stand([-7,-19],-150,[8,-15],{lean:-1,dip:2}),stand([-10,-18],-172,[7,-14],{lean:-2,dip:2.5,boots:step(1,2)}),
    stand([3,-15],-215,[6,-13],{x:3,lean:2,dip:3,boots:step(3,1)}),stand([13,-15],-352,[3,-13],{x:5,lean:4,dip:3.5,nod:1,boots:step(3)}),
    stand([13,-20],-380,[3,-13],{x:5,lean:3,dip:3,boots:step(3)}),stand([7,-18],-402,[6,-14],{x:3,lean:2,dip:2.5,boots:step(1,1)}),stand([3,-14],-410,ward,{x:1})
  ],
  // The shield goes up to meet a blow from above.
  block:[
    stand([2,-13],-50,ward),stand([1,-13],-46,[10,-18],{dip:2.5}),stand([0,-13],-42,[10,-22],{lean:0,dip:3}),stand([-1,-13],-38,[10,-24],{lean:0,dip:3.5}),
    stand([-2,-13],-36,[8,-23],{x:-2,lean:-1.5,dip:4.5,nod:-1}),stand([-2,-13],-36,[8,-22],{x:-2,lean:-1,dip:4.5}),stand([0,-13],-42,[9,-19],{x:-1,dip:3}),stand([1,-13],-47,ward)
  ],
  // Blade against blade.
  parry:[
    stand([2,-13],-50,ward),stand([5,-15],-64,[7,-15],{dip:2.5}),stand([9,-17],-84,[4,-14],{lean:2,dip:3}),stand([11,-18],-98,[2,-13],{lean:2,dip:3}),
    stand([9,-19],-112,[2,-13],{x:-1,lean:0,dip:3.5}),stand([8,-19],-116,[3,-13],{x:-1,lean:0,dip:3.5}),stand([5,-16],-82,[6,-15],{dip:3}),stand([3,-14],-56,ward)
  ],
  // Out of reach and back again.
  dodge:[
    stand([2,-13],-50,ward),stand([0,-13],-46,[7,-15],{x:-2,lean:-1,dip:3,boots:[[-7,0,1],[4,-1,0]]}),stand([-2,-13],-40,[6,-14],{x:-5,lean:-3,dip:3.5,nod:-1,boots:[rear,[3,-2,1]]}),
    stand([-3,-13],-36,[5,-13],{x:-7,lean:-4.5,dip:4,nod:-1}),stand([-3,-13],-34,[5,-13],{x:-8,lean:-5,dip:4,nod:-1}),stand([-2,-13],-38,[6,-14],{x:-6,lean:-3,dip:3.5}),
    stand([0,-13],-44,[8,-15],{x:-3,lean:-1,dip:3,boots:[rear,[6,-2,1]]}),stand([2,-13],-50,ward,{x:-1})
  ],
  // The blow gets through. A stagger, one arm down, then up again.
  hit:[
    stand([2,-13],-50,ward),stand([1,-13],-46,[9,-15]),stand([0,-12],-42,[8,-14],{lean:0}),stand([-1,-12],-36,[8,-13],{lean:-1}),
    stand([-6,-10],-8,[4,-13],{x:-4,lean:-5,dip:4,nod:-2,boots:[[-7,0,0],[3,-2,1.5]]}),stand([-7,-9],6,[4,-13],{x:-6,lean:-4,dip:5,nod:-1,boots:[[-7,0,0],[3,-1,0]]}),
    stand([-3,-10],-20,[6,-13],{x:-5,lean:1,dip:4.5,nod:1}),stand([1,-12],-42,[8,-14],{x:-2,lean:1,dip:3})
  ],
  // Beaten: reel back, down on one knee, the blade to the ground.
  yield:[
    stand([1,-13],-46,ward),stand([-6,-10],-6,[4,-13],{x:-4,lean:-5,dip:4,nod:-2,boots:[[-7,0,0],[3,-2,1.5]]}),stand([-7,-8],14,[2,-12],{x:-7,lean:-4,dip:6,nod:-1}),
    stand([-3,-7],28,[2,-12],{x:-9,lean:1,dip:9,nod:1,boots:[[-8,0,0],[5,-1,0]]}),stand([5,-9],38,[-6,-12],{x:-9,lean:4,dip:12,nod:2,boots:[[-9,0,0],[6,-1,0]]}),
    stand([6,-9],38,[-7,-12],{x:-9,lean:5,dip:13,nod:3,boots:[[-9,0,0],[6,-1,0]]}),stand([6,-9],38,[-7,-12],{x:-9,lean:6,dip:13.5,nod:3,boots:[[-9,0,0],[6,-1,0]]}),
    stand([6,-9],38,[-7,-12],{x:-9,lean:6,dip:13.5,nod:4,boots:[[-9,0,0],[6,-1,0]]})
  ],
  // The blade to the sky, twice.
  cheer:[
    stand([2,-15],-58,ward,{lean:0,dip:1}),stand([3,-23],-74,[8,-14],{lean:0,dip:.5}),stand([4,-30],-86,[7,-13],{lean:-1,dip:0,nod:-1}),stand([4,-32],-92,[7,-13],{lean:-1,dip:0,nod:-1}),
    stand([4,-29],-84,[7,-13],{lean:0,dip:.5,nod:-1}),stand([4,-32],-94,[7,-13],{lean:-1,dip:0,nod:-1}),stand([3,-25],-80,[8,-14],{lean:0,dip:.5}),stand([2,-16],-60,ward,{lean:0,dip:1})
  ]
}
export const names=[...Object.keys(clips),'shoot']

// What each shore fights with. The shield turns its face to the opponent
// and is seen from the side, so it is always narrower than it is tall.
const dress=[
  {blade:15,kind:'scutum',field:[0x7f2233,0xb53432,0xde5134],boss:[0xac5225,0xffc857]},
  {blade:14,kind:'hide',field:[0xb98a5c,0xe8cd98,0xfff0c8],boss:[0x33347f,0x4b54bb]},
  {blade:16,kind:'round',field:[0x174e55,0x227c81,0x59bd9f],boss:[0x617192,0xeafbe6]},
  {blade:17,kind:'square',field:[0x832137,0xd02e25,0xf15929],boss:[0x7b3a1e,0xffd766]},
  {blade:19,kind:'long',field:[0x1f4a35,0x3f8a4d,0x86bd5a],boss:[0x86372a,0xeeb563]}
]
const outline={
  scutum:[5,12,(u,v)=>Math.abs(v)<=1&&Math.abs(u)<=1],
  hide:[6,13,(u,v)=>u*u+Math.abs(v)**2.6<=1],
  round:[6,9,(u,v)=>u*u+v*v<=1],
  square:[5,11,(u,v)=>Math.abs(v)<=1&&Math.abs(u)<=1-.45*Math.max(0,Math.abs(v)-.6)],
  long:[5,13,(u,v)=>u*u+Math.abs(v)**3.4<=1]
}
// Emblems in fine pixels from the boss, mirrored to all four quarters.
const emblem={
  scutum:(i,j)=>i<=1&&j>7&&j<17||j>=12&&j<=13&&i<7||i+j>18&&i+j<21&&i<7&&j<15,
  hide:(i,j)=>i<=1||j%7<2&&i<8,
  square:(i,j)=>(i===6||j===15)&&i<=6&&j<=15||i<=1&&j>15,
  round:()=>false,
  long:(i,j)=>i<=1||Math.abs(Math.hypot(i,j-13)-4)<.8
}
function shield(s,[x,y],n){
  const {kind,field,boss}=dress[n],[w,h,inside]=outline[kind]
  at(s,x,y,()=>s.fine(()=>{
    const W=2*w,H=2*h
    // A curved board: its middle stands nearer than its two sides.
    const bulge=i=>kind==='scutum'?round(2.4*(1-(i/W)**2)):0
    for(let j=-H;j<=H;j++)for(let i=-W;i<=W;i++){
      if(!inside(i/W,j/H))continue
      const out=k=>!inside((i+Math.sign(i||1)*k)/W,j/H)||!inside(i/W,(j+Math.sign(j||1)*k)/H)
      const turn=(i+W)/(2*W)+(kind==='round'||kind==='hide'||kind==='long'?-.12*j/H:0)
      const tone=turn<.3?0:turn<.68?1:2
      const cross=kind==='round'&&(i>0)===(j>0)
      const colour=out(1)?ink:out(2)?(turn<.5?boss[0]:boss[1]):
        emblem[kind](Math.abs(i),Math.abs(j))?(turn<.4?boss[0]:boss[1]):
        cross?[0xb9a68c,0xe6dabb,0xfff6da][tone]:field[tone]
      s.dot(i,j+bulge(i),colour)
    }
    const c=bulge(0)
    s.ellipse(1,c,4,5,ink);s.ellipse(1,c,3,4,boss[0]);s.ellipse(2,c-1,2,2,boss[1]);s.dot(2,c-2,shine)
  }))
}

function blade(s,p,angle,n){
  const {blade:length,boss}=dress[n],curve=n===1?.16:n===3?.07:0
  const spot=(d,h=0)=>polar(polar(p,d,angle-curve*(d/length)**2),h,angle+Math.PI/2)
  s.fine(()=>{
    const wide=n===0?1.9:1.6
    s.poly([spot(2,-wide),spot(length-3,-wide),spot(length),spot(length-3,wide),spot(2,wide)].map(pix),silver,ink)
    mark(s,spot(3,-.5),spot(length-2,-.4),shine)
    mark(s,spot(3,.6),spot(length-3,.6),steel)
    for(const d of [1,1.5,2])mark(s,spot(d,-3.4),spot(d,3.4),d===1.5?boss[1]:ink)
    for(const k of [-1,-.5,0,.5,1])mark(s,spot(-3.5,k),spot(1,k),Math.abs(k)===1?ink:k<0?reed:wood)
    s.ellipse(...pix(spot(-4)),2,2,ink);s.ellipse(...pix(spot(-4)),1,1,boss[1])
  })
}

function fencer(s,slot,role,f,pose){
  const x=pose.x,move=([u,v])=>[u+x,v]
  const near=move(pose.sword),far=move(pose.shield),angle=pose.angle*deg
  actor(s,look(slot),role,f,[x,0],{near,far,lean:pose.lean,dip:pose.dip,nod:pose.nod,boots:pose.boots,playing:true},()=>{
    shield(s,add(far,[1,0]),slot)
    blade(s,near,angle,slot)
  })
}

// Nock, draw to the cheek, let go on frame four and reach for the next.
const drawn=[0,.35,.8,1,0,0,0,0]
function archer(s,slot,role,f){
  const grip=[9,-20],cord=add(grip,[-4-9*drawn[f],0])
  const near=f<4?cord:[[3,-22],[-4,-24],[-5,-21],[2,-19]][f-4]
  actor(s,look(slot),role,f,[0,0],{near,far:grip,lean:f<4?-.5*drawn[f]:0,dip:2,nod:0,boots:[rear,front],playing:true,grips:2},()=>{
    at(s,0,0,()=>bow(s,[grip[0]*1,grip[1]],f<4?cord:add(grip,[-1.5,0]),drawn[f]))
    if(f<4)arrow(s,add(cord,[17,0]),0)
  })
}

// One sheet per shore: its people, shields and blades. DUEL_ONLY=<shore>,<row>
// draws a single soldier as a plain picture to look at.
const only=process.env.DUEL_ONLY?.split(',').map(Number)
function team(slot){
  const cast=only?[roles[only[1]]]:roles
  const stage=new Stage(96,68,2*FRAMES,cast.length*names.length,[48,58])
  for(const [row,role] of cast.entries())for(const [k,name] of names.entries())
    for(let dir=0;dir<2;dir++)for(let f=0;f<FRAMES;f++){
      stage.frame(((row*names.length+k)*2+dir)*FRAMES+f)
      stage.flip=dir?-1:1
      if(name==='shoot')archer(stage,slot,role,f)
      else fencer(stage,slot,role,f,clips[name][f])
      stage.flip=1
      stage.rim(0xffdf8f,101)
    }
  // The atlas counts in fine pixels.
  stage.pivot=stage.pivot.map(n=>2*n)
  return stage
}
if(only)Sheet.prototype.save.call(team(only[0]),'duel_study')
else{
  packSeparate(team,'duel',2,[...banks])
  appendFileSync('game/art/duel_atlas.gd','\nconst CLIPS := '+JSON.stringify(names)+'\nconst BEATS := '+FRAMES+'\n')
}
