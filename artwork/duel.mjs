// Two soldiers fight it out as in Settlers II: one strikes, the other wards the blow off or is hit. Every movement
// (melee.mjs) is a clip of its own length, and a stroke and its answer meet at the same moment of both.
import {appendFileSync} from 'node:fs'
import {Worker,isMainThread,parentPort,workerData} from 'node:worker_threads'
import {Stage} from './stage.mjs'
import {packSeparate} from './atlas.mjs'
import {banks} from './identity.mjs'
import {fencer,moves,motion,rig,tip,astray,FPS,HIT,GAP,MEET,SWAY,roles} from './melee.mjs'

const names=Object.keys(moves)
// A clip that goes round does not show its first picture twice.
const counts=names.map(name=>Math.round(moves[name].time*(moves[name].rate??FPS))+(moves[name].loop?0:1))
const starts=counts.map((_,i)=>counts.slice(0,i).reduce((a,b)=>a+b,0)),total=starts.at(-1)+counts.at(-1)

function blank(){
  const stage=new Stage(108,72,total,roles.length*2,[54,58])
  stage.folk=true
  return stage
}
// One sheet per shore: its people, shields and blades.
function team(slot){
  const stage=blank()
  for(const [row,role] of roles.entries())for(let dir=0;dir<2;dir++)
    for(const [k,name] of names.entries())for(let f=0;f<counts[k];f++){
      stage.frame((row*2+dir)*total+starts[k]+f)
      stage.fine(()=>fencer(stage,slot,role,name,f/(moves[name].rate??FPS),dir))
    }
  return stage.data
}
// The boots stay where they stand and every blade arrives at the shield of the other one.
if(process.env.ALDER_CHECK_FRAMES&&isMainThread)for(const role of roles)for(let n=0;n<banks.length;n++){
  for(const [k,name] of names.entries())if(name!=='fall')for(let f=0;f<counts[k];f++){
    const off=astray(rig(role,motion(name,n)(f/(moves[name].rate??FPS))))
    if(off>.5)throw Error('A boot slides '+off.toFixed(1)+' in '+name+' '+f+' of '+role+' of people '+n)
  }
  for(const name of ['cut','thrust','sweep']){
    const at=tip(rig(role,motion(name,n)(HIT)),n)[0]
    if(at<MEET-1||at>MEET+12)throw Error('The '+name+' of '+role+' of people '+n+' ends at '+at.toFixed(1))
  }
}
// Each shore is drawn on a thread of its own.
if(!isMainThread){
  const {buffer}=team(workerData)
  parentPort.postMessage(buffer,[buffer])
}else{
const drawn=await Promise.all(banks.map((_,slot)=>new Promise((done,fail)=>
  new Worker(new URL(import.meta.url),{workerData:slot}).on('message',done).on('error',fail))))
packSeparate(slot=>{
  const stage=blank()
  stage.data=Buffer.from(drawn[slot])
  // The atlas counts in fine pixels.
  stage.pivot=stage.pivot.map(n=>2*n)
  return stage
},'duel',2,[...banks])
const table=(name,list)=>'const '+name+' := {'+names.map((n,i)=>'"'+n+'":'+list[i]).join(',')+'}\n'
appendFileSync('game/art/duel_atlas.gd','\n# Clips: the first picture, how many there are and how many of them to a second.\n'+
  table('START',starts)+table('COUNT',counts)+table('RATE',names.map(n=>moves[n].rate??FPS))+
  '# When a stroke lands, in seconds, how far apart two fencers stand, how far from the one who strikes it lands and\n'+
  '# how much ground a push with the shield gains, in pixels.\n'+
  'const HIT := '+HIT+'\nconst GAP := '+GAP+'.0\nconst MEET := '+MEET+'.0\nconst PUSH := '+SWAY+'.0\n')
}
