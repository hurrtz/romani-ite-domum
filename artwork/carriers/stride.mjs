import {add,sub,mul,unit} from './ink.mjs'

// Screen y in source pixels. Heel contact, weight transfer, pass, swing,
// then the same four beats on the other foot. Move the finished drawing.
export const drop=[1,0,-1,0,1,0,-1,0]
export const strides=[52,48,52]
const pitch=[14,0,0,-2,-23,-40,-20,4]
const clearance=[0,0,0,0,0,1.2,1.65,1.3]
const swing=[-1,-.72,0,.72,1,.72,0,-.72]
const rad=Math.PI/180
const dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
const up=[0,-Math.sqrt(.75),.5]
const bearings=[[1,1],[-1,1],[1,-1],[-1,-1],[1,0],[-1,0],[0,1],[0,-1]]
function axes(dir){
  const [x,z]=bearings[dir]
  return [unit([x,z*.5,z*-up[1]]),unit([z,-x*.5,x*up[1]])]
}

// Each end of a sandal is a sphere below and along the ankle axes.
// The shoe and the ground contact calculation share the same sole.
export const heel=[2.77,-1.7,1.89],toe=[2.32,5.1,2.34]

// Hold the heel, sole and then toe against a moving ground line.
function leg(hip,front,left,sign,id,f){
  const angle=pitch[f]*rad,c=Math.cos(angle),s=Math.sin(angle)
  const foot=[left,sub(mul(up,c),mul(front,s)),add(mul(front,c),mul(up,s))]
  const [depth,end,radius]=angle>0?heel:toe
  const height=depth*c-end*s+radius+clearance[f]
  const travel=strides[id]/8
  const forward=f<=4?(2-f)*travel+end*(1-c)-depth*s:[-1.68,-.75,.78][f-5]*travel
  const ground=add(mul(front,forward),mul(left,sign*3.4))
  const ankle=add(ground,mul(up,height-drop[f]/up[1]))

  // Solve the bend from the planted foot back to the hip. At passing
  // height the supporting leg is just long enough to reach the ground.
  const length=dot(hip,up)-1/up[1]-toe[0]-toe[2]
  const thigh=length*.46,shin=length-thigh
  const line=sub(ankle,hip),span=Math.hypot(...line),down=unit(line)
  const along=(thigh*thigh-shin*shin+span*span)/(2*span)
  const bend=unit(sub(front,mul(down,dot(front,down))))
  const knee=add(add(hip,mul(down,along)),mul(bend,Math.sqrt(Math.max(0,thigh*thigh-along*along))))
  return {knee,ankle,foot}
}

function arm(shoulder,front,out,id,f){
  // The left shoulder goes back when the left heel lands. Let the
  // relaxed elbow open on the backswing, with room to clear the belt.
  const phase=swing[f]
  const sh=add(shoulder,mul(front,phase*1.25))
  const angle=[18,24,21][id]*phase
  const reach=(from,degrees,length,width)=>{
    const a=degrees*rad
    return add(add(from,mul(out,width)),mul(sub(mul(front,Math.sin(a)),mul(up,Math.cos(a))),length))
  }
  const el=reach(sh,angle,id===1?11.8:12.6,id===0?2.1:1.4)
  // In front of the body the forearm turns inwards.
  const hand=reach(el,angle+13+phase*7,id===1?12.4:13.6,(id===0?.8:.4)-2.6*Math.max(0,phase))
  return {sh,el,hand}
}

// Work in the stable torso's frame. Only free arms swing. Two hands
// cradle their parcel, while external grips keep their own world track.
export function stride(body,motion,id,dir,frame,free,braced){
  const [front,left]=axes(dir)
  const result={...motion}
  const twist=dot(sub(body.R.sh,body.L.sh),front)*.5
  for(const side of ['L','R']){
    const sign=side==='L'?1:-1,f=sign>0?frame:(frame+4)%8
    const base=body[side],target=motion[side]
    const limb={...base,...leg(base.hip,front,left,sign,id,f)}
    if(free){
      const shoulder=add(base.sh,mul(front,sign*twist))
      Object.assign(limb,arm(shoulder,front,mul(left,sign),id,f))
    }else if(!braced){
      limb.el=add(target.el,[0,-drop[f]*.5,0])
      limb.hand=add(target.hand,[0,-drop[f],0])
    }
    result[side]=limb
  }
  return result
}
