import {actor,at,cues,sheet,shaft,rivet,ink,wood,oak,sun,light,iron,steel,silver,shine,round,sin,cos,ease,mix,point,tau} from './yard.mjs'
import {coals,blend} from './fire.mjs'
import {glow,stake,tongs,hammer} from './forge.mjs'
import {layouts} from './aprons.mjs'
import {origins} from './metals.mjs'

const bench=layouts.smith
const mouths=origins.smith.map(p=>p.map((v,i)=>v-bench.at[i]))
const hits=[.256,.367,.478,.589]
const frames=304

function head(s,[x,y],heat,worked,blade){
  const c=[iron,steel,silver,shine].map((p,i)=>blend(p,glow[i+1],heat))
  s.fine(()=>{
    const a=round(2*x),b=round(2*y),w=round(5+10*worked)
    const drop=round(worked*(blade?9:5))
    s.poly([[a-w,b+drop],[a-w+1,b-5],[a-2,b-9],[a+3,b-8],
      [a+w,b-4],[a+w,b+drop],[a+2,b-1],[a-3,b-1]],c[0],ink)
    s.line(a-w+2,b-5,a-2,b-8,c[2]);s.line(a+2,b-7,a+w-1,b-4,c[1])
    s.line(a-w+1,b+drop-2,a-2,b-3,c[3]);s.line(a+1,b-4,a+w-1,b+drop-2,c[2])
    s.line(a-w+2,b-4,a-2,b-6,c[1])
    if(worked>.55){
      rivet(s,a,b-5)
      s.dot(a-1,b-5,c[3])
    }
  })
}

function chest(s,x,y,packed){
  at(s,x,y,()=>s.fine(()=>{
    s.ellipse(0,0,20,6,0x211c33,99)
    s.poly([[-17,-10],[-12,-17],[16,-17],[19,-11],[17,0],[-13,0]],wood,ink)
    s.poly([[-14,-11],[-12,-15],[14,-15],[16,-11]],ink)
    for(const d of [-1,1]){
      s.rect(d*11-2,-10,5,11,ink)
      s.line(d*11,-10,d*11,-2,silver)
    }
    s.line(-16,-11,16,-11,sun);s.line(-14,-7,15,-7,oak)
    s.line(-13,-3,15,-3,sun)
    s.rect(-3,-10,6,7,ink);s.rect(-2,-8,4,4,light)
    if(packed)for(const d of [-1,1]){
      shaft(s,[d*6,-12],[-d*8,-23],oak,sun)
      shaft(s,[-d*14,-19],[-d*3,-29],iron,silver)
    }
  }))
}

function smithy(s,n,f,t,active){
  const batch=f&&t>=.5?1:0,u=f?t*2-batch:0
  const boxes=[bench.planks,bench.second].map(([x,y])=>[x,y+10])
  const glowAt=mouths[n]
  if(active&&f)coals(s,glowAt,t,.64+.34*cos(t*tau*4),5)
  stake(s)
  const lift=ease(.018,.21,u),pack=ease(.742,.903,u)
  const returnTrip=batch?0:ease(.893,.999,u)
  const handle=ease(.605,.714,u)
  const stakeAt=[4,-17]
  const end=boxes[batch]
  const contact=hits.reduce((a,t)=>a+ease(t-.06,t,u)-ease(t+.01,t+.052,u),0)
  const finish=point(stakeAt,[end[0],end[1]-10],pack)
  finish[1]-=5*sin(Math.PI*pack)
  const work=point(glowAt,finish,lift)
  work[1]-=4*sin(Math.PI*lift)
  const heat=1-ease(.33,.664,u)
  const form=ease(.24,.57,u)
  const lock=()=>{
    if(handle>0)s.fine(()=>{
      const a=round(2*work[0]),b=round(2*work[1])
      shaft(s,[a-3,b+round(21-11*handle)],[a+2,b-2],oak,light)
    })
    head(s,work,heat,form,batch)
  }
  if(active&&f){
    // Leave room between the right-hand striker and the tool rack
    // while the smith moves from the forge to the stake.
    const fore=round(mix(-7-4*lift+(end[0]+1)*pack,-7,returnTrip))
    const y=round(3+6*pack*(1-returnTrip))
    const flip=lift<.51||returnTrip>.6
    const stretch=2*ease(.315,.82,lift)-1-2*returnTrip
    const near=[fore+round(6*stretch),y-16+2*contact+3*pack*(1-returnTrip)]
    const far=[fore+round(11*stretch),near[1]-4]
    const walking=[lift,pack,returnTrip].some(z=>z>0&&z<1)
    actor(s,n,22,f,[fore,y],{near,far,left:flip,lean:3,dip:2+3*contact+4*pack*(1-returnTrip),grips:2,step:walking},()=>{
      if(pack<1)lock()
      const tip=point([work[0]-3*stretch,work[1]-2],[fore-12,y-11],returnTrip)
      tongs(s,near,far,tip)
    })
    const front=ease(.06,.206,u)-ease(.63,.764,u)
    const feet=[round(34-14*front+13*batch*ease(.636,.805,u)),-2]
    const place=point([feet[0]-6,-17],[13,-30+8*contact],front)
    const mallet=point([feet[0]-3,-6],[13-9*contact,-42+20*contact],front)
    const fist=point(place,mallet,.38)
    actor(s,n,10,f,feet,{near:place,far:fist,grips:2,left:true,lean:2+3*contact,dip:contact*5,
      step:front>0&&front<1},()=>{
      hammer(s,place,mallet,hits.reduce((a,h)=>u>=h?u-h:a,-1))
    })
  }else if(f&&pack<1){
    head(s,stakeAt,0,form,batch)
  }
  for(const [i,p] of boxes.entries())chest(s,...p,i<batch||i===batch&&pack===1)
}
sheet('toolkits',frames,(s,n,f,t)=>smithy(s,n,f,t,true),(s,f,t)=>smithy(s,0,f,t,false))
cues('toolkits',frames,[['fire',.035],...hits.map(t=>['anvil',t]),['hammer',.707],['planks',.903]],2)
