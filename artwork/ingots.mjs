import {actor,at,cues,sheet,shaft,ink,iron,steel,silver,shine,round,sin,cos,ease,point,tau} from './yard.mjs'
import {coals,blend} from './fire.mjs'
import {glow,crucible,pump,trough,steam,tongs} from './forge.mjs'
import {table,flecks} from './shopfloor.mjs'
import {ore} from './ore.mjs'
import {layouts} from './aprons.mjs'
import {origins} from './metals.mjs'

const bench=layouts.foundry
const hearths=origins.foundry.map(p=>p.map((v,i)=>v-bench.at[i]))
const frames=240

function mould(s,filled){
  table(s,2,-11,11,11)
  s.fine(()=>{
    s.poly([[-17,-25],[-14,-36],[18,-36],[23,-25],[23,-21],[-16,-21]],iron,ink)
    s.line(-15,-25,19,-25,steel);s.line(-14,-24,2,-24,silver)
    s.poly([[-13,-28],[-11,-34],[16,-34],[20,-28]],ink)
    for(let i=0;i<30*filled;i++){
      s.line(i-11,-29,i-10,-33,glow[1+i%3]);s.dot(i-10,-32,glow[4])
    }
  })
}

function ingot(s,[x,y],heat){
  const c=[iron,steel,silver,shine].map((p,i)=>blend(p,glow[i+1],heat))
  s.fine(()=>{
    const a=round(2*x),b=round(2*y)
    s.poly([[a-14,b],[a-11,b-9],[a+9,b-9],[a+14,b],[a+12,b+3],[a-12,b+3]],c[0],ink)
    s.poly([[a-13,b-1],[a-10,b-8],[a+8,b-8],[a+11,b-1]],c[1])
    s.line(a-12,b-3,a+9,b-3,c[2]);s.line(a-9,b-6,a+9,b-6,c[2])
    s.line(a-10,b-7,a+2,b-7,c[3]);s.line(a-11,b+1,a+5,b+1,c[1])
    s.line(a+2,b-2,a+3,b-6,c[0])
  })
}

function furnace(s,n,f,t,active){
  const hole=hearths[n]
  const stoke=ease(.02,.17,t)-ease(.374,.518,t)
  const pour=ease(.451,.597,t)
  const free=ease(.585,.675,t)
  const plunge=ease(.7,.82,t)
  const sink=ease(.865,.965,t)
  const light=active&&f
  const squeeze=(ease(0,.53,t)*7+ease(.53,1,t)*2)/12
  pump(s,n,light?f:0,squeeze,hole)
  if(light)coals(s,hole,t,.38+.34*stoke+.25*sin(squeeze*tau*12),8)
  const cast=t>=.604
  mould(s,cast?0:pour)
  trough(s)
  table(s,33,8,9,3)
  if(!f)return
  const cooling=point(bench.pour,bench.sizzle,plunge)
  const shape=point(cooling,bench.anvil,sink)
  shape[1]-=10*sin(plunge*Math.PI)+7*sin(sink*Math.PI)
  const glowbar=1-ease(.715,.85,t)
  if(!active){
    if(cast)ingot(s,t<.82?bench.pour:t<.94?bench.sizzle:bench.anvil,0)
    if(t<.161)ore(s,[0,-14],1.2)
    return
  }
  const trip=ease(.029,.149,t)
  const lift=ease(.307,.447,t)
  const turn=ease(.31,.433,t)-ease(.595,.725,t)
  const along=round(14-20*trip+11*lift+12*free+18*plunge+9*sink-29*turn)
  const height=round(4-5*trip+6*lift-3*plunge+4*sink)
  const feet=[along,height]
  const lean=1.5+3*(trip-lift)+3*sink
  const walking=[trip,lift,free,plunge,sink].some(a=>a>0&&a<1)
  const tilt=ease(.435,.526,t)-ease(.555,.637,t)
  const palm=[along-6+12*turn,round(height-16-4*lift+3*free+4*plunge+5*sink)]
  const grip=[along-11+22*turn,round(palm[1]-3+6*tilt)]
  const thumb=[palm[0]+1,palm[1]+1]
  const scoop=point([0,-14],hole,trip)
  const bowl=point(hole,[-10+8*pour,-26],lift)
  bowl[1]-=4*sin(lift*Math.PI)
  const tap=point(bowl,shape,free)
  const reach=point(scoop,tap,ease(.17,.24,t))
  const dip=2+2*(trip-lift)+3*plunge+2*sink
  actor(s,n,22,f,feet,{near:thumb,far:grip,left:turn<.5,grips:2,lean,dip,nod:1,step:walking||turn>0&&turn<1},()=>{
    if(t<.15)ore(s,scoop,1.3)
    if(t>.137&&t<.26)flecks(s,14,hole,t*10,8,15,glow)
    if(t>.255&&free<.97){
      const lip=crucible(s,...bowl,.935*tilt)
      if(tilt>.29){
        const pourAt=[round(-4+11*pour),-16]
        for(let z of [-1,0,1])s.line(lip[0]+z,lip[1],pourAt[0]+z,pourAt[1],glow[z===0?4:2])
        flecks(s,9,pourAt,t*19,8,5,glow)
      }
    }
    if(cast)ingot(s,shape,glowbar)
    tongs(s,thumb,grip,[reach[0]+(cast?4:3-9*turn),reach[1]-1])
    steam(s,t-.796)
  })
}

sheet('ironbars',frames,(s,n,f,t)=>furnace(s,n,f,t,true),(s,f,t,n)=>furnace(s,n,f,t,false),true)
cues('ironbars',frames,[['fire',.15],['fire',.29],['pour',.488],['sizzle',.79],['anvil',.96]])
