// Two soldiers in a fight, bent joint by joint. Every exchange is written for both of them at once, on one line of
// ground, so that a blade meets the shield it is aimed at. Places are [x, h, d] in fine pixels: x towards the
// opponent, h up, d towards the viewer. Times are seconds.
import {joints,drawn,frames,shadow,legs} from './falling.mjs'
import {paint} from './carriers/costume.mjs'
import {dress} from './carriers/wardrobe.mjs'
import {planks,kits,seen} from './battlekit.mjs'
import {add,sub,mul,unit} from './carriers/ink.mjs'
import {ink} from './yard.mjs'

const rad=Math.PI/180
const {sin,cos,max,min,abs,round,hypot}=Math
// The four faces of a watch.
export const roles=[18,11,20,19]
// How far apart the two stand on guard, from foot point to foot point.
export const GAP=100

// Everything a pose is made of, on guard: the hips, how far pelvis and chest turn to the viewer (the left shoulder
// goes forward), the lean, the look; both feet as [x, d, lift, heel, turn]; the sword arm from the shoulder and the
// blade as angles (0 at the opponent, 90 up, 180 behind; the second one leans to the viewer); the shield from the
// hips, its face turned to the viewer and tilted up.
const GUARD={
  hx:0,hh:34,hd:0,pt:28,ct:34,lean:7,side:0,look:6,nod:2,
  lx:13,ld:-5,ll:0,lp:0,lt:8, rx:-13,rd:5,rl:0,rp:0,rt:38,
  ae:-58,aa:26,ar:.62, be:38,ba:-8,
  sx:19,sh:16,sd:-7,st:50,su:2
}
// How each people holds itself: Romans behind the board with the point low, Sahel light on the feet, Norse with the
// blade over the shoulder, Chinese upright with a high point, Celts broad with the long blade swung back.
export const styles=[
  {hh:35,sx:19,sh:11,st:44,ae:-88,aa:20,ar:.62,be:14,ba:-4,lean:9},
  {hh:36,lx:14,rx:-14,ae:-40,aa:32,ar:.7,be:58,ba:4,st:54,sh:15},
  {hh:35,ae:-42,aa:62,ar:.62,be:98,ba:26,sh:15,sx:19,st:50,lean:6},
  {hh:37,lean:3,ae:-46,aa:30,ar:.66,be:66,ba:-6,sh:15,st:46},
  {hh:35,lx:15,rx:-14,ae:-44,aa:58,ar:.72,be:84,ba:28,lean:8,st:50,sh:14}
]
export const guard=n=>({...GUARD,...styles[n]})
const names=Object.keys(GUARD)

// Keys carry only what differs from the guard. Between them everything moves smoothly and never swings past a key.
export function track(keys,base){
  const full=keys.map(k=>({...base,...k,t:k.t}))
  const slope=names.map(name=>full.map((k,i)=>{
    if(!i||i===full.length-1)return 0
    const a=full[i-1],b=full[i+1],l=(k[name]-a[name])/(k.t-a.t),r=(b[name]-k[name])/(b.t-k.t)
    return l*r<=0?0:2*l*r/(l+r)
  }))
  return t=>{
    let i=0
    while(i<full.length-2&&t>=full[i+1].t)i++
    const a=full[i],b=full[i+1],w=b.t-a.t,u=max(0,min(1,(t-a.t)/w)),p={}
    names.forEach((name,j)=>{
      const m=slope[j][i]*w,n=slope[j][i+1]*w,u2=u*u,u3=u2*u
      p[name]=(2*u3-3*u2+1)*a[name]+(u3-2*u2+u)*m+(3*u2-2*u3)*b[name]+(u3-u2)*n
    })
    return p
  }
}

const way=(e,a)=>[cos(e*rad)*cos(a*rad),sin(e*rad)*cos(a*rad),sin(a*rad)]
const flat=t=>[cos(t*rad),0,sin(t*rad)]
const cross=([x,y,z],[u,v,w])=>[y*w-z*v,z*u-x*w,x*v-y*u]
const HEEL=5

