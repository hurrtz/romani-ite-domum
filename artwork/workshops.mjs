import {rnd, pick, reseed, palette, tint} from './pixels.mjs'

import {yards} from './hinterland.mjs'
import {harvest} from './harvest.mjs'

// Leave the apron of each building open for the working figures. Approach,
// machine and finished goods are anchored relative to this same origin.
export function workshops({s,turf,bush,barrel,fence,logs,flag,chimney,house,tower,pagoda,trim,
                            red,sea,slate,moss,straw,tile,ink,wood,sun,light,smoke,window,heritage=0}){
  const stone = palette([
    '42333c 6b5050 88706a a28879 b29982 d4b791 fbe7b9',
    '412432 693337 913f34 aa5739 c67543 e29750 ffd471',
    '302136 422f39 57393b 714b42 935a40 b97445 eeae63',
    '362336 553042 6a3945 7f4951 a06055 e1976d ffce80'
  ][heritage])
  const brick=palette('4b2937 70313a 903733 af5038 ce6a42 ee9055 ffb263')
  const brass=palette('562735 832f2c 9b4524 be6526 db8a2e fab834 ffe369')
  const timber=palette('352333 603334 7d4030 964b32 b96636 da8741 efb45f')
  const banner=trim
  const start=(n,r=47)=>{s.frame(n);reseed(n*299);turf(r)}
  function support(x,y,h,w=4,colors=timber){
    s.rect(x-w/2,y-h,w,h+1,ink)
    for(let i=1;i<w-1;i++)s.line(x-w/2+i,y-h,x-w/2+i,y-1,colors[i===1?5:3])
    for(const z of [y-4,y-h+3])s.line(x-w/2,z,x+w/2-1,z,colors[0])
    s.dot(x-1,y-h+3,light)
  }
  function strut(x,y,u,v){
    for(let k=0;k<5;k++)s.line(x,y+k,u,v+k,[ink,sun,0xb7623b,wood,ink][k])
    s.dot(x+1,y+1,light);s.dot(u-1,v+2,light)
  }
  function hoop(x,y,r,colors=timber){
    s.ellipse(x,y,r+1,Math.round(r*.43)+1,ink)
    s.ellipse(x,y,r,Math.round(r*.43),colors[4])
    s.ellipse(x,y,r-2,Math.max(1,Math.round(r*.4)-1),colors[0])
    s.line(x-Math.round(r*.65),y+Math.round(r*.32),x,y+Math.round(r*.43),colors[6])
  }
  function cylinder(x,y,r,h,colors=stone,taper=0){
    for(let j=0;j<h;j++){
      const radius=Math.round(r-j/h*taper)
      for(let i=-radius;i<=radius;i++){
        const dy=Math.round(0.39*Math.sqrt(radius*radius-i*i))
        const v=i/radius
        let band=v<-.86?3:v<-.66?5:v<-.2?6:v<.3?4:v<.66?3:2
        if(j%4===0||Math.floor((i+40+Math.floor(j/4)*4)%9)===0)band-=2
        if(Math.abs(i)===radius||j===0)band=0
        s.dot(x+i,y+dy-j,colors[Math.max(0,band)])
      }
    }
    hoop(x,y-h,r-taper,colors)
  }
  function water(x,y,r,c=0x2a667e){
    s.ellipse(x,y,r,Math.floor(r*.36),c)
    s.line(x-r/2,y-1,x,y-2,tint(c,65))
    s.line(x+1,y+1,x+r/2,y,tint(c,35));s.dot(x-1,y,tint(c,90))
  }
  function canopy(x,y,w,h,tone=red,striped=false){
    if(heritage===3 && tone!==brass) return pagoda(x,y,w,h,sea)
    if(heritage===1 && [36,37].includes(s.x/s.w+s.y/s.h*s.cols)){
      s.ellipse(x,y-4,w,6,ink)
      s.ellipse(x,y-6,w-1,5,stone[4])
      for(let i=-w+2;i<w;i+=6){
        const dy=Math.round(4*(1-i*i/(w*w)))
        s.poly([[x+i-2,y+dy],[x+i-1,y-14+dy],[x+i+1,y-14+dy],[x+i+3,y+dy]],stone[3],stone[1])
        s.rect(x+i-1,y-16+dy,3,3,light)
        s.line(x+i-1,y-11+dy,x+i-1,y-3+dy,stone[5])
      }
      s.line(x-w,y-1,x+w,y-1,banner[2])
      s.line(x-w,y,x+w,y,banner[4])
      return
    }
    s.exposed=true
    for(let i=-w;i<=w;i++){
      const rel=i/w,top=y-h+Math.round(Math.abs(rel)*h)
      const bottom=y+Math.round((1-rel*rel)*w*.27)
      const colors=striped&&Math.floor((i+w)/7)%2===0?stone:tone
      for(let j=top;j<=bottom;j++){
        let band=i<0?4:2
        if(j%4===0)band--
        if((i+w)%6===1)band++
        if(j===top||j===bottom)band=0
        s.dot(x+i,j,colors[band])
      }
      s.dot(x+i,bottom-1,colors[i<0?6:4])
      if(striped){
        const edge=bottom+3-Math.round(Math.abs((i+w)%7-3)*.65)
        s.line(x+i,bottom,x+i,edge,colors[4]);s.dot(x+i,edge,ink)
      }
    }
    s.exposed=false
    s.ellipse(x,y-h,2,2,ink);s.dot(x-1,y-h,light)
  }
  function hay(x,y,r=8){
    s.ellipse(x,y,r+2,4,ink)
    for(let h=0;h<r*1.6;h++){
      const n=Math.round(Math.sqrt(1-(h/(r*1.6))**2)*r)
      s.line(x-n-1,y-h,x+n+1,y-h,ink)
      for(let j=-n;j<=n;j++)s.dot(x+j,y-h,straw[h%4===0?2:rnd(j<0?4:2,j<0?6:4)])
    }
    s.line(x-2,y-r*1.55,x,y-r*2,ink)
  }
  function crate(x,y,colour=timber){
    s.poly([[x-8,y-10],[x,y-14],[x+8,y-10],[x+8,y-1],[x,y+3],[x-8,y-1]],colour[2],ink)
    s.poly([[x-8,y-10],[x,y-14],[x+8,y-10],[x,y-6]],colour[5],ink)
    s.line(x,y-6,x,y+3,ink)
    for(const d of [-1,1]){
      s.line(x+d,y-5,x+7*d,y-2,colour[5])
      s.line(x+d,y+1,x+7*d,y-9,colour[4])
      s.line(x+7*d,y-9,x+7*d,y-2,colour[4])
    }
  }
  function wheel(x,y,r){
    s.ellipse(x,y,r+1,r+1,ink);s.ellipse(x,y,r,r,timber[3]);s.ellipse(x,y,r-2,r-2,ink)
    for(let i=0;i<8;i++){
      const a=i*Math.PI/4, u=x+r*Math.cos(a), v=y+r*Math.sin(a)
      s.line(x,y,u,v,timber[5]);s.dot(u,v,light)
    }
    s.ellipse(x,y,2,2,wood);s.dot(x,y,light)
  }
  function trough(x,y,w=23){
    for(let k=0;k<7;k++){
      s.line(x,y-k,x+w,y-w*.5-k,[ink,wood,wood,sun,0x3e889e,0x7ab5be,wood][k])
      s.line(x-6,y-3-k,x,y-k,[ink,wood,0xa5643e,sun,wood,wood,ink][k])
    }
    s.line(x-7,y-10,x+w-7,y-w*.5-10,ink)
    s.line(x-5,y-9,x+w-5,y-w*.5-9,sun)
  }
  function furnace(x,y,r=14){
    cylinder(x,y,r,18,brick,1)
    cylinder(x,y-17,r-1,14,brick,r-7)
    cylinder(x,y-30,6,12,brick,1)
    smoke(x,y-43)
    s.ellipse(x-2,y-4,9,10,ink);s.rect(x-11,y-6,19,10,ink)
    s.illuminated(()=>{
      s.ellipse(x-2,y-3,6,7,0x8c2826);s.ellipse(x-2,y-1,5,4,0xde4a22)
      s.ellipse(x-3,y,4,2,0xff9832);s.line(x-6,y,x,y-2,light)
    },true)
    window(x-2,y)
  }

  // Well with a counterweight, pulley, mossy stone lip and a trough.
  start(20,36)
  cylinder(-6,-2,18,11)
  water(-6,-13,15)
  for(const x of [-23,11])support(x,-3,40,5)
  strut(-25,-45,15,-45)
  wheel(-6,-37,6)
  s.line(-6,-37,-6,-16,wood);s.line(-5,-36,-5,-16,sun)
  canopy(-6,-42,27,18,sea)
  trough(12,15,28);bush(-33,4,9,true);barrel(-30,9)
  // Malt loft, copper kettle yard and an outdoor cellar.
  start(21)
  chimney(-22,-29,58);chimney(1,-29,72)
  house({x:-10,y:-8,a:20,b:19,h:25,pitch:19,roof:tile,loft:true,stone:true})
  cylinder(25,-9,12,24,brass,2);canopy(25,-33,12,8,brass)
  for(let i=0;i<3;i++)barrel(-39+i*8,3+4*i)
  barrel(-35,0);bush(34,-5,9)
  // Cattle yard, stable and bark vats.
  start(22,51)
  house({x:-10,y:-8,a:21,b:22,h:26,pitch:20,open:true,loft:true,mirror:true,roof:red})
  fence(-44,2,6);fence(1,26,6,-1);hay(31,-3,11);hay(40,1,7)
  trough(-27,11,13);bush(-40,-1)
  start(23)
  house({x:-12,y:-7,a:14,b:21,h:23,pitch:18,roof:moss,mirror:true,open:true})
  for(const [x,y] of [[17,-12],[26,-4],[36,4]]){
    cylinder(x,y,9,10,timber);water(x,y-9,6,0x773f31)
  }
  barrel(-36,8);barrel(-26,12);bush(44,0)
  start(24,52)
  house({x:1,y:-8,a:21,b:24,h:23,pitch:24,open:true,loft:true,roof:sea})
  hay(-34,4,10);hay(-26,8,8);fence(3,25,6,-1);bush(-42,2,6)
  for(let i=0;i<13;i++){
    const a=i*Math.PI/9-.5
    s.ellipse(-20+6*Math.cos(a),-27+6*Math.sin(a),2,2,ink)
    s.ellipse(-20+6*Math.cos(a),-27+6*Math.sin(a),1,1,light)
  }

  // Charcoal clamp, ore winch, iron furnace, smith and a water sluice.
  start(25)
  house({x:-10,y:-9,a:14,b:18,h:14,pitch:14,open:true,roof:slate})
  cylinder(14,-4,23,10,stone,2)
  cylinder(14,-13,21,21,slate,13);smoke(14,-35)
  s.ellipse(14,-3,6,6,ink)
  s.illuminated(()=>{
    s.ellipse(14,-3,4,4,0xbe3829);s.ellipse(13,-2,3,2,0xf3962a)
  },true)
  window(14,-3);logs(-38,6);logs(-27,13);bush(37,6)
  start(26,52)
  for(let i=0;i<42;i++){
    const x=rnd(-39,38),y=rnd(-13,-3)
    const r=31-Math.round(Math.abs(x)*.5)
    s.poly([[x-8,y],[x,y-r],[x+5,y-r+3],[x+9,y]],slate[rnd(2,4)],slate[1])
    s.line(x-6,y-5,x,y-r+2,slate[5])
  }
  for(const x of [-14,9,23])support(x,-7,63,6)
  for(const j of [0,20,40]){
    strut(-14,-10-j,22,-29-j);strut(-14,-29-j,22,-10-j)
  }
  wheel(1,-60,14)
  canopy(3,-71,26,13,slate)
  s.ellipse(-10,-2,17,17,ink);s.rect(-26,-6,32,12,ink)
  support(-26,5,21);support(6,5,21);strut(-29,-18,9,-18)
  for(let i=0;i<5;i++){
    const x=-23+i*4
    s.line(x,3+i*2,x+18,-4+i*2,timber[2])
    s.line(x,4+i*2,x+18,-3+i*2,timber[5])
  }
  for(const x of [-23,2]){
    s.line(x,-13,x,-7,wood);s.ellipse(x,-6,2,3,brass[3]);s.illuminated(()=>s.ellipse(x,-6,1,2,light))
    window(x,-6)
  }
  for(let x of [-20,-5]){
    s.line(x,4,x+28,18,ink);s.line(x,5,x+28,19,stone[5])
  }
  crate(28,9);bush(-35,3,6)
  start(27,52)
  chimney(18,-29,68)
  house({x:-13,y:-6,a:18,b:23,h:25,pitch:20,open:true,roof:slate})
  furnace(20,-3,18);crate(-36,10,slate);barrel(-30,13);logs(14,14)
  start(28)
  chimney(0,-29,54)
  house({x:-7,y:-7,a:19,b:24,h:23,pitch:14,stone:true,roof:sea,open:true,mirror:true})
  furnace(-26,0,11)
  strut(22,-24,42,-30);support(29,1,29)
  s.line(39,-26,39,-18,ink)
  s.ellipse(39,-15,6,6,ink);s.ellipse(39,-15,5,5,red[3])
  s.line(37,-12,41,-18,sun);s.line(38,-19,43,-16,light)
  barrel(26,8);crate(-36,10);bush(35,0)
  start(29,50)
  house({x:-14,y:-9,a:17,b:20,h:18,pitch:15,roof:straw,open:true})
  wheel(20,-17,17);support(19,-4,24)
  for(let i=0;i<3;i++){
    trough(-7+i*10,8+i*5,36)
    s.line(3+i*10,-3+i*5,14+i*10,-9+i*5,0xa1d8ce)
    s.dot(8+i*10,-5+i*5,light);s.dot(12+i*10,-7+i*5,0xfebb26)
  }
  crate(-30,9);bush(-41,1)
  start(30)
  cylinder(-9,-12,22,44,stone,3)
  cylinder(-9,-52,21,23,brass,18)
  s.rect(-10,-84,3,11,ink);s.rect(-10,-84,1,11,light);s.ellipse(-10,-84,2,2,sun)
  house({x:4,y:2,a:19,b:20,h:31,pitch:14,stone:true,roof:red})
  for(const x of [-27,-15,-4,10,23,37]){
    const y=20-Math.abs(x)*.46
    support(x,y,30,6,stone)
    s.rect(x-4,y-30,8,2,sun);s.rect(x-3,y-1,7,2,light)
  }
  s.ellipse(1,-32,7,7,ink);s.ellipse(1,-32,6,6,brass[5]);s.ellipse(1,-32,4,4,brass[3])
  s.line(0,-34,3,-32,light);s.line(3,-32,0,-29,light)
  bush(-37,5,8,true);bush(33,8,8,true)
  // Garden and provisions.
  start(31)
  house({x:1,y:-8,a:13,b:15,h:13,pitch:19,open:true,roof:straw})
  for(let i=-2;i<=2;i++){
    const x=i*16,y=16-Math.abs(x)*.44
    hay(x,y,7);s.ellipse(x,y-2,2,2,ink)
    s.line(x-5,y-7,x+4,y-7,wood)
  }
  for(let i=0;i<15;i++)bush(rnd(-47,47),rnd(4,17),4,true)
  start(32)
  chimney(-18,-31,59)
  house({x:4,y:-8,a:19,b:17,h:29,pitch:20,loft:true,roof:tile,stone:true})
  for(let x of [-39,-12])support(x,14,30,3)
  strut(-40,-20,-11,-20)
  for(let i=0;i<4;i++){
    const x=-36+i*7
    s.line(x,-19,x,-8,ink)
    s.ellipse(x,-10,3,7,ink);s.ellipse(x,-10,2,6,0xc97940);s.line(x-1,-12,x,-6,0xfdc765)
    s.dot(x,-6,ink)
  }
  crate(23,8);crate(33,4);barrel(17,11);bush(41,1)

  start(33,53)
  house({x:4,y:-5,a:23,b:23,h:41,pitch:26,mirror:true,loft:true,roof:red,smoke:true})
  house({x:-24,y:3,a:12,b:14,h:24,pitch:16,roof:moss})
  fence(2,1,6,-1);barrel(-30,13);barrel(-20,17);bush(34,5,8,true)
  support(36,4,43);strut(30,-43,49,-43)
  s.line(47,-40,47,-33,ink);s.ellipse(47,-27,8,8,ink);s.ellipse(47,-27,7,7,red[2])
  s.rect(43,-31,6,9,straw[3]);s.rect(43,-31,7,3,light);s.rect(49,-28,3,5,sun)
  start(34,53)
  house({x:1,y:-13,a:16,b:20,h:22,pitch:18,loft:true,roof:moss})
  for(const [x,col] of [[-25,red],[23,sea]]){
    for(let d of [-1,1])support(x+19*d,9,32,3)
    canopy(x,-27,24,16,col,true)
    s.rect(x-18,2,36,11,ink);s.rect(x-17,3,34,8,timber[3])
    for(let i=0;i<5;i++){
      const n=x-14+i*7
      s.line(n,5,n+6,5,sun);s.line(n+6,5,n+6,11,wood)
      s.ellipse(n+2,1,4,3,ink)
      s.ellipse(n+2,0,3,2,pick([sea[5],red[4],straw[5],moss[5],tile[4]]));s.dot(n,-1,light)
    }
  }
  flag(0,-49);crate(3,19);barrel(-7,16)
  start(35,52)
  house({x:-4,y:-7,a:21,b:26,h:26,pitch:18,stone:true,loft:true,roof:banner,mirror:true})
  fence(-46,0,6);fence(3,25,6,-1)
  for(const side of [-1,1]){
    support(side*34,9,47)
    flag(side*34,-35,banner)
    const x=side*34
    s.poly([[x-5,-30],[x+5,-30],[x+5,-12],[x,-8],[x-5,-12]],banner[3],ink)
    s.line(x,-27,x,-13,light);s.line(x-3,-20,x+3,-20,light)
  }
  for(const x of [-18,-11,-4]){s.ellipse(x,-4,4,6,ink);s.ellipse(x,-4,3,5,banner[2]);s.ellipse(x,-4,1,2,sun)}
  barrel(-26,12)
  // Two enclosed keeps with crenellated walls, lamps, court and gate.
  function wall(x,y,dir,n,h){
    for(let j=0;j<n;j++){
      const u=x+j*6, v=y+j*3*dir
      s.poly([[u,v],[u+6,v+3*dir],[u+6,v+3*dir-h],[u,v-h]],stone[3],ink)
      for(let z=2;z<h-1;z+=4){
        s.line(u+1,v-z,u+5,v-z+2*dir,stone[dir===1?4:2])
        s.line(u,v-z-1,u+5,v-z-1+2*dir,stone[dir===1?5:3])
      }
      s.line(u,v-h,u+6,v-h+3*dir,light)
      if(j%2===0){s.rect(u,v-h-5,6,7,ink);s.rect(u+1,v-h-4,4,5,stone[4]);s.line(u+1,v-h-4,u+4,v-h-4,light)}
    }
  }
  function gallery(x,y,dir,arch=false) {
    // A projecting gallery at the sentry's foot level. Braces and a
    // recessed doorway join it to the keep even while the post is empty.
    if(arch){
      s.rect(x-11,y-20,23,20,stone[1])
      s.ellipse(x,y-20,11,8,stone[1])
      s.rect(x-9,y-20,19,19,stone[4])
      s.ellipse(x,y-20,9,7,stone[4])
      s.rect(x-6,y-19,13,19,ink)
      s.ellipse(x,y-19,6,6,ink)
      for(const side of [-1,1]) {
        support(x+side*9,y,23,4,stone)
        s.line(x+side*8,y-22,x,y-27,stone[6])
      }
      s.line(x-2,y-27,x+2,y-27,light)
    }
    for(const z of [-6,6]){
      const v=y+Math.round(dir*z*.4)
      s.rect(x+z-2,v,5,11,stone[0])
      s.rect(x+z-1,v+2,3,7,stone[2])
      s.line(x+z-1,v+5,x+z-1,v+8,stone[4])
      s.rect(x+z-2,v+6,5,2,stone[2])
    }
    for(let i=-10;i<=10;i++) {
      const row=y+Math.round(dir*i*.4)
      s.line(x+i,row-2,x+i,row+5,ink)
      s.line(x+i,row-1,x+i,row+4,stone[i<0?4:2])
      s.dot(x+i,row-1,stone[6]);s.dot(x+i,row+1,stone[5])
      if(i%5===0)s.dot(x+i,row+3,stone[1])
    }
  }
  for(const grand of [false,true]){
    start(grand?37:36,55)
    const h=grand?38:25
    wall(-48,0,-1,8,h-8);wall(0,-24,1,8,h-8)
    if(grand){
      tower(-17,-8,15,63,banner)
      tower(14,-9,16,70,banner);s.rect(14,-105,2,9,ink);s.line(14,-104,14,-97,sun);flag(14,-105,banner)
      house({x:0,y:0,a:19,b:18,h:46,pitch:23,loft:true,stone:true,roof:slate})
    }else{
      house({x:0,y:-4,a:22,b:23,h:36,pitch:19,stone:true,roof:slate})
      flag(-8,-70,banner)
    }
    wall(-48,0,1,7,h);wall(6,21,-1,7,h)
    for(let d of [-1,1]){
      const x=d*40
      cylinder(x,5,14,h+17,stone,heritage===1?5:2)
      cylinder(x,5-h-16,15,8,stone,0)
      canopy(x,-h-21,18,grand?23:15,banner)
      if(grand){
        const base=heritage===1?-h-33:-h-42
        s.rect(x,base,2,heritage===1?4:6,ink);s.line(x,base,x,base+3,sun)
        flag(x,base,banner)
      }
      for(let j=-1;j<2;j++){
        s.rect(x+j*7-1,-h-14,3,6,ink)
        s.illuminated(()=>s.rect(x+j*7,-h-13,1,4,light))
        if(j===0)window(x,-h-11)
      }
      if(heritage===2) {
        for(let l=-9;l<12;l+=5){
          s.line(x+l,5,x+l,-h-9,stone[1]);s.line(x+l+1,3,x+l+1,-h-9,stone[5])
        }
      }
      if(heritage===3)pagoda(x,8-h,18,14,sea)
      if(heritage===1){
        for(const y of [5-h,17-h,29-h])for(let i=-8;i<9;i+=5){
          s.rect(x+i-1,y-2,3,3,ink);s.dot(x+i-1,y-2,sun)
        }
      }
      s.rect(x-1,4-h,3,12,ink);s.rect(x,5-h,1,7,sun)
      if(grand || heritage===0){
        const top=5-h
        s.poly([[x-5,top],[x+5,top],[x+5,top+14],[x,top+19],[x-5,top+14]],banner[3],ink)
        s.line(x-4,top,x+4,top,banner[5])
        s.line(x-4,top+2,x-4,top+13,banner[5]);s.line(x+3,top+2,x+3,top+13,banner[1])
        s.poly([[x,top+4],[x+3,top+8],[x,top+12],[x-3,top+8]],brass[5],brass[2])
        s.dot(x,top+8,banner[2])
      }
    }
    // A broad carriage arch under the keep. The front row of guards stands
    // either side of the door. Their feet share the stone sill at +23.
    const eave=grand?-26:-20
    const radius=grand?13:12
    s.rect(-16,eave,33,23-eave,stone[1])
    s.rect(-15,eave,31,22-eave,stone[3])
    for(let i=-radius;i<=radius;i++){
      const top=-5-Math.round(Math.sqrt(radius*radius-i*i))
      s.line(i,top-5,i,top-1,stone[i%4===0?2:i<0?5:3])
      s.line(i,top-1,i,22,ink)
      if(!i||Math.abs(i)===radius)continue
      s.line(i,top+2,i,21,timber[i%4===0?0:Math.abs(i)%4===1?4:2])
      if(Math.abs(i)%4===1)s.line(i,top+2,i,top+7,timber[2])
    }
    for(const dir of [-1,1]){
      const x=dir*15
      support(x,22,22-eave,5,stone)
      for(let y=eave+7;y<22;y+=6){
        s.line(x-2,y,x+1,y,stone[1]);s.line(x-2,y+1,x+1,y+1,stone[5])
      }
      for(const y of [-3,14]){
        s.rect(dir<0?-radius:1,y,radius,3,ink)
        s.line(dir*3,y,dir*(radius-1),y,stone[3])
        for(let i=3;i<radius;i+=4)s.dot(dir*i,y+1,light)
      }
      s.ellipse(dir*4,7,2,3,ink);s.ellipse(dir*4,6,1,2,brass[4]);s.dot(dir*4,5,light)
      s.ellipse(x,-4,2,4,ink);s.illuminated(()=>s.ellipse(x,-4,1,2,light));window(x,-4)
    }
    for(let y=21;y<=25;y+=2){
      s.line(-y+6,y,y-6,y,stone[5]);s.line(-y+6,y+1,y-6,y+1,stone[1])
      for(let x=-12;x<=12;x+=8)s.dot(x+y%4,y,stone[2])
    }
    canopy(0,eave,19,grand?15:12,banner,true)
    if(grand){s.ellipse(0,9-h,4,4,brass[2]);s.ellipse(0,9-h,3,3,brass[5]);s.dot(0,9-h,light)}
    if(grand)gallery(0,-42,0,true)
    for(const d of [-1,1])gallery(d*23,14-h,-d)
    bush(-44,11,6);bush(42,9,8)
  }
  // An old cache and a small meeting hall on the far shore.
  start(38,28)
  for(let i=0;i<4;i++)bush(-21+i*11,-5,9,i%2===0)
  s.ellipse(1,1,17,8,ink)
  s.rect(-16,-11,32,17,ink);s.rect(-15,-11,30,15,timber[3])
  for(let y=-10;y<5;y+=4)s.line(-15,y,15,y,timber[2])
  s.ellipse(0,-11,16,8,ink);s.ellipse(0,-11,15,7,timber[5]);s.rect(-15,-13,30,6,timber[4])
  for(let x of [-11,9]){s.rect(x,-17,3,21,brass[3]);s.line(x,-17,x,3,light)}
  s.line(-15,-6,15,-6,brass[6]);s.rect(-3,-8,7,7,ink);s.rect(-2,-7,5,6,brass[5]);s.rect(0,-6,1,3,ink)
  bush(-19,3,8);bush(14,7,7)
  start(39,53)
  house({x:8,y:-6,a:18,b:23,h:32,pitch:25,roof:banner,loft:true,smoke:true})
  house({x:-22,y:2,a:14,b:14,h:18,pitch:16,roof:straw})
  fence(2,22,5,-1);bush(32,8,10,true);barrel(-30,12);flag(6,-78,banner)

  yards({s,start,house,bush,barrel,logs,fence,support,canopy,chimney,hoop,water,hay,cylinder,furnace,wheel,crate,trough,strut,flag,window,smoke,banner,brass,
    timber,sea,slate,moss,straw,tile,stone,heritage})
  harvest({s,start,house,bush,barrel,fence,support,canopy,chimney,hoop,water,
    hay,cylinder,furnace,wheel,crate,trough,strut,banner,brass,
    timber,sea,slate,moss,straw,tile,stone})
}
