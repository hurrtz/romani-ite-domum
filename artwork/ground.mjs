// The materials of the ground, one below the other, in the order of the
// layers in view/land.gdshader. Each repeats without a seam. The colour is
// the painted one; alpha holds how light a pixel is within its material,
// from 1 to 255, so that the shader can recolour it, let one material
// settle into the hollows of the next and lay snow on the lit side.
import {Sheet} from './pixels.mjs'
import {rgba} from './source.mjs'

const NAMES=['grass','rock','sand','swamp','snow','lava','soil']
const FULL=256,RIM=4,LAP=40,SIZE=FULL-2*RIM-LAP
const wide=SIZE+LAP

// The cheapest path across a strip `lap` wide and `long` long, starting and
// ending at the same place so that it closes round the edge as well.
function seam(cost,long,lap){
  let best=null
  for(let start=2;start<lap-2;start++){
    const sum=[],from=[]
    for(let i=0;i<long;i++){
      sum.push(new Float64Array(lap).fill(Infinity));from.push(new Int16Array(lap))
      for(let j=0;j<lap;j++){
        if(!i){if(j===start)sum[0][j]=cost(0,j);continue}
        for(let k=Math.max(0,j-1);k<=Math.min(lap-1,j+1);k++)
          if(sum[i-1][k]<sum[i][j]){sum[i][j]=sum[i-1][k];from[i][j]=k}
        sum[i][j]+=cost(i,j)
      }
    }
    let end=start
    for(const j of [start-1,start+1])if(sum[long-1][j]<sum[long-1][end])end=j
    if(!best||sum[long-1][end]<best.total){
      const path=[];let at=end
      for(let i=long-1;i>=0;i--){path[i]=at;at=from[i][at]}
      best={total:sum[long-1][end],path}
    }
  }
  return best.path
}

// A material fills its frame to the edge; there is no gutter to check.
class Cloth extends Sheet { checkFrames(){} }
const sheet=new Cloth(SIZE,SIZE,1,NAMES.length)
for(const [layer,name] of NAMES.entries()){
  const raw=rgba('./ground/'+name+'.png',FULL,FULL)
  // Leave out the outermost pixels, which the generator draws as a frame.
  let img=(x,y)=>{const p=((y+RIM)*FULL+x+RIM)*4;return [raw[p],raw[p+1],raw[p+2]]}
  const differ=(a,b)=>(a[0]-b[0])**2+(a[1]-b[1])**2+(a[2]-b[2])**2
  // Close the left and right edge, then the upper and lower one.
  const across=[]
  const cutX=seam((y,x)=>differ(img(x,y),img(x+SIZE,y)),wide,LAP)
  for(let y=0;y<wide;y++)for(let x=0;x<SIZE;x++)across[y*SIZE+x]=img(x<cutX[y]?x+SIZE:x,y)
  const cutY=seam((x,y)=>differ(across[y*SIZE+x],across[(y+SIZE)*SIZE+x]),SIZE,LAP)
  const tile=[]
  for(let y=0;y<SIZE;y++)for(let x=0;x<SIZE;x++)tile[y*SIZE+x]=across[(y<cutY[x]?y+SIZE:y)*SIZE+x]
  // Even out light and dark areas larger than a feature of the material,
  // so that the repeat does not show from afar.
  const light=tile.map(([r,g,b])=>.3*r+.59*g+.11*b)
  const mean=light.reduce((a,b)=>a+b)/light.length
  const R=26,blur=(src,dx,dy)=>src.map((_,i)=>{
    let sum=0;const x=i%SIZE,y=(i-x)/SIZE
    for(let k=-R;k<=R;k++)sum+=src[((y+k*dy+SIZE)%SIZE)*SIZE+(x+k*dx+SIZE)%SIZE]
    return sum/(2*R+1)
  })
  const broad=blur(blur(light,1,0),0,1)
  const even=tile.map((c,i)=>{const k=1+.7*(mean/broad[i]-1);return c.map(v=>Math.min(255,Math.round(v*k)))})
  const lit=even.map(([r,g,b])=>.3*r+.59*g+.11*b)
  const sorted=[...lit].sort((a,b)=>a-b)
  const low=sorted[Math.floor(sorted.length*.02)],high=sorted[Math.floor(sorted.length*.98)]
  sheet.frame(layer)
  for(let y=0;y<SIZE;y++)for(let x=0;x<SIZE;x++){
    const i=y*SIZE+x,[r,g,b]=even[i]
    const a=Math.max(1,Math.min(255,Math.round(1+254*(lit[i]-low)/(high-low))))
    sheet.dot(x,y,(r<<16)|(g<<8)|b,a)
  }
}
sheet.save('ground')
