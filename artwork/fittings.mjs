import {stake,trough,pump,strap,steam,hammer} from './forge.mjs'
import {actor,cues,at,rivet,sheet,shaft,ink,wood,oak,sun,light,iron,steel,shine,tau,round,sin,cos,ease,mix,point} from './yard.mjs'
import {openings} from './woodtrades.mjs'
import {layouts} from './aprons.mjs'
import {coals} from './fire.mjs'

const bench=layouts.fitter
const mouths=openings.map(p=>p.map((v,i)=>v-bench.at[i]))
const waves=[.306,.437,.568]
const frames=256

function scene(s,n,f,t,active){
  const hole=mouths[n]
  const batch=Math.min(2,Math.floor(t*3))
  const u=t*3-batch
  if(active&&f)coals(s,hole,t,.73+.27*cos(u*8*Math.PI),6)
  pump(s,n,active?f:0,t,hole)
  stake(s);trough(s)
  at(s,31,9,()=>s.fine(()=>{
    s.ellipse(0,6,24,5,0x211c33,122)
    s.poly([[-22,-4],[17,-4],[21,0],[21,6],[-18,6],[-22,2]],wood,ink)
    s.poly([[-22,-6],[17,-6],[21,0],[-18,0]],oak,ink)
    s.line(-18,-5,15,-5,sun);s.line(-17,1,20,1,light)
    for(const x of [-14,16]){
      s.rect(x-2,0,5,7,ink);s.line(x,1,x,5,steel);s.dot(x-1,2,shine)
    }
  }))
  if(!f)return
  const stack=i=>[33-i*2,9-i*3]
  for(let i=0;i<batch;i++)strap(s,stack(i))
  const pull=ease(.038,.238,u),dip=ease(.575,.685,u),set=ease(.71,.81,u)
  const back=batch===2?0:ease(.803,1,u)
  const formed=ease(.29,.57,u)
  const strike=waves.reduce((a,h)=>a+ease(h-.067,h,u)-ease(h+.008,h+.065,u),0)
  const quench=point(bench.anvil,bench.sizzle,dip)
  const plate=point(point(hole,quench,pull),stack(batch),set)
  plate[1]-=3*sin(Math.PI*pull)+4*sin(Math.PI*dip)+6*sin(Math.PI*set)
  const heat=1-.33*formed-.67*ease(.646,.717,u)
  if(!active){
    const place=u<.238?bench.anvil:u<.6?plate:u<.75?bench.sizzle:stack(batch)
    strap(s,place,0,formed)
    return
  }
  const along=round(mix(3+17*pull+15*dip+9*set,3,back))
  const foot=[along,round(mix(-1+6*pull-3*dip+5*set,-1,back))]
  const force=ease(.185,.265,u)-ease(.573,.632,u)
  const target=[along-9,foot[1]-16+2*set*(1-back)]
  const hold=point(target,[plate[0]+7,plate[1]-2],.54*(1-back))
  const fist=point([along-4,foot[1]-14],[11,-25+6*strike],force)
  const head=point([along-5,foot[1]-5],[3+round((1-strike)*6),-34+14*strike],force)
  const moving=(pull>0&&pull<1)||(dip>0&&dip<1)||(set>0&&set<1)||(back>0&&back<1)
  actor(s,n,22,f,foot,{near:fist,far:hold,left:true,grips:2,lean:2+3*strike,dip:1+2*strike+5*set*(1-back),nod:1,step:moving},()=>{
    strap(s,plate,heat,formed)
    const tips=point([plate[0]+2,plate[1]-1.5],[along-16,foot[1]-13],back)
    s.fine(()=>{
      const u=hold.map(v=>round(2*v)),v=tips.map(x=>round(2*x))
      for(const d of [-1,1])shaft(s,[u[0],u[1]+2*d],[v[0],v[1]-d],iron,steel)
      rivet(s,round((u[0]+v[0])/2),round((u[1]+v[1])/2))
    })
    steam(s,u-.664)
    hammer(s,fist,head,force>.7?waves.reduce((a,h)=>u>=h?u-h:a,-1):-1)
  })
}

sheet('fittings',frames,(s,n,f,t)=>scene(s,n,f,t,true),(s,f,t)=>scene(s,0,f,t,false))
cues('fittings',frames,[['fire',.04],...waves.map(t=>['anvil',t]),['sizzle',.664],['coins',.81]],3)
