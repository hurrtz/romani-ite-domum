// The last seconds of a soldier. The other clips of a duel ask the posed models for a movement
// (folk.mjs); nobody there lies down. So this file bends the same body itself: the lengths of its limbs come from
// a pose of the duel, the places from the frames below, and the renderer of all townsfolk dresses it.
// A place is [x, h, d] on the ground: x to the right, h up and d towards the viewer, in pixels from the foot point.
import {request,key} from './folk.mjs'
import {poseFor} from './carriers/road.mjs'
import {poses,wearer,staged} from './identity.mjs'
import {add,sub,mul,mix,unit} from './carriers/ink.mjs'
import {paint} from './carriers/costume.mjs'
import {dress} from './carriers/wardrobe.mjs'
import {seen,board,brand,kits,outline} from './battlekit.mjs'

const TALL=Math.sqrt(.75),SCALE=3.5
const placed=([x,y,z])=>[x,.5*z-TALL*y,.5*y+TALL*z]
const dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
const cross=([x,y,z],[u,v,w])=>[y*w-z*v,z*u-x*w,x*v-y*u]
const size=a=>Math.hypot(...a)
// Three axes from where the crown points and where the front looks.
const axes=(up,front)=>{
  const v=unit(up),w=unit(sub(front,mul(v,dot(front,v))))
  return [cross(v,w),v,w]
}
const into=(m,p)=>m.map(a=>dot(a,p))
const out=(m,[x,y,z])=>add(mul(m[0],x),add(mul(m[1],y),mul(m[2],z)))

// How long and broad somebody is, measured on a pose they have in a duel.
const bodies=new Map()
function body(id){
  if(!bodies.has(id)){
    const gesture={lean:1,dip:9,nod:1,near:[-3,-7],far:[2,-12],raised:true,sit:false,playing:true,boots:[[-8,0,0],[5,-1,0]],side:true}
    const {n,...asked}=request(wearer(staged(0)),id,0,poses.stir,3,gesture)
    const p=poseFor(id,key(asked)),g=k=>placed(p[k]),ways=k=>p[k].map(a=>unit(placed(a)))
    const Rp=ways('Rp'),Rs=ways('Rs'),Rh=ways('Rh'),at=(s,k)=>placed(p[s][k])
    const span=(a,b)=>(size(sub(at('L',a),at('L',b)))+size(sub(at('R',a),at('R',b))))/2
    bodies.set(id,{
      waist:into(Rp,sub(g('waist'),g('hips'))),base:into(Rs,sub(g('base'),g('waist'))),
      neck:into(Rs,sub(g('neck'),g('base'))),head:into(Rh,sub(g('headC'),g('neck'))),
      sh:{L:into(Rs,sub(at('L','sh'),g('base'))),R:into(Rs,sub(at('R','sh'),g('base')))},
      hip:{L:into(Rp,sub(at('L','hip'),g('hips'))),R:into(Rp,sub(at('R','hip'),g('hips')))},
      thigh:span('hip','knee'),shin:span('knee','ankle'),upper:span('sh','el'),fore:span('el','hand')
    })
  }
  return bodies.get(id)
}

// A limb of two bones from a to c, bent towards the pole. → the joint and the end it reaches.
function bend(a,c,first,second,pole){
  let way=sub(c,a),far=size(way)
  const most=(first+second)*.995,least=Math.abs(first-second)+.5
  if(far>most||far<least){
    way=mul(unit(way),far>most?most:least)
    far=size(way)
    c=add(a,way)
  }
  const line=unit(way),along=(first*first-second*second+far*far)/(2*far)
  const side=unit(sub(pole,mul(line,dot(pole,line))))
  return [add(add(a,mul(line,along)),mul(side,Math.sqrt(Math.max(0,first*first-along*along)))),c]
}

// The joints of resident id in a pose, as the renderer wants them.
export function joints(id,k){
  const b=body(id),Rp=axes(...k.pelvis),Rs=axes(...k.chest),Rh=axes(...k.head)
  const hips=k.hips,waist=add(hips,out(Rp,b.waist)),base=add(waist,out(Rs,b.base)),neck=add(base,out(Rs,b.neck))
  const p={hips,waist,base,neck,headC:add(neck,out(Rh,b.head))}
  for(const side of ['L','R']){
    const leg=k.legs[side],arm=k.arms[side]
    const hip=add(hips,out(Rp,b.hip[side])),sh=add(base,out(Rs,b.sh[side]))
    const [knee,ankle]=bend(hip,leg.ankle,b.thigh,b.shin,leg.knee)
    const [el,hand]=bend(sh,arm.hand,b.upper,b.fore,arm.el)
    p[side]={sh,el,hand,hip,knee,ankle,foot:axes(...leg.foot)}
  }
  return {p,Rp,Rs,Rh}
}

