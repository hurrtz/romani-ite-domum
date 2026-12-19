import {readFileSync} from 'node:fs'
import {inflateSync} from 'node:zlib'
import {key} from '../folk.mjs'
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

function render(sheet,id,name,free=false,layer=null){
  return paint(poseFor(id,name),designs[id],free).stamp(sheet,layer)
}

// Ordinary people and rest gestures use the same feet and hand tracks.
// Leave the request collection path intact when baking new motions.
export function residentPose(sheet,asked){
  const {n,id}=asked
  if(n!==0||!designs[id]||process.env.ALDER_FOLK_WANTED)return false
  sheet.folk=true
  render(sheet,id,key(asked),asked.pose==='walk'||asked.pose==='idle')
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
          render(sheet,id,[clip,d,f].join('/'),false,foreground&&!behind?wrists:null)
        }
      }
    }
  }
}
