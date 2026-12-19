import {rgba} from './source.mjs'
import {rnd,reseed} from './pixels.mjs'

// Eight island shapes in one stone. Each source lends its silhouette and
// light. Tone, contour, grain and lichen are the same on every outcrop.
const W=144,H=108,FOOT=77
const STONE=[0x2a2531,0x413f56,0x5a5c75,0x777989,0x94949b,0xb0aca6,0xcac4b3,0xe2dbc6]
const TINTS=[[0,0,0],[-3,-1,4],[-5,-2,6],[8,3,-5],[0,1,0],[-4,-1,6],[4,1,-2],[2,2,-3]]
const MOSS=[0x2b4a31,0x45703a,0x6c983e,0x9fba4c]
const LICHEN=[0xa9a25a,0xc9c078,0x8f9a63]
// Newly split stone is paler and warmer than the weathered skin.
const BENCH=0xe4ddc7,GLINT=0xf5efdb,WORN=0xd2cbb8,FACE=0xa9a5a2,HOLE=0x7f7e8b,SHADE=0x9a979d,SIDE=0x74738a

const hash=(x,y,n)=>{
  let h=Math.imul(x*374761393+y*668265263+n*2147483647,1274126177)
  h^=h>>>13;h=Math.imul(h,1103515245);return ((h^(h>>>16))>>>0)/4294967296
}
function shade(color,[r,g,b]){
  const part=(n,by)=>Math.max(0,Math.min(255,((color>>n)&255)+by))
  return part(16,r)*65536+part(8,g)*256+part(0,b)
}

function survey(index){
  const source=rgba('granite/'+index+'.png',W,H)
  const tone=new Int8Array(W*H).fill(-1),moss=new Int8Array(W*H).fill(-1)
  const light=new Float32Array(W*H),solidity=n=>source[n*4+3]>=128
  for(let n=0;n<W*H;n++)light[n]=.3*source[n*4]+.59*source[n*4+1]+.11*source[n*4+2]
  // Sharpen facets and crevices against their surroundings first.
  const crisp=new Float32Array(W*H),levels=[]
  for(let y=0;y<H;y++)for(let x=0;x<W;x++){
    const n=W*y+x
    if(!solidity(n))continue
    let sum=0,count=0
    for(let j=-3;j<=3;j++)for(let i=-3;i<=3;i++){
      const u=x+i,v=y+j
      if(u<0||v<0||u>=W||v>=H||!solidity(W*v+u))continue
      sum+=light[W*v+u];count++
    }
    crisp[n]=light[n]+.9*(light[n]-sum/count)
    levels.push(crisp[n])
  }
  levels.sort((a,b)=>a-b)
  const low=levels[Math.floor(levels.length*.03)],high=levels[Math.floor(levels.length*.97)]
  const middle=(levels[levels.length>>1]-low)/(high-low)
  // Bring every source to the same middle grey before it is toned.
  const gamma=Math.max(.6,Math.min(1.9,Math.log(.43)/Math.log(Math.max(.05,Math.min(.95,middle)))))
  for(let n=0;n<W*H;n++){
    if(!solidity(n))continue
    let t=Math.pow(Math.max(0,Math.min(1,(crisp[n]-low)/(high-low))),gamma)
    t=t<.5?2*t*t:1-2*(1-t)*(1-t)
    tone[n]=1+Math.min(6,Math.floor(t*7))
    const r=source[n*4],g=source[n*4+1],b=source[n*4+2]
    if(g>r+14&&g>b+14)moss[n]=Math.min(3,Math.floor(t*4))
  }
  // Loose stones at the foot stay whole. Only the main mass is quarried.
  const mass=new Int32Array(W*H),sizes=[0]
  for(let start=0;start<W*H;start++){
    if(tone[start]<0||mass[start])continue
    const id=sizes.length,queue=[start];let count=0
    mass[start]=id
    while(queue.length){
      const n=queue.pop(),x=n%W;count++
      for(const next of [n-W,n+W,x?n-1:-1,x<W-1?n+1:-1])
        if(next>=0&&next<W*H&&tone[next]>=0&&!mass[next]){mass[next]=id;queue.push(next)}
    }
    sizes.push(count)
  }
  const solid=new Uint8Array(W*H)
  for(let n=0;n<W*H;n++)solid[n]=tone[n]>=0&&sizes[mass[n]]>=90?1:0
  // Benches of uneven width and depth, fixed for the life of the outcrop.
  reseed(4177+index*733)
  const blocks=[];let at=rnd(-5,3)
  while(at<W){
    const to=Math.min(W,at+rnd(8,17))
    blocks.push({from:Math.max(0,at),to,lift:rnd(-6,6),top:rnd(3,5),face:rnd(5,8)})
    at=to
  }
  const chips=[]
  for(let i=0;i<24;i++)chips.push([rnd(-46,46),rnd(6,17),rnd(0,3)])
  const lichen=[]
  for(let i=0;i<11;i++)lichen.push([rnd(22,W-22),rnd(22,74),rnd(0,2)])
  let left=W,right=0,crown=H,foot=0
  for(let n=0;n<W*H;n++)if(solid[n]){
    left=Math.min(left,n%W);right=Math.max(right,n%W)
    crown=Math.min(crown,Math.floor(n/W));foot=Math.max(foot,Math.floor(n/W))
  }
  return {tone,moss,solid,blocks,chips,lichen,tint:TINTS[index],index,left,right,crown,foot}
}
const slabs=Array.from({length:8},(_,i)=>survey(i))

