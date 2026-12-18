import {rgba} from './source.mjs'

// Register the base of each illustration on the hinge of the trunk.
// Derive a depth per branch from its crown in the original tree model.
// The visible samples share the branch's depth and cut order, so bark
// and leaves turn together and individual limbs fall away during trimming.
const crowns=new Map()
function crown(tree,branches){
  const key=tree.id+(tree.variant?20:0)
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
