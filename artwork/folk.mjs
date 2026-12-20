// The people of the game are posed 3D models, rendered ahead of time (see SPEC.md).
// A generator still says what somebody does: who, which way, which pose or which pair of grips.
// This module turns that into the request for one picture and finds the picture in the library under artwork/folk/.
import {appendFileSync,readFileSync,existsSync} from 'node:fs'
import {createHash} from 'node:crypto'
import {poses,resident,lineages} from './identity.mjs'
import {posture} from './posture.mjs'
import {rgba} from './source.mjs'

const names=Object.keys(poses)
export const CELL=128,PIVOT=[64,108],COLUMNS=8,PER_SHEET=64
// People are made at one size and shown at three quarters of it (SPEC.md, size of people). A sheet somebody
// was put on says folk in its manifest, and the game draws all of it smaller (view/frames.gd): the people and
// what they work with. Somebody aboard something that keeps its size (a ship) is put there smaller by the art
// build: such a sheet says embed.
export {SMALL} from './scale.mjs'
import {SMALL} from './scale.mjs'

// What the picture depends on, and nothing else: the same request always gives the same key.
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
const short=text=>createHash('sha1').update(text).digest('base64url').slice(0,11)

const books=new Map(),sheets=new Map()
function book(r){
  const name=lineages[r.n].file+'/'+String(r.id).padStart(2,'0')
  if(!books.has(name)){
    const file=new URL('folk/'+name+'.json',import.meta.url)
    books.set(name,existsSync(file)?JSON.parse(readFileSync(file,'utf8')):{})
  }
  return [name,books.get(name)]
}
function sheet(name,n){
  const file='folk/'+name+'/'+String(n).padStart(3,'0')+'.png'
  if(!sheets.has(file)){
    if(sheets.size>=48)sheets.delete(sheets.keys().next().value)
    sheets.set(file,rgba(file,CELL*COLUMNS,CELL*PER_SHEET/COLUMNS))
  }
  return sheets.get(file)
}

// → the entry of the library for a request: [cell, near hand x, y, far hand x, y, head x, y], hands and head in
// pixels of the fine grid from the foot point as they are seen (x to the right).
export function find(r){
  const text=key(r),[name,index]=book(r)
  const entry=index[short(text)]
  // ALDER_FOLK_WANTED=<file> lists the requests the library cannot answer (ALDER_FOLK_EVERY: all of them)
  // and lets the art build go on with a figure drawn by code in their place.
  if(process.env.ALDER_FOLK_WANTED&&(!entry||process.env.ALDER_FOLK_EVERY))appendFileSync(process.env.ALDER_FOLK_WANTED,text+'\n')
  if(!entry){
    if(process.env.ALDER_FOLK_WANTED)return null
    throw new Error('No picture of '+text+' in artwork/folk. Render the missing figures: see artwork/SPEC.md, people.')
  }
  return [name,entry]
}

// Where the picture shows the near hand of a plain pose, in world units from the feet: [x, y], x to the right.
export function palm(nation,id,dir,pose,frame){
  const [,entry]=find(request(nation,id,dir,pose,frame,null))??[null,[0,0,0]]
  return [entry[1]/2,entry[2]/2]
}

// The middle of the head of somebody who stands heading to the lower right, on the fine grid from the foot point.
// Builds differ, so a scene that brings something to a mouth asks here. The list is measured from the models
// before any picture is rendered: a request may depend on it.
const heads=JSON.parse(readFileSync(new URL('folk/heads.json',import.meta.url),'utf8'))
export const head=(nation,id)=>heads[nation][id]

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

// The picture at three quarters of its size, for a sheet that keeps its own size. Each pixel is the average of
// the part of the picture it covers, and is there when at least half of that part is.
function aboard(s,data,left,top,wide){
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
          const from=((top+j)*wide+left+i)*4,a=data[from+3]/255*w*h
          r+=data[from]*a;g+=data[from+1]*a;b+=data[from+2]*a;cover+=a
        }
      }
      if(cover<k*k/2)continue
      const at=(s.y+y)*s.stride+1+(s.x+x)*4
      s.data[at]=Math.round(r/cover);s.data[at+1]=Math.round(g/cover);s.data[at+2]=Math.round(b/cover);s.data[at+3]=255
    }
  }
}

// Puts the picture on a sheet that draws on the fine grid, with its foot point on the sheet's pivot.
export function place(s,name,entry){
  const data=sheet(name,Math.floor(entry[0]/PER_SHEET)),cell=entry[0]%PER_SHEET
  const left=cell%COLUMNS*CELL,top=Math.floor(cell/COLUMNS)*CELL,wide=CELL*COLUMNS
  placePixels(s,data,left,top,wide)
}

export function placePixels(s,data,left=0,top=0,wide=CELL){
  if(s.embed)return aboard(s,data,left,top,wide)
  s.folk=true
  for(let j=0;j<CELL;j++){
    const y=j-PIVOT[1]+s.pivot[1]
    if(y<0||y>=s.h)continue
    for(let i=0;i<CELL;i++){
      const from=((top+j)*wide+left+i)*4
      if(!data[from+3])continue
      const x=i-PIVOT[0]+s.pivot[0]
      if(x<0||x>=s.w)continue
      data.copy(s.data,(s.y+y)*s.stride+1+(s.x+x)*4,from,from+4)
    }
  }
}