// A pose as the body, the shield and the sword that go with it.
export function rig(id,p){
  const up=(l,s)=>unit([sin(l*rad),cos(l*rad),sin(s*rad)])
  const foot=(x,d,lift,heel,turn)=>{
    const f=flat(turn),c=cos(heel*rad),s=sin(heel*rad)
    return {ankle:[x-f[0]*4*(1-c),HEEL+lift+8*s,d],knee:[f[0],.15,f[2]*.8],foot:[unit(add(mul(f,s),[0,c,0])),unit(add(mul(f,c),[0,-s,0]))]}
  }
  const high=p.hh+.8*(legs(id)-37)
  const k={hips:[p.hx,high,p.hd],
    pelvis:[up(p.lean*.35,p.side*.4),flat(p.pt)],chest:[up(p.lean,p.side),flat(p.ct)],
    head:[up(p.nod+p.lean*.35,p.side*.3),flat(p.look)],
    legs:{L:foot(p.lx,p.ld,p.ll,p.lp,p.lt),R:foot(p.rx,p.rd,p.rl,p.rp,p.rt)},
    arms:{L:{hand:[0,40,0],el:[-.1,-1,-.5]},R:{hand:[0,40,0],el:[-.5,-.7,.5]}}}
  // The shoulders first, then the hands from there.
  let {p:q}=joints(id,k),low=high
  // Where a stride is longer than the legs, the hips come down. No boot leaves its place on the ground.
  for(let i=0;i<12;i++){
    const miss=max(...['L','R'].map(s=>hypot(...sub(q[s].ankle,k.legs[s].ankle))))
    if(miss<.35)break
    low-=max(.4,miss*.7)
    k.hips=[p.hx,low,p.hd]
    q=joints(id,k).p
  }
  const sh=q.R.sh
  const long=(hypot(...sub(q.R.sh,q.R.el))+hypot(...sub(q.R.el,q.R.hand)))
  k.arms.R.hand=add(sh,mul(way(p.ae,p.aa),long*p.ar))
  const face=way(p.su,p.st),c=[p.hx+p.sx,low+p.sh,p.hd+p.sd]
  k.arms.L.hand=sub(c,mul(face,3))
  const done=joints(id,k).p,blade=way(p.be,p.ba)
  // The board: its lower edge hangs down in its own plane.
  const v=unit(sub([0,-1,0],mul(face,-face[1]))),u=cross(v,face)
  // The flat of the blade lies in the plane of the swing.
  const e=unit(cross(blade,unit(cross([0,0,1],blade))))
  return {k,joints:done,grip:done.R.hand,blade,edge:abs(e[0]+e[1]+e[2])>0?e:[0,1,0],shield:{c:add(done.L.hand,mul(face,3)),u,v,face}}
}

// Where the point of the sword is.
export const tip=(r,n)=>add(r.grip,mul(r.blade,2*kits[n].blade))