function carve(slab,stage){
  const {tone,solid,blocks}=slab
  // kind 0 weathered, 1 bench top, 2 split face, 3 cast shade, 4 joint
  const kind=new Uint8Array(W*H),keep=new Uint8Array(W*H)
  for(let n=0;n<W*H;n++)keep[n]=tone[n]>=0?1:0
  if(!stage)return {kind,keep}
  // The working face advances from the right in steps one course high.
  // The last stages leave low stubs along the whole foot.
  const progress=stage/6,front=1.05-1.5*progress,depth=.35+.45*progress
  const levels=blocks.map(block=>{
    const from=Math.max(block.from,slab.left),to=Math.min(block.to,slab.right+1)
    let crown=H
    for(let x=from;x<to;x++)for(let y=0;y<crown;y++)if(solid[W*y+x]){crown=y;break}
    if(crown===H)return 0
    const across=((from+to)/2-slab.left)/(slab.right-slab.left)
    const part=Math.max(0,Math.min(1,(across-front)/.6))*depth
    return part?Math.round((crown+part*(slab.foot-crown))/6)*6+(block.lift+6)%3:0
  })
  // A narrow end piece follows its neighbour, so no spire is left standing.
  for(const [b,block] of blocks.entries()){
    const width=Math.min(block.to,slab.right+1)-Math.max(block.from,slab.left)
    if(width>0&&width<9)levels[b]=Math.max(levels[b],levels[b+(block.from<=slab.left?1:-1)]||0)
  }
  const level=b=>levels[b]
  for(let b=0;b<blocks.length;b++){
    const cut=level(b),before=b?level(b-1):cut,block=blocks[b]
    for(let x=block.from;x<block.to;x++){
      let top=-1,foot=-1
      for(let y=0;y<H;y++)if(solid[W*y+x]){if(top<0)top=y;foot=y}
      if(top<0||top>=cut)continue
      // A sliver left at the foot goes with the block above it.
      const through=foot-cut<4
      for(let y=0;y<(through?H:cut);y++)if(solid[W*y+x])keep[W*y+x]=0
      if(cut-top<3||through)continue
      // A low remnant keeps a thin top over its split face.
      const height=foot-cut+1
      const flat=Math.min(block.top,Math.max(1,Math.floor(height/3)))
      const face=Math.min(block.face,height-flat-1)
      const shaded=before<cut-2&&x-block.from<3
      const joint=x===block.from&&b>0
      for(let y=cut;y<H&&y<=cut+flat+face;y++){
        const n=W*y+x
        if(!solid[n])continue
        const row=y-cut
        kind[n]=row<=flat?(shaded?3:1):row<flat+face?(joint?4:2):height>flat+face+2?4:2
      }
    }
  }
  // Knock off any thin tooth the cut leaves standing beside a bench.
  for(let y=0;y<H-5;y++)for(let x=0;x<W;x++){
    if(!keep[W*y+x]||!solid[W*y+x]||(x&&keep[W*y+x-1]))continue
    let end=x
    while(end<W&&keep[W*y+end])end++
    let below=0
    for(let u=x;u<end;u++)below=Math.max(below,span(keep,u,y+5))
    const cutBeside=(x&&solid[W*y+x-1])||(end<W&&solid[W*y+end])
    if(end-x<=6&&below<=9&&cutBeside)for(let u=x;u<end;u++){keep[W*y+u]=0;kind[W*y+u]=0}
  }
  return {kind,keep}
}
function span(keep,x,y){
  if(!keep[W*y+x])return 0
  let from=x,to=x
  while(from>0&&keep[W*y+from-1])from--
  while(to<W-1&&keep[W*y+to+1])to++
  return to-from+1
}

