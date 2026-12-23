import {writeFileSync} from 'node:fs'
import {Sheet,reseed,random} from './pixels.mjs'
import {rgba} from './source.mjs'

// The stone the interface is cut from: a travertine frame with a running
// Greek key and bronze rosettes, the name plate with its two handles, the
// ledge with four sockets, and the pictures on the buttons.
const KEYS=['map','eagle','sites','letter','scales','cart','tools','chart',
  'goods','stock','houses','hourglass','helmet','ship','charter','cog',
  'flag','unflag','road','dig','boat','survey','sandal','attack',
  'eye','fire','hand','palm','tablet','door','horn','mask']
const OUT=0x0c0704,WHITE=0xfaf0da,HI=0xf4e5ca,BASE=0xe3d3b4,MID=0xab9073,LOW=0x8d745c,DARK=0x6e5440,EDGE=0x5b4937
const RIM=24,TILE=16
const frame=rgba('interface/frame.png',256,256)
const at=(x,y)=>{const n=(y*256+x)*4;return frame[n+3]>127?frame.readUIntBE(n,3):-1}

// One turn of the key, 16 long and 13 deep: up, along, down, back, down
// and on to the next.
const key=Array.from({length:13},()=>Array(TILE).fill(false))
const bar=(x,y,w,h)=>{for(let j=y;j<y+h;j++)for(let i=x;i<x+w;i++)key[j][(i+TILE)%TILE]=true}
bar(0,0,3,13);bar(0,0,13,3);bar(10,0,3,8);bar(5,5,8,3);bar(5,5,3,8);bar(5,10,14,3)

const SPAN=RIM*2+TILE*2
const stone=new Sheet(SPAN+2,SPAN+2,1,1,[1,1])
const solid=(x,y)=>{
  // Distances from the nearest sides, and the way along the nearest one.
  const top=Math.min(y,SPAN-1-y),side=Math.min(x,SPAN-1-x)
  const across=top<side
  const depth=across?top:side
  const upright=!across
  let along=(upright?y:x)-RIM
  let inward=depth-6
  if(inward<0||inward>=13)return null
  if(upright?x>SPAN/2:y>SPAN/2)inward=12-inward
  return key[inward][((along%TILE)+TILE)%TILE]
}
for(let y=0;y<SPAN;y++)for(let x=0;x<SPAN;x++){
  const dx=Math.min(x,SPAN-1-x),dy=Math.min(y,SPAN-1-y)
  if(dx>=RIM&&dy>=RIM)continue
  let color
  const corner=dx<RIM&&dy<RIM
  if(corner){
    const lit=(x<SPAN/2?dx===1:dx===RIM-2)||(y<SPAN/2?dy===1:dy===RIM-2)
    const dim=(x<SPAN/2?dx===RIM-1:dx===1)||(y<SPAN/2?dy===RIM-1:dy===1)
    color=dx===0||dy===0?OUT:dim?LOW:lit?WHITE:BASE
    if((dx===0&&dy<2)||(dy===0&&dx<2))continue
  }else{
    const d=Math.min(dx,dy),first=dx<dy?x<SPAN/2:y<SPAN/2
    const ridge=solid(x,y)
    if(ridge===null){
      const row=d<6?d:d-13-6+6 // 0-5 outside the key, 6-10 inside
      const outer=[OUT,first?WHITE:BASE,BASE,first?HI:BASE,first?DARK:LOW,MID]
      const inner=[MID,first?DARK:LOW,HI,BASE,EDGE]
      color=d<6?outer[row]:inner[d-19]
    }else if(ridge){
      color=solid(x,y-1)===false||solid(x-1,y)===false?HI:BASE
    }else color=solid(x,y-1)||solid(x-1,y)?DARK:MID
  }
  stone.dot(x,y,color)
}
// The rosette of the drawn frame sits on each corner stone.
for(let y=0;y<18;y++)for(let x=0;x<18;x++){
  const color=at(15+x,13+y)
  if(color<0)continue
  const r=color>>16,b=color&255
  const metal=r-b>48&&r<232||r+(color>>8&255)+b<330
  if(!metal||Math.hypot(x-8.6,y-8.6)>9.2)continue
  for(const ox of [3,SPAN-RIM+3])for(const oy of [3,SPAN-RIM+3])stone.dot(ox+x,oy+y,color)
}
stone.save('stone')

