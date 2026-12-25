// Soldiers on the way to a fight and back: the walk of all townsfolk, with the shield on the left arm and the sword
// at the right hip. Eight headings of eight steps for each of the watch.
import {Sheet} from './pixels.mjs'
import {packSeparate} from './atlas.mjs'
import {banks,poses} from './identity.mjs'
import {request} from './folk.mjs'
import {pose,poseFor} from './carriers/road.mjs'
import {stride,drop} from './carriers/stride.mjs'
import {paint} from './carriers/costume.mjs'
import {dress,build} from './carriers/wardrobe.mjs'
import {add,sub,mul,unit} from './carriers/ink.mjs'
import {bend} from './falling.mjs'
import {hold,roles} from './melee.mjs'
import {kits,seen} from './battlekit.mjs'

const TALL=Math.sqrt(.75)
// From the picture back to the ground: [right, up, towards the viewer].
const real=([x,y,z])=>[x,-TALL*y+.5*z,.5*y+TALL*z]
const dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
const LEATHER=[0x1f100c,0x47261a,0x6b3c27,0x8a5436,0xa87048,0xc79263],BRASS=[0x3a2410,0x7d4f1c,0xb67f2a,0xe0b040,0xffdc70,0xfff3b8]

function marcher(s,n,id,dir,f){
  const name=k=>pose(request(n,id,dir,poses.walk,k)),fixed=poseFor(id,name(0))
  const p=stride(fixed,poseFor(id,name(f)),build(id),dir,f,true,false)
  const left=unit(sub(real(p.L.sh),real(p.R.sh))),ahead=unit([-left[2],0,left[0]].map((v,i)=>v*(dot(real(p.Rs[2]),[-left[2],0,left[0]])<0?-1:1)))
  // The board hangs still on the bent arm, a little ahead of the hip.
  const sh=real(fixed.L.sh),upper=Math.hypot(...sub(fixed.L.sh,fixed.L.el)),fore=Math.hypot(...sub(fixed.L.el,fixed.L.hand))
  const [el,hand]=bend(sh,add(sh,add(mul(ahead,9),add(mul(left,3.5),[0,-14,0]))),upper,fore,[-ahead[0],-1,-ahead[2]])
  const q={...p,L:{...p.L,el:seen(el),hand:seen(hand)}}
  const r=paint(q,dress(n,id),true,fixed)
  r.crown=null
  const face=unit(add(mul(left,.86),mul(ahead,.5))),right=unit([face[2],0,-face[0]])
  hold(r,n,add(hand,add(mul(face,3.5),[0,-1,0])),right,[0,-1,0])
  // The scabbard, swinging a little with the step.
  const hip=add(real(p.hips),add(mul(left,-6.5),[0,3,0])),sway=.12*Math.sin(f*Math.PI/4),long=2*kits[n].blade
  const down=unit(add([0,-1,0],mul(ahead,-.42+sway))),at=a=>seen(add(hip,mul(down,a)))
  r.take(13)
  r.cord(at(1),at(long*.86),1.5,LEATHER,1.1)
  r.ball(at(long*.88),1.5,1.5,1.5,BRASS)
  const across=mul(ahead,3.6)
  r.cord(seen(add(hip,across)),seen(sub(hip,across)),1,BRASS)
  r.cord(at(-1),at(-6),1.05,LEATHER)
  r.ball(at(-7),1.7,1.7,1.7,BRASS)
  r.stamp(s,null,drop[f])
}

function column(slot){
  const s=new Sheet(112,112,64,roles.length,[56,96])
  s.folk=true
  for(const [row,id] of roles.entries())for(let dir=0;dir<8;dir++)for(let f=0;f<8;f++){
    s.frame(row*64+dir*8+f)
    marcher(s,slot,id,dir,f)
  }
  return s
}
packSeparate(column,'marching',2,[...banks])
