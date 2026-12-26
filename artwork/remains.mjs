// What is left of a fallen soldier after a season: bones where he lay (falling.mjs), half in the grass, with the
// shield, the blade, the helmet and a rag of his people's cloth. Three of them for each people, on both sides.
import {appendFileSync} from 'node:fs'
import {Stage} from './stage.mjs'
import {reseed,rnd} from './pixels.mjs'
import {banks} from './identity.mjs'
import {drawn,joints,frames,shadow,tipped} from './falling.mjs'
import {body} from './melee.mjs'
import {board,brand,worn,seen} from './battlekit.mjs'
import {Ink,add,sub,mul,mix,unit,local} from './carriers/ink.mjs'
import {headgear} from './carriers/costume.mjs'
import {dress} from './carriers/wardrobe.mjs'
import {dye} from './carriers/dyes.mjs'
import {snowed} from './snow.mjs'
import {last} from './exhausted.mjs'

const bone=dye('d9cba6',.6,[.16,.42,.62,.83]),hollow=0x2a201c,EDGE=0x33281f
const VARIANTS=3
const still=frames[7]
// How the bones have come to lie: lower than the body, and each time a little different.
const lain=[
  {},
  {head:[[-.55,.2,-.85],[.3,.5,.8]],skull:[-37,4.4,-4],L:{hand:[-39,2,-15],el:[-.5,.4,-1]},knees:[[.1,.25,-1],[.2,.25,1]]},
  {head:[[.35,.5,-.8],[-.2,.75,.62]],skull:[-36,4.4,4],R:{hand:[-79,2.2,22],el:[.6,.4,1]},knees:[[.1,.3,-.9],[.1,.2,1]],loose:true}
]
function pose(v){
  const q=lain[v],at={L:{ankle:[-3,2.2,-8],knee:q.knees?.[0]??[.1,.2,-1],foot:[[-1,.1,0],[.15,.5,-.8]]},R:{ankle:[-20,2.2,11],knee:q.knees?.[1]??[.2,.15,1],foot:[[-.5,.3,.7],[.8,.1,.5]]}}
  return {...still,hips:[-38,3,0],
    pelvis:[[-.96,.01,-.25],[.05,.9,.4]],chest:[[-.94,.03,-.38],[0,.97,.22]],head:q.head??[[-.86,.1,-.5],[-.05,.5,.86]],
    legs:at,arms:{L:q.L??{hand:[-44,4.5,-1],el:[.2,.2,-1]},R:q.R??{hand:[-46,1.8,28],el:[-.6,.5,.6]}}}
}

// A long bone with a knob at each end.
function long(r,a,b,thick,knob=thick*1.55){
  r.cord(a,b,thick,bone)
  for(const p of [a,b])r.ball(p,knob,knob,knob,bone)
}

