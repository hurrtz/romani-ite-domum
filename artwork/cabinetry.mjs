import {actor,at,rivet,sheet,cues,shaft,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,ease,mix,point} from './yard.mjs'
import {plank,toolstroke,flecks} from './shopfloor.mjs'
import {bench} from './workyard.mjs'
import {chair,cask} from './trade-props.mjs'
import {layouts} from './aprons.mjs'

// Two planks. Each becomes a separate piece before the shift ends.
// Both hands and both sets of boots follow the centre of the same load.
const destinations=[layouts.joiner.planks,layouts.joiner.second]
const count=256
const firstLift=.72, placed=.867
function pair(s,n,f,t,batch,mate,item){
  const u=ease(firstLift,placed,t)
  const back=ease(placed+.006,1,t)
  const [a,b]=destinations[batch]
  const x=round(a*u)
  const h=round(mix(-11,b,u)-4*sin(Math.PI*u))
  const step=u*(1-back)
  const y=round(b*step+1+2*sin(Math.PI*step))
  const carry=t<placed+.013
  const p=round(x*(1-back))
  const more=ease(placed,.96,t)
  const reach=point([x+7,h-6],[p+12,y-17],more)
  const near=point([x-6,h-6],[p-11,y-15],more)
  const touch=5*step*step
  if(f)actor(s,n,mate,f,[p+19,y-2],{near:reach,far:[reach[0]+1,reach[1]-3],
    left:true,dip:touch,nod:1,lean:3,step:true,grips:2})
  const position=()=>{
    if(t>=placed||!f){
      const base=(!f&&t<.776)?-11:t>=placed?b:round(u*b)
      if(base>=0)s.ellipse(x,base,12,3,ink,95)
      at(s,base===-11?0:x,base,()=>item(s))
    }else at(s,x,h,()=>item(s))
  }
  if(!f){position();return}
  actor(s,n,8,f,[p-19,y+2],{near,far:[near[0]-1,near[1]-3],step:true,lean:3,dip:touch,nod:1,grips:carry?2:0},position)
}

function tap(s,{wrist,head},metal=false){
  s.fine(()=>{
    const [x,y]=head.map(v=>round(2*v))
    shaft(s,wrist.map(v=>round(2*v)),[x,y])
    s.poly([[x-5,y-3],[x-3,y-5],[x+5,y-4],[x+5,y+4],[x-4,y+4]],metal?iron:oak,ink)
    s.line(x-4,y-2,x+4,y-2,metal?steel:sun)
    s.line(x-3,y-3,x+3,y-3,metal?silver:light)
    s.line(x-4,y+3,x+4,y+3,metal?silver:wood)
    for(const i of [-3,3])s.line(x+i,y-1,x+i,y+2,metal?steel:wood)
    s.dot(x-3,y-2,shine)
  })
}

function spare(s,wooden){
  at(s,-34,3,()=>s.fine(()=>{
    s.ellipse(-1,1,24,5,0x211c33,103)
    if(wooden){
      for(const x of [-10,8])shaft(s,[x,1],[x-3,-4],wood,oak)
      s.poly([[-20,-5],[12,-5],[19,-2],[19,4],[-14,4],[-20,1]],wood,ink)
      s.poly([[-20,-5],[12,-5],[19,-2],[-14,-2]],sun,ink)
      s.line(-16,-4,10,-4,light);s.line(-12,-1,18,-1,oak)
      s.line(-10,1,2,2,sun);s.line(2,1,12,1,oak)
      s.line(-17,0,-15,2,light)
    }else{
      // Spare iron hoops, open in the middle and leaning together.
      for(let j=0;j<2;j++)for(let i=0;i<96;i++){
        const a=i/96*tau,x=round(17*cos(a)+4*j),y=round(6*sin(a)-6-4*j)
        s.line(x,y-2,x,y+1,ink)
        s.line(x,y-1,x,y,cos(a)<-.3?silver:steel)
        if(i%30<6)s.dot(x,y-1,shine)
      }
    }
  }))
}

