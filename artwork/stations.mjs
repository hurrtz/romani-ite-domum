import {Stage} from './stage.mjs'
import {palette, pick, rnd, reseed} from './pixels.mjs'

import {harvestTools} from './harvest-tools.mjs'
import {harvestWorkers} from './harvest-workers.mjs'
import {cultures} from './identity.mjs'

// Harvest crews fill eight rows per community from frame 64.
const s=new Stage(80,64,8,8+8*cultures,[40,49])
const ink=0x342333,wood=0x71322c,sun=0xf5b455,light=0xffe6a1,oak=0xab5c2e
const copper=palette('4d242b 702938 903d2d b94928 e96a2e ff963c ffb94b ffe69d')
const iron=palette('292634 41353e 534450 797381 a79993 d5cfc4 fff3db')
function post(x,y,w,h) {
  s.rect(x,y-h,w,h,ink);s.rect(x+1,y-h+1,w-2,h-2,oak)
  s.line(x+1,y-h+1,x+1,y-2,sun)
  s.dot(x+2,y-h+3,ink)
}
function board(x,y,w=30){
  s.poly([[x,y],[x+w,y-2],[x+w+5,y],[x+w+5,y+3],[x+5,y+5],[x,y+3]],wood,ink)
  s.poly([[x,y],[x+w,y-2],[x+w+5,y],[x+5,y+2]],sun)
  s.line(x+1,y,x+w-1,y-2,light);s.line(x+6,y+3,x+w+4,y+1,oak)
}
function tub(x,y,r,h,cs){
  s.ellipse(x,y,r,4,0x231e24,123)
  for(let j=0;j<h;j++){
    const width=Math.round((.62+.36*Math.sin(Math.PI*(j/h)*.75))*r)
    for(let i=-width;i<=width;i++){
      const n=i/width, v=y-j+Math.round(.27*Math.sqrt(width**2-i**2))
      const band=n<-.88?2:n<-.65?4:n<-.57?6:n<-.38?5:n<-.31?6:n<.1?4:n<.53?3:n<.88?2:1
      s.dot(x+i,v,j===0||Math.abs(i)===width?ink:cs[Math.max(0,band-(j%10===4?1:0))])
      if(j%9===5&&i%5===1)s.dot(x+i,v,sun)
    }
  }
  s.ellipse(x,y-h,r,Math.round(r*.37),ink)
  s.ellipse(x,y-h,r-1,Math.round(r*.37)-1,cs[5])
  s.ellipse(x,y-h,r-3,Math.max(1,Math.round(r*.37)-2),cs[1])
}
// Sawmill bed, sliding head and finished planks
s.frame(0)
for(const x of [-23,-15,14,21])post(x,3,5,16)
for(let i=0;i<3;i++)board(-28+i*3,-17+2*i,43)
for(const x of [-17,17]){
  s.rect(x,-14,5,5,ink);s.rect(x+1,-13,3,3,iron[3]);s.dot(x+1,-13,iron[5])
}
s.frame(1)
post(-7,1,5,37);post(6,-2,5,37)
board(-10,-39,19)
s.rect(-2,-34,6,26,ink);s.rect(-1,-33,4,23,iron[4]);s.line(0,-32,0,-12,iron[6])
for(let i=0;i<6;i++)s.line(3,-30+i*3,5,-29+i*3,iron[5])
s.frame(2)
for(let y of [-2,-6])board(-16,y,28)
// Copper brewing kettle with three stone feet and bronze handles.
s.frame(3)
for(const x of [-14,-3,9])post(x,2,6,9)
for(const x of [-18,18]){
  s.ellipse(x,-19,7,5,ink);s.ellipse(x,-19,6,4,copper[5]);s.ellipse(x,-19,4,3,0,0)
}
tub(0,-4,20,19,copper)
s.ellipse(0,-23,16,5,0xa94920);s.ellipse(-1,-23,13,4,0xee9228)
s.line(-12,-22,-3,-20,light)
s.line(0,-22,9,-23,0xffbb39);s.dot(7,-24,light)
// Fulling rack. The hide spans the four corner knots.
s.frame(4)
for(const x of [-16,13])post(x,1,4,37)
board(-20,-33,33);board(-19,-8,32)
for(let y of [-30,-6])for(let x of [-14,15]){
  s.line(x-2,y-2,x+2,y+2,sun);s.line(x-2,y+2,x+2,y-2,light)
}
for(let n=0;n<3;n++){
  s.frame(5+n)
  const hide=[0xdba167,0xc27143,0xb65a30][n]
  s.poly([[-13,-28],[-5,-25],[0,-27],[6,-26],[13,-29],[10,-20],[10,-14],[13,-8],[4,-10],[-3,-9],[-7,-11],[-13,-8],[-9,-17]],hide,wood)
  s.line(-11,-26,-5,-24,light);s.line(-9,-25,-7,-19,sun)
  if(n<2)for(const [x,y] of [[-2,-22],[5,-18],[-5,-13]]){
    if(n===0||x<0)s.ellipse(x,y,3,2,n===0?0x75392e:0x9c5334)
  }
}
// Cattle in the meadow with a four-beat stride and a swishing tail.
function cow(f,still=false){
  const t=f*Math.PI/4
  const head=Math.round(Math.sin(t)*2), tail=Math.round(Math.cos(t)*3)
  s.ellipse(0,1,19,3,ink,96)
  s.line(-10,-15,-17+tail,-7,ink);s.ellipse(-17+tail,-6,1,3,ink)
  s.ellipse(-2,-9,12,7,ink);s.ellipse(-1,-10,12,6,0xf6dfb0)
  for(const [x,k] of [[-10,0],[6,2],[-7,4],[8,6]]){
    const dx=still?0:Math.round(2*Math.sin(t+k*.8))
    for(let i=-2;i<2;i++)s.line(x+i,-7,x+i+dx,-1,[ink,0xe2bb95,0xcb8d6a,ink][i+2])
    s.rect(x+dx-2,-2,4,3,ink)
  }
  s.ellipse(-7,-12,6,5,0x7f3529);s.ellipse(-8,-14,4,3,0xb5582a)
  s.ellipse(2,-9,4,3,0x94422c)
  s.ellipse(11,-12+head,6,7,ink);s.ellipse(11,-12+head,5,6,0xb5582a)
  for(let d of [-1,1]){
    s.ellipse(11+6*d,-16+head,3,2,ink);s.ellipse(11+6*d,-16+head,2,1,0xbd6e44)
    s.line(11+3*d,-17+head,11+5*d,-21+head,light);s.dot(12+3*d,-13+head,ink)
  }
  s.line(11,-17+head,12,-10+head,0xfff1cc)
  s.ellipse(13,-9+head,6,4,ink);s.ellipse(13,-9+head,5,3,0xeaa071)
  s.dot(11,-9+head,ink);s.dot(16,-9+head,ink)
  s.rect(6,-5+head,4,3,sun)
}
for(let f=0;f<8;f++){
  s.frame(8+f)
  cow(f)
}
// Ore cart with a sloping box, two wheels and iron strapping
s.frame(16)
for(const x of [-9,7]){
  s.ellipse(x,-2,4,4,ink);s.ellipse(x,-2,3,3,iron[3]);s.ellipse(x,-2,1,1,ink)
}
s.poly([[-14,-16],[11,-17],[15,-14],[10,-5],[-10,-4]],wood,ink)
for(let i=1;i<4;i++)s.line(-11+i,-16+i*3,12-i,-17+i*3,oak)
for(let x of [-8,5]){s.line(x,-16,x+2,-5,ink);s.line(x+1,-16,x+3,-5,iron[3]);s.dot(x+1,-7,sun)}
s.line(-15,-16,13,-17,light)
s.frame(17)
reseed(8)
for(let i=0;i<14;i++){
  const x=rnd(-9,9),y=rnd(-17,-14)-Math.round((10-Math.abs(x))*.5)
  s.ellipse(x,y,3,2,ink);s.ellipse(x,y-1,2,1,pick([wood,oak,0x8c423e]));s.dot(x-1,y-2,sun)
}
s.frame(18)
tub(0,-1,7,9,iron);s.ellipse(0,-10,5,2,0x5bc4d1)
s.line(-6,-10,0,-16,ink);s.line(0,-16,6,-10,ink)
// Toolsmith bench, press, weaving frame, and bread oven
s.frame(19)
post(-7,2,12,13)
s.poly([[-12,-17],[14,-17],[7,-10],[2,-9],[6,-6],[-10,-6],[-6,-10],[-12,-11]],iron[2],ink)
s.line(-11,-16,12,-16,iron[5]);s.line(-10,-15,6,-15,iron[3])
s.frame(20)
post(-14,1,5,34);post(8,1,5,34)
board(-16,-35,26);board(-15,-6,26)
s.rect(-3,-40,6,26,ink)
for(let i=0;i<8;i++)s.line(-2,-38+i*3,1,-39+i*3,iron[4])
s.rect(-10,-17,19,6,ink);s.rect(-9,-16,17,4,iron[3]);s.line(-7,-16,4,-16,iron[5])
s.frame(21)
post(-16,1,4,31);post(12,1,4,31)
for(let x=-13;x<=12;x+=2)s.line(x,-29,x,-4,x%3?0xffdda1:0xc7834f)
board(-19,-30,32);board(-19,-6,32)
s.frame(22)
tub(0,0,14,12,copper)
s.ellipse(0,-11,11,6,ink)
s.ellipse(0,-9,8,4,0x8f2f25);s.ellipse(-1,-9,6,3,0xe96726)
s.line(-7,-7,5,-7,0xfcc453)
board(-17,-5,29)
s.frame(23)
post(-12,-2,5,13);post(6,1,5,13)
board(-18,-16,30);board(-18,-13,30)
harvestTools(s,{post,tub,board,cow})
harvestWorkers(s)
s.save('stations')