function skeleton(id,q,k,mirrored,dx){
  const p=drawn(id,k,mirrored,dx),r=new Ink()
  r.buried=true
  r.edge=EDGE
  const chest=local(p.base,p.Rs),pelvis=local(p.hips,p.Rp),m=mirrored?-1:1
  const high=Math.hypot(...sub(p.neck,p.base))
  // Legs.
  for(const [side,group] of [['L',6],['R',7]]){
    const {hip,knee,ankle,foot}=p[side],at=local(ankle,foot)
    r.take(group)
    long(r,hip,knee,1.5,2.3)
    r.take()
    const apart=q.loose&&side==='L'?[4*m,1.4,0]:[0,0,0]
    long(r,add(mix(knee,ankle,.1),apart),add(ankle,apart),1.25,1.9)
    r.take()
    for(const x of [-1.2,.4,1.9])r.cord(at(x*.6,-.4,.6),at(x,-.8,5.2-Math.abs(x)*.5),.75,bone)
  }
  // Hips and spine.
  r.take(2)
  for(const s of [-1,1]){
    r.cord(pelvis(s*1.4,2.4,-.6),pelvis(s*6,4.8,.8),2,bone,2.2)
    r.cord(pelvis(s*6,4.8,.8),pelvis(s*3.4,-1.6,1.2),2,bone,1.5)
  }
  r.ball(pelvis(0,1,0),2,2.6,1.8,bone)
  r.take()
  const low=pelvis(0,4,-.6),top=chest(0,high,-1.4)
  const steps=Math.round(Math.hypot(...sub(top,low))/2.7)
  for(let i=0;i<=steps;i++)r.ball(mix(low,top,i/steps),1.7,1.35,1.5,bone)
  // The basket of the ribs, open below.
  for(let i=0;i<6;i++)for(const s of [-1,1]){
    if(q.loose&&s===1&&(i===1||i===4))continue
    const y=high-3.4-i*2.75,wide=(i===0?5.2:6.9-Math.abs(i-2.5)*.35),front=i<4?1.2:3
    r.take(1)
    let last=chest(0,y+1,-1.2)
    for(let k=1;k<=6;k++){
      const a=k/6*2.55,next=chest(s*wide*Math.sin(a)+(k===6?-s*front*0:0),y+1-k*.42,-1.2+4.2*(1-Math.cos(a)))
      r.cord(last,next,.8,bone)
      last=next
    }
  }
  r.take(1)
  r.cord(chest(0,high-3.4,6.2),chest(0,high-12.5,6),1.15,bone)
  // Shoulders and arms.
  for(const [side,group,s] of [['L',8,1],['R',9,-1]]){
    const {sh,el,hand}=p[side]
    r.take(1)
    r.cord(chest(s*.8,high-1.8,4),sh,.95,bone)
    r.take(group)
    long(r,sh,el,1.3,2)
    r.take()
    const across=mul(unit([-(hand[1]-el[1]),hand[0]-el[0],0]),1.15)
    r.cord(add(el,across),add(hand,mul(across,.8)),.8,bone)
    r.cord(sub(el,across),sub(hand,mul(across,.8)),.8,bone)
    r.take()
    const way=unit(sub(hand,el)),side2=unit([-way[1],way[0],0])
    for(const x of [-1.5,0,1.5])r.cord(add(hand,mul(way,1)),add(hand,add(mul(way,4.6-Math.abs(x)*.5),mul(side2,x))),.7,bone)
  }
  // The skull has rolled a little, with or without its helmet.
  const c=q.skull?seen([q.skull[0]*m,q.skull[1],q.skull[2]]):p.headC
  const at=local(c,p.Rh)
  r.take(4)
  r.ball(at(0,1.2,-.5),4.8,5,5.1,bone)
  r.ball(at(0,-2.6,1.6),3.3,2.6,3.3,bone)
  const spot=(x,y,z)=>{const [a,b]=at(x,y,z);return [Math.round(a),Math.round(b)]}
  for(const s of [-1,1])r.ball(at(s*2.5,-.1,3.9),1.35,1.5,1.6,hollow)
  r.mark(...spot(0,-2.1,5),hollow)
  for(const x of [-1.6,0,1.6])r.mark(...spot(x,-3.6,4.6),bone[1])
  return {ink:r,p,m,skull:at}
}

// A faded dye, the same one for the same cloth.
const faded=new Map()
const old=(c,by)=>{
  if(typeof c==='function')return (u,v)=>old(c(u,v),by)
  if(!Array.isArray(c))return c
  if(!faded.has(c))faded.set(c,{})
  return faded.get(c)[by]??=c.map(x=>worn(x,by,5))
}
// A rag of the tunic under the ribs, and the belt with its buckle across the hips.
function rag(r,p,d,v){
  const chest=local(p.base,p.Rs),pelvis=local(p.hips,p.Rp),cloth=old(d.skirt??d.cloth,.32)
  r.take(12)
  const n=9,rows=[]
  for(let j=0;j<=n;j++){
    const t=j/n,row=[]
    for(let i=0;i<=6;i++){
      const a=i/6*2-1,torn=(j===0||j===n)?rnd(-20,20)/10:0,wide=(10.4+1.2*Math.sin(t*5+v*2))*(i===0||i===6?1+rnd(-18,10)/100:1)
      const q=mix(pelvis(a*wide,-12+torn,-1),chest(a*wide*.86,9+torn,-1),t),deep=.866*q[1]-.5*q[2]
      // It lies flat on the ground, a finger high.
      const h=.55+.35*Math.sin(i*2.1+j*1.3+v)
      row.push([q[0],q[1]-.866*(deep+h),q[2]+.5*(deep+h),.62+.34*Math.sin(i*1.9+j*.8+v*3),a*8,t*24])
    }
    rows.push(row)
  }
  for(let j=0;j<n;j++)for(let i=0;i<6;i++){
    // Holes that the weather has made.
    if((i*5+j*3+v*7)%17===3)continue
    r.triangle(rows[j][i],rows[j][i+1],rows[j+1][i],cloth)
    r.triangle(rows[j+1][i],rows[j+1][i+1],rows[j][i+1],cloth)
  }
}
function girdle(r,p,d){
  const at=local(p.waist,p.Rp),strap=old(d.girdle&&typeof d.girdle!=='number'?d.girdle:d.leather,.25)
  r.take(13)
  let last=at(-8.2,1,-2.5)
  for(const [x,y,z] of [[-7,0,1.4],[-3.4,-.6,3.4],[0,-.4,3.8],[3.6,.4,3.2],[7.6,1.6,.6],[9.4,3.6,-2.4]]){
    const next=at(x,y,z)
    r.cord(last,next,1.1,strap)
    last=next
  }
  r.take()
  r.ball(at(0,-.4,4.6),1.8,1.7,1.2,old(d.buckle??d.brass??d.helm??d.leather,.2))
}

