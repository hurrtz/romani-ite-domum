import {readFileSync} from 'node:fs'
import {inflateSync} from 'node:zlib'
import {key,request} from '../folk.mjs'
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

// Use the same grid positions and lighting for the rigid parts of a
// stride. In particular a tiny change of pitch must never repaint hair.
// Only the working limbs and a deliberate blink can change at rest.
function render(sheet,id,name,anchor,free=false,layer=null){
  const motion=poseFor(id,name)
  const fixed=anchor?poseFor(id,anchor):motion
  // Both hands support the same parcel. Remove the old vertical sway
  // from the entire reach, including the wrist layer over the goods.
  const reach=name.startsWith('carry/')?fixed:motion
  return paint(motion,designs[id],free,fixed,reach).stamp(sheet,layer)
}

// Ordinary people and rest gestures use the same feet and hand tracks.
// Leave the request collection path intact when baking new motions.
export function residentPose(sheet,asked){
  const {n,id}=asked
  if(n!==0||!designs[id]||process.env.ALDER_FOLK_WANTED)return false
  sheet.folk=true
  const {pose,dir}=asked
  const free=pose==='walk'||pose==='idle'
  // A mule driver has the ordinary stride plus a hand on the rein.
  const cycle=pose==='step'?'walk':pose
  const anchor=asked.legs==='walk'||pose==='idle'?key(request(n,id,dir,poses[cycle],0)):null
  render(sheet,id,key(asked),anchor,free)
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
        for(let f=0;f<count;f++){
          sheet.frame(i++)
          for(let y=0;y<sheet.h;y++){
            const start=(sheet.y+y)*sheet.stride+1+sheet.x*4
            sheet.data.fill(0,start,start+sheet.w*4)
          }
          const stride=clip==='carry'||clip==='haul'
          const anchor=stride?[clip,d,0].join('/'):null
          const name=[clip,d,f].join('/')
          if(clip==='carry'&&!behind){
            // A knee can pass behind the outline of a braced wrist.
            // Retain that edge on both the figure and the parcel layer.
            if(!foreground)render(sheet,id,name,anchor)
            render(sheet,id,anchor,null,false,wrists)
          }else{
            render(sheet,id,name,anchor,false,foreground&&!behind?wrists:null)
          }
        }
      }
    }
  }
}
