import {request} from '../artwork/folk.mjs'
import {poses} from '../artwork/identity.mjs'
import {poseFor,pose} from '../artwork/carriers/road.mjs'
import {add,sub,mul} from '../artwork/carriers/ink.mjs'

// A right-handed overhead blow. The same side-on orthographic camera
// as the rig looks down 30 degrees. Keep the two arms in parallel planes.
export const beats=32,impact=[37,-36],shaft=19,face=8
const up=[0,-Math.sqrt(.75),.5],forward=[1,0,0]
const radians=d=>d*Math.PI/180
const vector=a=>add(mul(forward,Math.cos(a)),mul(up,Math.sin(a)))
const move=(v,len,a)=>add(v,mul(vector(a),len))
const distance=(a,b)=>Math.hypot(...sub(a,b))
const between=(a,b,t)=>a+(b-a)*t
const clamp=x=>Math.min(1,Math.max(0,x))
const ease=t=>t*t*(3-2*t)

// Solve the elbow-down configuration at the two fixed grip locations.
// Preserve the arm lengths measured on this resident's standing rig.
function reach(arm,x,y){
  const u=x-arm.sh[0],v=(y-arm.sh[1])/up[1],d=Math.hypot(u,v)
  const upper=distance(arm.sh,arm.el),lower=distance(arm.el,arm.hand)
  if(d>upper+lower||d<Math.abs(upper-lower))throw Error('Grip outside arm reach')
  const angle=Math.atan2(v,u)-Math.acos((upper*upper+d*d-lower*lower)/(2*upper*d))
  const next=Math.atan2(v-upper*Math.sin(angle),u-upper*Math.cos(angle))
  return {upper,lower,angle,next}
}

function bend(arm,bones,upper=0,lower=0){
  arm.el=move(arm.sh,bones.upper,between(bones.angle,radians(42),upper))
  arm.hand=move(arm.el,bones.lower,between(bones.next,radians(78),lower))
}

export function swing(id,f){
  const rest=poseFor(id,pose(request(0,id,4,poses.idle,0)))
  // Set the gaze on the billet. Keep that angle fixed while the arm
  // passes in front of the cheek. The shoulders sit over staggered feet.
  const [u,v,w]=rest.Rh,c=Math.cos(radians(18)),s=Math.sin(radians(18))
  const p={...rest,L:{...rest.L},R:{...rest.R},headC:add(rest.headC,[1,.6,0]),
    Rh:[u,add(mul(v,c),mul(w,s)),sub(mul(w,c),mul(v,s))]}
  for(const side of ['L','R']){
    const limb=p[side],step=side==='L'?7:-7
    const plant=(side==='L'?-5.5:-.5)-limb.ankle[1]
    limb.ankle=add(limb.ankle,[step,plant,0])
    limb.knee=add(limb.knee,[step*.45,plant*.5,0])
    const shift=side==='L'?[4.5,2,-1]:[1.75,0,0]
    for(const k of ['sh','el','hand'])limb[k]=add(limb[k],shift)
  }
  const right=reach(p.R,impact[0]-shaft,impact[1]+face*up[1])
  bend(p.L,reach(p.L,13,-37.5))
  // Brief impact recoil. The shoulder starts the return, followed by
  // elbow and wrist. The head trails the arm on the accelerating descent.
  const recoil=f<7?Math.sin(Math.PI*f/7)*(1-f/8):0
  const raise=(start,end)=>ease(clamp((f-start)/(end-start)))
  const shoulder=raise(4,19)-ease(clamp((f-20)/12))
  const elbow=raise(5,20)-clamp((f-22)/10)**1.55
  const wrist=raise(7,22)-clamp((f-24)/8)**1.85
  // The collarbone raises the shoulder slightly as the arm passes
  // eye level, leaving space for the peen to clear hair and headwear.
  p.R.sh=move(p.R.sh,4.6*elbow,radians(61))
  bend(p.R,right,shoulder+.035*recoil,elbow+.1*recoil)
  const angle=radians(103*wrist+12*recoil)
  const grip=p.R.hand,eye=move(grip,shaft,angle)
  // The axis from the peen to the working end is normal to the haft.
  const onTool=(length,depth)=>move(move(grip,length,angle),depth,angle-Math.PI/2)
  return {p,angle,grip,eye,onTool,contact:onTool(shaft,face)}
}
