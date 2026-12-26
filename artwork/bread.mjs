import {actor,at,sheet,ink,wood,oak,sun,light,shine,sin,cos,ease,mix} from './yard.mjs'
import {bench} from './workyard.mjs'
import {baking} from './shoreline.mjs'
import {embers,flames,noise,over,slim,track,warm,way,STANCE} from './emberwork.mjs'

// Kneading, two loaves into the oven and two out again. The fire is part of
// the masonry: the sheet is registered against the measured oven mouth of
// each house. Since 2026-12-23 the peel is one stiff board on a long haft; it
// used to grow on its way to the oven.
const {round,PI,max,min,hypot}=Math
const COUNT=256,LAST=COUNT-2
const flour=0xfff0cc,crust=0xe28528
const TABLE=[17,6],OVEN=[-5,9],LONG=44,PLACES=[[-4,-13],[6,-13]],LYING=[[-11,-13.6],[8,-13.6]]
const KNEAD=[6,17,28,39,50],CUT=57,PEEL=73
// Into the oven: load, lift, thrust, back. Out again: thrust, out, set down.
const IN=[81,115],WAIT=147,OUT=[171,209],DONE=242

function lump(s,[x,y],w,h,golden,cuts=true){
  s.fine(()=>{
    const a=round(2*x),b=round(2*y)
    s.ellipse(a,b-h,w,h,ink);s.ellipse(a,b-h,w-1,h-1,golden?0x9c461e:0xd19c63)
    s.ellipse(a-1,b-h-1,w-2,h-2,golden?crust:flour)
    if(w>5){s.line(a-w+4,b-2*h+2,a+1,b-2*h+1,golden?light:0xfffffb);if(cuts)for(const d of [-3,1])s.line(a+d,b-h+1,a+d+3,b-h-3,golden?shine:0xcfa665)}
  })
}
const loaf=(s,p,golden,inside=0)=>lump(s,p,round(8-2*inside),round(5-inside),golden)
function steam(s,f,[x,y]){
  s.fine(()=>{for(let i=0;i<9;i++){const u=((f/18+i/9)%1+1)%1;over(s,2*x+4*sin(5*u+i)+(i%3-1)*4,2*y-9-20*u,0xfffcf4,150*(1-u)*min(1,u*5))}})
}

// The board points from the hands to the loaf; `hand` is the nearer hand.
// In the oven only its near end is still to be seen.
function board(s,[x,y],hand,deep=0){
  const l=max(1,hypot(hand[0]-x,hand[1]-y)),c=(hand[0]-x)/l,d=(hand[1]-y)/l
  slim(s,[x+5*c,y+5*d],[x+LONG*c,y+LONG*d],0xa8743f,0xe0b06a)
  s.fine(()=>{
    const p=(t,o)=>[2*x+t*c-o*d*.4,2*y+t*d+o*(.5+.5*Math.abs(c))]
    const a=mix(-10,3,deep),b=mix(-6,4,deep)
    s.poly([p(a,-2),p(b,-5),p(7,-5),p(12,-1),p(12,2),p(7,5),p(b,5),p(a,2)],oak,ink)
    s.line(...p(b,-3),...p(7,-3),light);s.line(...p(b,0),...p(9,0),sun);s.line(...p(b,3),...p(7,3),wood)
  })
  return (t)=>[x+t*c,y+t*d]
}

function fire(s,f,[x,y],power){
  embers(s,x,y+2,6,2,.5+.4*power,f)
  flames(s,x,y+2,7,6+7*power,f)
  warm(s,x+5,y+1,18,.5*power)
}

// One push with the heels of the hands: fast forward, a rest, folded back.
const push=u=>u<0?ease(-3,0,u)**2:u<2?1:1-ease(2,7,u)
function kneading(s,n,f){
  const k=KNEAD.reduce((a,h)=>f>=h-3&&f<h+8?h:a,KNEAD[0]),e=f<3?.2:push(f-k)
  const parted=ease(CUT+2,CUT+6,f),work=f<CUT?0:sin((f-CUT)*1.1)
  const p=[2-2*e,-13]
  actor(s,n,21,f,TABLE,{near:f<CUT?[p[0]+6-3*e,-16.5+1.8*e]:[mix(p[0]+5,8.5,parted),-16+work],far:f<CUT?[p[0]+3-3*e,-17+1.8*e]:[mix(p[0]+2,-.5,parted),-16-work],left:true,lean:2.6+2.4*(f<CUT?e:.3),dip:1+2.2*(f<CUT?e:.2),nod:1.6,boots:STANCE,grips:2},()=>{})
  if(f<CUT)lump(s,p,round(12+4*e),round(7-2.6*e),false,false)
  else for(const [i,q] of PLACES.entries())lump(s,[mix(2+(i?1:-1)*1.5,q[0],parted),q[1]],round(8+work*(i?.9:-.9)),round(5-work*(i?.9:-.9)),false,f>CUT+11)
  // Flour flies up where the dough lands and sinks again.
  if(f<CUT&&f>=k&&f<k+7)s.fine(()=>{for(let i=0;i<16;i++){const t=(f-k+.6)/7,d=noise(i,k)<.5?-1:1;over(s,2*p[0]+d*(12+14*t*noise(i,3)),-27-9*sin(PI*t)*noise(i,5)+4*t,0xfff8e6,210*(1-t))}})
}