function bank(s,slab,stage,scale,{kind,keep}=carve(slab,stage)){
  const {tone,moss,lichen,tint,index}=slab
  const growth=new Int8Array(W*H).fill(-1)
  for(const [x,y,c] of lichen)for(let j=-1;j<=1;j++)for(let i=-2;i<=2;i++){
    const n=W*(y+j)+x+i
    if(Math.abs(i)+Math.abs(j)*2<3&&hash(x+i,y+j,index)>.3&&tone[n]>=4)growth[n]=c
  }
  const open=(x,y)=>x<0||y<0||x>=W||y>=H||!keep[W*y+x]
  const rim=(x,y)=>!open(x,y)&&(open(x-1,y)||open(x+1,y)||open(x,y-1)||open(x,y+1))
  const feet=[]
  for(let y=0;y<H;y++)for(let x=0;x<W;x++){
    const n=W*y+x
    if(!keep[n])continue
    const edge=rim(x,y)
    const small=!slab.solid[n]
    let color
    if(edge&&(!small||open(x+1,y)||open(x,y+1)))color=STONE[0]
    else if(kind[n]===1)color=rim(x,y-1)?GLINT:hash(x,y,7)<.1?WORN:BENCH
    else if(kind[n]===3)color=SHADE
    else if(kind[n]===2){
      // Plug holes run down the split face at a hand's spacing.
      const hole=(x+index*3)%4===1&&n+W*3<W*H&&kind[n+W*3]===2
      color=hole?HOLE:kind[n-W]===1||kind[n-W]===3?WORN:FACE
    }else if(kind[n]===4)color=STONE[2]
    else if(moss[n]>=0)color=MOSS[moss[n]]
    else if(growth[n]>=0)color=LICHEN[growth[n]]
    else{
      let t=tone[n]
      // Light from the upper left: a bright arris there, a shaded foot opposite.
      if(rim(x-1,y)&&open(x-2,y)||rim(x,y-1)&&open(x,y-2))t=Math.min(7,t+1)
      else if(rim(x+1,y)&&open(x+2,y)||rim(x,y+1)&&open(x,y+2))t=Math.max(1,t-1)
      // Granite grain: a few darker and paler crystals on the open faces.
      const grain=hash(x,y,index)
      if(t>=3&&t<=6)t+=grain<.06?-1:grain>.96?1:0
      color=shade(STONE[t],tint)
    }
    s.exposed=kind[n]===1||kind[n]===3||(!kind[n]&&tone[n]>=5&&!edge)
    s.speck((x-72)*scale,(y-FOOT)*scale,color)
  }
  s.exposed=false
  for(let x=0;x<W;x++)for(let y=H-1;y>=0;y--)if(keep[W*y+x]){
    if(slab.solid[W*y+x])feet.push([x,y])
    break
  }
  return feet
}

// A squared block waits where the last bench was split.
const BLOCK=['...##########.','..#TTTTTTTT#S#','.#TTTTTTTT#SS#','##########SSS#','#FFgFFFgFF#SS#',
  '#FFgFFFgFF#SS#','#FFFFFFFFF#S#.','#FFFFFFFFF##..','###########...']
const INK={'#':STONE[0],T:BENCH,F:FACE,g:HOLE,S:SIDE}
function ashlar(s,x,y){
  for(const [j,row] of BLOCK.entries())for(let i=0;i<row.length;i++)
    if(row[i]!=='.')s.speck(x+i*.5,y+j*.5,INK[row[i]])
}

export function outcrop(s,index,grass,stage=0,blade=null){
  const slab=slabs[index]
  reseed(915+index*1981)
  // The shade hugs the foot and shrinks with the stone.
  const cut=carve(slab,stage)
  let left=W,right=0
  for(let n=0;n<W*H;n++)if(cut.keep[n]&&slab.solid[n]){left=Math.min(left,n%W);right=Math.max(right,n%W)}
  const reach=Math.round((right-left)/4)+2,middle=Math.round((left+right)/4)-36
  if(reach>4){
    s.ellipse(middle+3,3.5,reach,5,0x21402f,58)
    s.ellipse(middle+2,3,reach-4,3.5,0x1b3a31,66)
  }
  grass(-27,3,6);grass(27,5,6)
  const feet=bank(s,slab,stage,.5,cut)
  if(stage){
    const shown=Math.min(slab.chips.length,3+stage*3)
    for(let i=0;i<shown;i++){
      const [x,y,c]=slab.chips[i]
      s.speck(x*.5,y*.5,c%2?FACE:WORN);if(c)s.speck(x*.5+.5,y*.5,c>1?BENCH:WORN)
      s.speck(x*.5,y*.5+.5,STONE[1],150);if(c)s.speck(x*.5+.5,y*.5+.5,STONE[1],150)
    }
    if(stage>1)ashlar(s,index%2?-33:24,5)
    if(stage>3)ashlar(s,index%2?21:-31,7.5)
  }
  // Grass grows over the foot wherever the stone meets the meadow.
  if(blade)for(const [x,y] of feet)if(hash(x,index,5)<.3)blade((x-72)*.5,(y-FOOT)*.5+.5)
  grass(-19,10,5,index%4===0)
  grass(rnd(2,10),12,5)
  grass(22,9,5,index%3===0)
}

export function pebbles(s){
  bank(s,slabs[1],0,.17)
}
