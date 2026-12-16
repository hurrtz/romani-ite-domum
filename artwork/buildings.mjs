import { Sheet, rnd, pick, random, reseed, palette, tint } from './pixels.mjs'

import {architecture} from './architecture.mjs'
import {workshops} from './workshops.mjs'
import {writeFileSync} from 'node:fs'

let s, heritage
const layouts = ['houses','houses_saffron','houses_fjord','houses_jade']
const stride = 40
const sockets = new Map()
const flames = new Map()
function anchor(bank,x,y) {
  const idx = heritage*stride+(s.y / s.h) * s.cols + s.x / s.w
  const list = bank.get(idx) ?? []
  list.push([Math.round(s.flip*x),Math.round(y)])
  bank.set(idx,list)
}
const ink = 0x392937, wood = 0x714039, sun = 0xebae63, light = 0xffdc86
const red = palette('682f38 933837 b64834 d45a34 ef7539 ff9c4c ffbe65')
const sea = palette('273046 24495d 276275 348098 4f9fa8 71bab6 9ed4c2')
const moss = palette('3d3437 49523c 5d6e41 7c8b43 99a443 bdc657 e9d87c')
const straw = palette('683f33 8f5432 ae6c31 d7943b ecae44 f6c95d ffe488')
const slate = palette('252638 313654 424963 535b75 747f96 889bae b9bfc2')
const tile = palette('523248 71364a 904057 ab4d59 c8625f e27f70 f69b7a')

