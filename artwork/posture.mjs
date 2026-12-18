import { poses } from './identity.mjs'

const {round,sin,cos,PI}=Math
const stride=[10,5,0,-5,-10,-8,-1,7]
const lift=[0,0,0,0,1,6,9,5]
const build=[1,-1,0,0,-1,-1,1,-1,1,0,2,1,-1,0,-1,1,-1,-1,0,1,0,0,2,0]
const stature=[0,1,-1,-2,0,-1,1,-1,0,-1,1,0,-2,2,0,0,-1,1,1,2,-1,-1,2,-1]
const twice=([x,y])=>[round(x*2),round(y*2)]

// Feet, spine and hands are solved together at two pixels per world unit.
// A workshop may prescribe both grips. In that case the arm follows the
// handle or the rail, even at the reversal of a working stroke.
export function posture(person,dir,pose,frame,gesture){
  const {id,female,nation,guard}=person
  const rear=dir===2||dir===3||dir===7, face=rear?-1:1
  const seated=gesture?.sit,playing=gesture?.playing
  const walk=pose===poses.walk||pose===poses.laden||pose===poses.tow
  const holding=pose===poses.laden, salute=pose===poses.greet, tow=pose===poses.tow
  const strike=pose===poses.strike, work=strike||pose===poses.stir, idle=pose===poses.idle
  const beat=frame*PI/4, swing=walk?round(sin(beat)):0
  const thrust=strike?[0,-2,-2,0,4,4,2,0][frame]:work?round(2*sin(beat)):0
  const bob=walk?[0,0,-2,-1,0,0,-2,-1][frame]:Math.max(0,thrust)
  let dip=gesture?round(gesture.dip*2):bob
  const breathing=idle?round(.75*sin(beat)):0
  let lean=gesture?round(gesture.lean*2):thrust+(tow?5:0)+(holding?2:0)
  const tall=stature[id]
  const load=holding||gesture?.raised
  const sway=walk?round(sin(beat)):idle?round(cos(beat)):0
  const shift=walk?round(1.2*sin(beat-.4)):idle?(id%3-1):0
  let hip=-29+dip-tall+(seated?8:0)
  let shoulder=hip-20+breathing+(load?1:0)-round(tall*.5)
  let neck=lean+shift
  let waist=hip-4
  const width=7+build[id]
  const twist=walk&&!load?round(cos(beat)*1.3):0
  // A fixed grip can be as low as the sill or above the worker's head.
  // Turn the shoulders, then shift the weight towards the farther grip.
  // Both elbows are solved again with the same wrists and the new spine.
  const fixed=gesture||work||holding||tow
  const wrists=[arm(true),arm(false)]
  if(fixed){
    let shiftX=0,shiftY=0
    for(const {start:[x,y],hand:[u,v]} of wrists){
      const dx=u-x,dy=v-y,len=Math.hypot(dx,dy)
      if(len<=27)continue
      const extra=(len-27)/len
      if(Math.abs(dx*extra)>Math.abs(shiftX))shiftX=dx*extra
      if(Math.abs(dy*extra)>Math.abs(shiftY))shiftY=dy*extra
    }
    const turn=Math.min(13,Math.max(-10,lean+round(shiftX)))
    const bend=Math.max(-4,Math.min(11,round(shiftY)))
    const squat=Math.floor(bend*.73)
    dip+=squat
    hip+=squat
    waist+=squat
    lean=turn
    neck=shift+lean
    shoulder+=bend
  }
  const tilt=gesture?round(gesture.nod*2):round(thrust*.5)
  const head=[neck+1+tilt+(holding?1:0),shoulder-11+(holding?1:0)+round(Math.abs(tilt)*.28)]
  const motion={rear,blink:idle&&frame===6,gaze:idle&&frame>=4,sway}
  const skirt=female||nation===1
  const hem=hip+(seated?4:guard?5:skirt?10+(id%3):5+(id%2))
  const tail=walk?round(Math.sin(beat+.35)*2)-1:sway

  function leg(near){
    const side=near?-face:face
    if(gesture?.boots){
      const shoe=gesture.boots[near?0:1], [x,y]=twice(shoe)
      const start=[shift+side*4,hip-1],end=[x,y-4]
      const dx=x-start[0],dy=end[1]-start[1],reach=Math.max(1,Math.hypot(dx,dy))
      const bend=Math.min(4+shoe[2]*6,Math.sqrt(Math.max(0,17*17-reach*reach*.25)))
      const knee=[round((start[0]+x)/2+bend*dy/reach),round((start[1]+end[1])/2-bend*dx/reach)]
      return {start,knee,end,x,y,toe:-round(shoe[2]*2)}
    }
    const f=walk?(frame+(near?0:4))%8:0
    const step=walk?stride[f]:seated?0:side+side*(id%2)
    const up=walk?lift[f]:0
    const x=playing?side*12:seated?10+side*5:step+side*(walk?3:4)
    const y=(near?0:-4)-up+(walk?round(step*.34*face):0)
    const kX=playing?side*8+5:seated?12+side*5:shift+side*4+round(step*.52+up*.96+Math.max(0,dip)*.42)
    const kY=seated?hip+3:round((hip+y)*.5)-2-(up>3?1:0)
    return {start:[shift+side*4,hip-1],knee:[kX,kY],end:[x,y-4],x,y,
      toe:walk?[-2,0,0,0,1,2,2,0][f]:0}
  }
  function arm(near,target){
    const side=near?-face:face
    let x=neck+side*width+(near?-twist:twist)
    let y=shoulder+(near?3:0)+twist*side
    let hx=x+4+(walk?(near?-1:1)*stride[frame]:0)
    let hy=y+21-(walk?round(Math.abs(stride[frame])*.35):0)
    if(idle){
      if([0,5,9,13,16,19].includes(id)&&near){hx=shift+side*5;hy=waist+1}
      else {hx+=side+((id+1)%3);hy=waist+6+round(.6*cos(beat+.1*id))}
    }
    if(holding){hx=near?8:18;hy=near?-26+bob:-28+bob}
    if(tow){hx=near?-10:-6;hy=(near?-21:-23)+bob}
    if(strike){
      hx=2*[4,3,1,4,8,9,7,6][frame]+(near?0:[4,2,-1,3,5,5,5,5][frame])
      hy=2*[-17,-22,-24,-18,-11,-9,-11,-13][frame]+(near?0:[-4,-5,-5,-5,-1,0,0,-1][frame])
    }
    if(pose===poses.stir){hx=lean+round(14+sin(beat)*6)+side*4;hy=-26+round(cos(beat)*4)+side*2}
    if(salute&&near){hx=x-11;hy=y-14+round(cos(beat)*4)}
    if(gesture)[hx,hy]=twice(near?gesture.near:gesture.far)
    if(target)[hx,hy]=target.hand
    if(fixed){
      const dx=hx-x,dy=hy-y,len=Math.hypot(dx,dy)
      if(len>26){
        const roll=Math.min(4,len-26)/len
        x+=round(roll*dx)
        y+=round(roll*dy)
      }
    }
    // The projected elbow bends out from the straight wrist line.
    const dx=hx-x,dy=hy-y
    const length=Math.max(1,Math.hypot(dx,dy))
    const fold=Math.min(9,Math.sqrt(Math.max(0,14*14-.25*length*length))*.76)
    // Resolve the bend on the perpendicular bisector. As the hand
    // passes the chest, let the elbow turn through the depth plane.
    const bend=Math.max(-1,Math.min(1,dx*.22+.55))
    let ex=round((x+hx)*.5-dy/length*fold*bend)
    let ey=round((y+hy)*.5+dx/length*fold*bend)
    if(!gesture&&!work&&!salute&&!holding&&!tow){
      ex=round((x+hx)*.5)-3
      if(idle&&hy<=waist+1)ex=x+side*6
      ey=y+Math.max(11,round(dy*.5))-(walk?round(Math.abs(stride[frame])*.16):0)
    }
    return {start:[x,y],elbow:[ex,ey],hand:[hx,hy]}
  }
  return {hip,waist,hem,neck,shoulder,head,width,shift,tail,sway,tilt,twist,dip,swing,
    rear,face,lean,walk,load,skirt,seated,playing,motion,
    left:leg(true),right:leg(false),near:fixed?arm(true,wrists[0]):wrists[0],far:fixed?arm(false,wrists[1]):wrists[1],
    late:strike||salute||!!gesture?.raised}
}