// → what paint() takes. The other side of the duel is the mirror image of the body, not of its light.
export function drawn(id,k,mirrored,dx=0){
  const {p,Rp,Rs,Rh}=joints(id,k),m=mirrored?-1:1
  const at=([x,h,d])=>seen([m*x+dx,h,d]),way=([x,h,d])=>mul(seen([m*x,h,d]),SCALE)
  const turned=r=>[mul(way(r[0]),m),way(r[1]),way(r[2])]
  const q={lying:k.lying??0,still:!!k.still,Rp:turned(Rp),Rs:turned(Rs),Rh:turned(Rh)}
  for(const name of ['hips','waist','base','neck','headC'])q[name]=at(p[name])
  for(const side of ['L','R']){
    const {foot,...rest}=p[side],to=mirrored?(side==='L'?'R':'L'):side
    q[to]={foot:turned(foot)}
    for(const [name,v] of Object.entries(rest))q[to][name]=at(v)
  }
  return q
}

// The board tips over its lower edge, away from the one who held it, and comes down with its face up.
const EDGE=[4,0,-8],AWAY=unit([-.5,0,-.86])
export const tipped=(degrees,turn=[.86,0,-.5],foot=EDGE)=>{
  const a=degrees*Math.PI/180,top=add(mul(AWAY,Math.cos(a)),[0,Math.sin(a),0])
  return n=>[add(add(foot,mul(top,2*outline[kits[n].kind][1])),[0,1.5*Math.cos(a),0]),turn,mul(top,-1)]
}
// Frames two to seven: the knees fold, the hands open, he goes over backwards on his side and lies still. The boots
// stay where they stood in the frame before (duel.mjs, yield).
const LEFT=[-3.5,6.3,-2],RIGHT=[-23.5,6.3,2]
const flat=[[0,1,0],[1,0,.2]],flatR=[[0,1,0],[.82,0,.57]]
export const frames={
  2:{hips:[-18,23,0],
    pelvis:[[-.12,1,0],[.92,.1,.4]],chest:[[-.3,1,-.08],[.88,.25,.45]],head:[[-.42,1,-.1],[.78,.3,.6]],
    legs:{L:{ankle:LEFT,knee:[1,.3,.1],foot:flat},R:{ankle:RIGHT,knee:[1,.1,.6],foot:flatR}},
    arms:{L:{hand:[-8,25,-8],el:[-.4,-.6,-1]},R:{hand:[-31,21,15],el:[-1,-.2,.5]}},
    over:true,shield:tipped(82,[.7,0,-.7],[-4,0,-5]),sword:[[-25,13,16],[.88,-.45,.1],[.45,.88,0]]},
  3:{hips:[-27,15,0],lying:.15,
    pelvis:[[-.5,.85,-.05],[.8,.5,.4]],chest:[[-.66,.75,-.16],[.68,.6,.48]],head:[[-.55,.85,-.1],[.7,.4,.65]],
    legs:{L:{ankle:LEFT,knee:[.6,1,.1],foot:flat},R:{ankle:RIGHT,knee:[.7,.7,.6],foot:flatR}},
    arms:{L:{hand:[-13,32,-8],el:[0,-.6,-1]},R:{hand:[-33,20,20],el:[-.8,-.4,.6]}},
    shield:tipped(64,[.78,0,-.62]),sword:[[-23,5,17],[.95,-.12,.2],[.1,.95,-.3]]},
  4:{hips:[-36,8,0],lying:.6,
    pelvis:[[-.82,.5,-.14],[.45,.75,.5]],chest:[[-.86,.45,-.25],[.36,.78,.52]],head:[[-.66,.72,-.2],[.5,.5,.7]],
    legs:{L:{ankle:LEFT,knee:[.3,1,.1],foot:flat},R:{ankle:RIGHT,knee:[.2,1,.6],foot:flatR}},
    arms:{L:{hand:[-27,31,-6],el:[.2,-.2,-1]},R:{hand:[-41,15,27],el:[-.6,-.3,.6]}},
    shield:tipped(36),sword:[[-22,1,18],[.97,0,.24],[-.24,0,.97]]},
  5:{hips:[-38,6.6,0],lying:.9,still:true,
    pelvis:[[-.95,.12,-.2],[.12,.82,.58]],chest:[[-.94,.18,-.32],[.08,.84,.54]],head:[[-.9,.02,-.4],[.05,.7,.7]],
    legs:{L:{ankle:[-3.5,5.8,-4],knee:[.2,1,.1],foot:[[-.3,1,0],[1,.3,-.1]]},R:{ankle:[-22.5,5.4,5],knee:[.2,.9,.8],foot:[[-.2,.9,.4],[.85,.1,.5]]}},
    arms:{L:{hand:[-41,27,-4],el:[.4,.1,-1]},R:{hand:[-46,7,29],el:[-.6,.1,.6]}},
    shield:tipped(9),sword:[[-22,1,18],[.97,0,.24],[-.24,0,.97]]},
  6:{hips:[-38,7.4,0],lying:1,still:true,
    pelvis:[[-.96,.05,-.24],[.06,.8,.6]],chest:[[-.94,.13,-.36],[.03,.84,.54]],head:[[-.88,.16,-.42],[-.05,.52,.85]],
    legs:{L:{ankle:[-3.5,4.9,-5.5],knee:[.1,1,.1],foot:[[-.8,.5,0],[.5,.8,-.4]]},R:{ankle:[-21.5,4.9,7],knee:[.2,.7,1],foot:[[-.4,.7,.6],[.8,0,.5]]}},
    arms:{L:{hand:[-45,18,0],el:[.4,.3,-1]},R:{hand:[-46,3.4,28.5],el:[-.6,.1,.6]}},
    shield:tipped(2),sword:[[-22,1,18],[.97,0,.24],[-.24,0,.97]]},
  7:{hips:[-38,7,0],lying:1,still:true,
    pelvis:[[-.96,.02,-.25],[.05,.8,.6]],chest:[[-.94,.11,-.38],[0,.84,.54]],head:[[-.88,.1,-.45],[-.1,.45,.88]],
    legs:{L:{ankle:[-3.5,4.5,-6],knee:[.1,1,.1],foot:[[-1,.1,0],[.15,.8,-.6]]},R:{ankle:[-21,4.7,8],knee:[.2,.5,1],foot:[[-.5,.5,.7],[.8,-.1,.5]]}},
    arms:{L:{hand:[-46,15,0],el:[.4,.4,-1]},R:{hand:[-46,2.6,28],el:[-.6,.1,.6]}},
    shield:tipped(0),sword:[[-22,1,18],[.97,0,.24],[-.24,0,.97]]}
}

