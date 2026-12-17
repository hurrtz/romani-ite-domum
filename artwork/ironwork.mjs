import {actor,at,cues,sheet,shaft,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,ease,point} from './yard.mjs'
import {table} from './shopfloor.mjs'
import {pane} from './trade-props.mjs'
import {coals,hot,blend} from './fire.mjs'
import {origins} from './metals.mjs'
import {layouts} from './aprons.mjs'

const bench=layouts.glassworks
const hotEnds=origins.glassworks.map(p=>p.map((v,i)=>v-bench.at[i]))
const cool=[0x20617b,0x28a8b8,0x6cebe1,0xf2ffff]
const frames=384
const stops=[bench.crystal,bench.second,bench.third].map(([x,y])=>[x,y+8])

function glass(s,[x,y],size,heat,spread,q){
  const c=hot.map((v,i)=>blend(v,cool[i],1-heat))
  s.fine(()=>{
    const a=round(2*x),b=round(2*y)
    const w=round(4+11*size+4*spread),h=round(4+9*size-spread*8)
    for(let i=-w;i<=w;i++){
      const z=round(h*Math.sqrt(1-(i/w)**2))
      const y=b+round(i*.21*spread)
      s.line(a+i,y-z-1,a+i,y+z+1,ink)
      if(!z)continue
      s.line(a+i,y-z,a+i,y+z,c[0])
      s.line(a+i,y-z,a+i,y+round(z*.61),c[1])
      s.line(a+i,y-z+1,a+i,y-round(z*.052),c[2])
      if(i<-2&&i>-w+4)s.dot(a+i,y-z+2,c[3])
    }
    const u=round(cos(q)*w*.73)
    s.line(a+u,b-2,a+u+1,b-5,c[3])
  })
}

function rack(s){
  for(const [x,y] of stops){
    shaft(s,[x-9,y-4],[x+10,y+2],wood,sun)
    shaft(s,[x-6,y-3],[x-8,y-11],oak,light)
    shaft(s,[x+7,y+1],[x+9,y-7],oak,sun)
  }
}

function scene(s,n,f,t,active){
  const batch=f?Math.min(2,Math.floor(t*3)):0
  const u=f?t*3-batch:0
  const q=tau*(u*4+batch)
  const hearth=hotEnds[n],delivery=stops[batch]
  const gather=ease(.024,.237,u)
  const land=ease(.43,.58,u)
  const press=ease(.55,.693,u)
  const lift=ease(.704,.873,u)
  const leave=batch<2?ease(.862,1,u):0
  const piece=point(hearth,[0,-24+9*land],gather)
  piece[1]+=(1-land)*sin(q)
  const size=ease(.09,.431,u)
  const heat=1-ease(.38,.702,u)
  const where=point([0,-11],delivery,lift)
  where[1]-=5*sin(lift*Math.PI)
  if(active&&f)coals(s,hearth,t,.75+.2*sin(q),6)
  table(s,0,-10,13,12)
  rack(s)
  for(let i=0;i<batch;i++)at(s,...stops[i],()=>pane(s))
  if(!f)return
  if(!active){
    if(u<.06)return
    if(u<.69)glass(s,[0,-15],size,0,press,0)
    else at(s,...(u<.795?[0,-11]:delivery),()=>pane(s))
    return
  }
  // The mouth of the pipe starts inside this shore's real firebox.
  // Keep the worker's hands on that line as the gather expands.
  const step=ease(0,.229,u)-ease(.75,.992,u)
  const x=round(-43+20*step)
  const pressDown=ease(.48,.62,u)-ease(.71,.796,u)
  const lip=[x+5,-22+5*pressDown]
  const end=point([piece[0]-3,piece[1]],[x+16,-13],ease(.446,.58,u))
  const hand=point(lip,end,8/Math.max(11,end[0]-lip[0]))
  const far=point(lip,end,11/Math.max(11,end[0]-lip[0]))
  actor(s,n,22,f,[x,4],{near:hand,far,lean:2+pressDown,dip:1+3*pressDown,
    nod:1,step:step>0&&step<1,grips:2},()=>{
    s.fine(()=>shaft(s,lip.map(v=>round(2*v)),end.map(v=>round(2*v)),iron,silver))
    if(u>=.039&&u<.69)glass(s,piece,size,heat,press,q)
  })
  const reach=ease(.183,.432,u)
  const move=lift-leave
  const z=round(30-13*(reach-leave)+(delivery[0]-4)*move)
  const height=round(2+5*move)
  const nick=ease(.501,.598,u)-ease(.61,.676,u)
  const grip=[z-9,height-20+4*nick+4*move]
  const fingertip=[z-12,grip[1]+2]
  actor(s,n,9,f,[z,height],{near:grip,far:fingertip,lean:3,dip:1+2*nick+4*move,
    nod:1,left:true,grips:2,step:reach>0&&reach<1||move>0&&move<1},()=>{
    if(u<.69){
      const edge=point([16,-18],[7-9*nick,piece[1]-1],reach)
      shaft(s,grip,edge,iron,silver)
      s.line(edge[0]-2,edge[1],edge[0]+1,edge[1],shine)
    }else at(s,...where,()=>pane(s))
  })
}
sheet('molten',frames,(s,n,f,t)=>scene(s,n,f,t,true),(s,f,t)=>scene(s,0,f,t,false))
cues('molten',frames,[['fire',.04],['breath',.26],['scrape',.594],['crystal',.873]],3)