function plane(s,x,y,t){
  at(s,x,y,()=>s.fine(()=>{
    s.poly([[-14,0],[-10,-6],[13,-6],[14,0],[11,2],[-13,2]],oak,ink)
    s.line(-11,0,12,0,light);s.line(-8,-4,11,-4,sun)
    s.line(-4,-8,2,1,ink);s.line(-3,-8,3,1,steel);s.line(-2,-8,4,0,silver)
    s.line(8,-6,9,-9,wood);s.line(9,-8,11,-8,light)
    const u=t%1
    if(u<.55){
      const q=round(u*15)
      for(let i=0;i<q+1;i++){
        const a=i/6*tau
        s.line(-8-i+round(cos(a)*2),-7-round(sin(a)*3),-10-i,-7-round(sin(a)*3),shine)
      }
    }
  }))
}

function saw(s,handle,v){
  at(s,...handle,()=>s.fine(()=>{
    // Set teeth touch the kerf, below the brass back of the saw.
    s.poly([[1,0],[34,5],[34,10],[3,12]],steel,ink)
    s.line(5,2,32,6,silver);s.line(5,3,30,7,shine)
    for(let i=0;i<10;i++){
      const x=i*3+5,y=round(11-i*.17)
      s.line(x,y,x+2,y,iron);s.line(x,y,x+1,y+2,silver)
    }
    s.poly([[-6,-4],[4,-4],[6,9],[-6,7]],oak,ink)
    s.rect(-4,-2,6,6,wood);s.line(-4,-3,2,-3,light);rivet(s,4,3)
    if(v%1<.55)flecks(s,6,[18,12],v,18,8,[light,shine,sun])
  }))
}

function joiner(s,n,f,t){
  const cut=t<.256,woodwork=t<.417
  if(woodwork){
    const lower=ease(0,.082,t)
    const x=round(-18+lower*3),y=round(-18+lower*4)
    const sweep=tau*(t-.081)/.079
    const trade=ease(.241,.272,t)
    const blade=[-12+round(sin(sweep)*4),-22+round(2*ease(.08,.256,t))]
    const edge=[round(5+3*sin(sweep)),-19]
    const onBoard=()=>plank(s,f?x:-15,f?y:-14,31)
    if(!f){onBoard();return}
    const near=point([x+4,y-2],blade,ease(.067,.098,t))
    const nearMate=point([x+31,y-2],[edge[0]+4,-19],trade)
    actor(s,n,10,f,[19+round(4*lower*(1-trade)),-1],{near:nearMate,far:point([x+28,y-3],[edge[0]-3,-19],trade),
      left:true,lean:3+sin(sweep),dip:2+sin(sweep),nod:1,grips:2},()=>{})
    const hand=point(near,[-12,-15],trade)
    actor(s,n,8,f,[-21,3],{near:hand,far:[x+3,y-3],lean:3+sin(sweep),dip:1+sin(sweep),nod:1,grips:2},()=>{
      onBoard()
      if(cut&&t>.067)saw(s,hand,Math.max(0,(t-.067)/.079))
      if(!cut){
        s.line(-3,-18,-3,-14,wood)
        plane(s,...edge,(t-.256)/.079)
      }
    })
    return
  }
  // Seat the two back rails, then the crosspiece and the brass pins.
  const stage=t<.47?0:t<.563?1:t<.653?2:3
  const y=stage<2?-25:-18
  const hit=toolstroke([-5,y],(t-.407)*10)
  const hold=round(5+(1-ease(.417,.49,t))*5)
  const fit=()=>{
    at(s,0,-11,()=>chair(s,stage))
    if(stage===0)plank(s,hold-12,-26,15)
  }
  if(!f){fit();return}
  actor(s,n,10,f,[19,0],{near:[hold+3,y+1],far:[hold,y-2],left:true,dip:stage>1?2:0,lean:2+sin(t*tau*4),nod:1})
  actor(s,n,8,f,[-20,4],{near:hit.wrist,far:[-9,y+3],lean:1+hit.down*2,dip:2*hit.down,nod:1},()=>{
    fit()
    tap(s,hit)
  })
}

