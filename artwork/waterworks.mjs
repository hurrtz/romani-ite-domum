import {actor,sheet,ink,wood,oak,sun,light,steel,silver,shine,round,sin,cos,ease,mix,point} from './yard.mjs'
import {drawWells} from './waterfront.mjs'
import {SMALL} from './scale.mjs'
import {noise,over} from './emberwork.mjs'

const blue=0x187cac,aqua=0x51d4ec,foam=0xebffff
function cord(s,a,b){
  const [x,y]=a.map(v=>2*v),[u,v]=b.map(v=>2*v)
  const dx=Math.abs(u-x)<Math.abs(v-y)?1:0,dy=1-dx
  s.line(x+dx,y+dy,u+dx,v+dy,ink)
  s.line(x-dx,y-dy,u-dx,v-dy,wood)
  s.line(x,y,u,v,light)
}

// A stave bucket pivots around its bail. Brush the water line over the
// part still below the surface until the last of the wood clears the rim.
function pail(s,[x,y],angle,wet,edge){
  const c=cos(angle),d=sin(angle)
  const p=(u,v)=>[2*x+c*u-d*v,Math.min(edge,2*y+c*v+d*u)]
  const line=(u,v,a,b,col)=>s.line(...p(u,v),...p(a,b),col)
  const ring=(v,col)=>{
    line(-8,v,-3,v+2,col);line(-3,v+2,4,v+2,col);line(4,v+2,8,v,col)
  }
  s.poly([p(-9,-5),p(9,-5),p(7,6),p(3,8),p(-4,8),p(-7,6)],oak,ink)
  for(const a of [-6,-2,2,6]){
    line(a,-5,a*.81,6,wood);line(a-1,-5,a*.81-1,5,a>1?oak:sun)
  }
  for(const v of [-2,3]){
    ring(v+1,ink);ring(v,steel);line(-6,v,-2,v+1,silver)
  }
  s.poly([p(-9,-5),p(-3,-8),p(5,-8),p(9,-5),p(4,-2),p(-4,-2)],ink)
  s.poly([p(-7,-5),p(-3,-7),p(4,-7),p(7,-5),p(4,-4),p(-3,-4)],wet?blue:wood)
  line(-7,-4,-2,-3,light);line(-2,-3,5,-3,sun)
  if(wet)line(-4,-6,3,-6,aqua)
  return [p(7,-5).map(v=>v*.5),p(-8,-3).map(v=>v*.5),p(8,-3).map(v=>v*.5)]
}

// The jet leaves the rim, falls into the trough and thins out at the end.
function splash(s,from,where,flow,fallen,f){
  const [x,y]=from.map(v=>2*v),[a,b]=where.map(v=>2*v)
  for(let i=round(fallen*26);i<round(flow*26);i++){
    const t=i/26,px=mix(x,a,1-(1-t)**2),py=mix(y,b,t*t),w=t<.2?3:2
    for(let k=-w;k<=w;k++)s.dot(px+k,py,Math.abs(k)===w?blue:noise(k,Math.floor((i-3*f)/3))<.35?foam:aqua)
    s.dot(px,py+1,aqua)
  }
  if(flow===1){
    s.ellipse(a,b,7,2,blue)
    for(let i=0;i<14;i++){
      const u=((f/7+noise(i,4))%1+1)%1,d=(noise(i,2)-.5)*24
      over(s,a+d*u,b-20*u*(1-u)*(.5+noise(i,3)),i%3?aqua:foam,240*(1-u*.5)*(1-fallen*.8))
    }
  }
}

// One bucket (2026-12-23): let it down, let it fill, haul it up hand over
// hand, draw it over to the trough with the second line, pour and let it
// swing back. After CYCLE pictures everything is as before, so that a piece
// may be two buckets long.
const COUNT=144,CYCLE=139
const DIPPED=13,HAUL=24,PULL=10,PULLS=6,UP=HAUL+PULLS*PULL,OVER=UP+13,POUR=OVER+3,EMPTY=POUR+21,HOME=EMPTY+13
const FOOT=[36,6],LOWER=[29.5,-12],UPPER=[25,-22]

