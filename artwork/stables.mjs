import {appendFileSync} from 'node:fs'
import {actor,at,beam,ink,oak,sun,light,wood,round,sheet,sin,tau,ease,point} from './yard.mjs'
import {fill,curry,resting,trough} from './livestock.mjs'
import {mule} from './mule.mjs'

const stand=-45,rail=25,home=-16,trays=19,manger=-11
// The donkey is seen from the side here, with the same steps, halter and
// saddle as on a road to the right.
const side=8
const poses=352
// Two stops to brush the coat, 24 pictures each (2026-12-23). The rest of
// the day still runs on the clock of the 304 pictures drawn before.
const HOLD=24,STOPS=[113,128]
const clock=f=>f<=STOPS[0]?f:f<=STOPS[0]+HOLD?STOPS[0]:f<=STOPS[1]+HOLD?f-HOLD:f<=STOPS[1]+2*HOLD?STOPS[1]:f-2*HOLD
const loop=48
const snaps=[]
function rack(s){
  at(s,stand,-4,()=>{
    s.ellipse(0,0,13,3,ink,78)
    for(const x of [-10,6])beam(s,x,0,4,rail)
    s.rect(-11,-rail,23,4,ink);s.rect(-10,1-rail,21,2,oak)
    s.line(-9,1-rail,10,1-rail,sun)
  })
}
// The head goes down into the manger, eats and comes up again.
const browse=(f,n)=>16+(f<2?f:f>=n-2?Math.max(0,n-1-f):[2,3,4,5,4,3][f%6])
function drawAnimal(s,feet,gait,pos){
  let knot
  s.stand(...feet,16)
  at(s,...feet,()=>s.fine(()=>{
    knot=mule(s,side,gait,pos?[pos[0]-feet[0],pos[1]-feet[1]]:false)
  }))
  return [feet[0]+knot.ring[0],feet[1]+knot.ring[1]]
}

function cord(s,a,b,f){
  s.fine(()=>{
    let last=a.map(c=>c*2)
    for(let i=1;i<=16;i++){
      const next=point(a,b,i/16).map(c=>c*2)
      next[1]+=sin(i*Math.PI/16)*(6+sin(f*.39))
      for(let k=0;k<3;k++)s.line(last[0],last[1]+k,next[0],next[1]+k,[ink,light,wood][k])
      last=next
    }
  })
}

function scene(s,n,f){
  const t=(clock(f)-1)/302,brushing=clock(f)===clock(f+1)||f>1&&clock(f)===clock(f-1)
  const approach=ease(.115,.224,t),retreat=ease(.27,.343,t)
  const travel=ease(.76,.966,t),settle=ease(.925,1,t)
  const stride=28*travel
  const mx=round(home+4*(approach-retreat)+stride)
  const my=round(-1+6*travel-7*settle)
  const m=[mx,my]
  const lift=ease(.486,.555,t),fit=ease(.565,.643,t),rise=ease(.626,.689,t)
  const pad=[stand+round((mx-stand)*fit),round(1-lift*10+rise*(my+9))]
  if(n<0&&lift>0&&rise<1)pad.splice(0,2,...(fit<.5?[stand,1]:m))
  const near=approach-retreat
  const walk=(near>0&&near<1)||(travel>0&&travel<1)
  const gait=walk?round((stride+4*near)*.2424)%8:near>.98?browse(f-68,14):8+Math.floor(f/3)%8
  const grain=ease(.222,.259,t)-ease(.265,.362,t)
  const water=ease(.079,.111,t)-ease(.232,.343,t)
  rack(s)
  trough(s,trays,manger,grain,water)
  const ring=drawAnimal(s,m,gait,pad)
  if(travel<.064)trough(s,trays,manger,grain,water,true)
  const a=ease(.013,.052,t),b=ease(.126,.169,t),c=ease(.178,.222,t)
  const d=ease(.287,.366,t),e=.25*ease(.379,.4206,t)+.75*ease(.424,.475,t),g=ease(.635,.751,t)
  const x=round(44-10*a+10*b-13*c-33*d-32*e+8*fit+39*g+stride)
  const y=round(-4+8*a-8*b+10*c+4*d-4*e+4*g+1*travel-10*settle)
  const step=round((Math.abs(x)+y)*.38)+16
  const feet=[x,y]
  if(n===0)snaps[f]=[m,ring,side*24+gait,pad]
  if(!f||n<0)return
  if(t<.293){
    const wet=t<.17
    fill(s,n,10,f,feet,wet?[trays+5,manger-1]:[trays-5,manger-1],wet?(t-.018)/.146:(t-.169)/.129,wet,a<1||b>0&&c<1)
  }else if(t<.462){
    curry(s,n,10,step,feet,f*tau/12,true,!brushing&&(d<1||e>0),(t-.31)/.137)
  }else if(t<.688){
    // Grip the lower side and top edge of the pad. Turn as it crosses
    // the keeper so the contact ends on the cinch below the saddle.
    const dip=ease(.638,.671,t)
    const grip=[pad[0]-3+6*(1-fit),pad[1]-16+2*dip]
    const hold=[pad[0]-5+5*(1-fit),pad[1]-20+2*dip]
    actor(s,n,10,step,feet,{near:grip,far:hold,left:fit<.46,step:fit>0&&fit<1||g>0,lean:3,dip:2+4*dip,grips:2},()=>{
      if(dip>.85)s.dot(grip[0]+2,grip[1]+1,light)
    })
  }else{
    const take=ease(.685,.741,t),hand=[x-7+13*settle,y-17+3*sin(f*.52)]
    const grip=point([x+8,y-10],hand,take)
    const other=[x+7-11*take,y-14]
    actor(s,n,10,step,feet,{near:grip,far:other,left:t>.722&&settle<.5,step:walk||g<1,
      lean:1+sin(f*.38),dip:1,grips:1},()=>{
      cord(s,ring,grip,f)
      s.ellipse(grip[0],grip[1]+3,2,3,wood);s.ellipse(grip[0],grip[1]+3,1,2,light)
    })
  }
}

// While the keeper is home the saddle hangs from a rail. The halter
// remains on the animal so it can turn and crop loose oats.
function idle(s,n,f,t){
  rack(s)
  trough(s,trays,manger,.6,.7)
  const nibble=t>.3&&t<.65
  drawAnimal(s,[home,-1],nibble?browse(f-15,17):8+Math.floor(f/3)%8,[stand,1])
  trough(s,trays,manger,.6,.7,true)
}

sheet('training',poses,scene,(s,f)=>scene(s,-1,f))
resting('paddock',loop,false,idle)
const vector=a=>'Vector2('+a.join(',')+')'
const lines=snaps.map(([m,r,g,p])=>'\t['+vector(m)+','+vector(r)+','+g+','+vector(p)+'],')
appendFileSync('game/art/training_atlas.gd','\nconst STOCK := [\n'+lines.join('\n')+'\n]\n')