// Blades of grass that have grown up between the bones.
const GRASS=[0x41662f,0x587f36,0x6f9640]
function tuft(s,x,y){
  for(const [i,h,lean] of [[-2,3,-1],[0,5,0],[1,4,1],[3,3,1]])for(let k=0;k<h;k++)
    s.dot(x+i+Math.round(lean*k/3),y-k,GRASS[k===0?0:k<h-1?1:2])
}

const ages=[.5,.62,.56]
function remains(s,n,v,mirrored){
  // 11 is the leader of the watch, 18 to 20 the others: their helmets differ.
  const id=[18,11,20][v],d=dress(n,id),k=pose(v),m=mirrored?-1:1,cx=Math.round(k.hips[0])*m
  const turn=([x,h,dd])=>[m*x,h,dd],own=s.pivot,rust=ages[v]
  s.flip=1
  const bones=joints(11,k).p,skull=lain[v].skull
  if(skull){
    bones.headC=bones.neck
    const [x,y]=seen([m*(k.hips[0]+skull[0]),0,skull[2]])
    s.ellipse(x+1,y,6,2,0x291e34,115)
  }
  shadow(s,bones,m,.62)
  // One edge of the shield has sunk in.
  const [c,u,down]=tipped(0)(n)
  const tilt=[[.1,-.06],[-.12,.03],[.05,.11]][v]
  board(s,n,...[add(c,[v*2,-.4,-v]),add(u,[0,tilt[0],0]),add(down,[0,tilt[1],0])].map(turn),{aged:rust,sunk:true,gap:v})
  s.pivot=[own[0]+cx,own[1]]
  const {ink,p,skull:place}=skeleton(11,lain[v],k,mirrored,-cx)
  rag(ink,p,d,v)
  girdle(ink,p,d)
  const gear={...d,helm:old(d.helm,.3),brass:old(d.brass??d.helm,.25),scarf:old(d.scarf??d.cloth,.35),plume:old(d.plume,.45),crest:old(d.crest,.45),trim:old(d.trim,.3)}
  if(d.hat){
    ink.take(5)
    if(v===0)headgear(ink,place,gear)
    else{
      // It has come off and lies on its side.
      const spot=[[0,0,0],[-22,4.6,20],[-31,4.4,-24]][v]
      const axes=[[[.5,.1,.8],[-.6,.55,.5],[.6,.8,-.3]],[[.7,.2,-.6],[-.5,.75,-.4],[.4,.6,.7]]][v-1]
      const see=([x,h,dd])=>seen([m*x,h,dd])
      headgear(ink,local(see([spot[0],spot[1],spot[2]]),axes.map((a,i)=>mul(see(a),i?1:m))),gear)
    }
  }
  ink.stamp(s,null)
  s.pivot=own
  brand(s,n,...[add(still.sword[0],[[0,-.5,0],[3,-.5,-1],[-4,-.5,1]][v]),add(still.sword[1],[[0,0,0],[0,0,-.4],[0,0,.12]][v]),still.sword[2]].map(turn),{aged:rust,broken:v===1})
  for(const [x,y] of [[[-58,8],[-33,6],[4,-7]],[[-66,4],[-28,5],[-14,-8]],[[-71,2],[-40,8],[-4,-3]]][v])tuft(s,m*x,y)
}

