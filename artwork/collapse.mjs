// The people of a fallen town run until they drop (exhausted.mjs), each of them in the clothes they walked in (dress.mjs).
import {appendFileSync} from 'node:fs'
import {Worker,isMainThread,parentPort,workerData} from 'node:worker_threads'
import {Stage} from './stage.mjs'
import {packSeparate} from './atlas.mjs'
import {banks} from './identity.mjs'
import {reseed} from './pixels.mjs'
import {joints,drawn,shadow} from './falling.mjs'
import {fitted} from './exhausted.mjs'
import {dressed,dress} from './carriers/wardrobe.mjs'
import {paint} from './carriers/costume.mjs'
import {snowed} from './snow.mjs'

const FPS=8,TIME=1.75,COUNT=Math.round(TIME*FPS)+1

// Everybody who may have to flee: the residents in their own clothes, helpers and watch among them, then all who wear
// the dress of a trade.
const PLAIN=21
const wearers=[...Array.from({length:PLAIN},(_,id)=>[undefined,id]),...dressed]
function figure(s,n,[trade,id],t,dir){
  const k=fitted(id,t),m=dir?-1:1,own=s.pivot,flip=s.flip,cx=Math.round(k.hips[0])*m
  s.flip=1
  shadow(s,joints(id,k).p,m)
  const body=paint(drawn(id,k,!!dir,-cx),dress(n,id,trade))
  s.pivot=[own[0]+cx,own[1]]
  body.stamp(s,null)
  s.pivot=own
  s.flip=flip
}

// Only the parts that are down may touch the ground, and nothing goes below it.
if(process.env.ALDER_CHECK_FRAMES&&isMainThread)for(const id of [0,3,11,17,23])for(let f=0;f<COUNT;f++){
  const k=fitted(id,f/FPS),{p}=joints(id,k)
  for(const side of ['L','R']){
    const q=p[side],miss=Math.hypot(...q.ankle.map((v,i)=>v-k.legs[side].ankle[i]))
    if(miss>1.5)throw Error('Leg of '+id+' is too short in frame '+f+' by '+miss.toFixed(1))
    for(const [name,least] of [['hip',2],['knee',1.5],['ankle',3],['sh',2],['el',1.2],['hand',1.5]])
      if(q[name][1]<least)throw Error('The '+name+' '+side+' of '+id+' is in the ground in frame '+f+': '+q[name].map(v=>v.toFixed(1)))
  }
  if(p.headC[1]<4)throw Error('The head of '+id+' is in the ground in frame '+f+': '+p.headC)
}

// One picture more than the clip has: the snow on somebody who lies there.
const columns=COUNT+1
function blank(){
  const stage=new Stage(108,72,columns,wearers.length*2,[54,58])
  stage.folk=true
  return stage
}
function people(n,only){
  const stage=blank()
  for(const [row,who] of wearers.entries())for(let dir=0;dir<2;dir++)for(let f=0;f<columns;f++){
    if(only&&!only.includes(row))continue
    stage.frame((row*2+dir)*columns+f)
    if(f<COUNT)stage.fine(()=>figure(stage,n,who,f/FPS,dir))
    else stage.fine(()=>{reseed(2311+n*97+row);snowed(stage,()=>figure(stage,n,who,TIME,dir))})
  }
  return stage
}
if(!isMainThread){
  const {buffer}=people(workerData).data
  parentPort.postMessage(buffer,[buffer])
}else if(process.argv[2]==='study'){
  // node artwork/collapse.mjs study <file> <people> rows...: a few of them, untrimmed, to look at.
  const [,,,file,n,...only]=process.argv
  const stage=blank(),chosen=only.map(Number),made=people(+n,chosen)
  const {Sheet}=await import('./pixels.mjs')
  const out=new Sheet(stage.w,stage.h,columns,chosen.length*2,[0,0])
  for(const [i,row] of chosen.entries())for(let dir=0;dir<2;dir++)for(let y=0;y<stage.h;y++){
    const from=((row*2+dir)*stage.h+y)*made.stride+1
    made.data.copy(out.data,((i*2+dir)*stage.h+y)*out.stride+1,from,from+out.stride-1)
  }
  const {relative}=await import('node:path')
  out.save(relative('game/art',file).replace(/\.png$/,''))
}else{
  const made=await Promise.all(banks.map((_,n)=>new Promise((done,fail)=>
    new Worker(new URL(import.meta.url),{workerData:n}).on('message',done).on('error',fail))))
  packSeparate(n=>{
    const stage=blank()
    stage.data=Buffer.from(made[n])
    // The atlas counts in fine pixels.
    stage.pivot=stage.pivot.map(v=>2*v)
    return stage
  },'collapse',2,[...banks])
  appendFileSync('game/art/collapse_atlas.gd','\n# The clip and its speed, then the snow on whoever lies there. After PLAIN residents in their own clothes come the\n'+
    '# dresses of the trades (dress.gd).\nconst COUNT := '+COUNT+'\nconst RATE := '+FPS+'\nconst PLAIN := '+PLAIN+'\n')
}
