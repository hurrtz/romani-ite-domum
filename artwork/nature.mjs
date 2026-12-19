import { Masonry } from './masonry.mjs'
import {rgba} from './source.mjs'
import { undergrowth } from './undergrowth.mjs'
import { reseed, rnd, random, pick, palette } from './pixels.mjs'

import {outcrop,pebbles} from './outcrops.mjs'
import {meadow} from './meadow.mjs'
let s = new Masonry(128,160,4,10,[64,128])
const moss = palette('263c35 476133 67883b 95a737 d7c84c')

const blades = palette('2c5630 3d7634 5a9839 84b743 b7d25a')
const petals = [0xfffaf0,0xffdb52,0xc373bd,0xef6731,0x8fb7e8]
// A tuft fans out from one root. Blades darken towards the ground and
// catch the light at the tip, so a clump reads on the bright meadow.
function tuft(x,y,size,flower,count=rnd(4,7)){
  for(let i=-1;i<=1;i++)s.speck(x+i*.5,y+.5,blades[0],120)
  for(let i=0;i<count;i++){
    const lean=count>1?(i-(count-1)/2)/((count-1)/2):0
    const height=Math.max(2,Math.round(size*(1-.4*Math.abs(lean)))+rnd(-1,1))
    const root=x+Math.round(lean*2)*.5
    for(let k=0;k<height;k++){
      const color=k===0?blades[0]:k<height*.45?blades[1]:k<height-1?blades[2+i%2]:blades[4]
      s.speck(root+Math.round(lean*k*k/(height*1.3))*.5,y-k*.5,color)
    }
    if(!flower&&size>5&&random()<.14){
      const tip=root+Math.round(lean*height/1.3)*.5
      s.speck(tip,y-height*.5,0xe7dc97);s.speck(tip,y-height*.5-.5,0xd3c675)
    }
  }
  if(flower){
    const color=pick(petals),top=y-size*.5-.5
    s.speck(x-.5,top,color);s.speck(x+.5,top,color);s.speck(x,top-.5,color);s.speck(x,top+.5,color)
    s.speck(x,top,color===0xffdb52?0xef8a2c:0xffdb52)
  }
}
function grass(x,y,r,flowers=false){
  const tufts=[]
  for(let i=0;i<Math.max(2,Math.round(r*.9));i++){
    const dx=rnd(-r,r), dy=rnd(-Math.ceil(r/3),Math.ceil(r/3))
    if(dx*dx+dy*dy*8>r*r) continue
    tufts.push([x+dx,y+dy,rnd(4,8),flowers&&random()<.4])
  }
  tufts.sort((a,b)=>a[1]-b[1])
  for(const item of tufts)tuft(...item)
}
const sprig=(x,y)=>tuft(x,y,rnd(2,4),false,rnd(2,3))
function shadow(x,y,r){
  s.ellipse(x+8,y+1,r+5,Math.round(r*.44),0x1b382f,72)
  s.ellipse(x+3,y,r,Math.round(r*.4),0x163127,77)
  for(let i=0;i<r;i++) s.ellipse(x+rnd(-r,r),y+rnd(-6,7),rnd(2,7),rnd(1,3),0x17302a,65)
}
// Use the original understory silhouettes for the little meadow and
// shore accents too. These patches never claim a building site.
for(const [id,piece] of [[0,'rose-2'],[1,'aloe-1'],[4,'bilberry-2'],[5,'juniper-1'],
  [8,'fern-2'],[10,'aloe-4'],[12,'iris-2'],[13,'rose-1'],[23,'bilberry-4']]){
  s.frame(id);reseed(179+id);shadow(0,0,19)
  const data=rgba('understory/'+piece+'.png',112,88)
  s.exposed=true
  for(let y=0;y<88;y++)for(let x=0;x<112;x++){
    const at=(112*y+x)*4
    if(data[at+3])s.speck((x-56)*.36,(y-71)*.36,data.readUIntBE(at,3),data[at+3])
  }
}
undergrowth(s)
for (const [i,id] of [6,7,16,17,18,19,20,21].entries()){
  s.frame(id);outcrop(s,i,grass,0,sprig)
}
s.frame(22);grass(-4,-2,18);pebbles(s);grass(5,5,8,true)
reseed(3491)
s.frame(9);grass(-17,-6,17,true);grass(9,-1,20,true);grass(-8,8,11)
s.frame(11); shadow(0,0,16);pebbles(s);grass(4,4,8)
s.frame(15)
for(let j=0;j<9;j++) grass(rnd(-38,38),rnd(-9,9),rnd(4,10))
meadow(s)
s.winter('nature',2)
s.save('nature')

// Six progressively exposed faces for each of the eight island shapes.
s=new Masonry(108,96,8,6,[54,68])
for(let step=1;step<=6;step++)for(let i=0;i<8;i++){
  s.frame((step-1)*8+i)
  outcrop(s,i,grass,step,sprig)
}
s.winter('granite',2,null,[128,256])
s.save('granite')
