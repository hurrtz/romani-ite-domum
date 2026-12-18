import {readFileSync} from 'node:fs'
import {Seasonal} from './winter.mjs'
import {pack} from './atlas.mjs'
import {rgba} from './source.mjs'

const {plants}=JSON.parse(readFileSync(new URL('understory/manifest.json',import.meta.url)))
const count=plants.length*4
const shrubs=new Seasonal(124,100,4,plants.length*2,[62,77])
// Give the same plant autumn leaves. Preserve flowers, fruit and bark.
// Berries darken behind the golden leaves and the rose develops hips.
function colour(kind,r,g,b,late){
  // The ink on an isolated sprite is nearly black. In the grass the
  // same edge picks up reflected green from below the canopy.
  if(r+g+b<94)return 0x243220
  if(kind===0&&g>b*1.55&&g>r*.71){
    r=Math.round(r*.78)
    g=Math.min(244,Math.round(1.09*g+8))
  }
  if(late){
    if(kind===0&&r>175&&r>b+17&&g>b*.75&&b>89)
      return (r-19)<<16|Math.round(g*.4)<<8|Math.round(b*.24)
    if(kind!==3&&kind!==5&&g>b&&g>r*.82){
      const red=Math.min(255,Math.round(.76*r+.72*g))
      const green=Math.round(g*(kind===1?.58:.78))
      return red<<16|green<<8|Math.round(b*.76)
    }
  }
  return r<<16|g<<8|b
}

for(let i=0;i<count;i++){
  const kind=Math.floor(i/4), {name,width:w,height:h}=plants[kind]
  const pixels=rgba('understory/'+name+'-'+(i%4+1)+'.png',w,h)
  for(const late of [false,true]){
    shrubs.frame(i+(late?count:0))
    shrubs.ellipse(0,0,35,7,0x211c14,65)
    shrubs.exposed=true
    for(let y=0;y<h;y++)for(let x=0;x<w;x++){
      const at=(y*w+x)*4
      if(pixels[at+3]<64)continue
      shrubs.dot(x-56,y-71,colour(kind,pixels[at],pixels[at+1],pixels[at+2],late),pixels[at+3])
    }
  }
}
shrubs.winter('shrub',2,id=>({id:id%count,needle:Math.floor((id%count)/4)===3}))
pack(shrubs,'thickets',2)