// Where a blow lands, from the foot point of the one who strikes, and how high.
export const MEET=70
export const FPS=20
// One movement: keys for the body, steps for the feet [from, to, foot, x, d], so that a boot is either planted or
// in the air. `hit` is the moment of contact, `goes` how far the fighter has moved when it is over.
export const HIT=.4,SWAY=14
export const moves={
  // Over the shoulder and down on the other one, with the whole body behind it.
  cut:{time:1,hit:HIT,level:'high',strikes:true,meets:MEET,keys:[{t:0},
    {t:.13,hx:-6,hh:-1,ct:52,pt:36,lean:-3,ae:40,aa:46,ar:.72,be:118,ba:10,sx:19},
    {t:.27,hx:0,hh:2,ct:60,pt:34,lean:-7,nod:-2,ae:108,aa:30,ar:.8,be:172,ba:6,sx:17,rp:10},
    {t:.4,hx:14,hh:-4,ct:-8,pt:8,lean:15,nod:6,ae:26,aa:2,ar:.97,be:4,ba:0,sx:12,sh:13,st:62,rp:34},
    {t:.47,hx:14,hh:-5,ct:-10,pt:8,lean:15,nod:6,ae:30,aa:2,ar:.93,be:17,ba:0,sx:11,sh:13,st:62,rp:34},
    {t:.62,hx:9,hh:-3,ct:12,pt:20,lean:9,ae:-6,aa:18,ar:.72,be:48,ba:4,sx:16,rp:16},{t:.84,hx:0,hh:-1},{t:1}],
    steps:[[.17,.37,'l',27],[.62,.82,'l',13]]},
  // Point first, past the rim of the shield.
  thrust:{time:.9,hit:HIT,level:'mid',strikes:true,point:1,meets:MEET+2,keys:[{t:0},
    {t:.15,hx:-5,hh:-2,ct:56,pt:40,lean:2,ae:-118,aa:26,ar:.66,be:6,ba:-6,sx:21},
    {t:.27,hx:-1,hh:-3,ct:60,pt:40,lean:4,ae:-128,aa:22,ar:.72,be:3,ba:-4,sx:20},
    {t:.4,hx:17,hh:-8,ct:-16,pt:2,lean:17,nod:4,ae:-5,aa:0,ar:.99,be:1,ba:0,sx:9,sh:15,st:66,rp:42},
    {t:.47,hx:17,hh:-8,ct:-16,pt:2,lean:16,nod:4,ae:-7,aa:0,ar:.95,be:3,ba:0,sx:9,sh:15,st:66,rp:42},
    {t:.6,hx:9,hh:-5,ct:24,pt:22,lean:9,ae:-70,aa:18,ar:.66,be:14,ba:-2,sx:17,rp:18},{t:.76,hx:0,hh:-1},{t:.9}],
    steps:[[.2,.38,'l',31],[.56,.74,'l',13]]},
  // A wide cut from the side at whatever the shield leaves open.
  sweep:{time:1,hit:HIT,level:'low',strikes:true,meets:MEET,keys:[{t:0},
    {t:.14,hx:-4,hh:-2,ct:62,pt:44,lean:2,ae:-6,aa:64,ar:.8,be:150,ba:34},
    {t:.27,hx:0,hh:-4,ct:72,pt:44,lean:6,ae:-14,aa:80,ar:.9,be:168,ba:40,sx:18},
    {t:.4,hx:13,hh:-9,ct:0,pt:10,lean:18,nod:-2,ae:-26,aa:16,ar:.97,be:-9,ba:8,sx:11,sh:17,st:60,rp:36},
    {t:.47,hx:14,hh:-9,ct:-10,pt:6,lean:17,ae:-24,aa:4,ar:.95,be:-4,ba:-4,sx:10,sh:17,st:62,rp:36},
    {t:.64,hx:9,hh:-5,ct:14,pt:20,lean:10,ae:-30,aa:20,ar:.72,be:30,ba:0,sx:16,rp:16},{t:.84,hx:0,hh:-1},{t:1}],
    steps:[[.18,.38,'l',27],[.62,.82,'l',13]]},
  // Boss against boss: he throws himself behind his shield and gains ground.
  bash:{time:1.1,hit:HIT,level:'shove',goes:SWAY,meets:GAP-32,keys:[{t:0},
    {t:.12,hx:-3,hh:-5,ct:40,pt:36,lean:7,sx:16,sh:15,st:34},
    {t:.4,hx:38,hh:-7,ct:52,pt:36,lean:20,nod:8,sx:23,sh:15,st:16,ae:-100,aa:20,ar:.6,rp:36},
    {t:.5,hx:42,hh:-8,ct:54,pt:36,lean:21,nod:8,sx:22,sh:15,st:16,ae:-100,aa:20,ar:.6,rp:40},
    {t:.74,hx:26,hh:-2,lean:12},{t:1.1,hx:14}],
    steps:[[.22,.39,'l',34],[.07,.23,'r',14],[.74,.9,'l',27],[.88,1.06,'r',1]]},
  // The shield goes up under the blow, the knees give.
  high:{time:1,hit:HIT,meets:GAP-MEET-3,keys:[{t:0},{t:.2,hx:-1,hh:-1,sh:22,su:14},
    {t:.36,hx:1,hh:-2,lean:9,nod:-3,sx:24,sh:33,st:30,su:34,be:20},
    {t:.4,hx:0,hh:-3,lean:8,nod:-4,sx:23,sh:32,st:30,su:36},
    {t:.47,hx:-6,hh:-6,lean:1,nod:-10,sx:18,sh:29,st:34,su:42},{t:.64,hx:-5,hh:-3,sh:24,su:18},{t:.86,hx:-1,hh:-1},{t:1}],
    steps:[[.42,.56,'r',-20],[.72,.9,'r',-13]]},
  // He takes the point on the board and turns it aside.
  low:{time:1,hit:HIT,meets:GAP-MEET-3,keys:[{t:0},{t:.22,hx:0,hh:-2},
    {t:.37,hx:2,hh:-4,lean:11,sx:23,sh:10,st:26,su:-2},{t:.4,hx:1,hh:-4,lean:10,sx:23,sh:10,st:26,su:-2},
    {t:.48,hx:-5,hh:-5,lean:4,sx:20,sh:11,st:56,su:-6},{t:.66,hx:-4,hh:-2,sh:14,st:58},{t:.86,hx:-1,hh:-1},{t:1}],
    steps:[[.43,.57,'r',-19],[.7,.88,'r',-13]]},
  // Iron on iron: the other blade is caught and thrown off to the side.
  parry:{time:1,hit:HIT,keys:[{t:0},{t:.2,hx:-1,hh:-1,ct:20,ae:-20,aa:22,ar:.7,be:80,ba:0},
    {t:.4,hx:3,hh:-2,ct:-8,pt:10,lean:8,ae:14,aa:4,ar:.86,be:74,ba:-6,sx:12,sh:14,st:64},
    {t:.52,hx:4,hh:-3,ct:-20,pt:6,lean:9,ae:6,aa:-14,ar:.86,be:112,ba:-24,sx:9,sh:14,st:68},
    {t:.72,hx:1,hh:-1,ct:14,ae:-20,aa:14,ar:.7,be:74,ba:-6,sx:17},{t:1}],steps:[]},
  // Back out of reach, both feet, and the blow goes through the air.
  dodge:{time:1,hit:HIT,keys:[{t:0},{t:.2,hx:-4,hh:-4,lean:2},
    {t:.4,hx:-22,hh:-3,lean:-10,nod:-4,sx:16,sh:16,ae:-70,aa:40},{t:.52,hx:-23,hh:-5,lean:-4,sx:18},
    {t:.74,hx:-12,hh:-3,lean:6},{t:1}],
    steps:[[.16,.34,'r',-34],[.26,.46,'l',-4],[.62,.78,'l',13],[.76,.94,'r',-13]]},
  // Thrown back by the other one's shield: two short steps to find his feet.
  shoved:{time:1.1,hit:HIT,meets:26,goes:-SWAY,keys:[{t:0},{t:.3,hx:1,hh:-3,lean:10,st:22},{t:.4,hx:-1,hh:-3,lean:7,sx:19,st:18},
    {t:.52,hx:-19,hh:-3,lean:-14,nod:-8,sx:15,sh:21,st:30,su:16,ae:-10,aa:62,ar:.86,be:60,ba:40},
    {t:.7,hx:-22,hh:-5,lean:2,sx:18,ae:-40,aa:50,ar:.8,be:40,ba:20},{t:1.1,hx:-14}],
    steps:[[.42,.56,'r',-33],[.5,.66,'l',-6],[.7,.84,'r',-27],[.8,.94,'l',-1]]},
  // The blow gets through: head and shoulders are thrown round, he staggers, and pulls himself together.
  hit:{time:1.1,hit:HIT,keys:[{t:0},{t:.2,hx:2,hh:0,ct:52,ae:10,aa:56,be:104,ba:20,sh:13},
    {t:.4,hx:11,hh:-3,ct:58,pt:36,lean:11,sx:12,sh:7,st:70,ae:44,aa:44,ar:.8,be:132,ba:14},
    {t:.48,hx:-8,hh:-3,ct:74,pt:44,lean:-16,side:12,look:40,nod:-18,sx:10,sh:8,st:72,ae:-60,aa:60,ar:.86,be:-30,ba:40},
    {t:.64,hx:-15,hh:-9,ct:60,pt:44,lean:8,side:8,look:20,nod:20,sx:12,sh:4,st:70,ae:-90,aa:36,ar:.86,be:-40,ba:20},
    {t:.84,hx:-10,hh:-7,lean:14,nod:8,sx:17,sh:10},{t:1.1}],
    steps:[[.16,.36,'l',21],[.43,.58,'r',-29],[.68,.82,'l',5],[.8,.94,'r',-13],[.93,1.07,'l',13]]},
  // The last one: hit as above, both feet give way under him. From DROP on he falls (below).
  fall:{time:1.6,hit:HIT,keys:[{t:0},{t:.2,hx:2,hh:0,ct:52,ae:10,aa:56,be:104,ba:20,sh:13},
    {t:.4,hx:11,hh:-3,ct:58,pt:36,lean:11,sx:12,sh:7,st:70,ae:44,aa:44,ar:.8,be:132,ba:14},
    {t:.48,hx:-5,hh:-2,ct:74,pt:44,lean:-15,side:10,look:40,nod:-18,sx:9,sh:9,st:72,ae:-50,aa:60,ar:.86,be:-20,ba:40},
    {t:.62,hx:-13,hh:-5,ct:66,pt:44,lean:-6,side:6,look:30,nod:14,sx:10,sh:6,st:70,ae:-80,aa:44,ar:.86,be:-40,ba:24},{t:1.6}],
    steps:[[.16,.36,'l',21],[.42,.54,'r',-23.5],[.5,.62,'l',-3.5]]},
  // The blade to the sky, twice.
  cheer:{time:1.6,rate:10,keys:[{t:0,hx:1,hh:1,lean:2},{t:.3,hx:1,hh:2,lean:-3,nod:-6,ct:22,ae:52,aa:20,ar:.84,be:84,ba:8,sx:15,sh:13,st:58},
    {t:.5,hx:1,hh:3,lean:-7,nod:-14,ct:14,ae:82,aa:10,ar:.99,be:94,ba:4,sx:12,sh:16,st:64},{t:.72,hx:1,hh:1,lean:-3,nod:-10,ct:18,ae:70,aa:14,ar:.8,be:84,ba:8,sx:13,sh:14,st:62},
    {t:.95,hx:1,hh:3,lean:-7,nod:-14,ct:14,ae:84,aa:10,ar:.99,be:96,ba:4,sx:12,sh:16,st:64},{t:1.25,hx:1,hh:2,lean:-2,nod:-4,ct:22,ae:30,aa:24,ar:.8,be:80,ba:8,sx:15,sh:13},{t:1.6,hx:1,hh:1,lean:2}],steps:[]},
  // Waiting for his turn: upright, the board on the arm, the point to the ground, looking on.
  wait:{time:2,rate:8,loop:true,stands:true,keys:[{t:0},{t:.5,hx:1.4,hh:-.7,sh:-.6,look:4},{t:1,hx:.4,hh:-.2,look:14,nod:2},{t:1.5,hx:-1.4,hh:-.8,sh:.5,look:-6},{t:2}],steps:[]},
  // The flat of the blade on the shield, to put heart into the others.
  drum:{time:2.1,rate:10,stands:true,keys:[{t:0},{t:.35,ct:34,ae:-20,aa:46,ar:.74,be:78,ba:20,sx:15,sh:11,st:34,hh:.8},{t:.5,ct:26,ae:-22,aa:10,ar:.72,be:62,ba:-20,sx:15,sh:11,st:34,hh:-.6},
    {t:.7,ct:34,ae:-20,aa:46,ar:.74,be:78,ba:20,sx:15,sh:11,st:34,hh:.8},{t:.85,ct:26,ae:-22,aa:10,ar:.72,be:62,ba:-20,sx:15,sh:11,st:34,hh:-.6},{t:1.05,ct:34,ae:-20,aa:46,ar:.74,be:78,ba:20,sx:15,sh:11,st:34,hh:.8},
    {t:1.2,ct:26,ae:-22,aa:10,ar:.72,be:62,ba:-20,sx:15,sh:11,st:34,hh:-.6},{t:1.4,ct:34,ae:-20,aa:46,ar:.74,be:78,ba:20,sx:15,sh:11,st:34,hh:.8},{t:1.55,ct:26,ae:-22,aa:10,ar:.72,be:62,ba:-20,sx:15,sh:11,st:34,hh:-.6},
    {t:1.75,ae:-50,aa:30,ar:.8,be:20,ba:10,sx:12,sh:7,st:44},{t:2.1}],steps:[]},
  // One of his own has won.
  hail:{time:1.2,rate:10,stands:true,keys:[{t:0},{t:.25,hh:1,lean:-3,nod:-6,ct:22,ae:30,aa:24,ar:.84,be:70,ba:8,sx:12,sh:8,st:58},
    {t:.45,hh:1.5,lean:-7,nod:-14,ct:14,ae:84,aa:10,ar:.99,be:96,ba:4,sx:11,sh:12,st:62},{t:.62,hh:.5,lean:-4,nod:-10,ct:18,ae:72,aa:14,ar:.84,be:86,ba:8,sx:11,sh:11,st:60},
    {t:.8,hh:1.5,lean:-7,nod:-14,ct:14,ae:84,aa:10,ar:.99,be:96,ba:4,sx:11,sh:12,st:62},{t:1.2}],steps:[]},
  // Eyes on each other, the weight never quite at rest.
  ready:{time:1.6,rate:10,loop:true,keys:[{t:0},{t:.4,hx:2.5,hh:-1.6,sh:-.6,be:3,ae:3},{t:.8,hx:.5,hh:-.4,be:-2},{t:1.2,hx:-2.5,hh:-1.8,sh:.8,be:-4,ae:-3},{t:1.6}],steps:[]},
  // A step to the side and back, feeling out the distance.
  prowl:{time:1.6,rate:10,loop:true,keys:[{t:0},{t:.35,hx:5,hh:-2,lean:3,be:6},{t:.7,hx:9,hh:-3,lean:4,be:-6,sx:3},{t:1.15,hx:2,hh:-1},{t:1.6}],
    steps:[[.12,.34,'l',21],[.36,.56,'r',-5],[.86,1.06,'r',-13],[1.1,1.3,'l',13]]}
}
// Differences from the guard for these, plain values for the rest.
const offsets={hx:1,hh:1},always=new Set(['ready','prowl','wait'])
const AT_EASE={hh:39,lean:1,nod:0,look:8,ct:30,pt:26,lx:8,ld:-4,lt:14,rx:-8,rd:4,rt:44,sx:10,sh:3,sd:-9,st:52,su:0,ae:-82,aa:18,ar:.93,be:-52,ba:14}

