import {resident} from './identity.mjs'
import {posture} from './posture.mjs'
import {profile} from './profiles.mjs'
import {coat} from './tailoring.mjs'
import {arm,leg} from './limbs.mjs'
export {lineages,poses,complexion} from './identity.mjs'

const ink=0x291e2c,brass=0xe3963f,gold=0xffdb76,cream=0xffedc4
function badge(s,person,state){
  const {c,trim,nation}=person
  const x=state.neck-8+state.swing,y=state.waist-2+state.twist
  if(nation===0||nation===3){
    s.poly([[x-9,y-11],[x-6,y-13],[x+7,y-12],[x+9,y-9],[x+9,y+10],[x+5,y+13],[x-6,y+12],[x-9,y+9]],brass,ink)
    s.rect(x-7,y-10,15,20,c[0]);s.rect(x-6,y-9,13,18,c[1])
    s.line(x-6,y-12,x+6,y-11,gold);s.line(x-8,y-10,x-8,y+7,gold)
  }else{
    s.ellipse(x,y,12,12,ink);s.ellipse(x,y,11,11,brass)
    s.ellipse(x,y,10,10,c[0]);s.ellipse(x,y,9,9,c[1])
    s.line(x-9,y-6,x-5,y-10,gold);s.line(x-10,y-4,x-10,y,gold)
  }
  s.line(x-4,y-8,x-4,y+7,c[2])
  s.line(x+3,y-8,x+3,y+7,c[0])
  if(nation===0){
    for(let i=-1;i<=1;i++){
      s.line(x+i,y-8,x+i,y+8,c[3+i]);s.line(x-6,y+i,x+6,y+i,c[3-i])
    }
    for(const dir of [-1,1])s.line(x+dir*6,y-4,x+dir*3,y-2,gold)
  }
  if(nation===1)for(const d of [-1,1]){
    s.line(x-7,y,x,y+d*8,trim[4]);s.line(x,y+d*8,x+7,y,trim[3])
    s.line(x-5,y,x,y+d*6,trim[2]);s.line(x,y+d*6,x+5,y,trim[2])
  }
  if(nation===2)for(let i=-1;i<=1;i++){
    s.line(x-6,y-6+i,x+6,y+6+i,c[3-i]);s.line(x-6,y+6+i,x+6,y-6+i,c[3+i])
  }
  if(nation===3){
    for(const d of [-1,1]){
      s.line(x-5,y+d*4,x+5,y+d*4,trim[4]);s.line(x-4,y+d*5,x+4,y+d*5,trim[3])
    }
    s.line(x-1,y-7,x-1,y+7,trim[4]);s.line(x,y-7,x,y+7,trim[3])
  }
  s.ellipse(x,y,3,3,ink);s.ellipse(x,y,2,2,brass)
  s.line(x-1,y,x,y-1,gold);s.dot(x-1,y-1,cream)
}

// A long tool or a dropping tray can move faster than its holder.
// Catch an unreachable grip in the art build, including the back arm.
function checkPose(state,role,frame){
  function reach(a,b,max){
    const length=Math.hypot(a[0]-b[0],a[1]-b[1])
    if(!(length<=max))throw new Error('Unreachable joint for role '+role+' frame '+frame+
      ' from '+a+' to '+b+' ('+length.toFixed(1)+' > '+max+')')
  }
  for(const limb of [state.near,state.far]){
    reach(limb.elbow,limb.hand,15)
    reach(limb.elbow,limb.start,15)
  }
  for(const limb of [state.left,state.right]){
    reach(limb.knee,limb.end,18)
    reach(limb.knee,limb.start,18)
  }
}

export function citizen(s,nation,id,dir,pose,frame,seated=false,gesture=null){
  const person=resident(nation,id)
  const state=posture(person,dir,pose,frame,gesture)
  if(process.env.ALDER_CHECK_FRAMES)checkPose(state,id,frame)
  s.flip=dir%2?-1:1
  if(!seated){
    leg(s,person,state.right,false)
    leg(s,person,state.left,true)
  }
  arm(s,person,state.far,false)
  coat(s,person,state)
  if(!state.late)arm(s,person,state.near,true)
  const pivot=s.pivot
  s.pivot=[pivot[0]+s.flip*state.head[0],pivot[1]+state.head[1]]
  profile(s,person,state.motion)
  s.pivot=pivot
  if(state.late)arm(s,person,state.near,true)
  if(person.guard&&!state.playing)badge(s,person,state)
  return state.near.hand.map(n=>Math.round(n/2))
}
