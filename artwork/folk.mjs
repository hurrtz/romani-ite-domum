// A scene says what somebody does: who, which way, which pose or which pair of grips.
// This module turns that into the request for one posed body. carriers/road.mjs finds the
// body among the exported movements and dresses it (see SPEC.md).
import {readFileSync} from 'node:fs'
import {poses,resident} from './identity.mjs'
import {posture} from './posture.mjs'

const names=Object.keys(poses)
export const CELL=128,PIVOT=[64,108]
// People are made at one size and shown at five eighths of it (SPEC.md, size of people). A sheet somebody
// was put on says folk in its manifest, and the game draws all of it smaller (view/frames.gd): the people and
// what they work with. Somebody aboard something that keeps its size (a ship) is put there smaller by the art
// build: such a sheet says embed.
export {SMALL} from './scale.mjs'
import {SMALL} from './scale.mjs'

// What the movement depends on, and nothing else: the same request always gives the same key.
// Lengths are pixels of the fine grid from the foot point, x towards where the figure is heading, y down.
export function request(nation,id,dir,pose,frame,gesture){
  const state=posture(resident(nation,id),dir,pose,frame,gesture)
  const fixed=!!gesture||[poses.laden,poses.strike,poses.stir,poses.tow].includes(pose)
  const r={n:nation,id,dir,pose:gesture?(pose===poses.walk?'step':'grip'):names[pose]}
  r.legs=gesture?.boots?'boots':state.playing?'wide':state.seated?'sit':state.walk?'walk':'stand'
  if(state.walk||!fixed&&pose===poses.idle)r.f=frame
  if(fixed||pose===poses.greet)r.near=state.near.hand
  if(fixed)r.far=state.far.hand
  const drop=state.dip+(state.seated?8:0)
  if(drop)r.drop=drop
  if(fixed&&state.lean)r.lean=state.lean
  if(state.tilt)r.nod=state.tilt
  if(gesture?.side)r.side=true
  if(gesture?.playing)r.play=true
  if(gesture?.boots)r.boots=gesture.boots.map(b=>[Math.round(b[0]*4)/2,Math.round(b[1]*4)/2,Math.round((b[2]||0)*4)/4])
  return r
}
export const key=r=>JSON.stringify(r)
// The middle of the head of somebody who stands heading to the lower right, on the fine grid from the foot point.
// Builds differ, so a scene that brings something to a mouth asks here. The list is measured from the models
// before any picture is rendered: a request may depend on it.
const heads=JSON.parse(readFileSync(new URL('carriers/heads.json',import.meta.url),'utf8'))
export const head=id=>heads[id]

// A closed hand over the prop it holds, in the colours of the model's skin (lit as a surface, see SPEC.md).
export function knuckles(s,x,y,skin,near){
  const calm=c=>{
    const v=[c>>16&255,c>>8&255,c&255],top=Math.max(...v)
    return v.reduce((sum,n)=>sum<<8|Math.round(top-(top-n)*.8),0)
  }
  const [dark,mid,high]=[skin[near?2:1],skin[near?3:2],skin[near?4:3]].map(calm)
  s.rect(x-2,y-2,4,4,mid)
  s.line(x-2,y-2,x+1,y-2,high)
  s.line(x-2,y+2,x+1,y+2,dark)
}

// The picture at five eighths of its size, for a sheet that keeps its own size. Each pixel is the average of
// the part of the picture it covers, and is there when at least half of that part is.
function aboard(s,data){
  const k=1/SMALL
  const span=(lo,hi)=>{
    const list=[]
    for(let n=Math.floor(lo);n<hi;n++)list.push([n,Math.min(hi,n+1)-Math.max(lo,n)])
    return list
  }
  for(let v=Math.floor(-PIVOT[1]*SMALL);v<Math.ceil((CELL-PIVOT[1])*SMALL);v++){
    const y=v+s.pivot[1]
    if(y<0||y>=s.h)continue
    const rows=span(v*k+PIVOT[1],(v+1)*k+PIVOT[1])
    for(let u=Math.floor(-PIVOT[0]*SMALL);u<Math.ceil((CELL-PIVOT[0])*SMALL);u++){
      const x=u+s.pivot[0]
      if(x<0||x>=s.w)continue
      let r=0,g=0,b=0,cover=0
      for(const [j,h] of rows){
        if(j<0||j>=CELL)continue
        for(const [i,w] of span(u*k+PIVOT[0],(u+1)*k+PIVOT[0])){
          if(i<0||i>=CELL)continue
          const from=(j*CELL+i)*4,a=data[from+3]/255*w*h
          r+=data[from]*a;g+=data[from+1]*a;b+=data[from+2]*a;cover+=a
        }
      }
      if(cover<k*k/2)continue
      const at=(s.y+y)*s.stride+1+(s.x+x)*4
      s.data[at]=Math.round(r/cover);s.data[at+1]=Math.round(g/cover);s.data[at+2]=Math.round(b/cover);s.data[at+3]=255
    }
  }
}

// Puts a figure's cell on a sheet that draws on the fine grid, with its foot point on the sheet's pivot.
export function placePixels(s,data){
  if(s.embed)return aboard(s,data)
  s.folk=true
  for(let j=0;j<CELL;j++){
    const y=j-PIVOT[1]+s.pivot[1]
    if(y<0||y>=s.h)continue
    for(let i=0;i<CELL;i++){
      const from=(j*CELL+i)*4
      if(!data[from+3])continue
      const x=i-PIVOT[0]+s.pivot[0]
      if(x<0||x>=s.w)continue
      data.copy(s.data,(s.y+y)*s.stride+1+(s.x+x)*4,from,from+4)
    }
  }
}
