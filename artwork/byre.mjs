import {actor,at,ink,oak,sun,light,wood,round,sheet,sin,tau,ease} from './yard.mjs'
import {cow} from './cattle.mjs'
import {fill,curry,resting,trough} from './livestock.mjs'
import {rgba} from './source.mjs'

// A calf rests on straw behind the herd. The cattle keeper picks it up
// for the butcher after feeding and grooming the cow. It is the picture
// a porter carries, at its own size. It lies in front of the cow, whose
// feet stay where they are while it reaches into the manger.
const pen=-45,near=7,manger=16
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
  at(s,pen,near,()=>{
    s.ellipse(0,0,14,4,ink,78)
    s.ellipse(0,-1,13,3,oak);s.ellipse(-1,-1,11,2,sun)
    for(let i=0;i<9;i++)s.line(-12+3*i,-1+i%3,-9+3*i,i%2-1,i%2?light:wood)
    if(stocked)calf(s,0,-8)
  })
}

function scene(s,n,beat,grain,water,reach,stocked){
  trough(s,manger,-5,grain,water)
  s.stand(-15,0,20)
  cow(s,n,-15,0,beat,reach)
  trough(s,manger,-5,grain,water,true)
  stand(s,stocked)
}

// He stands still for 32 pictures and brushes the cow (2026-12-23). The rest
// runs on the clock of the 224 pictures drawn before.
const STOP=114,HOLD=32
const clock=f=>f<=STOP?f:f<=STOP+HOLD?STOP:f-HOLD
function move(s,n,f){
  const t=(clock(f)-1)/222,brushing=f>=STOP&&f<=STOP+HOLD
  const bend=ease(.16,.33,t)-ease(.52,.66,t)
  const drink=ease(.065,.124,t)-ease(.32,.54,t)
  const feed=ease(.226,.289,t)-ease(.4,.611,t)
  const take=ease(.84,.9,t)
  scene(s,n,Math.floor(f/2),feed,drink,bend,t<.84)
  if(!f)return
  const u=ease(.009,.051,t),v=ease(.13,.171,t),w=ease(.176,.242,t)
  const a=ease(.303,.497,t),b=ease(.517,.714,t),c=ease(.72,.805,t)
  const start=[46-7*u+7*v-12*w,-5+10*u-10*v+11*w]
  if(t<.31){
    const wet=t<.172
    fill(s,n,7,f,start,wet?[20,-6]:[11,-7],wet?(t-.018)/.146:(t-.189)/.124,wet,u<1||v>0&&w<1)
    return
  }
  const pos=[34-34*a-19*b-10*c,6+5*a-2*b+3*c]
  if(t<.796){
    curry(s,n,7,round((34-pos[0])*.25),pos,f*tau/12,true,!brushing&&(a<1||b<1||c>0),(t-.43)/.314)
    return
  }
  const turn=ease(.904,.97,t),stop=ease(.966,1,t)
  const x=pos[0]+7*turn+8*stop,y=pos[1]+turn-6*stop
  const ax=pen+5*take+23*turn+9*stop,ay=near-12+turn
  actor(s,n,7,f,[x,y],{near:[ax+5,ay+2],far:[ax-3,ay+1],step:turn>0,left:turn<.45,
    lean:2+3*(1-take),dip:4*(1-take),grips:t>=.84?2:0},()=>{
    if(t>=.84)calf(s,ax,ay+4)
  })
}

const quiet=(s,n,f,t)=>scene(s,n,f,.4,.7,ease(.33,.44,t)-ease(.82,.92,t),true)
sheet('husbandry',256,move)
resting('cows',48,true,quiet)
