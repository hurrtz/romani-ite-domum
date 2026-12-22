// The old gate that ends a chapter of the campaign: a free-standing stone
// arch and the film of light in its opening. It stands on the diagonal like
// the gate of Settlers II, the left foot behind and the right one in front.
// The arch comes from PixelLab at the buildings' density, two picture pixels
// to a world unit. The plain cyan in its picture marks the opening; the film
// and the shadow are drawn here.
import {Seasonal} from './winter.mjs'
import {Sheet,reseed,rnd,pick} from './pixels.mjs'
import {rgba} from './source.mjs'

// The foot in the painting, and in the sheets, where the figure on top keeps
// a margin to the edge.
const W=240,H=300,FOOT=[113,234],PIVOT=[113,242],LOOP=24
const arch=rgba('gate/arch.png',W,H)
const at=(x,y)=>(y*W+x)*4
const inside=(x,y)=>x>=0&&y>=0&&x<W&&y<H
const cyan=(r,g,b)=>g-r>70&&b-r>70
const stone=(x,y)=>{
  if(!inside(x,y))return false
  const [r,g,b,a]=arch.subarray(at(x,y),at(x,y)+4)
  return a>=128&&!cyan(r,g,b)
}
// The film stands on a line between the feet, one down for two across.
const sill=x=>FOOT[1]+(x-FOOT[0])/2
const mask=new Uint8Array(W*H),open=[]
// From the middle outward to the stones, over cyan and gaps in it alike.
for(const stack=[[FOOT[0],FOOT[1]-50]];stack.length;){
  const [x,y]=stack.pop()
  if(!inside(x,y)||mask[y*W+x]||stone(x,y)||y>sill(x))continue
  mask[y*W+x]=1;open.push([x,y])
  stack.push([x+1,y],[x-1,y],[x,y+1],[x,y-1])
}
if(open.length<6000||open.length>9000)throw Error('The opening of the gate has '+open.length+' pixels')
open.sort((a,b)=>a[1]-b[1]||a[0]-b[0])
const hole=(x,y)=>inside(x,y)&&mask[y*W+x]===1
const span=k=>[Math.min(...open.map(p=>p[k])),Math.max(...open.map(p=>p[k]))]
const [left,right]=span(0),[top,bottom]=span(1)

const s=new Seasonal(W,H,1,1,PIVOT)
// Its shadow on the ground, thrown to the right and away as in the houses.
const shade=new Uint8Array(W*H)
for(let y=0;y<H;y++)for(let x=0;x<W;x++){
  if(!stone(x,y))continue
  // The nearest foot line below this stone, on the front face or the back.
  const base=sill(x),h=base-y
  if(h<-2)continue
  const u=Math.round(x+h*.34),v=Math.round(base-h*.1)
  for(let i=0;i<2;i++)if(inside(u+i,v)&&!stone(u+i,v))shade[v*W+u+i]=1
}
for(let y=0;y<H;y++)for(let x=0;x<W;x++)if(shade[y*W+x]&&!hole(x,y))s.dot(x-FOOT[0],y-FOOT[1],0x14202a,70)

const crowns=Array.from({length:W},(_,x)=>{
  for(let y=0;y<H;y++)if(stone(x,y))return y
  return H
})
for(let y=0;y<H;y++)for(let x=1;x<W-1;x++){
  if(!stone(x,y))continue
  // Snow lies on what faces the sky, never down the side of a pillar.
  const crown=crowns[x]
  s.exposed=y>2&&y-crown<4&&[-2,2].every(i=>Math.abs((crowns[x+i]??H)-crown)<6)
  s.dot(x-FOOT[0],y-FOOT[1],arch.readUIntBE(at(x,y),3))
}
s.exposed=false
// Grass grows against the feet and hides where they meet the ground.
reseed(560)
const GRASS=[0x2f5a1f,0x43762a,0x5f9436,0x86b548]
const floors=Array.from({length:W},(_,x)=>{
  for(let y=H-1;y>0;y--)if(stone(x,y))return y
  return -1
})
for(let x=0;x<W;x++){
  // Only the feet themselves, not the underside of the ring.
  if(floors[x]<sill(x)-22)continue
  for(let n=rnd(0,2);n>0;n--){
    const tall=rnd(2,7),lean=rnd(-1,1),color=pick(GRASS),root=floors[x]+rnd(0,2)
    for(let i=0;i<tall;i++)s.dot(x-FOOT[0]+Math.round(lean*i/3),root-i-FOOT[1],color)
  }
}
s.winter('scaffold',2)
s.save('gate')