// How far forward the blow or the board of a pose reaches: the point, the middle of the edge or the boss.
const front=(r,n,move)=>move.strikes?add(r.grip,mul(r.blade,2*kits[n].blade*(move.point??.8)))[0]:r.shield.c[0]
// A movement of people n: → pose at a time.
const once=new Map(),kept=(key,make)=>once.get(key)??(once.set(key,make()),once.get(key))
export const motion=(name,n)=>kept(name+n,()=>moving(name,n))
function moving(name,n){
  const move=moves[name],base=move.stands?{...guard(n),...AT_EASE}:guard(n),near=always.has(name)
  const keys=move.keys.map(k=>Object.fromEntries(Object.entries(k).map(([a,v])=>[a,a!=='t'&&(offsets[a]||near)?base[a]+v:v])))
  // Arms and blades differ in length: each people leans in just as far as its blow or its board needs to meet the
  // other one at the same place.
  const steps=move.steps.map(step=>[...step])
  if(move.meets){
    const nearby=keys.filter(k=>k.t&&abs(k.t-HIT)<.1),after=keys.find(k=>k.t>nearby.at(-1).t)
    for(let round=0;round<3;round++){
      const by=move.meets-front(rig(18,track(keys,base)(HIT)),n,move)
      for(const k of nearby)k.hx+=by
      if(after!==keys.at(-1))after.hx+=by*.5
      if(move.strikes||move.level==='shove')steps[0][3]+=by*.7
    }
  }
  const at=track(keys,base)
  const feet={l:[[0,base.lx,base.ld]],r:[[0,base.rx,base.rd]]}
  return t=>{
    const p=at(t)
    for(const side of ['l','r']){
      let x=base[side+'x'],d=base[side+'d'],lift=0,heel=0
      for(const [a,b,which,to,deep=d] of steps){
        if(which!==side||t<=a)continue
        const u=Math.min(1,(t-a)/(b-a)),e=u*u*(3-2*u),far=Math.min(1,Math.abs(to-x)/14)
        if(u<1){lift=5*Math.sin(Math.PI*u)*(.5+.5*far);heel=22*Math.sin(Math.PI*Math.min(1,u*1.6))*(to>x?1:.4)}
        else lift=heel=0
        x+=(to-x)*e;d+=(deep-d)*e
      }
      p[side+'x']=x;p[side+'d']=d;p[side+'l']=lift;p[side+'p']=Math.max(heel,side==='r'&&!lift?Math.max(0,p.rp):0)
    }
    return p
  }
}
// How far a boot misses the place it should stand on because the leg is too short.
export const astray=(r)=>Math.max(...['L','R'].map(k=>hypot(...sub(r.joints[k].ankle,r.k.legs[k].ankle))))

