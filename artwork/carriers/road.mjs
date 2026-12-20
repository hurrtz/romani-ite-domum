import {readFileSync} from 'node:fs'
import {inflateSync} from 'node:zlib'
import {key,request} from '../folk.mjs'
import {stride,drop} from './stride.mjs'
import {poses} from '../identity.mjs'
import {paint,designs} from './costume.mjs'

// Pose keys, including both hands of a gesture, are the ones used by
// the existing library. Never substitute a similar gesture for a missing one.
const rigs=new Map()
export function poseFor(id,name){
  if(!rigs.has(id)){
    const bytes=readFileSync(new URL(id+'.motion',import.meta.url))
    rigs.set(id,JSON.parse(inflateSync(bytes)))
  }
  const motion=rigs.get(id)[name]
  if(!motion)throw Error('Run scripts/pose-carriers for resident '+id+' '+name)
  return motion
}

// Use one face and costume pose per heading on the same pixel grid.
// The legs account for the rise before the finished pixels move.
export function drawing(id,name,anchor,free,step){
  const motion=poseFor(id,name)
  const fixed=anchor?poseFor(id,anchor):motion
  const p=step?stride(fixed,motion,id,step.dir,step.f,free,name.startsWith('carry/')):motion
  return paint(p,designs[id],free,fixed)
}

// The new figures already have their final contour. Only the original
// road sprites need the translucent line of sunlight along the edge.
const inked=(n,id)=>n===0&&designs[id]
export function roadRim(sheet,n,id,opacity){
  if(!inked(n,id))sheet.rim(0xffdf8f,opacity)
}

// Ordinary people and rest gestures use the same feet and hand tracks.
// Leave the request collection path intact when baking new motions.
export function residentPose(sheet,asked){
  const {n,id}=asked
  if(!inked(n,id)||process.env.ALDER_FOLK_WANTED)return false
  sheet.folk=true
  const {pose,dir}=asked
  const free=pose==='walk'||pose==='idle'
  // A mule driver has the ordinary stride plus a hand on the rein.
  const cycle=pose==='step'?'walk':pose
  const anchor=asked.legs==='walk'||pose==='idle'?key(request(n,id,dir,poses[cycle],0)):null
  const step=asked.legs==='walk'?asked:null
  drawing(id,key(asked),anchor,free,step).stamp(sheet,null,step?drop[step.f]:0)
  return true
}

// Replace exactly the selected people's cells before trimming. Keep the
// existing ordering, load offsets and the other settlements' inputs.
export function dressPorters(sheet,bank,clips,directions,foreground){
  for(const {slot,resident:id} of bank.people){
    if(!designs[id])continue
    for(let d=0;d<directions.length;d++){
      let i=(slot*directions.length+d)*sheet.cols
      for(const [clip,count] of clips){
        const twoHands=clip==='carry'||clip==='lift'
        const behind=twoHands&&[2,3,7].includes(d)
        const wrists=twoHands&&d===6?[10,11]:[d%2?10:11]
        const anchor=clip==='carry'||clip==='haul'?[clip,d,0].join('/'):null
        const grip=clip==='carry'&&!behind?drawing(id,anchor,null,false,null):null
        for(let f=0;f<count;f++){
          sheet.frame(i++)
          for(let y=0;y<sheet.h;y++){
            const start=(sheet.y+y)*sheet.stride+1+sheet.x*4
            sheet.data.fill(0,start,start+sheet.w*4)
          }
          const step=anchor?{dir:d,f}:null
          const dy=step?drop[f]:0
          const name=[clip,d,f].join('/')
          if(grip){
            // A knee can pass behind the outline of a braced wrist.
            // Retain that edge on both the figure and the parcel layer.
            if(!foreground)drawing(id,name,anchor,false,step).stamp(sheet,null,dy)
            grip.stamp(sheet,wrists,dy)
          }else{
            drawing(id,name,anchor,false,step).stamp(sheet,foreground&&!behind?wrists:null,dy)
          }
        }
      }
    }
  }
}