// The name plate is a tabula ansata: a tablet with a dovetailed handle on
// either side. The middle column repeats to the length of the name.
const HANDLE=15,H=34,W=HANDLE*2+9
const plate=new Sheet(W+2,H+2,1,1,[1,1])
for(let y=0;y<H;y++)for(let x=0;x<W;x++){
  const dx=Math.min(x,W-1-x),dy=Math.min(y,H-1-y),left=x<W/2,up=y<H/2
  if(dx>=HANDLE-2){
    // The tablet itself, with a raised lip around a sunken field.
    const d=Math.min(dx-HANDLE+2,dy)
    const lit=dy<=dx-HANDLE+2?up:left
    plate.dot(x,y,d===0?OUT:d===1?(lit?WHITE:LOW):d===2?BASE:d===3?(lit?DARK:HI):0xd6b88f)
  }else{
    // The handle widens outwards from the tablet.
    const half=5+Math.round((HANDLE-2-dx)*.62),off=Math.abs(y-(H-1)/2)
    if(off>half)continue
    const rim=half-off<1||dx===0
    plate.dot(x,y,rim?OUT:half-off<2?(up?WHITE:LOW):dx===1?(left?WHITE:LOW):BASE)
  }
}
for(const x of [6,W-7])for(const [i,j,c] of [[0,0,0x9a6a3a],[1,0,0x6b4526],[0,1,0x6b4526],[1,1,0x4a2f1a],[0,-1,OUT],[1,-1,OUT],[0,2,OUT],[1,2,OUT],[-1,0,OUT],[-1,1,OUT],[2,0,OUT],[2,1,OUT]])plate.dot(x-(x>W/2?1:0)+i,H/2-1+j,c)
plate.save('plate')

const ledge=rgba('interface/bar.png',396,168)
const bench=new Sheet(396,92,1,1)
for(let y=0;y<90;y++)for(let x=1;x<395;x++){
  const n=((y+31)*396+x)*4
  if(ledge[n+3]>127)bench.dot(x,y+1,ledge.readUIntBE(n,3))
}
bench.save('ledge')

const marks=new Sheet(52,52,8,4,[2,2])
KEYS.forEach((name,i)=>{
  const data=rgba('interface/'+name+'.png',48,48)
  marks.frame(i)
  for(let y=0;y<48;y++)for(let x=0;x<48;x++){
    const n=(y*48+x)*4
    if(data[n+3]>127)marks.dot(x,y,data.readUIntBE(n,3))
  }
})
marks.save('marks')

// The same pictures at two thirds, for the ledge and the small buttons.
// Weigh the colours by their cover, so no dark rim bleeds into a gap.
const TINY=32
const small=new Sheet(TINY+4,TINY+4,8,4,[2,2])
const lanczos=t=>{t=Math.abs(t);if(t<1e-6)return 1;if(t>=3)return 0;const p=Math.PI*t;return 3*Math.sin(p)*Math.sin(p/3)/(p*p)}
const weights=Array.from({length:TINY},(_,n)=>{
  const ratio=48/TINY,mid=(n+.5)*ratio-.5,list=[]
  for(let i=Math.ceil(mid-3*ratio);i<=mid+3*ratio;i++)if(i>=0&&i<48)list.push([i,lanczos((i-mid)/ratio)])
  const sum=list.reduce((t,[,w])=>t+w,0)
  return list.map(([i,w])=>[i,w/sum])
})
KEYS.forEach((name,k)=>{
  const data=rgba('interface/'+name+'.png',48,48)
  small.frame(k)
  for(let y=0;y<TINY;y++)for(let x=0;x<TINY;x++){
    const sum=[0,0,0,0]
    for(const [j,v] of weights[y])for(const [i,u] of weights[x]){
      const n=(j*48+i)*4,cover=data[n+3]/255*u*v
      for(let c=0;c<3;c++)sum[c]+=data[n+c]*cover
      sum[3]+=cover
    }
    if(sum[3]<.43)continue
    const [r,g,b]=sum.map(v=>Math.max(0,Math.min(255,Math.round(v/sum[3]))))
    small.dot(x,y,r*65536+g*256+b)
  }
})
small.save('marks_small')

// Fine sand behind the text. Its grain is weak enough to read across.
const sand=new Sheet(96,96,1,1)
reseed(1723)
const grain=Array.from({length:96},()=>Array.from({length:96},()=>random()-.5))
for(let y=0;y<96;y++)for(let x=0;x<96;x++){
  let soft=0
  for(let j=-2;j<=2;j++)for(let i=-2;i<=2;i++)soft+=grain[(y+j+96)%96][(x+i+96)%96]
  const shade=Math.round(soft*1.1+grain[y][x]*7)
  const part=v=>Math.max(0,Math.min(255,v+shade))
  sand.dot(x,y,part(216)*65536+part(187)*256+part(146))
}
sand.save('sand',{tile:true})

writeFileSync('game/art/marks.gd','# Generated by artwork/stone.mjs\nextends RefCounted\n\nconst ROW := 8\nconst TILE := 52\nconst SMALL := '+(TINY+4)+'\nconst RIM := '+RIM+'\nconst STEP := '+TILE+'\nconst HANDLE := '+HANDLE+'\nconst KEYS := '+JSON.stringify(KEYS)+'\n')