function driver(end,t,side){
  const stroke=toolstroke(end,t,side)
  // Hold a short mallet close when the ring is up at shoulder height.
  const adjust=Math.max(0,-29-stroke.wrist[1])
  stroke.wrist[1]+=adjust
  stroke.head[1]+=adjust*(1-stroke.down)
  return stroke
}

function cooper(s,n,f,t){
  const bend=sin(t*tau*5)
  const hoop=t<.356?0:t<.547?1:2
  const drive=t>=.155
  const ring=ease(.155,.357,t)-ease(.357,.396,t)+ease(.396,.545,t)
  const height=round(-32+(hoop===0?14:7)*ring)
  const close=round(-33+ease(.563,.662,t)*6)
  const y=hoop<2?height:-26
  const wrist=[9,t<.15?-22:t<.55?height+1:close+2]
  const hit=driver([-5,y],(t-.163)/.094,1)
  const tool=round(-6-4*sin(t*tau*12))
  const staves=()=>{
    if(!drive){
      for(let j=0;j<9;j++){
        const a=j*2-8
        const reach=(1-ease(0,.16,t))*a
        s.line(a,-12,a+reach,-28,ink)
        s.line(a+1,-13,a+reach+1,-27,j%2?oak:sun)
        s.dot(a+reach+1,-27,light)
      }
      s.ellipse(0,-14,9,2,iron);s.line(-7,-13,6,-13,silver)
      plank(s,-17,-14,23)
      return
    }
    at(s,0,-11,()=>cask(s,hoop,t>.658))
    if(hoop<2){
      s.line(-9,height,9,height,ink);s.line(-8,height+1,8,height+1,silver)
      s.line(-7,height+2,7,height+2,iron);rivet(s,-4,height+2)
    }else if(t<.66&&f){
      s.ellipse(1,close,8,3,ink);s.ellipse(1,close,7,2,light)
      s.line(0,close-1,4,close+1,oak)
    }
  }
  if(!f){staves();return}
  // The hoop fitter taps a steel drift with a separate wooden mallet.
  const helper=drive?driver([7,y+1],(t-.116)/.094,-1):null
  actor(s,n,12,f,[20,-1],{near:helper&&hoop<2?helper.wrist:wrist,far:[8,wrist[1]],left:true,
    lean:3,dip:1-bend,nod:1},()=>{})
  actor(s,n,8,f,[-20,1],{near:drive?hit.wrist:[tool-4,-19],far:drive?[-9,y+2]:[tool+3,-19],
    lean:2+2*hit.down,dip:2*hit.down,nod:1,grips:2},()=>{
    staves()
    if(drive){
      tap(s,hit)
      if(hoop<2){
        shaft(s,[8,y-2],[8,y+1],iron,silver)
        tap(s,helper,true)
      }
    }else plane(s,tool,-19,t*12)
  })
}

function batch(s,n,f,t,wood,active){
  const k=t>=.5?1:0,u=t*2-k
  const item=wood?chair:cask
  if(f&&!k)spare(s,wood)
  bench(s,0,-10,wood?17:14,12)
  if(k){
    s.ellipse(...destinations[0],12,3,ink,95)
    at(s,...destinations[0],()=>item(s))
  }
  if(!f)return
  if(u>=firstLift)pair(s,n,active?f:0,u,k,wood?10:12,item)
  else if(wood)joiner(s,n,active?f:0,u)
  else cooper(s,n,active?f:0,u)
}
for(const [name,wood] of [['chairs',true],['casks',false]]){
  sheet(name,count,(s,n,f,t)=>batch(s,n,f,t,wood,true),(s,f,t)=>batch(s,0,f,t,wood,false))
  cues(name,count,wood?
    [['saw',.103],['saw',.182],['scrape',.276],['scrape',.355],['hammer',.477],['hammer',.577],['hammer',.677],['planks',placed]]:
    [['scrape',.042],['scrape',.125],['hoop',.182],['hoop',.229],['hoop',.276],['hoop',.323],['hoop',.37],['hoop',.417],['hoop',.464],['hoop',.511],['hammer',.605],['hammer',.699],['planks',placed]],2)
}