// The patch of shade under somebody: what of the ground lies close below a limb.
export function shadow(s,p,m,thin=1){
  const bones=[['neck','hips',9],['headC','neck',7]].map(([a,b,r])=>[p[a],p[b],r])
  for(const side of ['L','R']){
    const q=p[side]
    bones.push([p.hips,q.knee,6],[q.knee,q.ankle,5],[q.ankle,add(q.ankle,mul(q.foot[2],5)),4],[q.sh,q.el,4],[q.el,q.hand,4])
  }
  for(let y=-34;y<19;y++)for(let x=-94;x<95;x++){
    const X=m*x-2,D=2*y
    for(const [a,b,r] of bones){
      const dx=b[0]-a[0],dd=b[2]-a[2],t=Math.max(0,Math.min(1,((X-a[0])*dx+(D-a[2])*dd)/(dx*dx+dd*dd||1)))
      const high=a[1]+(b[1]-a[1])*t,near=r*thin-Math.max(0,high-9)*.6
      if(near<2.5||Math.hypot(X-a[0]-dx*t,D-a[2]-dd*t)>near)continue
      s.dot(x,y,0x291e34,115)
      break
    }
  }
}

// One soldier of people n: what he held goes down with him, the shield behind and the sword in front.
export function figure(s,n,id,f,dir,held=n){
  const k=frames[f],m=dir?-1:1,cx=Math.round(k.hips[0])*m
  const turn=([x,h,d])=>[m*x,h,d]
  const own=s.pivot,flip=s.flip
  // The places are mirrored here already, so that the light stays where it is.
  s.flip=1
  shadow(s,joints(id,k).p,m)
  const drop=()=>board(s,held,...k.shield(held).map(turn))
  if(!k.over)drop()
  s.pivot=[own[0]+cx,own[1]]
  paint(drawn(id,k,dir,-cx),dress(n,id)).stamp(s,null)
  s.pivot=own
  if(k.over)drop()
  brand(s,held,...k.sword.map(turn))
  s.flip=flip
}

// Nobody slides about or sinks in while he falls: the boots keep the places they stood on, and every joint stays
// above the ground.
if(process.env.ALDER_CHECK_FRAMES)for(const id of [18,11,20,19])for(const [f,k] of Object.entries(frames)){
  const {p}=joints(id,k)
  for(const [side,place] of [['L',LEFT],['R',RIGHT]]){
    const q=p[side],to=q.ankle
    if(Math.hypot(to[0]-place[0],to[2]-place[2])>8)throw Error('Boot of '+id+' slides in frame '+f+': '+to)
    if(size(sub(q.ankle,k.legs[side].ankle))>1.5)throw Error('Leg of '+id+' is too short in frame '+f+': '+q.ankle)
    for(const [name,least] of [['hip',2],['knee',2],['ankle',3],['sh',3],['el',1.5],['hand',1.5]])
      if(q[name][1]<least)throw Error('The '+name+' of '+id+' is in the ground in frame '+f+': '+q[name])
  }
  if(p.headC[1]<4)throw Error('The head of '+id+' is in the ground in frame '+f+': '+p.headC)
}
