import {rgba} from './source.mjs'
import {rnd,reseed} from './pixels.mjs'

// Eight shapes in one stone, painted as weathered boulders. The paint stays
// as it is, a little greyer. Only the quarried steps are drawn here.
const W=144,H=108,FOOT=77
const INKED=0x2f2c33
const MOSS=[0x34502f,0x486b35,0x5f8439,0x7d9a45]
// Newly split stone is paler than the weathered skin, not white.
const BENCH=0xc2b9ab,GLINT=0xd3cbbd,WORN=0xaea59b,FACE=0x938d8a,HOLE=0x706c70,SIDE=0x6a676e
// The boulders of each picture from back to front, by points inside them.
// The painted outlines between them do the rest.
const BOULDERS=[
  [[[66,26],[42,42],[54,36]],[[58,52]],[[90,48]],[[80,69]]],
  [[[61,38],[45,45]],[[106,50]],[[42,72]],[[76,69]]],
  [[[65,24]],[[105,57]],[[72,57]],[[37,48]],[[50,63]]],
  [[[61,47],[86,29]],[[76,57],[106,42]],[[110,64]],[[23,76]]],
  [[[65,31]],[[32,54]],[[97,55]],[[62,68]]],
  [[[68,24],[63,46]],[[46,36]],[[88,49]]],
  [[[42,23]],[[62,40]],[[100,48]],[[50,62]],[[95,68]]],
  [[[96,33]],[[53,46]],[[83,53]],[[46,66]]],
]
// How much stone is left after each sixth of the work.
const LEFT=[1,.86,.7,.53,.37,.23,.12]

const hash=(x,y,n)=>{
  let h=Math.imul(x*374761393+y*668265263+n*2147483647,1274126177)
  h^=h>>>13;h=Math.imul(h,1103515245);return ((h^(h>>>16))>>>0)/4294967296
}
const mix=(a,b,u)=>[16,8,0].reduce((c,n)=>c+(Math.round(((a>>n)&255)*(1-u)+((b>>n)&255)*u)<<n),0)
const luma=c=>.3*(c>>16)+.59*((c>>8)&255)+.11*(c&255)

