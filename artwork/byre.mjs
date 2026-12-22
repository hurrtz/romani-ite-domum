import {actor,at,ink,oak,sun,light,wood,round,sheet,sin,tau,ease} from './yard.mjs'
import {cow} from './cattle.mjs'
import {fill,curry,resting,trough} from './livestock.mjs'
import {rgba} from './source.mjs'

// A calf rests on straw behind the herd. The cattle keeper picks it up
// for the butcher after feeding and grooming the cow. It is the picture
// a porter carries, at its own size.
const pen=-45
const picture=rgba('wares/cattle.png',40,40)
function calf(s,x,y){
  s.fine(()=>{
    const u=round(2*x)-20,v=round(2*y)-20
    for(let j=0;j<40;j++)for(let i=0;i<40;i++){
      const p=4*(40*j+i)
      if(picture[p+3]>=128)s.dot(u+i,v+j,picture.readUIntBE(p,3))
    }
  })
}
function stand(s,stocked){
  at(s,pen,-3,()=>{
    s.ellipse(0,0,14,4,ink,78)
    s.ellipse(0,-1,13,3,oak);s.ellipse(-1,-1,11,2,sun)
    for(let i=0;i<9;i++)s.line(-12+3*i,-1+i%3,-9+3*i,i%2-1,i%2?light:wood)
    if(stocked)calf(s,0,-8)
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
  const ax=pen+5*take+23*turn+9*stop,ay=-15+4*take+3*turn
  actor(s,n,7,f,[x,y],{near:[ax+5,ay+2],far:[ax-3,ay+1],step:turn>0,left:turn<.45,
    lean:2+3*(1-take),dip:4*(1-take),grips:t>=.84?2:0},()=>{
    if(t>=.84)calf(s,ax,ay+4)
  })
}

const quiet=(s,n,f,t)=>scene(s,n,t*2,.4,.7,ease(.016,.26,t)-ease(.48,.73,t),true)
sheet('husbandry',224,move)
resting('cows',48,true,quiet)