function turf(r = 47) {
  s.ellipse(6, 8, r + 4, 19, 0x263933, 88)
  s.ellipse(4, 6, r, 19, 0x3e382d, 90)
  for (let i = 0; i < r * 2; i++) {
    const x = rnd(-r, r), y = rnd(-19, 22)
    if ((x*x)/(r*r) + y*y / 471 < 1)
      s.ellipse(x, y, rnd(1, 4), 1, pick([0x78623c, 0xaa8749, 0xbe9958, 0x99894a]), 195)
  }
}
function bush(x,y,w=6,flowers=false) {
  s.ellipse(x+1,y,w+1,2,0x293d32,135)
  for (let i = 0; i < w; i++) {
    const u = x + rnd(-w+2,w-2), v = y + rnd(-4,-2)
    s.ellipse(u,v,3,3,0x324432)
    s.ellipse(u,v-1,2,2,pick([0x457039,0x56823d,0x658237]))
    s.line(u-2,v-2,u,v-3,0xb1b935)
    if (flowers && random() < 0.6) s.dot(u,v-2,pick([0xffae4e,0xfffcab,0xe5643e]))
  }
}
function barrel(x,y) {
  s.ellipse(x,y,5,2,ink)
  s.rect(x-4,y-8,9,8,ink)
  s.rect(x-3,y-8,7,8,wood)
  s.rect(x-2,y-8,3,8,0xc17c40)
  s.rect(x-3,y-7,1,7,sun)
  for (let k of [y-6,y-2]) {
    s.line(x-4,k,x+4,k,0x46363a)
    s.line(x-3,k,x-1,k,0x9b9c84)
  }
  s.ellipse(x,y-8,4,2,ink)
  s.ellipse(x,y-8,3,1,sun)
  s.line(x-1,y-8,x+2,y-8,0x9a563e)
}
function veneer(x,y,w,shade){
  // Scalloped shop awning in screen space, held up by a pair of stakes.
  for(let i=-w;i<=w;i++){
    const v=y-Math.round(i*.46)
    const color=Math.floor((i+w)/5)%2?shade[4]:0xffdf96
    s.line(x+i,v,x+i+5,v+6,color)
    s.line(x+i+5,v+7,x+i+5,v+8-Number((i+w)%5===0),tint(color,-42))
    s.dot(x+i,v-1,wood);s.dot(x+i+5,v+9,ink)
  }
  for (const i of [-w,w]){
    const v=y-Math.round(i*.46)
    s.line(x+i+5,v+7,x+i+5,v+24,ink)
    s.line(x+i+4,v+8,x+i+4,v+24,sun)
  }
}
function fence(x,y,n,dir=1) {
  for (let j of [3,7]) {
    s.line(x,y-j,x+n*7,y-j+dir*n*3.5,ink)
    s.line(x,y-j-1,x+n*7,y-j-1+dir*n*3.5,0xb47245)
    s.line(x,y-j-2,x+n*7,y-j-2+dir*n*3.5,sun)
  }
  for (let i=0;i<=n;i++) {
    const u=x+i*7, v=y+dir*i*3.5
    s.rect(u-1,v-12,3,13,ink)
    s.rect(u-1,v-11,2,11,0x8e5339)
    s.rect(u-1,v-11,1,11,0xcc8742)
    s.dot(u-1,v-12,light)
  }
}
function logs(x, y) {
  for(let i=0;i<3;i++) for(let j=0;j<3-i;j++) {
    const a=x+j*6+i*3, b=y+j*3-i*4
    s.line(a,b+3,a+14,b-4,ink)
    for (let n=-3;n<=2;n++) s.line(a,b+n,a+14,b+n-7,[ink,sun,0xaf6939,wood,wood,ink][n+3])
    s.ellipse(a,b,3,3,ink)
    s.ellipse(a,b,2,2,0xf5bd6c)
    s.dot(a,b,0xa66038)
  }
}
function flag(x,y,tone=red) {
  s.rect(x,y-17,2,19,ink)
  s.rect(x,y-16,1,16,sun)
  s.ellipse(x,y-18,1,1,light)
  s.poly([[x+2,y-16],[x+10,y-15],[x+17,y-17],[x+13,y-12],[x+17,y-9],[x+10,y-8],[x+2,y-9]],tone[3],tone[0])
  s.line(x+3,y-15,x+11,y-14,tone[5])
  s.rect(x+5,y-14,2,5,light)
}
function chimney(x,y,h) {
  anchor(flames,x,y-h-3)
  s.poly([[x-4,y],[x-4,y-h],[x+1,y-h+2],[x+1,y+2]],0xffdb94,ink)
  s.poly([[x+1,y+2],[x+1,y-h+2],[x+5,y-h],[x+5,y]],0xa17057,ink)
  for(let z=4;z<h;z+=4) s.rect(x+rnd(-3,-2),y-z,2,1,0xd18c60)
  s.rect(x-5,y-h-2,12,4,ink); s.rect(x-5,y-h-1,10,2,red[3])
  s.line(x-5,y-h-2,x+4,y-h-2,red[6]); s.rect(x-3,y-h-2,6,1,ink)
}
// Isometric facade in local wall coordinates. The ridge runs along b.
function timberHouse({x=0,y=0,a=17,b=20,h=24,pitch=22,roof=red,mirror=false,
                stone=false,open=false,smoke=false,loft=false,door=true}) {
  s.flip = mirror ? -1 : 1
  const idx = s.x/s.w+s.y/s.h*s.cols
  const sod = [1,4,5,8,9,12,22,23,29,31,34].includes(idx)
  const grand = [0,11,33,35,36,37,39].includes(idx)
  roof = sod ? moss : (stone ? slate : ([0,11,16,24,27,34,35].includes(idx)?sea:roof))
  if(grand) pitch+=5
  const u = x*s.flip
  const at = (i,j,z) => [u+i-j,y+(i+j)/2-z]
  const line = (p,q,c) => s.line(...at(...p), ...at(...q),c)
  const poly = (ps,c,e=ink) => s.poly(ps.map(p=>at(...p)),c,e)
  const gable = (z,c) => poly([[-a,b,z],[a,b,z],[0,b,z+pitch]],c)
  gable(h,mirror?0x623433:0xc07d44)
  for(let side of [1,0]) {
    const bright = mirror ? side : !side
    const len = side ? b : a
    const v = (t,z) => side ? [a,t,z] : [t,b,z]
    const beam = (p,r,q,k,c) => line(v(p,r),v(q,k),c)
    const block = (i,z,w,height,c,e=c) =>
      poly([v(i,z),v(i+w,z),v(i+w,z+height),v(i,z+height)],c,e)
    const stucco = bright ? 0xce8947 : 0x874732
    const clay = bright ? 0xf2bc62 : 0x9a6150
    const timber = bright ? 0x935039 : 0x60333a
    block(-len,0,2*len,h,open?0x462e32:stucco,ink)
    for (let z=1; z<h-1; z++) {
      for (let i=-len+1; i<len-2; i++) {
        if (random() < 0.045) beam(i,z,i+1,z,open?0x604039:clay)
      }
    }
    if(!stone && !open) {
      for(let z=4;z<h-3;z+=4){
        beam(-len,z,len,z,bright?0x884433:0x502e34)
        beam(-len,z+1,len,z+1,bright?0xe2a451:0xae6438)
        for(let j=0;j<3;j++){
          const i=rnd(-len,len-5)
          beam(i,z+2,i+3,z+2,bright?0xba6c3e:0x663334)
        }
      }
    }
    for (let z=1;z<(stone?h:5);z+=4) {
      block(-len,z-1,len*2,4,bright?0x8d6854:0x5b4748)
      for(let t=-len+1;t<len-1;) {
        const w=Math.min(len-t-1,rnd(4,8))
        block(t,z,w,2,tint(bright?0xc1aa83:0x877369,rnd(-13,15)))
        beam(t,z+2,t+w-1,z+2,bright?0xefd498:0xb19274)
        t+=w+2
      }
    }
    for (let z of [4, h-2, ...(loft?[h-18]:[])]) {
      block(-len,z,2*len,2,timber,ink)
      beam(-len,z+2,len,z+2,bright?sun:0xa46242)
    }
    for(let i of [-len+1, len-1, ...(side ? [0]:[-7,7])]) {
      block(i-1,2,2,h-2,timber,ink)
      beam(i-1,3,i-1,h-1,bright?0xb97047:0x86503d)
    }
    if (!stone) {
      for(let f of [-1,1]) {
        beam(f*(len-2),h-10,f*(len-9),h-3,ink)
        beam(f*(len-2),h-11,f*(len-9),h-4,timber)
      }
    }
    function window(t,z,w=7,ht=9) {
      anchor(sockets,...at(...v(t+2,z+4)))
      block(t-1,z-1,w+2,ht+2,wood,ink)
      block(t,z,w,ht,0x433744,ink)
      block(t+1,z+1,w-2,ht-3,bright?0xe58142:0xe79845)
      for(let i=1;i<w-1;i+=3) block(t+i,z+4,1,3,0xffde73)
      beam(t+3,z,t+3,z+ht,ink); beam(t,z+3,t+w,z+3,ink)
      block(t-2,z-2,w+4,1,wood,ink)
      beam(t-2,z,t+w+2,z,sun)
      if (w>5) {
        for(let l of [t-3,t+w+1]) {
          block(l,z+1,1,ht-1,0x28505b,0x283b45)
          beam(l,z+2,l,z+ht-1,0x4c9690)
        }
      }
    }
    if (side && !open) {
      if (b>11) { window(-Math.round(b/2)-3,9); window(Math.round(b/2)-3,9) }
      if (loft) {window(-Math.round(b/2)-3,h-14); window(Math.round(b/2)-3,h-14)}
    }
    if (!side && !open && door) {
      block(-6,1,12,15,0x482931,ink)
      block(-5,1,10,14,0x753839,ink)
      for(let t=-4;t<5;t+=2) beam(t,1,t,14,bright?0xc2733c:0x965138)
      for(let z of [4,12]) beam(-5,z,4,z,ink)
      beam(-7,17,7,17,ink);beam(-7,18,7,18,sun)
      beam(2,7,3,7,0xffcf56)
      for(let z=0;z<3;z++) {
        line([-7,b+5-2*z,z],[7,b+5-2*z,z],ink)
        line([-7,b+5-2*z,z+1],[7,b+5-2*z,z+1],0xcfad83)
      }
      if (loft) window(-3,h-14)
    } else if (!side && open) {
      for(let z of [7,11,15]) beam(-len+2,z,len-2,z,0x795044)
    }
    if (!side) {
      beam(0,h,0,h+pitch,ink); beam(-1,h,-1,h+pitch-1,wood)
      for(let f of [-1,1]) beam(0,h+3,f*(a-2),h+9,wood)
      if (pitch>=16) window(-3,h+4,6,7)
    }
  }
  if(smoke) chimney(u+b-4,y-b/2-h+1,pitch+6)
  // Courses of individually staggered, sunlit roof tiles.
  const A=a+4, B=b+4, base=h-2
  poly([[0,-B,h+pitch],[0,B,h+pitch],[A,B,base],[A,-B,base]],roof[1])
  for(let i=A-1;i>=0;i--) {
    const z=h+pitch-i*(pitch+2)/A
    const row=Math.floor(i/3)
    const shift=(row%2)*2
    for(let j=-B+1;j<B;j++) {
      const k=Math.floor((j+B+shift)/5)
      const tone=[2,2,3,3,3,4][(k*7+row*13+(k*row)%11)%6]
      let id = (i%3===2) ? tone-1 : tone
      if ((j+B+shift)%5===0) id-=1
      if (i%3===0 && (j+B+shift)%5!==0) id+=1
      const color=roof[Math.min(6,Math.max(1,id+(mirror?1:0)))]
      line([i,j,z],[i,j,z-1.6],color)
    }
  }
  for (let z of [0,1,2]) {
    line([A,-B,base+z],[A,B,base+z],[ink,roof[1],roof[4]][z])
    line([0,-B,h+pitch+z],[0,B,h+pitch+z],[roof[1],roof[4],roof[6]][z])
  }
  for(let dir of [-1,1]) for(let z=0;z<5;z++) {
    line([0,B,h+pitch+z-2],[dir*A,B,base+z-2],[ink,wood,0xb15635,roof[4],roof[6]][z])
  }
  if(sod) {
    for(let i=0;i<80;i++){
      const t=rnd(1,A-1), j=rnd(-B+2,B-2)
      const [x0,y0]=at(t,j,h+pitch-t*(pitch+2)/A)
      s.line(x0,y0,x0+rnd(-1,1),y0-rnd(1,3),pick([moss[3],moss[4],moss[5],moss[6]]))
    }
    for(let j=-B;j<B;j+=2){
      line([A,j,h-1],[A,j,h-rnd(2,5)],moss[rnd(2,4)])
    }
  }
  for(const d of [-1,1]){
    const [xp,yp]=at(0,B,h+pitch)
    const length=grand?10:6
    for(let t=-1;t<=2;t++){
      s.line(xp,yp+t,xp+d*length,yp-length+t,[ink,0xbe6e3a,sun,ink][t+1])
    }
    if(grand){
      s.line(xp+d*length,yp-length,xp+d*(length+3),yp-length+3,wood)
      s.dot(xp+d*length,yp-length-1,light)
    }
  }
  const [xp,yp]=at(0,B,h+pitch-4)
  s.ellipse(xp,yp,4,4,ink);s.ellipse(xp,yp,3,3,sea[3])
  s.ellipse(xp,yp,1,1,sun);s.dot(xp-1,yp-1,light)
  s.flip=1
}

