import {appendFileSync} from 'node:fs'
import {Stage,worker,grip,complexion,poses} from './stage.mjs'
import {banks as suffixes,cultures,staged} from './identity.mjs'
import {packSeparate} from './atlas.mjs'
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
  const {near,far,lean=0,dip=0,nod=0,left=false,step=false,grips=1,sit=false,aloft=false}=joints
  const [x,y]=xy.map(round),skin=complexion(nation,role)
  if(s.cast)s.cast(role,s.pivot[0]+x*s.flip,s.pivot[1]+y)
  const local=([u,v])=>[round(u-x)*(left?-1:1),round(v-y)]
  // Somebody up on their work throws no shadow on the grass behind it.
  if(!aloft)s.ellipse(x,y,9,2,0x291e34,115)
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

// `fitted` is a yard whose work reaches into the building: it is drawn once more for each house in other hands.
export function sheet(name,frames,draw,paused=null,regional=false,headroom=0,fitted=false){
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
  grounds(name,s,frames*cultures)
  if(fitted){
    // First the builders of the house, then whoever works there now, without the builders themselves.
    const pairs=suffixes.flatMap((_,n)=>suffixes.flatMap((_,who)=>who===n?[]:[[n,who]])),spots=[]
    packSeparate(i=>{
      const part=stage(1),n=staged(...pairs[i])
      Object.assign(part,{trade:s.trade,cast(){},joinery:regional||!paused?n:0})
      for(let f=0;f<frames;f++){
        part.frame(f)
        draw(part,n,f,(f-1)/(frames-2))
        spots.push(part.stands?.[f])
      }
      // The atlas counts in fine pixels.
      part.pivot=part.pivot.map(v=>2*v)
      return part
    },name+'_guests',2,pairs.map(p=>'_'+p.join('')))
    grounds(name+'_guests',{w:s.w,stands:spots},frames*pairs.length)
  }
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
  grounds('held_'+name,part,frames*banks)
}

// ALDER_STANDS=1 names what reaches the ground without a spot of its own.
const told=new Map()
if(process.env.ALDER_STANDS)process.on('exit',()=>{for(const [key,seen] of [...told].sort((a,b)=>b[1].frames.size-a[1].frames.size))console.log('no spot:',key.split(' ')[0],seen.frames.size,'frames, first',seen.line)})
function unmarked(name,s,f,runs){
  s.frame(f)
  const low=Array.from({length:s.w},(_,x)=>{
    for(let y=s.h-1;y>=0;y--)if(s.data[(s.y+y)*s.stride+1+(s.x+x)*4+3]>=204)return y
    return -1
  })
  for(const [from,till,x,y] of runs)if(y>=0)for(let c=from;c<till;c++){
    const l=low[c],near=low.slice(Math.max(0,c-6),c+7)
    if(l<2*s.pivot[1]-30||l<Math.max(...near)||Math.abs(l-y)<7)continue
    const key=name+' '+(c>>3)*4+','+(l>>2)*2
    const seen=told.get(key)??{frames:new Set(),line:['frame',f,'at',c/2-s.pivot[0],l/2-s.pivot[1],'takes',x/2-s.pivot[0],y/2-s.pivot[1]].join(' ')}
    seen.frames.add(f);told.set(key,seen)
  }
}

// Which columns of a picture stand on which spot. In a column with several
// things the nearest to the viewer counts, and a column with none belongs to
// the thing beside it: a hand, a handle, a drop. Four numbers for each stretch:
// where it begins, where it ends, and the spot itself, or -1 for its height
// where the thing lies flat.
function grounds(name,s,count){
  const kinds=new Map(),of=[]
  for(let f=0;f<count;f++){
    const spots=[...(s.stands?.[f]??[])].sort((a,b)=>b[1]-a[1]),runs=[]
    if(spots.length)for(let x=0;x<s.w;x+=2){
      let best=null,least=Infinity
      for(const spot of spots){
        const off=Math.max(0,Math.abs(x+1-spot[0])-spot[2])
        if(off<least){least=off;best=spot}
      }
      const last=runs.at(-1)
      if(last&&last[4]===best)last[1]=x+2
      else runs.push([x,x+2,best[0],best[3]?-1:best[1],best])
    }
    if(process.env.ALDER_STANDS)unmarked(name,s,f,runs)
    const key=runs.flatMap(r=>r.slice(0,4)).join(',')
    if(!kinds.has(key))kinds.set(key,kinds.size)
    of.push(kinds.get(key))
  }
  if(kinds.size===1&&kinds.has(''))throw new Error(name+' stands nowhere: mark its things with stand()')
  const lines=['','# Which columns stand on which spot, and which of these lists goes with a frame.','const GROUNDS := [']
  for(const key of kinds.keys())lines.push('\t['+key+'],')
  lines.push(']','const GROUND_OF := [')
  for(let i=0;i<of.length;i+=32)lines.push('\t'+of.slice(i,i+32).join(',')+',')
  lines.push(']','')
  appendFileSync('game/art/'+name+'_atlas.gd',lines.join('\n'))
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