// One hand: down with the rope for half of the time, then up again beside it.
function haul(u){
  u=((u%2)+2)%2
  if(u<1)return [ease(.06,.86,u),0]
  return [1-ease(1.12,1.86,u),sin(Math.PI*ease(1.05,1.92,u))]
}
function curve(s,a,b,sag){
  let last=a
  for(let i=1;i<=9;i++){const t=i/9,q=[mix(a[0],b[0],t),mix(a[1],b[1],t)+4*sag*t*(1-t)];cord(s,last,q);last=q}
}

function water(s,n,f){
  const well=drawWells[n],g=f?((f-3)%CYCLE+CYCLE)%CYCLE:HOME+6
  // Face the trough. The actor and both ropes reflect with the building.
  const trough=[Math.abs(well.trough[0]),well.trough[1]-12]
  // The scene shrinks with the worker about the trough. Project the fixed
  // crossbeam and waterline back into that plane before tying the cord.
  const wheel=[trough[0]*(1-1/SMALL),trough[1]+(well.pulley[1]-well.trough[1])/SMALL]
  const level=trough[1]+(-14.5-well.trough[1])/SMALL,centre=round(2*wheel[0])
  // How far the rope is in: every pull brings the bucket up and it sinks a
  // little while the hands change.
  const step=(g-HAUL)/PULL,k=Math.max(0,Math.min(PULLS-1,Math.floor(step))),v=step-k
  const hauled=g<HAUL?0:g>=UP?PULLS:k+ease(.06,.86,v)-.07*ease(.86,1,v)*(k<PULLS-1)
  const lift=g<DIPPED?1-ease(0,DIPPED,g)**1.4:g<HAUL?0:Math.max(0,Math.min(1,(hauled-2.6)/(PULLS-2.6)))
  const swing=ease(UP+3,OVER,g)-ease(EMPTY,HOME,g),turn=ease(POUR,POUR+9,g)-ease(EMPTY-4,EMPTY+3,g)
  const full=g>=DIPPED+4&&g<POUR+12,sway=g>=HOME&&g<CYCLE?1.6*sin((g-HOME)*.8)*(1-ease(HOME,CYCLE-2,g)):0
  const carry=point([wheel[0]+sway,level+6-13*lift],[trough[0]-6,trough[1]-11],swing)
  carry[1]-=3*sin(Math.PI*swing)
  const hook=[carry[0]-turn*2,carry[1]-6],tilt=turn*1.2
  // Hands: both on the rope, or one of them on the line of the bucket.
  const rope=u=>{const [d,off]=haul(u);return [mix(UPPER[0],LOWER[0],d)+2.5*off,mix(UPPER[1],LOWER[1],d)+2*off]}
  const slip=g<DIPPED?g/DIPPED*4:g>=HAUL?step:0,guided=ease(UP-1,UP+4,g)-ease(HOME-3,HOME+3,g)
  const hold=[26.5,-17+1.5*swing],pulling=[mix(24,27.5,swing)-1.5*turn,mix(-15,-10.5,swing)-4*turn]
  const near=point(g<DIPPED?rope(-slip):rope(slip),pulling,guided),far=point(g<DIPPED?rope(1-slip):rope(slip+1),hold,guided)
  const upper=near[1]<far[1]&&guided<.5?near:far,lowerHand=upper===near?far:near
  // The back does the work: it leans away while the rope comes down.
  const effort=g>=HAUL&&g<UP?sin(Math.PI*Math.min(1,v*1.15)):0,jerk=g>=DIPPED+5&&g<HAUL?sin((g-DIPPED-5)*1.2):0
  const draw=()=>s.fine(()=>{
    // The line to the bucket hangs slack from a ring at the trough. While the
    // bucket is under, it runs down to the surface.
    const ring=[trough[0]+8,trough[1]-1],stave=[carry[0]+3*cos(tilt)-3*sin(tilt),carry[1]+3*cos(tilt)+3*sin(tilt)]
    if(swing===0)stave[1]=Math.min(stave[1],level)
    if(guided>.6){curve(s,stave,near,2*(1-swing));curve(s,near,ring,2)}else curve(s,stave,ring,4)
    cord(s,[wheel[0]-1.5,wheel[1]],hook)
    const under=lift<=.25&&swing===0
    const [rim,l,r]=under&&g>=DIPPED?[hook,hook,hook]:pail(s,carry,tilt,full,round(2*level)+(5-2*level)*Math.max(swing,ease(.5,.8,lift)))
    if(!under)for(const q of [l,r]){s.line(2*q[0]+1,2*q[1],2*hook[0]+1,2*hook[1],ink);s.line(2*q[0],2*q[1],2*hook[0],2*hook[1],silver)}
    // The hauling rope is tight to the upper hand; the rest falls to her feet.
    const end=f?upper:[9,-29]
    cord(s,[wheel[0]+1.5,wheel[1]],end)
    if(f){
      if(guided<.5)cord(s,upper,lowerHand)
      const coil=[41,9],from=guided<.5?lowerHand:far
      curve(s,from,[coil[0]-3,coil[1]-1],1.5)
      const rings=1+round(3*Math.min(1,hauled/PULLS)*(g<DIPPED?0:1)+(g<DIPPED?3*(1-g/DIPPED):0))
      for(let i=0;i<rings;i++){const x=2*coil[0],y=2*coil[1]-2*i;s.ellipse(x,y+1,8,3,ink);s.ellipse(x,y,8,3,wood);s.ellipse(x,y,7,2,i%2?light:sun);s.ellipse(x,y,4,1,ink)}
      if(g>=POUR+4&&g<EMPTY+3)splash(s,rim,trough,ease(POUR+4,POUR+8,g),ease(POUR+15,EMPTY+2,g),g)
      // It drips from the staves on the way over.
      if(full&&lift>.72&&turn<.2)for(let i=0;i<5;i++){const u=((g/6+i*.37)%1+1)%1;s.rect(2*carry[0]-6+3*i,2*carry[1]+9+22*u*u,1,2,i%2?aqua:foam)}
      // Rings on the trough run out for a while.
      if(g>=POUR+8&&g<EMPTY+14)for(let i=0;i<2;i++){const u=((g/9+i/2)%1+1)%1;for(let q=0;q<26;q++){const a=q/26*2*Math.PI;over(s,2*trough[0]+(6+12*u)*cos(a),2*trough[1]+(2+2.4*u)*sin(a),aqua,190*(1-u))}}
    }
    if(lift<.55&&swing===0){
      const y=round(2*level),stir=g<DIPPED+8?1-ease(DIPPED,DIPPED+8,g)*.7:.3+.7*effort
      s.ellipse(centre,y,10,2,0x226a88,216)
      s.line(centre-8,y,centre-4,y+1,aqua);s.line(centre+4,y+1,centre+9,y,foam)
      for(let i=0;i<2;i++){const u=((g/PULL+i/2)%1+1)%1,r=5+11*u;for(let q=0;q<20;q++)over(s,centre+r*cos(q*.314),y+r*.28*sin(q*.314),q%5===1?foam:aqua,200*stir*(1-u))}
      if(g>=DIPPED-2&&g<DIPPED+6)for(let i=0;i<10;i++){const u=(g-DIPPED+2.5)/8;s.dot(centre+(noise(i,1)-.5)*30*u,y-26*u*(1-u)*(.5+noise(i,2)),i%2?foam:aqua)}
    }
    const a=-hauled*2.2-lift*(g<DIPPED?5:0)-swing*2,y=2*wheel[1]
    s.ellipse(centre,y,3,3,ink)
    s.line(centre-3*cos(a),y-3*sin(a),centre+3*cos(a),y+3*sin(a),steel)
    s.dot(centre,y,shine)
  })
  if(f)actor(s,n,3,f,FOOT,{near,far,grips:2,left:true,boots:[[-3.5,.5,0],[2.5,-1,0]],
    lean:mix(3.4-2.2*effort+jerk*.8,1+2.6*(1-swing)+2*turn,guided),dip:mix(.8+1.1*effort,1.2+1.2*turn,guided),nod:guided>.5?1:0},draw)
  else draw()
}

sheet('drawing',COUNT,water,null,false,18,true)