function timberTower(x,y,r,h,roof,beacon=false) {
  for(let z=0;z<h;z++){
    const width=Math.round(r*(1-z/(h*3)))
    const painted=beacon && Math.floor((z+2)/14)%2===1
    const col=painted?red:paletteStone
    for(let i=-width;i<=width;i++) {
      const t=i/width, v=y-z+Math.round(0.27*width*(1-t*t))
      let band=t < -0.75 ? 4 : t < -0.1 ? 5 : t < 0.18 ? 4 : t<0.7 ? 3 : 2
      if (rnd(1,16)===1 || z%6===0) band--
      if (Math.abs(i)===width) band=0
      s.dot(x+i,v,col[band])
    }
    if(z===5 || z===h-7) {
      s.ellipse(x,y-z,width+1,4,ink)
      s.ellipse(x,y-z-1,width+1,4,wood)
    }
  }
  for (let z=16;z<h-3;z+=18) {
    const u=x+(z%36>18?-4:5)
    s.rect(u-1,y-z-2,4,8,ink); s.rect(u,y-z,1,5,light)
  }
  const w=Math.round(r*.8)+3, v=y-h
  anchor(sockets,x,v-5)
  s.ellipse(x,v+2,w,5,ink); s.ellipse(x,v,w,5,wood)
  for(let i=-w+2;i<w-1;i+=5) {
    s.rect(x+i,v-11,5,11,ink)
    s.rect(x+i+1,v-10,3,9,beacon?0xffab3d:0x405159)
    s.rect(x+i+1,v-9,2,5,beacon?0xfffa99:0x76aaa3)
  }
  s.ellipse(x,v-10,w+2,5,ink)
  for(let i=0;i<=w+2;i++){
    const yy=v-12-i*1.38, ww=w+2-i
    s.ellipse(x,yy,ww,1,roof[1])
    s.line(x-ww,yy,x+ww*.25,yy,roof[i%3===2?3:4])
    s.line(x-ww*.7,yy,x-ww*.36,yy,roof[i%3===2?4:5])
  }
  s.ellipse(x,v-13-w*1.38,2,2,light)
}
const paletteStone=palette('423443 655155 907364 b69478 dab487 ffdf9f fff5ca')
function dock() {
  for(let i=-34;i<=35;i+=7) {
    s.poly([[i,18-i*.5],[i+6,15-i*.5],[i+22,23-i*.5],[i+16,26-i*.5]],pick([0x995738,0xc68049,0xa3643c]),ink)
    s.line(i+1,18-i*.5,i+16,25-i*.5,sun)
  }
  for (let i of [-26,-7,11,32,49]) {
    const y=22-i*.5
    s.rect(i,y-5,4,14,ink);s.rect(i+1,y-4,2,11,0x996543);s.ellipse(i+1,y-5,2,1,sun)
    s.line(i,y-1,i+3,y-1,0x4a3540);s.line(i+1,y,i+2,y,0xecc78d)
  }
  s.line(-24,31,-16,30,wood);s.line(-16,30,-5,21,wood)
  s.line(-24,30,-16,29,sun);s.line(-16,29,-5,20,sun)
}

