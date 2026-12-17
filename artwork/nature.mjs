import { Masonry } from './masonry.mjs'
import { undergrowth } from './undergrowth.mjs'
import { reseed, rnd, random, pick, palette } from './pixels.mjs'

import {outcrop,pebbles} from './outcrops.mjs'
import {meadow} from './meadow.mjs'
let s = new Masonry(128,160,4,10,[64,128])
const ash = palette('183932 215239 326a38 4b882e 70a032 93ba32 c2da49 e1e75a')
const oak = palette('213834 2d4d34 416229 56802d 81932b 9eb42d c5c93c efe455')
const moss = palette('263c35 476133 67883b 95a737 d7c84c')

function grass(x,y,r,flowers=false){
  for(let i=0;i<r*3;i++) {
    const dx=rnd(-r,r), dy=rnd(-Math.ceil(r/3),Math.ceil(r/3))
    if(dx*dx+dy*dy*8>r*r) continue
    const a=x+dx,b=y+dy
    s.line(a-1,b,a+2,b,moss[0],110)
    const ht=rnd(2,5)
    s.line(a,b,a-2,b-ht,pick(moss));s.line(a,b,a+1,b-ht+1,pick(moss.slice(2)))
    if(flowers && random()<0.45){
      s.rect(a-2,b-ht-1,2,2,pick([0xfffaf0,0xffdb52,0xc373bd,0xef6731]))
      s.dot(a-3,b-ht,0xffedb5)
    }
  }
}
function shadow(x,y,r){
  s.ellipse(x+8,y+1,r+5,Math.round(r*.44),0x1b382f,72)
  s.ellipse(x+3,y,r,Math.round(r*.4),0x163127,77)
  for(let i=0;i<r;i++) s.ellipse(x+rnd(-r,r),y+rnd(-6,7),rnd(2,7),rnd(1,3),0x17302a,65)
}
function leaves(x,y,r,c,l) {
  s.exposed = true
  const ht=Math.round(.8*r)
  const tone=n=>c[Math.max(0, Math.min(7,n))]
  s.ellipse(x,y,r,ht,tone(l-2))
  for(let i=0;i<r*3;i++) {
    const a=random()*Math.PI*2
    const u=x+Math.sin(a)*r*.9,v=y+Math.cos(a)*ht*.91
    s.ellipse(u,v,rnd(2,4),rnd(1,3),tone(l-3))
  }
  s.ellipse(x-1,y-2,r-1,ht-1,tone(l-1))
  const berries=[]
  for(let i=0;i<r*r*.85;i++) {
    const u=rnd(-r,r), v=rnd(-ht,ht)
    if(u*u/(r*r)+v*v/(ht*ht)>1) continue
    berries.push([u,v,Math.round(l-(u*.56+v*.93)/r*1.6+random()*.85)])
  }
  berries.sort((a,b)=>b[1]-a[1])
  for (let [u,v,id] of berries) {
    const w=rnd(1,4)
    s.line(x+u-1,y+v+1,x+u+w-1,y+v+1,tone(id-1))
    s.line(x+u,y+v,x+u+w,y+v,tone(id))
    if(random()<.66) s.line(x+u,y+v-1,x+u+1,y+v-1,tone(id+1))
  }
  s.exposed = false
}
undergrowth(s)
for (const [i,id] of [6,7,16,17,18,19,20,21].entries()){
  s.frame(id);outcrop(s,i,grass)
}
s.frame(22);grass(-4,-2,18);pebbles(s);grass(5,5,8,true)
s.frame(23);grass(-8,0,9);leaves(5,-9,9,oak,4);leaves(-7,-3,8,ash,3)
reseed(3491)
s.frame(8);shadow(0,0,22);leaves(6,-6,9,ash,3);leaves(-7,-9,12,oak,4);grass(0,0,24,true)
s.frame(9);grass(-17,-6,17,true);grass(9,-1,20,true);grass(-8,8,11)
s.frame(11); shadow(0,0,16);pebbles(s);grass(4,4,8)
s.frame(15)
for(let j=0;j<9;j++) grass(rnd(-38,38),rnd(-9,9),rnd(4,10))
meadow(s)
// Wild roses bloom along the sunny paths in summer. Maritime art now
// lives entirely in the fleet and shipyard sheets.
s.frame(13)
reseed(3955)
shadow(0,0,26);grass(1,1,18)
for (const [x,y,r] of [[-11,-9,10],[4,-15,14],[11,-6,9],[-3,-7,8]]){
  leaves(x,y,r,ash,3)
  for(let n=0;n<r*.42;n++){
    const u=x+rnd(-r+3,r-3),v=y+rnd(-5,3)
    s.ellipse(u,v,2,2,0x762f34)
    s.line(u-2,v,u+1,v,0xe73938)
    s.line(u-1,v-1,u+1,v-2,0xff8071)
    s.dot(u,v,0xffbf60)
  }
}
s.winter('nature',2)
s.save('nature')

// Six progressively exposed faces for each of the eight island shapes.
s=new Masonry(108,96,8,6,[54,68])
for(let step=1;step<=6;step++)for(let i=0;i<8;i++){
  s.frame((step-1)*8+i)
  outcrop(s,i,grass,step)
}
s.winter('granite',2,null,[128,256])
s.save('granite')