const at0=(a,list)=>[a,...list]
function baker(s,n,f){
  const slot=baking[n].slot,front=[slot[0]+11,slot[1]+4],deep=[slot[0]-.5,slot[1]+1]
  const near=[OVEN[0]-10,OVEN[1]-20],back=[OVEN[0]-5,OVEN[1]-18]
  const rest=[...LYING[0],...LYING[1]],idle=[-24,-24,-9,-13]
  const table=i=>[...PLACES[i],i?14:9,-12.8]
  const keys=[at0(PEEL,rest),at0(PEEL+6,[-10,-14,10,-14])]
  const steps=[[PEEL+6,...TABLE]]
  for(const [i,a] of IN.entries()){
    const p=table(i)
    keys.push(at0(a+3,p),at0(a+6,[p[0],p[1]-3,p[2],p[3]-2]),at0(a+16,[...front,...back]),at0(a+20,[...deep,...near]),at0(a+22,[...deep,...near]),at0(a+25,[...front,...back]))
    steps.push([a+6,...TABLE],[a+14,...OVEN],[a+25,...OVEN]);if(!i)steps.push([IN[1]-1,...TABLE])
  }
  keys.push(at0(WAIT,idle),at0(OUT[0]-3,idle))
  for(const [i,a] of OUT.entries()){
    const p=table(1-i)
    keys.push(at0(a+4,[...front,...back]),at0(a+8,[...deep,...near]),at0(a+11,[deep[0],deep[1]-1,...near]),at0(a+16,[...front,...back]),at0(a+28,[p[0],p[1]-3,p[2],p[3]-2]),at0(a+31,p),at0(a+34,[p[0]-(i?0:-3),p[1]-1,p[2]+2,p[3]]))
    if(i)steps.push([a-2,...TABLE],[a+5,...OVEN]);steps.push([a+17,...OVEN],[a+26,...TABLE])
  }
  keys.push(at0(DONE+6,rest))
  const [bx,by,hx,hy]=track(keys,f),[x,y,walking]=way(steps,f),B=[bx,by],N=[hx,hy]
  // Loaves: which one is where.
  const golden=f>=WAIT+12,flight=[IN,OUT].flat()
  const riding=IN.findIndex(a=>f>=a+3&&f<a+21),fetched=OUT.findIndex(a=>f>=a+10&&f<a+32)
  for(const [i,p] of PLACES.entries())if(f<IN[i]+3||f>=OUT[1-i]+32)if(!(f>=DONE+8)){loaf(s,p,golden);if(golden)steam(s,f,p)}
  // Heat trembles before the mouth while the bread is inside.
  const taking=f>=DONE+4
  if(taking){
    const down=ease(DONE+4,DONE+8,f),up=ease(DONE+8,LAST-1,f),hand=i=>[mix(PLACES[i][0]+(i?2:-1),x-(i?6:12),up),mix(-14.5,-18+i*3,up)]
    board(s,LYING[0],LYING[1])
    actor(s,n,21,f,[x,y],{near:[mix(x-7,hand(1)[0],down),mix(-13,hand(1)[1],down)],far:[mix(x-9,hand(0)[0],down),mix(-15,hand(0)[1],down)],left:true,lean:2+2*down*(1-up),dip:1+1.4*down*(1-up),nod:1,boots:STANCE,grips:2},()=>{
      if(f>=DONE+8)for(const i of [0,1])loaf(s,[hand(i)[0]-1,hand(i)[1]+.5],true)
    })
    return
  }
  const wait=f>=WAIT&&f<OUT[0]-2,wipe=wait?ease(WAIT+3,WAIT+7,f)-ease(WAIT+14,WAIT+18,f):0
  const l=max(1,hypot(N[0]-B[0],N[1]-B[1])),u=[(N[0]-B[0])/l,(N[1]-B[1])/l],far=[N[0]+8*u[0],N[1]+8*u[1]]
  const thrust=[...IN.map(a=>ease(a+16,a+20,f)-ease(a+22,a+25,f)),...OUT.map(a=>ease(a+4,a+8,f)-ease(a+11,a+16,f))].reduce((a,b)=>a+b,0)
  const i=riding>=0?riding:fetched,deepness=riding>=0?ease(riding>=0?IN[riding]+16:0,(riding>=0?IN[riding]:0)+20,f):fetched>=0?1-ease(OUT[fetched]+11,OUT[fetched]+15,f):0
  const load=()=>{if(i>=0){loaf(s,[B[0],B[1]-.5],fetched>=0,deepness);if(fetched>=0&&!deepness)steam(s,f,B)}}
  actor(s,n,21,f,[x,y],{near:N,far:wipe>0?[mix(far[0],x-3.5,wipe),mix(far[1],y-27+sin(f*1.2),wipe)]:far,left:true,step:walking,
    lean:1.6+2.8*thrust-1.2*wipe,dip:1+1.2*thrust,nod:wipe?0:1,boots:walking?null:STANCE,grips:2},()=>{board(s,B,N,max(0,...IN.map(a=>ease(a+17,a+20,f)-ease(a+22,a+24,f)),...OUT.map(a=>ease(a+5,a+8,f)-ease(a+11,a+14,f))));load()})
}

function bakery(s,n,f){
  bench(s,2,-10,12,11)
  s.fine(()=>{for(let i=0;i<34;i++)s.dot((i*37)%43-17,-23-(i*7)%4,flour)})
  // The peel lies along the back of the bench.
  if(f<PEEL)board(s,LYING[0],LYING[1])
  if(!f)return
  const inside=IN.map(a=>ease(a+18,a+24,f)).reduce((a,b)=>a+b,0)/2-OUT.map(a=>ease(a+11,a+16,f)).reduce((a,b)=>a+b,0)/2
  fire(s,f,baking[n].slot,.25+.75*max(inside,ease(PEEL,PEEL+10,f)*(f<OUT[0]?1:0)))
  if(f<PEEL)kneading(s,n,f);else baker(s,n,f)
}

sheet('baking',COUNT,bakery,null,false,0,true)