function drawVillage(){
const {house,tower,pagoda,trim} = architecture({
  s,heritage,timberHouse,timberTower,chimney,window:(x,y)=>anchor(sockets,x,y),
  ink,wood,sun,light
})
const pennant = (x,y)=>flag(x,y,trim)
reseed(27)
s.frame(0); turf(52)
house({x:12,y:-2,a:22,b:23,h:35,pitch:26,mirror:true,loft:true,smoke:true})
tower(-23,3,14,67,sea); pennant(-23,heritage===1?-85:-96)
house({x:2,y:14,a:12,b:12,h:19,pitch:14,roof:sea})
bush(-35,11,9,true); bush(29,12,8,true); barrel(38,7)
veneer(34,-19,10,trim)
s.frame(1); turf(); house({x:-6,y:0,a:16,b:20,h:19,pitch:18,roof:moss,smoke:true})
fence(8,21,4,-1); bush(-34,4); logs(24,7)
s.frame(2); turf(); house({x:-9,y:-4,a:19,b:23,h:23,pitch:20,roof:red,mirror:true,smoke:true})
house({x:16,y:7,a:14,b:19,h:17,pitch:11,open:true,roof:slate})
logs(-32,8); barrel(13,19)
s.frame(3); turf(); house({x:2,y:-6,a:20,b:16,h:22,pitch:17,roof:slate,open:true,stone:true})
for (let i of [-1,1]) {
  s.rect(27+i*3,-45,4,49,ink);s.rect(28+i*3,-44,2,47,0x99603f)
}
for (let i=0;i<4;i++) s.line(29,-46+i,-18,-32+i,[ink,sun,wood,ink][i])
s.line(-15,-29,-15,-9,ink)
for (let j=0;j<3;j++) for(let i=0;i<4-j;i++) {
  const x=-31+10*i+4*j,y=5+i*4-6*j
  s.rect(x,y,11,8,ink);s.rect(x+1,y+1,9,6,0x797987);s.rect(x+1,y+1,9,2,0xc4bdac);s.rect(x+1,y+3,3,4,0xa3a5a4)
}
barrel(15,9)
s.frame(4); turf(40); house({a:15,b:18,h:23,pitch:22,roof:red,smoke:true,mirror:true})
fence(-43,2,4);bush(-25,13,10,true);bush(35,0,7,true)
for(const x of [-43,-20]){s.rect(x,Math.round((x+44)*.5)-25,2,25,ink);s.rect(x,Math.round((x+44)*.5)-25,1,25,sun)}
s.line(-43,-25,-20,-14,ink)
for(let i=0;i<3;i++){const x=-40+i*6,y=-23+i*3; s.rect(x,y,5,9,[trim[4],0xffedb5,sea[3]][i]);s.line(x,y,x+4,y+2,light)}
s.frame(5); turf(50)
for (let i=-26;i<=26;i+=2) for(let j=0;j<6;j++) {
  const x=i+j*4, y=12-i*.48+j*1.8
  if (y>27) continue
  s.line(x,y,x-1,y-9,0x9c5e28);s.line(x,y-5,x+1,y-rnd(9,13),pick([0xffb52f,0xf3cb41,0xffed83]))
}
house({x:-11,y:-5,a:16,b:16,h:21,pitch:24,roof:straw,smoke:true})
fence(1,28,6,-1);barrel(-30,9);bush(-40,0)
s.frame(6); turf(39); house({x:9,y:2,a:15,b:16,h:17,pitch:18,roof:straw})
tower(-5,4,20,60,red);barrel(25,11);barrel(34,7);bush(-25,8)
s.frame(7); turf(); chimney(-18,-31,39); chimney(-5,-33,45)
house({x:1,y:0,a:19,b:21,h:23,pitch:21,roof:tile,stone:true,mirror:true})
for(let i=0;i<9;i++){
  const x=-4+i*4,y=-6-i*2
  s.poly([[x,y],[x+4,y-2],[x+13,y+8],[x+9,y+10]],i%2?0xf9db95:0xe45a42,wood)
}
barrel(-21,10);barrel(-31,5);bush(-9,17,6,true)
s.frame(8); turf(); dock()
house({x:-3,y:-5,a:14,b:18,h:18,pitch:17,roof:sea})
barrel(21,9);barrel(31,4);fence(-39,1,3)
s.frame(9); turf(); house({x:-8,y:-3,a:17,b:20,h:18,pitch:17,roof:straw,open:true,mirror:true})
fence(-43,0,6);fence(0,21,6,-1);bush(-32,8,7)
s.frame(10); turf(); house({a:19,b:20,h:34,pitch:24,roof:sea,loft:true,mirror:true,smoke:true})
fence(-43,3,5)
for(let i=0;i<4;i++) {const x=-41+8*i,y=-9+i*4;s.rect(x,y,6,8,[0xbd5051,0x417b9b,0xfde5b0,0xeea834][i]);s.line(x,y,x+5,y+2,0xffdb8b)}
bush(31,7,7,true)
s.frame(11); turf(51);dock()
house({x:-9,y:-6,a:21,b:22,h:26,pitch:19,roof:sea,mirror:true})
house({x:18,y:0,a:15,b:17,h:19,pitch:18,roof:red,open:true})
pennant(-2,-40);barrel(6,17);barrel(15,13);barrel(-4,22)
s.frame(12); turf(35);tower(0,3,15,56,moss);pennant(0,heritage===1?-77:-85)
house({x:7,y:9,a:11,b:11,h:16,pitch:12,roof:moss})
fence(-32,6,3);bush(-22,11,8,true)
s.frame(13); turf();tower(1,3,18,80,red,true)
house({x:-18,y:7,a:12,b:13,h:17,pitch:15,roof:slate})
bush(18,13,9,true);bush(31,6,8)
s.frame(14); turf(42)
for(let x of [-18,18]) for(let y of [-18,18]) {
  s.rect(x-y,(x+y)/2-34,4,35,ink);s.rect(x-y+1,(x+y)/2-33,2,33,sun)
}
for(let k of [-22,-6,0]) {
  fence(-36,k,5);fence(0,18+k,5,-1)
}
logs(-22,11);barrel(19,14);pennant(0,-49)
s.frame(15)
s.pivot = [80,88] // Rotating blades need the full radius below their anchor.
for(let step=0;step<4;step++) {
  const rot=(x,y)=>[[x,y],[-y,x],[-x,-y],[y,-x]][step]
  s.poly([rot(-1,-9),rot(0,-39),rot(8,-38),rot(4,-11)],0xf4d999,ink)
  s.line(...rot(0,0),...rot(0,-42),wood)
  s.line(...rot(-1,0),...rot(-1,-42),sun)
  for(let z=12;z<=38;z+=6) s.line(...rot(0,-z),...rot(3+z*.13,-z),0xa4764a)
}
s.ellipse(0,0,5,5,ink);s.ellipse(0,-1,4,4,0x975238);s.ellipse(-1,-2,2,2,light)

// The outer shipyard has a tall hoist with a double block and a sloping slip.
s.pivot = [80,128]
s.frame(16);turf(51);dock()
house({x:-10,y:-5,a:22,b:21,h:23,pitch:18,roof:slate,open:true,loft:true})
house({x:-24,y:4,a:12,b:14,h:14,pitch:13,roof:sea,mirror:true})
for (let x of [18,25]) {
  s.rect(x,-63,5,71,ink)
  s.rect(x+1,-62,3,68,wood)
  s.line(x+1,-62,x+1,4,sun)
  for (let y of [-59,-40,-20,-4]) s.rect(x,y,5,3,slate[2])
}
for(let j of [-3,-2,-1,0,1]) {
  s.line(20,-10+j,40,-47+j,[ink,sun,0xb4693e,wood,ink][j+3])
  s.line(0,-35+j,50,-60+j,[ink,sun,0xb4693e,wood,ink][j+3])
}
s.line(0,-37,24,-65,ink)
s.line(24,-65,50,-62,ink)
for(let x of [45,49]) s.line(x,-57,x,-29,ink)
s.ellipse(47,-29,4,4,ink);s.ellipse(47,-30,3,2,sun)
s.line(47,-25,38,-9,wood);s.line(47,-25,54,-13,wood)
for(let i=0;i<5;i++) s.line(36,-10+i,56,-17+i,[ink,light,sun,wood,ink][i])
logs(-13,15);barrel(-30,9);barrel(-38,6);pennant(22,-63)

function skylark(stage) {
  // Reflection, stern gallery, blue strakes and a gilt bow.
  s.ellipse(-1,1,45,7,0x184c59,108)
  for(let n=0;n<26;n++) {
    const x=rnd(-40,37),y=rnd(1,9)
    s.line(x,y,x+rnd(2,9),y,pick([0x8febd6,0xc0ebe1,0x3e919a]),150)
  }
  s.poly([[-45,-23],[-20,-21],[28,-20],[50,-33],[38,-9],[17,-2],[-27,1],[-41,-8]],wood,ink)
  s.poly([[-43,-19],[-4,-13],[29,-18],[48,-30],[38,-11],[23,-7],[-26,-3],[-40,-10]],sea[1],ink)
  s.poly([[-42,-21],[-31,-29],[21,-27],[48,-31],[25,-18],[-13,-14]],0xab6338,ink)
  for(let i=0;i<4;i++) s.line(-32+3*i,-28+3*i,29-3*i,-29+3*i,0xd18c52)
  for(let i=0;i<3;i++) {
    const c=[sun,sea[3],sea[2]][i]
    s.line(-41,-19+i*3,-15,-13+i*3,c)
    s.line(-15,-13+i*3,27,-18+i*3,c)
    s.line(27,-18+i*3,47,-30+i*3,c)
  }
  for(let x=-32;x<30;x+=8) {
    const y = Math.round(-7 - Math.abs(x+13)*0.14)
    s.rect(x,y-2,4,4,ink);s.rect(x+1,y-1,2,2,light)
  }
  s.poly([[-46,-31],[-30,-33],[-21,-27],[-23,-18],[-42,-20]],0xa95835,ink)
  for(let x of [-43,-38,-33,-28]) {
    s.rect(x,-28,4,6,ink);s.rect(x+1,-27,2,4,0xffcb66)
  }
  s.line(-46,-31,-32,-33,light);s.line(-32,-33,-21,-27,sun)
  s.line(36,-26,61,-42,ink);s.line(36,-27,61,-43,light)
  if(stage===1) {
    for(let i=-16;i<=24;i+=8) {
      s.line(i,-17,i+1,-25,ink);s.line(i+1,-17,i+2,-25,sun)
    }
    return
  }
  for(let [x,h] of [[-21,78],[7,101]]) {
    s.rect(x,-h,4,h-18,ink);s.rect(x+1,-h+1,2,h-21,wood)
    s.line(x+1,-h,x+1,-21,sun)
    s.line(x,-h+6,x-20,-24,ink)
    for(let j=0;j<7;j++) s.line(x-6-j,-59+j*4,x+2,-59+j*4,wood)
  }
  s.line(8,-98,60,-42,ink)
  flag(7,-100,red);flag(-21,-78,sea)
  s.line(-21,-75,7,-96,ink)
  if(stage===2) {
    for(let [x,y,w] of [[-23,-57,13],[7,-83,13],[8,-60,18]]) {
      for(let j=0;j<6;j++) s.line(x-w,y+j,x+w,y+j-4,[ink,0xfff0c5,light,0xeab773,0xc27f50,ink][j])
      for(let k=-w+3;k<w;k+=6) s.line(x+k,y-1-k*.13,x+k+1,y+3-k*.13,wood)
    }
    barrel(21,-22)
    return
  }
  // Twin square sails with belly, reef bands and a golden sun on the main.
  s.poly([[8,-91],[53,-42],[35,-41],[19,-48]],0xffe6ad,ink)
  s.poly([[12,-84],[49,-45],[38,-46]],0xedb568)
  for (let [x,y,w,h,shade] of [[-24,-65,15,32,sea],[8,-89,13,22,red],[9,-63,21,34,red]]) {
    const left=x-w, right=x+w
    for(let row=0;row<h;row++) {
      const t=row/h, push=Math.round(Math.sin(Math.PI*t)*5)
      const used = Math.round(w*(1+t*.13))
      const c=row===0||row===h-1 ? ink : (row<4||row>h-5 ? light:shade[4])
      s.line(x-used+push,y+row+2,x+used+push,y+row-3,c)
      if(row>3 && row<h-4){
        s.line(x-used+push,y+row+2,x-used*.69+push,y+row+1,shade[2])
        s.line(x+used*.55+push,y+row-2,x+used+push,y+row-3,shade[5])
      }
      s.dot(x-used+push,y+row+2,ink);s.dot(x+used+push,y+row-3,ink)
    }
    s.line(left-4,y+2,right+4,y-4,ink)
    s.line(left-4,y+1,right+4,y-5,sun)
  }
  s.ellipse(13,-47,6,6,red[2]);s.ellipse(13,-48,5,5,0xffe59b)
  for(let i=0;i<8;i++){
    const a=i*Math.PI/4
    s.line(13+7*Math.cos(a),-48+7*Math.sin(a),13+10*Math.cos(a),-48+10*Math.sin(a),0xffedba)
  }
}
for(let stage=1;stage<=3;stage++){
  s.frame(16+stage)
  reseed(246)
  skylark(stage)
}
workshops({s,turf,bush,barrel,fence,logs,flag:pennant,chimney,house,tower,pagoda,trim,
  red,sea,slate,moss,straw,tile,ink,wood,sun,light,
  smoke:(x,y)=>anchor(flames,x,y),window:(x,y)=>anchor(sockets,x,y),heritage})
}
for(heritage=0;heritage<layouts.length;heritage++){
  s = new Sheet(160, 176, 4, 10, [80, 128])
  drawVillage()
  s.save(layouts[heritage])
// A later roof or turret may hide an earlier pane on the same sprite.
for (const [id,points] of sockets) {
  if(Math.floor(id/stride)!==heritage) continue
  sockets.set(id,points.filter(([x,y])=>{
    const col = id%4*s.w+80+x, row = Math.floor((id%stride)/4)*s.h+128+y
    for (let dx=-2;dx<=2;dx++) for (let dy=-2;dy<=2;dy++) {
      const px=s.data.readUIntBE((row+dy)*s.stride+(col+dx)*4+1,3)
      if ([0xffde73,0xe58142,0xe79845,0x76aaa3,0xfffa99].includes(px)) return true
    }
    return false
  }))
}
}
function locations(name,bank) {
  const lines=Array.from(bank.entries()).map(([idx,points])=>{
    const params=points.map(([x,y])=>'Vector2('+x+', '+y+')')
    return '\t'+idx+': ['+params.join(', ')+'],'
  })
  return 'const '+name+' := {\n'+lines.join('\n')+'\n}\n'
}
writeFileSync('game/art/sockets.gd',
  '# Generated by artwork/buildings.mjs. Offsets relative to the sprite pivot.\nextends RefCounted\n\n'+
  locations('WINDOWS',sockets)+'\n'+locations('FLUES',flames))