// Shield and sword are drawn into the depth of the body, so an arm passes before or behind them as it lies.
const TOOL=13
export function hold(r,n,c,u,v){
  const {map,boss,at}=planks(n,c,u,v)
  r.take(TOOL)
  for(const [x,y,z,colour] of map.values())r.dab(x,y,z,colour,1)
  const [x,y]=at.map(round)
  for(let j=-4;j<=4;j++)for(let i=-3;i<=3;i++){
    const far=hypot(i/3.4,j/4.4)
    if(far<=1)r.dab(x+i,y+j,at[2]+2,far>.72?ink:hypot(i-1,j+1)<1.5?boss[1]:boss[0],1)
  }
}
const IRON=[0x2b2a3a,0x6f7186,0xa3a7b6,0xd2d5da,0xf4f3ea,0xffffff],HILT=[0x2a1512,0x55301f,0x7d4a2c,0xa56b3c,0xc48d55,0xe0b27a]
const BRASS=[0x3a2410,0x7d4f1c,0xb67f2a,0xe0b040,0xffdc70,0xfff3b8]
function wield(r,n,grip,d,e){
  const long=2*kits[n].blade,curve=n===1?.16:n===3?.07:0,wide=n===0?1.75:n===4?1.6:1.45
  const at=(a,h=0)=>{
    const t=-curve*(a/long)**2
    return seen(add(grip,add(mul(d,a*cos(t)-h*sin(t)),mul(e,a*sin(t)+h*cos(t)))))
  }
  r.take(TOOL)
  r.cord(at(-7),at(3),1.05,HILT)
  const bits=curve?5:1
  for(let i=0;i<bits;i++){
    const a=4+(long-8)*i/bits,b=4+(long-8)*(i+1)/bits
    r.cord(at(a),at(b),wide,IRON,wide*.92)
  }
  r.cord(at(long-4),at(long),wide*.9,IRON,.35)
  r.cord(at(3.4,-5.4),at(3.4,5.4),1.05,BRASS)
  r.ball(at(-7.6),1.7,1.7,1.7,BRASS)
}
const mirror=(m,[x,h,d])=>[m*x,h,d]
// Somebody with what he holds: {k: the body, shield: [middle, right, down], sword: [grip, along, across]}. The pivot
// is the foot point.
function put(s,n,id,{k,shield,sword},dir,held=n){
  const m=dir?-1:1,own=s.pivot,flip=s.flip,cx=round(k.hips[0])*m,here=v=>add(mirror(m,v),[-cx,0,0])
  s.flip=1
  const figure=paint(drawn(id,k,dir,-cx),dress(n,id))
  hold(figure,held,here(shield[0]),mul(mirror(m,shield[1]),m),mirror(m,shield[2]))
  wield(figure,held,here(sword[0]),mirror(m,sword[1]),mirror(m,sword[2]))
  s.pivot=[own[0]+cx,own[1]]
  figure.stamp(s,null)
  s.pivot=own
  s.flip=flip
}
const parts=r=>({k:r.k,shield:[r.shield.c,r.shield.u,r.shield.v],sword:[r.grip,r.blade,r.edge]})