function survey(index){
  const source=rgba('granite/'+index+'.png',W,H)
  const tone=new Int8Array(W*H).fill(-1),moss=new Int8Array(W*H).fill(-1),paint=new Int32Array(W*H)
  const spot=(x,y)=>x<0||y<0||x>=W||y>=H?-1:W*y+x
  const drawn=new Uint8Array(W*H),green=new Uint8Array(W*H)
  for(let n=0;n<W*H;n++){
    if(source[n*4+3]<128)continue
    const [r,g,b]=source.subarray(n*4,n*4+3)
    drawn[n]=1
    if(g>=r-3&&b<g*.72)green[n]=1
  }
  // The painted turf around the stones is another green than our meadow.
  // Peel it off from the outside, together with its stray light dots; the
  // game's own grass grows there. Moss higher up on the stone stays.
  for(let pass=0;pass<30;pass++){
    const off=[]
    for(let n=0;n<W*H;n++){
      if(!drawn[n])continue
      const x=n%W,y=(n-x)/W
      const around=[spot(x-1,y),spot(x+1,y),spot(x,y-1),spot(x,y+1)]
      const open=around.filter(m=>m<0||!drawn[m]).length
      if(open&&(green[n]||open>2))off.push(n)
    }
    if(!off.length)break
    for(const n of off)drawn[n]=0
  }
  for(let n=0;n<W*H;n++){
    if(!drawn[n])continue
    const color=source.readUIntBE(n*4,3),l=luma(color)
    tone[n]=Math.max(1,Math.min(7,Math.round(l/26)))
    if(green[n])moss[n]=Math.max(0,Math.min(3,Math.floor((l-45)/28)))
    const grey=[16,8,0].reduce((c,k,i)=>c+(Math.max(0,Math.min(255,Math.round(l*1.06+[0,-1,3][i])))<<k),0)
    paint[n]=mix(color,grey,.62)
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
  // Stones of a few pixels are crumbs of the turf that was peeled off.
  for(let n=0;n<W*H;n++)if(tone[n]>=0&&sizes[mass[n]]<14)tone[n]=moss[n]=-1
  const solid=new Uint8Array(W*H)
  for(let n=0;n<W*H;n++)solid[n]=tone[n]>=0&&sizes[mass[n]]>=170?1:0
  // Every pixel belongs to the boulder it reaches without crossing a dark line.
  const owner=new Int8Array(W*H).fill(-1),far=new Float64Array(W*H).fill(Infinity),queue=[]
  for(const [b,points] of BOULDERS[index].entries())for(const [x,y] of points){
    if(!solid[W*y+x])throw Error('Granite '+index+': no stone at '+x+','+y)
    far[W*y+x]=0;owner[W*y+x]=b;queue.push(W*y+x)
  }
  while(queue.length){
    let best=0
    for(let i=1;i<queue.length;i++)if(far[queue[i]]<far[queue[best]])best=i
    const n=queue[best];queue[best]=queue[queue.length-1];queue.pop()
    const x=n%W,y=(n-x)/W
    for(const m of [spot(x-1,y),spot(x+1,y),spot(x,y-1),spot(x,y+1)]){
      if(m<0||!solid[m])continue
      const dark=Math.max(0,105-luma(paint[m])),d=far[n]+1+dark*dark/12
      if(d>=far[m])continue
      if(far[m]===Infinity)queue.push(m)
      far[m]=d;owner[m]=owner[n]
    }
  }
  reseed(4177+index*733)
  const chips=[]
  for(let i=0;i<24;i++)chips.push([rnd(-46,46),rnd(6,17),rnd(0,3)])
  return {tone,moss,paint,solid,owner,chips,index}
}
const slabs=Array.from({length:8},(_,i)=>survey(i))

// Take the boulders away from back to front. The one being worked is split:
// its lower part stays, with a fresh flat top seen from above.
function carve(slab,stage){
  const {tone,solid,owner,index}=slab
  // kind 0 weathered, 1 fresh top, 2 its front edge, 3 the split below it
  const kind=new Uint8Array(W*H),keep=new Uint8Array(W*H)
  for(let n=0;n<W*H;n++)keep[n]=tone[n]>=0?1:0
  if(!stage)return {kind,keep}
  const areas=BOULDERS[index].map(()=>0)
  for(let n=0;n<W*H;n++)if(solid[n]&&owner[n]>=0)areas[owner[n]]++
  let gone=(1-LEFT[stage])*areas.reduce((a,b)=>a+b)
  for(let b=0;b<areas.length&&gone>0;b++){
    // The last boulder never goes completely.
    const last=b===areas.length-1,share=Math.min(gone/areas[b],last?.62:9);gone-=areas[b]
    if(share<.12)break
    const mine=[]
    for(let n=0;n<W*H;n++)if(owner[n]===b&&solid[n])mine.push(n)
    if(share>.72){for(const n of mine)keep[n]=0;continue}
    // Find the height at which the right part of the boulder is left.
    const slope=[.16,-.12,.2,.1][(b+index)%4]
    const height=n=>((n/W)|0)-slope*(n%W)
    const order=mine.map(height).sort((p,q)=>p-q),level=order[Math.floor(share*order.length)]
    let from=W,to=0
    for(const n of mine)if(Math.abs(height(n)-level)<1.5){from=Math.min(from,n%W);to=Math.max(to,n%W)}
    const middle=(from+to)/2,wide=Math.max(3,(to-from)/2+.5),deep=Math.min(7,Math.max(2.5,wide*.24))
    for(const n of mine){
      const x=n%W,u=(x-middle)/wide,chip=(hash(x>>2,b,index)-.5)*1.2
      const high=height(n)-level+chip
      const lens=Math.abs(u)<1?deep*Math.sqrt(1-u*u):0
      if(high<-lens){keep[n]=0;continue}
      if(high<lens)kind[n]=high>lens-1.2?2:1
      else if(high<lens+3+2*hash(x,b,index+3))kind[n]=3
    }
  }
  // Crumbs that hang in the air where two boulders met go with them.
  const seen=new Uint8Array(W*H)
  for(let start=0;start<W*H;start++){
    if(!keep[start]||!solid[start]||seen[start])continue
    const part=[start];seen[start]=1
    for(let i=0;i<part.length;i++){
      const n=part[i],x=n%W
      for(const m of [n-W,n+W,x?n-1:-1,x<W-1?n+1:-1])
        if(m>=0&&m<W*H&&keep[m]&&solid[m]&&!seen[m]){seen[m]=1;part.push(m)}
    }
    if(part.length<60)for(const n of part)keep[n]=kind[n]=0
  }
  return {kind,keep}
}

function bank(s,slab,stage,scale,{kind,keep}=carve(slab,stage)){
  const {tone,moss,paint,index}=slab
  const open=(x,y)=>x<0||y<0||x>=W||y>=H||!keep[W*y+x]
  const rim=(x,y)=>!open(x,y)&&(open(x-1,y)||open(x+1,y)||open(x,y-1)||open(x,y+1))
  const feet=[]
  for(let y=0;y<H;y++)for(let x=0;x<W;x++){
    const n=W*y+x
    if(!keep[n])continue
    const edge=rim(x,y)
    let color
    // A cut edge gets a hard line; the painted outline is only firmed up.
    if(edge&&kind[n])color=mix(WORN,INKED,kind[n]===1?.62:.85)
    else if(kind[n]===1)color=hash(x,y,7)<.09?WORN:hash(x>>2,y>>1,index)>.72?GLINT:BENCH
    else if(kind[n]===2)color=WORN
    else if(kind[n]===3)color=mix(paint[n],(x+index*3)%7===1?HOLE:FACE,.6)
    else if(moss[n]>=0)color=MOSS[moss[n]]
    else color=edge?mix(paint[n],INKED,open(x,y+1)||open(x+1,y)?.55:.35):paint[n]
    s.exposed=kind[n]===1||(!kind[n]&&tone[n]>=5&&!edge&&moss[n]<0)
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
const INK={'#':INKED,T:BENCH,F:FACE,g:HOLE,S:SIDE}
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
      s.speck(x*.5,y*.5+.5,INKED,120);if(c)s.speck(x*.5+.5,y*.5+.5,INKED,120)
    }
    if(stage>1)ashlar(s,index%2?-33:24,5)
    if(stage>3)ashlar(s,index%2?21:-31,7.5)
  }
  // Grass grows over the foot wherever the stone meets the meadow.
  if(blade)for(const [x,y] of feet)if(hash(x,index,5)<.42)blade((x-72)*.5,(y-FOOT)*.5+.5)
  grass(-19,10,5,index%4===0)
  grass(rnd(2,10),12,5)
  grass(22,9,5,index%3===0)
}

export function pebbles(s){
  bank(s,slabs[1],0,.17)
}