// Somebody of a town that has fallen lies where they have collapsed (exhausted.mjs): on the side, without a weapon.
const sunk=[
  {L:{hand:[52,1.8,3],el:[.5,.3,-1]},R:{hand:[38,1.8,20],el:[-.3,.4,1]},knees:[[.4,.1,1],[.3,.15,1]]},
  {head:[[.6,.25,.75],[-.3,.75,.6]],skull:[45,4.4,3],L:{hand:[44,1.8,-15],el:[.3,.3,-1]},R:{hand:[34,1.8,19],el:[-.3,.4,1]},knees:[[.3,.1,1],[.5,.1,1]]},
  {head:[[.8,.2,-.5],[.3,.5,.8]],L:{hand:[55,1.8,-7],el:[.6,.3,-1]},R:{hand:[45,1.8,19],el:[-.1,.4,1]},knees:[[.4,.1,1],[.3,.1,-1]],loose:true}
]
function lost(s,n,v,mirrored){
  const q=sunk[v],m=mirrored?-1:1,own=s.pivot,cx=Math.round(last.hips[0])*m,id=[13,17,12][v]
  const k={hips:[14,3,0],pelvis:[[.97,.01,-.18],[.1,.8,.6]],chest:[[.96,.03,-.24],[.14,.9,.4]],head:q.head??[[.93,.08,-.34],[.1,.5,.86]],
    legs:{L:{ankle:[-9,2.2,5],knee:q.knees[0],foot:[[1,.2,.15],[-.2,.5,.8]]},R:{ankle:[-13,2.2,12],knee:q.knees[1],foot:[[1,.2,.1],[-.1,.6,.8]]}},
    arms:{L:q.L,R:q.R}}
  s.flip=1
  const bones=joints(11,k).p
  if(q.skull)bones.headC=bones.neck
  shadow(s,bones,m,.62)
  s.pivot=[own[0]+cx,own[1]]
  const {ink,p}=skeleton(11,q,k,mirrored,-cx),d=dress(n,id)
  rag(ink,p,d,v)
  if(d.girdle||d.leather)girdle(ink,p,d)
  ink.stamp(s,null)
  s.pivot=own
  for(const [x,y] of [[[30,8],[2,7]],[[52,6],[16,-7]],[[38,9],[-10,-3]]][v])tuft(s,m*x,y)
}

const watch=[18,11,20,19],bones=banks.length*VARIANTS*2,shrouds=banks.length*watch.length*2
const stage=new Stage(108,72,10,(4*bones+shrouds)/10,[54,58])
stage.folk=true
for(let n=0;n<banks.length;n++){
  for(let v=0;v<VARIANTS;v++)for(let dir=0;dir<2;dir++){
    const i=(n*VARIANTS+v)*2+dir
    // The same tears on both sides.
    const draw=()=>{reseed(4177+n*31+v);remains(stage,n,v,!!dir)}
    stage.frame(i)
    stage.fine(draw)
    stage.frame(bones+i)
    stage.fine(()=>snowed(stage,draw))
    const plain=()=>{reseed(6121+n*31+v);lost(stage,n,v,!!dir)}
    stage.frame(2*bones+shrouds+i)
    stage.fine(plain)
    stage.frame(3*bones+shrouds+i)
    stage.fine(()=>snowed(stage,plain))
  }
  for(const [row,id] of watch.entries())for(let dir=0;dir<2;dir++){
    stage.frame(2*bones+(n*watch.length+row)*2+dir)
    stage.fine(()=>{reseed(911+n*31+row);snowed(stage,()=>body(stage,n,id,dir))})
  }
}
stage.save('remains')
// Behind the bones lies the snow on them, and behind that the snow on those who have just fallen. Then come the bones
// of townsfolk, again with the snow on them.
appendFileSync('game/art/remains_atlas.gd','\nconst VARIANTS := '+VARIANTS+'\nconst SNOW := '+bones+'\nconst SHROUD := '+2*bones+'\nconst LOST := '+(2*bones+shrouds)+'\n')