// The way of a fast blade through the air, for the eye: the ground it has covered since the picture before.
function trail(s,n,id,at,t,dir){
  const long=2*kits[n].blade,m=dir?-1:1,flip=s.flip,steps=14,span=.9/FPS
  const blades=Array.from({length:steps+1},(_,i)=>{const r=rig(id,at(max(0,t-span*(1-i/steps))));return [add(r.grip,mul(r.blade,long*.35)),add(r.grip,mul(r.blade,long))]})
  if(hypot(...sub(blades[0][1],blades.at(-1)[1]))<17)return
  s.flip=1
  const air=new Map()
  for(let i=0;i<steps;i++)for(let j=0;j<=5;j++){
    const mix=blades[i].map((p,q)=>add(p,mul(sub(blades[i+1][q],p),j/6)))
    for(let u=0;u<=1;u+=.02){
      const [x,y]=seen(mirror(m,add(mix[0],mul(sub(mix[1],mix[0]),u)))).map(round)
      air.set(x+','+y,[x,y,round(120*((i+j/6)/steps)**1.6*(.25+.75*u))])
    }
  }
  for(const [x,y,a] of air.values())if(a>14)s.dot(x,y,0xfff6dc,a)
  s.flip=flip
}

// From here on nothing holds him up: his knees fold, the hands open, he goes over backwards and lies still
// (frames two to seven of falling.mjs).
export const DROP=.56
const LANDS=[[2,.74],[3,.92],[4,1.06],[5,1.17],[6,1.3],[7,1.5]]
const numbers=v=>typeof v==='number'?[v]:Array.isArray(v)?v.flatMap(numbers):Object.values(v).flatMap(numbers)
const filled=(v,list)=>typeof v==='number'?list.shift():Array.isArray(v)?v.map(w=>filled(w,list)):Object.fromEntries(Object.entries(v).map(([a,w])=>[a,filled(w,list)]))
const plain=({hips,pelvis,chest,head,legs,arms},shield,sword)=>({k:{hips,pelvis,chest,head,
  legs:{L:legs.L,R:legs.R},arms:{L:arms.L,R:arms.R}},shield,sword})
