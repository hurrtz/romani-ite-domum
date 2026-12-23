import {readFileSync} from 'node:fs'
import {inflateSync} from 'node:zlib'
import {key,request,placePixels,CELL,PIVOT} from '../folk.mjs'
import {stride,drop} from './stride.mjs'
import {poses} from '../identity.mjs'
import {paint} from './costume.mjs'
import {dress,build} from './wardrobe.mjs'

// Pose keys, including both hands of a gesture, are the ones used by
// the scenes. Never substitute a similar gesture for a missing one. Every
// people moves alike, so a pose belongs to a resident and not to a people.
export const pose=r=>{const {n,...rest}=r;return key(rest)}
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
export function drawing(n,id,name,anchor,free,step,trade){
  const motion=poseFor(id,name)
  const fixed=anchor?poseFor(id,anchor):motion
  const p=step?stride(fixed,motion,build(id),step.dir,step.f%8,free,name.startsWith('carry/')):motion
  return paint(p,dress(n,id,trade),free,fixed)
}

// The nearer hand of a movement: pixels from the foot point, x to the right.
export const grips=asked=>poseFor(asked.id,pose(asked))[asked.dir%2?'L':'R'].hand

// Ordinary people and rest gestures use the same feet and hand tracks.
export function residentPose(sheet,asked,trade){
  const {n,id}=asked
  const {pose:kind,dir}=asked
  const free=kind==='walk'||kind==='idle'
  // A mule driver has the ordinary stride plus a hand on the rein.
  const cycle=kind==='step'?'walk':kind
  const anchor=asked.legs==='walk'||kind==='idle'?pose(request(n,id,dir,poses[cycle],0)):null
  const step=asked.legs==='walk'?asked:null
  const ink=drawing(n,id,pose(asked),anchor,free,step,trade)
  const rise=step?drop[step.f%8]:0
  if(sheet.roadCrew){
    sheet.folk=true
    ink.stamp(sheet,null,rise)
  }else{
    // Workshops can crop a body at a bench and crews aboard are smaller.
    // Composite the same foot-relative cell as the other communities. With
    // `limbs` only these parts are drawn: arms in front of what lies before
    // the body (handwork.mjs).
    const data=Buffer.alloc(CELL*CELL*4)
    ink.stamp({w:CELL,h:CELL,pivot:PIVOT,dot(x,y,c){
      data.writeUInt32BE(((c<<8)|255)>>>0,4*((y+PIVOT[1])*CELL+x+PIVOT[0]))
    }},sheet.limbs??null,rise)
    placePixels(sheet,data)
  }
}

// The carriers of one people under their loads: whole bodies, or only the
// hands and forearms that pass in front of what they carry.
export function porters(sheet,n,people,clips,directions,foreground,trade,at=0){
  const columns=clips.reduce((sum,[,count])=>sum+count,0)
  for(const [slot,id] of people.entries()){
    for(let d=0;d<directions.length;d++){
      let i=at+(slot*directions.length+d)*columns
      for(const [clip,count] of clips){
        const twoHands=clip==='carry'||clip==='lift'
        const behind=twoHands&&[2,3,7].includes(d)
        const wrists=twoHands&&d===6?[10,11]:[d%2?10:11]
        const anchor=clip==='carry'||clip==='haul'?[clip,d,0].join('/'):null
        const grip=clip==='carry'&&!behind?drawing(n,id,anchor,null,false,null,trade):null
        for(let f=0;f<count;f++){
          sheet.frame(i++)
          const step=anchor?{dir:d,f}:null
          const dy=step?drop[f]:0
          const name=[clip,d,f].join('/')
          if(grip){
            // A knee can pass behind the outline of a braced wrist.
            // Retain that edge on both the figure and the parcel layer.
            if(!foreground)drawing(n,id,name,anchor,false,step,trade).stamp(sheet,null,dy)
            grip.stamp(sheet,wrists,dy)
          }else{
            drawing(n,id,name,anchor,false,step,trade).stamp(sheet,foreground&&!behind?wrists:null,dy)
          }
        }
      }
    }
  }
}
