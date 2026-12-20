import {readFileSync} from 'node:fs'
import {inflateSync} from 'node:zlib'
import {key,request,placePixels,CELL,PIVOT} from '../folk.mjs'
import {stride,drop} from './stride.mjs'
import {poses} from '../identity.mjs'
import {paint,designs,build} from './costume.mjs'

// Pose keys, including both hands of a gesture, are the ones used by
// the existing library. Never substitute a similar gesture for a missing one.
const rigs=new Map()
export function poseFor(id,name){
  if(!rigs.has(id)){
    const bytes=readFileSync(new URL(id+'.motion',import.meta.url))
    const poses=JSON.parse(inflateSync(bytes))
    // The tall porter's wrist misses the shared pole by one pixel at
    // the transition from walking to lowering. Keep the fingers on it.
    if(id===15)for(const d of [0,1,7]){
      const arm=poses['lower/'+d+'/0'][d%2?'L':'R']
      arm.hand[1]++
      arm.el[1]+=.5
    }
    if(id===15)for(const d of [4,5])for(const side of ['L','R']){
      const arm=poses['lift/'+d+'/0'][side],dx=d===4?1:-1
      arm.hand[0]+=dx
      arm.el[0]+=.5*dx
    }
    rigs.set(id,poses)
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
  const p=step?stride(fixed,motion,build(id),step.dir,step.f%8,free,name.startsWith('carry/')):motion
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
  const {pose,dir}=asked
  const free=pose==='walk'||pose==='idle'
  // A mule driver has the ordinary stride plus a hand on the rein.
  const cycle=pose==='step'?'walk':pose
  const anchor=asked.legs==='walk'||pose==='idle'?key(request(n,id,dir,poses[cycle],0)):null
  const step=asked.legs==='walk'?asked:null
  const ink=drawing(id,key(asked),anchor,free,step)
  const rise=step?drop[step.f%8]:0
  if(sheet.roadCrew){
    sheet.folk=true
    ink.stamp(sheet,null,rise)
  }else{
    // Workshops can crop a body at a bench and crews aboard are smaller.
    // Composite the same foot-relative cell as the other communities.
    const data=Buffer.alloc(CELL*CELL*4)
    ink.stamp({w:CELL,h:CELL,pivot:PIVOT,dot(x,y,c){
      data.writeUInt32BE(((c<<8)|255)>>>0,4*((y+PIVOT[1])*CELL+x+PIVOT[0]))
    }},null,rise)
    placePixels(sheet,data)
  }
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