const falling=n=>kept('falling'+n,()=>dropping(n))
function dropping(n){
  const at=motion('fall',n)
  const before=[DROP-.05,DROP].map(t=>[t,parts(rig(18,at(t)))])
  const order=q=>plain({...q.k,legs:{L:{ankle:q.k.legs.L.ankle,knee:q.k.legs.L.knee,foot:q.k.legs.L.foot},R:{ankle:q.k.legs.R.ankle,knee:q.k.legs.R.knee,foot:q.k.legs.R.foot}}},q.shield,q.sword)
  const [c0,u0,v0]=before[1][1].shield
  const later=LANDS.map(([f,t])=>{
    const k=frames[f];let [c,u,v]=k.shield(n)
    if(u[0]*u0[0]+u[2]*u0[2]<0)u=mul(u,-1)
    return [t,order({k,shield:[c,u,v],sword:k.sword}),k.lying??0]
  })
  const keys=[...before.map(([t,q])=>[t,order(q),0]),...later],rows=keys.map(([,q])=>numbers(q))
  const slopes=rows[0].map((_,j)=>keys.map(([t],i)=>{
    if(!i||i===keys.length-1)return i?0:(rows[1][j]-rows[0][j])/(keys[1][0]-t)
    const l=(rows[i][j]-rows[i-1][j])/(t-keys[i-1][0]),r=(rows[i+1][j]-rows[i][j])/(keys[i+1][0]-t)
    return l*r<=0?0:2*l*r/(l+r)
  }))
  return t=>{
    let i=0
    while(i<keys.length-2&&t>=keys[i+1][0])i++
    const w=keys[i+1][0]-keys[i][0],u=max(0,min(1,(t-keys[i][0])/w)),u2=u*u,u3=u2*u
    const q=filled(keys[0][1],rows[i].map((a,j)=>(2*u3-3*u2+1)*a+(u3-2*u2+u)*w*slopes[j][i]+(3*u2-2*u3)*rows[i+1][j]+(u3-u2)*w*slopes[j][i+1]))
    q.k.lying=keys[i][2]+(keys[i+1][2]-keys[i][2])*u
    q.k.still=t>=1.12
    return q
  }
}
// The one who fell, as he stays.
export function body(s,n,id,dir,t=9,held=n){
  const q=falling(n)(min(t,LANDS.at(-1)[1])),m=dir?-1:1,flip=s.flip
  s.flip=1
  shadow(s,joints(id,q.k).p,m,min(1,max(0,(t-DROP)/.5)))
  s.flip=flip
  put(s,n,id,q,dir,held)
}

// One soldier in a movement at a time.
export function fencer(s,n,id,name,t,dir){
  if(name==='fall'&&t>DROP)return body(s,n,id,dir,t)
  const at=motion(name,n)
  if(moves[name].strikes)trail(s,n,id,at,t,dir)
  put(s,n,id,parts(rig(id,at(t))),dir)
}
