import {appendFileSync} from 'node:fs'
import {actor,at,beam,ink,oak,sun,light,wood,round,sheet,sin,tau,ease,point} from './yard.mjs'
import {fill,curry,resting,trough} from './livestock.mjs'
import {mule} from './mule.mjs'

const stand=-45
const poses=304
const loop=48
const snaps=[]
function rack(s){
  at(s,stand,-4,()=>{
    s.ellipse(0,0,13,3,ink,78)
    for(const x of [-10,6])beam(s,x,0,4,15)
    s.rect(-11,-15,23,4,ink);s.rect(-10,-14,21,2,oak)
    s.line(-9,-14,10,-14,sun)
  })
}
function drawAnimal(s,feet,gait,pos){
  let knot
  at(s,...feet,()=>s.fine(()=>{
    knot=mule(s,0,gait,pos?[pos[0]-feet[0],pos[1]-feet[1]]:false)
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

function scene(s,n,f,t){
  const approach=ease(.115,.224,t),retreat=ease(.27,.343,t)
  const travel=ease(.76,.966,t),settle=ease(.925,1,t)
  const stride=28*travel
  const mx=round(-18+7*(approach-retreat)+stride)
  const my=round(-1+6*travel-7*settle)
  const m=[mx,my]
  const lift=ease(.486,.555,t),fit=ease(.565,.643,t),rise=ease(.626,.689,t)
  const pad=[stand+round((mx-stand)*fit),round(1-lift*10+rise*(my+9))]
  if(n<0&&lift>0&&rise<1)pad.splice(0,2,...(fit<.5?[stand,1]:m))
  const near=approach-retreat
  const walk=(near>0&&near<1)||(travel>0&&travel<1)
  const gait=walk?round((stride+7*near)*.51)%8:near>.98?16+round(Math.max(0,Math.min(7,(t-.218)*145))):8+Math.floor(f/3)%8
  const grain=ease(.222,.259,t)-ease(.265,.362,t)
  const water=ease(.079,.111,t)-ease(.232,.343,t)
  rack(s)
  trough(s,16,-7,grain,water)
  const ring=drawAnimal(s,m,gait,pad)
  if(travel<.064)trough(s,16,-7,grain,water,true)
  const a=ease(.013,.052,t),b=ease(.126,.169,t),c=ease(.178,.222,t)
  const d=ease(.287,.366,t),e=ease(.379,.475,t),g=ease(.635,.751,t)
  const x=round(42-10*a+10*b-14*c-32*d-28*e+3*fit+42*g+stride)
  const y=round(-4+8*a-8*b+10*c+4*d-4*e+4*g+1*travel-10*settle)
  const step=round((Math.abs(x)+y)*.38)+16
  const feet=[x,y]
  if(n===0)snaps[f]=[m,ring,gait,pad]
  if(!f||n<0)return
  if(t<.293){
    const wet=t<.17
    fill(s,n,10,f,feet,wet?[21,-8]:[11,-8],wet?(t-.018)/.146:(t-.169)/.129,wet,a<1||b>0&&c<1)
  }else if(t<.462){
    curry(s,n,10,step,feet,t*6*tau,true,d<1||e>0,(t-.31)/.137)
  }else if(t<.688){
    // Grip the lower side and top edge of the pad. Turn as it crosses
    // the keeper so the contact ends on the cinch below the saddle.
    const dip=ease(.638,.671,t)
    const grip=[pad[0]-3+6*(1-fit),pad[1]-12+5*dip]
    const hold=[pad[0]-6+1*fit,pad[1]-19+7*dip]
    actor(s,n,10,step,feet,{near:grip,far:hold,left:fit<.46,step:g>0,lean:3,dip:2+4*dip,grips:2},()=>{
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
  trough(s,16,-7,.6,.7)
  const nibble=t>.3&&t<.65
  drawAnimal(s,[-18,-1],nibble?16+Math.min(7,Math.floor((t-.3)*8/.35)):8+Math.floor(f/3)%8,[stand,1])
  trough(s,16,-7,.6,.7,true)
}

sheet('training',poses,scene,(s,f,t)=>scene(s,-1,f,t))
resting('paddock',loop,false,idle)
const vector=a=>'Vector2('+a.join(',')+')'
const lines=snaps.map(([m,r,g,p])=>'\t['+vector(m)+','+vector(r)+','+g+','+vector(p)+'],')
appendFileSync('game/art/training_atlas.gd','\nconst STOCK := [\n'+lines.join('\n')+'\n]\n')
