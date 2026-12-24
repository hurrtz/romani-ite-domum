import {Sheet} from './pixels.mjs'
import {rgba} from './source.mjs'

// The Aureus on a tile of sea water. macOS puts its own plate behind an icon
// that is no tile and shrinks it, so the coin brings one along. The tile keeps
// the margins of Apple's template: 824 of 1024 pixels, corners of 186.
const SIZE=1024, TILE=824, CORNER=186
const SOURCE=1024, EDGE=82, COIN=860, WIDTH=722
const TOP=[0x2b,0x68,0x70], BOTTOM=[0x0d,0x2a,0x31]
const coin=shrink(rgba('icon-studies/02-the-aureus.png',SOURCE,SOURCE))
const s=new Sheet(SIZE,SIZE,1,1)
const middle=(SIZE-1)/2, radius=WIDTH/2
for(let y=0;y<SIZE;y++)for(let x=0;x<SIZE;x++){
  const dx=Math.max(0,Math.abs(x-middle)-TILE/2+CORNER), dy=Math.max(0,Math.abs(y-middle)-TILE/2+CORNER)
  const cover=clamp(CORNER-Math.hypot(dx,dy)+.5)
  if(!cover)continue
  const depth=clamp((y-(SIZE-TILE)/2)/TILE)
  // The shadow of the coin falls down on the tile and fades over 44 pixels.
  const far=Math.hypot(x-middle,y-middle-14)-radius
  const shade=1-.5*clamp(1-(far+14)/44)**2
  const rgb=TOP.map((c,i)=>(c+(BOTTOM[i]-c)*depth)*shade)
  const u=x-(SIZE-WIDTH)/2, v=y-(SIZE-WIDTH)/2
  if(u>=0&&v>=0&&u<WIDTH&&v<WIDTH){
    const n=4*(v*WIDTH+u), a=clamp(coin[n+3])
    for(let i=0;i<3;i++)rgb[i]=rgb[i]*(1-a)+Math.max(0,coin[n+i])
  }
  const [r,g,b]=rgb.map(c=>Math.min(255,Math.round(c)))
  s.dot(x,y,r*65536+g*256+b,Math.round(255*cover))
}
s.save('icon')

function clamp(v){return Math.max(0,Math.min(1,v))}

// Lanczos over three lobes, first along the rows and then along the columns,
// with the colours weighted by their opacity.
function shrink(from){
  const kernel=d=>d===0?1:Math.abs(d)>=3?0:3*Math.sin(Math.PI*d)*Math.sin(Math.PI*d/3)/(Math.PI*d)**2
  const ratio=COIN/WIDTH
  const taps=Array.from({length:WIDTH},(_,n)=>{
    const at=(n+.5)*ratio-.5, list=[]
    for(let i=Math.ceil(at-3*ratio);i<=at+3*ratio;i++)list.push([Math.max(0,Math.min(COIN-1,i)),kernel((i-at)/ratio)])
    const sum=list.reduce((t,e)=>t+e[1],0)
    return list.map(([i,w])=>[i,w/sum])
  })
  const rows=new Float64Array(COIN*WIDTH*4), out=new Float64Array(WIDTH*WIDTH*4)
  for(let y=0;y<COIN;y++)for(let x=0;x<WIDTH;x++)for(const [i,w] of taps[x]){
    const n=4*((y+EDGE)*SOURCE+i+EDGE), a=from[n+3]/255, t=4*(y*WIDTH+x)
    for(let c=0;c<3;c++)rows[t+c]+=w*a*from[n+c]
    rows[t+3]+=w*a
  }
  for(let y=0;y<WIDTH;y++)for(const [i,w] of taps[y])for(let x=0;x<4*WIDTH;x++)out[4*WIDTH*y+x]+=w*rows[4*WIDTH*i+x]
  return out
}
