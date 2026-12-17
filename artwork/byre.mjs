import {actor,at,beam,ink,oak,sun,light,shine,wood,round,sheet,sin,tau,ease} from './yard.mjs'
import {cow} from './cattle.mjs'
import {flax,fill,curry,resting,trough} from './livestock.mjs'
import {roll} from './trade-props.mjs'

// A spare hide dries on a low rail behind the herd. The cattle keeper
// unties that hide for the tannery after feeding and grooming the cow.
const rail=-45
function leather(s,x,y){
  roll(s,x,y,flax,true)
  for(const a of [-3,4])s.line(x+a,y-3,x+a,y+3,wood)
  s.line(x+3,y-3,x+3,y+1,light)
  s.ellipse(x,-1+y,1,2,0xb46238)
}
function stand(s,stocked){
  at(s,rail,-3,()=>{
    s.ellipse(0,0,14,3,ink,78)
    for(const dx of [-10,7])beam(s,dx,0,4,17)
    s.rect(-12,-14,25,4,ink);s.rect(-11,-13,23,2,oak)
    s.line(-10,-13,11,-13,sun)
    if(stocked)leather(s,0,-12)
  })
}

function scene(s,n,t,grain,water,reach,stocked){
  stand(s,stocked)
  trough(s,11,-1,grain,water)
  const x=-14-5*(1-reach)
  cow(s,n,x,0,t,reach,reach)
  trough(s,11,-1,grain,water,true)
}

function move(s,n,f,t){
  const bend=ease(.16,.33,t)-ease(.46,.61,t)
  const drink=ease(.065,.124,t)-ease(.32,.54,t)
  const feed=ease(.226,.289,t)-ease(.4,.611,t)
  const take=ease(.84,.9,t)
  scene(s,n,t*5.5,feed,drink,bend,t<.84)
  if(!f)return
  const u=ease(.009,.051,t),v=ease(.13,.171,t),w=ease(.176,.242,t)
  const a=ease(.303,.497,t),b=ease(.517,.714,t),c=ease(.72,.805,t)
  const start=[43-8*u+8*v-14*w,-5+10*u-10*v+11*w]
  if(t<.31){
    const wet=t<.172
    fill(s,n,7,f,start,wet?[15,-2]:[6,-3],wet?(t-.018)/.146:(t-.189)/.124,wet,u<1||v>0&&w<1)
    return
  }
  const pos=[29-31*a-19*b-10*c,6+5*a-2*b-4*c]
  if(t<.796){
    curry(s,n,7,round((29-pos[0])*.25),pos,t*7*tau,true,a<1||b<1||c>0,(t-.43)/.314)
    return
  }
  const turn=ease(.904,.97,t),stop=ease(.966,1,t)
  const x=pos[0]+7*turn+8*stop,y=pos[1]+4*turn-6*stop
  const ax=rail+5*take+23*turn+9*stop,ay=-15+4*take+3*turn
  actor(s,n,7,f,[x,y],{near:[ax+5,ay+2],far:[ax-3,ay+1],step:turn>0,left:turn<.45,
    lean:2+3*(1-take),dip:4*(1-take),grips:t>=.84?2:0},()=>{
    if(t>=.84)leather(s,ax,ay)
  })
}

const quiet=(s,n,f,t)=>scene(s,n,t*2,.4,.7,ease(.016,.26,t)-ease(.48,.73,t),true)
sheet('husbandry',224,move)
resting('cows',48,4,quiet)