// The film, one loop asleep and one awake. Thin bright creases wander over
// a deep ground. Every wave completes whole turns in a loop.
const ASLEEP=[0x15232f,0x1a2e3c,0x213c4b,0x2b4f5e,0x3b6873,0x5b8b90]
const AWAKE=[0x174a94,0x1f6cc0,0x2b94e2,0x4fc3f6,0x9cecff,0xf4ffff]
// Only the opening is kept in each frame, with a pixel of margin.
const FILM=[right-left+3,bottom-top+3],SILL=[FOOT[0]-left+1,FOOT[1]-top+1]
if(FILM.join()!=='80,153'||SILL.join()!=='47,136')throw Error('game/view/gateway.gd expects another film than '+FILM+' '+SILL)
const film=new Sheet(...FILM,LOOP,2,SILL)
const {sin,abs,hypot,PI}=Math
function crease(x,y,t){
  const a=sin(x*.115+1.25*sin(y*.083+t)+1.1*sin(y*.031-t))
  const b=sin(y*.104+1.35*sin(x*.097-t)+.9*sin(x*.041+y*.05+t))
  const c=sin((x+y)*.071+1.2*sin((x-y)*.066+t)-t)
  return (1-abs(a+b)/2)**5*.72+(1-abs(b-c)/2)**6*.45
}
const tall=Math.max(...open.map(([x,y])=>sill(x)-y))
for(let awake=0;awake<2;awake++)for(let f=0;f<LOOP;f++){
  film.frame(awake*LOOP+f)
  const t=2*PI*f/LOOP,ramp=awake?AWAKE:ASLEEP
  for(const [x,y] of open){
    // Across and up within the turned opening itself.
    const across=(x-FOOT[0])*1.25,up=sill(x)-y
    const far=hypot(across/((right-left)*.625),(up-tall*.42)/(tall*.58))
    let value=crease(across+60,170-up,t)*(awake?.95:.72)
    // Awake it is brightest in the middle and breathes a little.
    if(awake)value+=.36*(1-far)+.05*sin(t)
    else value+=.1*(1-far)
    // The stones shade the edge of the opening.
    let edge=9
    for(let k=1;k<=4&&edge>8;k++)if([[k,0],[-k,0],[0,-k]].some(([i,j])=>!hole(x+i,y+j)))edge=k
    if(edge<=(awake?1:3))value-=awake?.2:.3/edge
    film.dot(x-FOOT[0],y-FOOT[1],ramp[Math.max(0,Math.min(5,Math.floor(value*5.2+.35)))])
  }
}
film.save('gate_film')

// Light of the open gate on its own stones, drawn over the arch. It fades
// with the way from the opening, and is strongest on the inner left side.
const REACH=15
const way=new Int16Array(W*H).fill(-1)
let edge=open.map(([x,y])=>[x,y])
for(const [x,y] of edge)way[y*W+x]=0
for(let step=1;step<=REACH;step++){
  const next=[]
  for(const [x,y] of edge)for(const [i,j] of [[1,0],[-1,0],[0,1],[0,-1]]){
    const u=x+i,v=y+j
    if(!inside(u,v)||way[v*W+u]>=0||!stone(u,v))continue
    way[v*W+u]=step;next.push([u,v])
  }
  edge=next
}
const spill=new Sheet(W,H,1,1,PIVOT)
for(let y=0;y<H;y++)for(let x=0;x<W;x++){
  const d=way[y*W+x]
  if(d<=0)continue
  const step=Math.ceil((1-(d-1)/REACH)*4)
  spill.dot(x-FOOT[0],y-FOOT[1],0x7fe4ff,step*(x<FOOT[0]?28:20))
}
spill.save('gate_spill')
