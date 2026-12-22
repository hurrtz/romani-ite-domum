import {appendFileSync} from 'node:fs'
import {Stage,worker,grip,complexion,poses} from './stage.mjs'
import {banks as suffixes,cultures,staged} from './identity.mjs'
import {kinds,sheets} from './carriers/wardrobe.mjs'

export const ink=0x342333,wood=0x6a2f2c,oak=0xa95532,sun=0xe99648,light=0xffdb86
export const iron=0x4c4557,steel=0x918894,silver=0xd6d2c3,shine=0xfff0b5
export const tau=Math.PI*2
export const {round,sin,cos}=Math
export const clamp=x=>Math.max(0,Math.min(1,x))
export function ease(a,b,t){
  const u=clamp((t-a)/(b-a))
  return u*u*(3-2*u)
}
export const mix=(a,b,t)=>a+(b-a)*t
export const point=(a,b,t)=>[mix(a[0],b[0],t),mix(a[1],b[1],t)]

// One small coordinate system per worker, object or machine part.
export function at(s,x,y,draw,flip=false){
  const pivot=s.pivot,sign=s.flip
  s.pivot=[pivot[0]+round(x)*sign,pivot[1]+round(y)]
  s.flip=flip?-sign:sign
  draw()
  s.flip=sign
  s.pivot=pivot
}

export function shaft(s,a,b,body=oak,top=light,edge=ink){
  const [x,y]=a,[u,v]=b
  const dx=Math.abs(x-u)<Math.abs(y-v)?1:0,dy=1-dx
  for(const z of [-2,-1,0,1])s.line(x+dx*z,y+dy*z,u+dx*z,v+dy*z,edge)
  s.line(x,y,u,v,body);s.line(x-dx,y-dy,u-dx,v-dy,top)
}

export function rivet(s,x,y){
  s.ellipse(x,y,1,1,ink);s.dot(x,y,steel);s.dot(x-1,y-1,silver)
}

// Draw the subject and pass the same pair of hand coordinates to the
// held prop. The nearer fingers overlap the prop on the final pass.
export function actor(s,nation,role,frame,xy,joints,held=null){
  const {near,far,lean=0,dip=0,nod=0,left=false,step=false,grips=1,sit=false}=joints
  const [x,y]=xy.map(round),skin=complexion(nation,role)
  if(s.cast)s.cast(role,s.pivot[0]+x*s.flip,s.pivot[1]+y)
  const local=([u,v])=>[round(u-x)*(left?-1:1),round(v-y)]
  s.ellipse(x,y,9,2,0x291e34,115)
  at(s,x,y,()=>worker(s,nation,role,left!==(s.flip<0)?1:0,step?poses.walk:poses.stir,frame%8,false,{
    lean:round(lean),dip:round(dip),nod:round(nod),near:local(near),far:local(far),raised:true,sit,
    playing:joints.playing,boots:joints.boots,side:true
  }))
  if(held){
    held(near,far)
    if(grips>1)grip(s,far,skin,false)
    if(grips>0)grip(s,near,skin)
  }
}

export function beam(s,x,y,w,h){
  s.rect(x,y-h,w,h,ink);s.rect(x+1,y-h+1,w-2,h-2,oak)
  s.line(x+1,y-h+1,x+1,y-2,sun)
  s.line(x+w-2,y-h+3,x+w-2,y-2,wood)
  rivet(s,x+2,y-h+3)
}

export function sheet(name,frames,draw,paused=null,regional=false,headroom=0){
  // Idle is row zero's first frame. The timing comes from the recipe.
  const stage=banks=>new Stage(128,72+headroom,16,frames*banks/16,[64,53+headroom])
  const s=stage(cultures)
  // Everybody in a yard wears what its trade wears.
  s.trade=kinds[sheets[name]]?.[0]
  const cast=Array.from({length:frames},()=>({}))
  for(let slot=0;slot<cultures;slot++)for(let f=0;f<frames;f++){
    const n=staged(slot),onStage={}
    s.cast=(id,x,y)=>{
      if(id in onStage)throw new Error(name+' has two workers in role '+id+' at '+f)
      onStage[id]=[x-64,y-53-headroom]
    }
    s.joinery=regional||!paused?n:0
    s.frame(slot*frames+f)
    draw(s,n,f,(f-1)/(frames-2))
    if(slot===0)cast[f]=onStage
    else if(JSON.stringify(onStage)!==JSON.stringify(cast[f]))throw new Error(name+' differs by community at '+f)
  }
  s.save(name,suffixes)
  footprints(name,cast)
  if(!paused)return
  // The resident can leave while the work remains. Record the same
  // frame without a crew. Separate banks only where the mechanism
  // remains attached to a different part of each building.
  const banks=regional?cultures:1
  const part=stage(banks)
  part.folk=s.folk
  for(let slot=0;slot<banks;slot++)for(let f=0;f<frames;f++){
    const n=staged(slot)
    part.joinery=n
    part.frame(slot*frames+f)
    if(f)paused(part,f,(f-1)/(frames-2),n)
    else draw(part,n,0,-1/(frames-2))
  }
  part.save('held_'+name,regional?suffixes:undefined)
}

// The same footprints serve all communities. A null means that trade is
// out of view, for example when moving through a workshop doorway.
function footprints(name,cast){
  const result=['','const CAST := {']
  const all=new Set(cast.flatMap(row=>Object.keys(row)))
  for(const id of all){
    const points=cast.map(row=>id in row?'Vector2('+row[id].join(',')+')':'null')
    result.push('\t'+id+':[')
    for(let i=0;i<points.length;i+=8)result.push('\t\t'+points.slice(i,i+8).join(',')+',')
    result.push('\t],')
    if(process.env.ALDER_STATS)console.log(name,id,points.filter(v=>v!=='null').length,'of',cast.length)
  }
  result.push('}','')
  appendFileSync('game/art/'+name+'_atlas.gd',result.join('\n'))
}

// Count only work frames. Repeated pieces in a batch share the
// choreography. Round once to the frame that actually shows contact.
export function cues(name,count,events,times=1){
  const list=[]
  let last=0
  for(let i=0;i<times;i++)for(const [id,t] of events){
    const f=round((i+t)/times*(count-2))
    if(f<=last||f>=count-2)throw Error('Overlapping or missing cue for '+name+' '+id)
    list.push('["'+id+'",'+(f/(count-2)).toFixed(8)+']')
    last=f
  }
  appendFileSync('game/art/'+name+'_atlas.gd','\nconst CUES := ['+list.join(',')+']\n')
}
