import { rnd, random, reseed } from './pixels.mjs'
import { W, H, clamp, sea, mix, Panorama, backdrop } from './bay.mjs'
import { cliff } from './headland.mjs'
import { harbour } from './haven.mjs'
import { ridge } from './balcony.mjs'
import { painting } from './travellers.mjs'
import { lettering } from './lettering.mjs'

const sky=backdrop(), land=new Panorama()
cliff(land)
harbour(land)

function covered(x,y){
  return x>=0&&x<W&&y>=0&&y<H&&land.data[(y+1)*land.stride+1+(x+1)*4+3]>0
}
// Morning haze separates the far terraces from the closer headland.
// The eaves, masonry and lit windows all contribute to the reflection.
function sunlight(s){
  for(let y=0;y<345;y++)for(let x=0;x<W;x++){
    if(!covered(x,y))continue
    const light=Math.exp(-((x-614)**2)/15000)*.36
    const tint=Math.round((.09*clamp((270-y)/95)+light)*32)/32
    let c=mix(s.colour(x,y),0xffbd70,tint)
    c=mix(c,0x563a75,x<600?.14:.03)
    s.dot(x,y,c)
  }
}
function reflection(s){
  reseed(7713552)
  const waterline=[]
  for(let x=0;x<W;x++){
    let y=344
    while(y>sea&&!covered(x,y))y--
    waterline.push(y)
  }
  for(let y=sea;y<H;y++){
    let wave=rnd(-2,2)
    for(let x=0;x<W;x++){
      const delta=y-waterline[x]
      if(delta<0||delta>161)continue
      if(random()<.18)wave=rnd(-7,7)
      const u=x+Math.round(.09*delta*wave)
      if(u<0||u>=W||waterline[u]===sea||y<waterline[u])continue
      const v=waterline[u]-Math.round((y-waterline[u])*1.34+.3*wave)
      if(!covered(u,v))continue
      const c=land.colour(u,v)
      const glow=(c>>16)>190
      const ratio=clamp(.85-delta/175)*(.74+.028*wave)
      const a=mix(c,glow?0xff7637:0x33244b,glow?.15:.52)
      s.dot(x,y,mix(s.colour(x,y),a,ratio))
    }
  }
}

sunlight(land)
reflection(sky)
sky.save('horizon')
land.save('headland')
lettering().save('wordmark')
ridge().save('bluff')
painting().save('travellers')
