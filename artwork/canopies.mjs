import {trees} from './arboretum.mjs'
import {rgba} from './source.mjs'

// Register the base of each illustration on the hinge of the trunk.
// Derive a depth per branch from its crown in the original tree model.
// The visible samples share the branch's depth and cut order, so bark
// and leaves turn together and individual limbs fall away during trimming.
const crowns=new Map()
function crown(tree,branches){
  const key=tree.id+(tree.variant??0)*trees.length
  const id=key+':'+(tree.growth??1)
  if(crowns.has(id))return crowns.get(id)
  const pixels=rgba('woodland/'+key+'.png',128,160)
  let top=160,base=0
  for(let n=0;n<128*160;n++)if(pixels[4*n+3]>100){
    top=Math.min(top,n>>7)
    base=Math.max(base,n>>7)
  }
  let weight=0,centre=0
  for(let y=base-8;y<=base;y++)for(let x=0;x<128;x++){
    if(pixels[(y*128+x)*4+3]<100)continue
    centre+=x
    weight++
  }
  centre/=weight
  const sy=2*tree.h/(base-top)
  const sx=Math.min(sy,tree.w/32,128/Math.max(centre,128-centre))
  const points=[]
  for(let j=0;j<=2*tree.h;j++){
    const y=base-Math.round(j/sy)
    for(let i=Math.ceil(-centre*sx);i<Math.floor((128-centre)*sx);i++){
      const x=Math.round(centre+i/sx)
      if(x<0||x>=128)continue
      const offset=4*(y*128+x)
      if(pixels[offset+3]<84)continue
      const colour=pixels.readUIntBE(offset,3)
      let best=Infinity,depth=0,cut=0
      if(j>tree.h*.39){
        for(let n=0;n<branches.length;n++){
          const [a,b,c]=branches[n].end
          const d=(2*a-i)**2+(2*c-b-j)**2
          if(d>=best)continue
          best=d
          depth=b*.48
          cut=1+n*7%5
        }
      }
      points.push({v:[i*.5,depth,(j+depth)*.5],colour,cut})
    }
  }
  points.sort((a,b)=>a.v[1]-b.v[1])
  crowns.set(id,points)
  return points
}

// The drawn roots, the stump and the falling stem take their bark from
// the foot of the same illustration, so a birch keeps a pale stump and
// a pine a red one. Seven tones run from the contour to the highlight
// and lean towards the lit side, which is what the eye reads as the bark.
const feet=new Map()
export function footing(tree){
  const key=tree.id+(tree.variant??0)*trees.length
  if(feet.has(key))return feet.get(key)
  const pixels=rgba('woodland/'+key+'.png',128,160)
  const solid=(x,y)=>pixels[(y*128+x)*4+3]>100
  let top=160,base=0
  for(let n=0;n<128*160;n++)if(pixels[4*n+3]>100){
    top=Math.min(top,n>>7)
    base=Math.max(base,n>>7)
  }
  // The trunk is the run of pixels that stands on the lowest rows.
  let lo=128,hi=-1
  for(let y=base-5;y<=base-2;y++)for(let x=0;x<128;x++)if(solid(x,y)){
    lo=Math.min(lo,x)
    hi=Math.max(hi,x)
  }
  // The contour of a thin trunk would darken every tone. Read the bark
  // between the two edges and keep the contour for the first tone only.
  const rim=[],found=[]
  for(let y=base-26;y<=base;y++)for(let x=lo-1;x<=hi+1;x++){
    if(x<1||x>=127||!solid(x,y))continue
    const o=(y*128+x)*4
    const inner=solid(x-1,y)&&solid(x+1,y)
    ;(inner?found:rim).push([pixels[o],pixels[o+1],pixels[o+2]])
  }
  if(found.length<12)found.push(...rim)
  const light=c=>c[0]*.3+c[1]*.59+c[2]*.11
  found.sort((a,b)=>light(a)-light(b))
  rim.sort((a,b)=>light(a)-light(b))
  const blend=part=>{
    const mean=n=>Math.round(part.reduce((sum,c)=>sum+c[n],0)/part.length)
    return (mean(0)<<16)|(mean(1)<<8)|mean(2)
  }
  const tone=(from,to)=>blend(found.slice(Math.floor(from*found.length),Math.max(Math.floor(from*found.length)+1,Math.ceil(to*found.length))))
  const scale=2*tree.h/(base-top)
  const foot={
    half:(hi-lo+1)*scale/4,
    bark:[blend((rim.length?rim:found).slice(0,Math.max(1,Math.ceil((rim.length||found.length)*.3)))),tone(.1,.3),tone(.3,.55),tone(.55,.75),tone(.75,.9),tone(.9,.97),tone(.97,1)]
  }
  feet.set(key,foot)
  return foot
}

export function paint(model){
  const {s,tree,branches,standing,turn,trim}=model
  if(trim>=5)return
  for(const sample of crown(tree,branches)){
    const {v,colour,cut}=sample
    if(!standing&&(v[2]<6||trim>=cut&&trim))continue
    const [x,y]=model.p(v)
    s.exposed=cut!==0
    // Close half-pixel gaps between neighbouring samples as the crown
    // swings down and the tips touch the ground.
    if(turn>.08){
      s.dot(x+1,y,colour)
      s.dot(x,y+1,colour)
    }
    s.dot(x,y,colour)
  }
  s.exposed=false
}
