import {actor,at,cues,sheet,shaft,rivet,ink,wood,oak,sun,light,iron,steel,silver,shine,round,sin,cos,ease,mix,point,tau} from './yard.mjs'
import {table,flecks} from './shopfloor.mjs'
import {layouts} from './aprons.mjs'
import {origins} from './metals.mjs'
import {creel,ore,pile} from './ore.mjs'

const bench=layouts.mine
const chambers=origins.mine.map(p=>p.map((v,i)=>v-bench.at[i]))
const frames=320
const hits=[.505,.612,.719]

function hoist(s,n,u,raw,vein){
  const [x,y]=chambers[n]
  const rise=ease(.01,.265,u)-ease(.77,.947,u)
  const tip=ease(.236,.326,u)-ease(.405,.544,u)
  const top=Math.max(-36,y-14)
  const lift=mix(y+9,top,rise)
  const q=tip*1.6
  const p=(a,b)=>[round(2*x+a*cos(q)-b*sin(q)),round(2*lift+a*sin(q)+b*cos(q))]
  s.fine(()=>{
    // Splice the moving cord to the exposed end of the winding rope.
    // The hoist can pivot at the lip of the chute, but its load
    // remains directly under the pulley until the skip tips over.
    const pin=p(0,-12)
    const start=[round(2*x),[-96,-84,-82,-70][n]]
    const end=[round(2*x),pin[1]]
    s.line(...start,...end,ink)
    s.line(start[0]+1,start[1],end[0]+1,end[1],oak)
    for(let i=pin[1];i>start[1];i-=6)s.dot(start[0]+1,i,light)
    s.line(...end,...pin,iron);s.line(end[0],end[1]-1,pin[0],pin[1]-1,light)
    for(const d of [-1,1])shaft(s,pin,p(d*8,0),iron,steel)
    s.poly([p(-8,-4),p(8,-4),p(6,7),p(-6,7)],oak,ink)
    for(let i=-6;i<7;i++)s.line(...p(i,-3),...p(i*.8,6),i%4===0?wood:i>2?oak:sun)
    for(let i of [0,5]){
      s.line(...p(-7,i),...p(7,i),ink)
      s.line(...p(-6,i-1),...p(6,i-1),steel)
      s.dot(...p(-3,i-1),shine)
    }
    s.line(...p(-8,-4),...p(8,-4),ink)
  })
  // This plank runs under the falling load. Its near end rests on
  // the splitting table. The ore moves along it before a pick lands.
  const spout=[x+7,top+7]
  s.fine(()=>{
    const a=spout.map(v=>round(2*v))
    for(let i=0;i<8;i++){
      s.line(a[0],a[1]+i,26,-32+i,[ink,light,sun,wood,oak,sun,wood,ink][i])
    }
    rivet(s,a[0]+2,a[1]+4)
  })
  if(raw){
    const roll=ease(.29,.434,u)
    const p0=point([x+7*tip,lift-2-2*tip],spout,ease(.266,.314,u))
    const rock=point(p0,[15,-14],roll)
    rock[1]-=3*Math.abs(sin(roll*tau))
    ore(s,rock,1.3,vein)
  }
}

function wheel(s,angle){
  const [x,y]=bench.winch
  const grip=[round(x+cos(angle)*5),round(y+sin(angle)*5)]
  at(s,x,y,()=>s.fine(()=>{
    for(const d of [-1,1])shaft(s,[0,0],[d*9,33],oak,sun)
    shaft(s,[-11,33],[11,33],wood,oak)
    s.ellipse(0,0,16,16,ink);s.ellipse(0,0,14,14,oak)
    s.ellipse(0,0,12,12,light);s.ellipse(0,0,11,11,wood)
    for(let i=0;i<6;i++){
      const a=angle+tau*i/6
      shaft(s,[0,0],[round(13*cos(a)),round(13*sin(a))],oak,sun)
    }
    rivet(s,0,0)
    const u=(grip[0]-x)*2,v=(grip[1]-y)*2
    shaft(s,[0,0],[u,v],iron,steel);rivet(s,u,v)
  }))
  return grip
}

function pick(s,hand,head){
  const [x,y]=head.map(v=>round(2*v))
  s.fine(()=>{
    shaft(s,hand.map(v=>round(2*v)),[x,y],oak,sun)
    s.poly([[x-3,y-9],[x+2,y-6],[x+4,y],[x+1,y+7],[x-3,y+10],[x-1,y],[x-4,y-8]],steel,ink)
    s.line(x-2,y-7,x+2,y-3,silver);s.line(x+2,y-3,x+3,y,shine)
    rivet(s,x,y)
  })
}

function mine(s,n,f,t,active,vein){
  const batch=t<.5?0:1,u=f?2*t-batch:0
  hoist(s,n,u,f&&u<.72,vein)
  table(s,15,-11,11,11)
  const handle=wheel(s,tau*2*(ease(.01,.265,u)-ease(.77,.947,u)))
  const back=batch?0:ease(.815,.995,u)
  const go=ease(.277,.447,u)-back
  const stance=[round(5+25*go),round(1-go)]
  const move=ease(.72,.855,u)
  const bins=[[11,7],[28,8]]
  if(f&&u>=.72){
    const p=point([15,-13],bins[batch],move)
    if(u<.855)pile(s,p,vein)
  }
  if(active&&f){
    const [x,y]=stance
    const down=hits.reduce((a,t)=>a+ease(t-.071,t,u)-ease(t+.01,t+.052,u),0)
    const wind=ease(.263,.342,u)
    const rest=batch?ease(.838,.978,u):back
    const arm=point([x-7,y-14],[x-7,-27+8*down],wind*(1-rest))
    const near=point(handle,arm,Math.min(wind,1-back))
    const far=point([x-8,-15],[x-10,-24+6*down],go*(1-rest))
    const strike=point([x-5,-6],[x-4-10*down,-36+15*down],wind*(1-rest))
    actor(s,n,10,f,stance,{near,far,left:true,grips:2,lean:3+2*down,dip:1+3*down+2*(1-go),step:go>0&&go<1},()=>{
      if(wind>.16&&back<.82)pick(s,near,strike)
      else rivet(s,...handle)
      for(const h of hits)if(u>=h&&u<h+.08)flecks(s,6,[15,-17],(u-h)/.08,13,12,[silver,steel,iron,sun])
    })
  }
  for(const [i,p] of bins.entries()){
    creel(s,p)
    if(i<batch||i===batch&&u>=.855)pile(s,p,vein)
  }
}

for(const vein of ['iron','coal','gold','granite']){
  sheet(vein+'mine',frames,(s,n,f,t)=>mine(s,n,f,t,true,vein),(s,f,t,n)=>mine(s,n,f,t,false,vein),true)
  cues(vein+'mine',frames,[['winch',.049],['pail',.31],...hits.map(t=>['granite',t]),['sift',.855]],2)
}
