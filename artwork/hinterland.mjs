import {rnd, pick, palette, tint} from './pixels.mjs'
import {vessel} from './harvest.mjs'

// Woodland and workshop yards. Preserve the path from the trade equipment
// across the lower apron to the flag. New roles share the same 36px scale.
const ink=0x392937,wood=0x714039,sun=0xebae63,light=0xffdc86
const olive=palette('1d3432 234839 346143 4a8244 88a546 b4bf5b e5d986')
const milk=palette('653043 795444 b58a63 cdac82 e3ce9f ffe3ad fff6d9')
const bark=palette('352735 482d2b 734330 a25733 bf7746 da9c51 edd182')
const skin=palette('381e34 6d2532 962a35 b53e36 d17141 f4a455 f9d187')
const steel=palette('292638 343544 475261 74797e 83a3a0 accebe fffad5')
const glass=palette('12263c 154155 185e70 338880 64c8a9 91dcc2 dcffc7')

export function yards({s,start,house,bush,barrel,logs,fence,support,canopy,chimney,
    hoop,water,hay,cylinder,furnace,wheel,crate,trough,strut,flag,window,smoke,banner,brass,
    timber,sea,slate,moss,straw,tile,stone,heritage}){
  const lantern=(x,y)=>{
    s.line(x,y-6,x,y+6,ink)
    s.ellipse(x,y,4,5,ink)
    s.illuminated(()=>{
      s.ellipse(x,y,3,4,0xe58142)
      s.rect(x-2,y-2,3,5,0xffde73)
      s.rect(x-2,y-3,1,3,0xffffba)
    })
    s.line(x-2,y-5,x+2,y-5,brass[5])
    window(x-1,y)
  }
  function rack(x,y,w,h,top=true){
    for(const k of [-1,1])support(x+k*w,y,h,4)
    if(top)strut(x-w-2,y-h-2,x+w+2,y-h-2)
    for(const k of [-1,1])strut(x+k*w,y-h+10,x+k*(w-8),y-h)
  }
  function tray(x,y,col,full=true){
    s.ellipse(x,y,10,3,ink)
    for(let i=0;i<7;i++){
      const radius=7+Math.floor(i*.37)
      s.ellipse(x,y-i,radius,3,ink);s.ellipse(x,y-i,radius-1,2,i%2?bark[2]:bark[4])
      s.line(x-5,y-i+2,x-1,y-i+3,bark[4+i%2])
    }
    s.ellipse(x,y-7,9,3,bark[6]);s.ellipse(x,y-7,8,2,ink)
    if(!full)return
    for(let i=0;i<13;i++){
      const a=i/7*Math.PI, dx=Math.round(Math.cos(a)*(i<7?5:3))
      const dy=Math.round(2*Math.sin(a))-Number(i>=6)*3
      s.ellipse(x+dx,y-8+dy,2,2,col[1])
      s.ellipse(x+dx-1,y-9+dy,1,1,col[4+i%2])
      s.dot(x+dx-1,y-10+dy,col[6])
    }
  }
  function sapling(x,y,h){
    s.line(x,y,x-1,y-h,ink);s.line(x+1,y,x,y-h,bark[4])
    for(let j=0;j<4;j++){
      const p=y-h+2*j,d=j%2===0?-1:1
      s.line(x,p+2,x+d*3,p,wood)
      s.ellipse(x+3*d,p-1,3,2,olive[1])
      s.line(x+2*d,p,x+5*d,p-2,olive[4]);s.dot(x+3*d,p-2,olive[6])
    }
  }
  function fir(x,y,h){
    s.ellipse(x,y,10,4,0x243633,130)
    support(x,y,h-4,5)
    s.exposed=true
    for(let i=0;i<4;i++){
      const w=12-2*i, ty=y-7-i*(h-16)/3
      for(let f=-w;f<=w;f++){
        const toe=ty-Math.round(Math.abs(f)*.2)-rnd(0,2)
        const top=ty-Math.round(13*(1-Math.abs(f/w)))-4
        const hue=f<0?4:2
        s.line(x+f,toe,x+f,top,olive[1])
        s.line(x+f,toe-3,x+f,top,olive[Math.max(hue+rnd(-1,0),1)])
        if(f%2)s.line(x+f,top+2,x+f,top,olive[hue+1])
      }
    }
    s.exposed=false
  }

  // Seed beds, a water butt and a tool rack under two evergreens.
  start(48,52)
  fir(-41,-6,42);fir(-26,-13,57)
  house({x:2,y:-8,a:15,b:18,h:19,pitch:22,roof:moss,smoke:true,mirror:true})
  for(const [x,y] of [[-45,3],[-32,9],[-19,15]]){
    s.poly([[x-6,y],[x+10,y-8],[x+19,y-4],[x+3,y+4]],wood,ink)
    for(let j=0;j<3;j++){
      const u=x+j*6,v=y-j*3
      s.line(u-2,v,u+4,v-3,bark[2])
      sapling(u,v,rnd(10,17))
    }
    s.line(x+3,y+4,x+19,y-4,sun);s.line(x-6,y,x+3,y+4,bark[4])
  }
  cylinder(31,13,9,14,timber);water(31,-1,6)
  support(40,8,28,3);strut(38,-21,46,-21)
  lantern(45,-14);bush(-44,11,7,true)

  // Forest shelter. Drying furs and a weathered board with a hoof mark.
  start(49,54)
  fir(40,0,45);fir(30,-9,58)
  house({x:-10,y:-7,a:14,b:21,h:23,pitch:27,roof:slate,mirror:true,smoke:true})
  rack(26,12,14,32)
  for(const k of [-1,1]){
    const x=26+k*6,y=-15,c=k<0?milk:bark
    s.line(x-3,y-3,x-3,y,ink);s.line(x+3,y-3,x+3,y,ink)
    s.poly([[x-5,y],[x,y+2],[x+5,y],[x+3,y+9],[x+5,y+18],[x,y+16],[x-5,y+18],[x-3,y+9]],c[3],ink)
    s.line(x-2,y+2,x-2,y+14,c[4]);s.line(x-1,y+4,x,y+15,c[5])
    for(let j=0;j<11;j++)s.dot(x+rnd(-3,3),y+rnd(2,15),pick([c[2],c[4]]))
  }
  support(-36,10,29)
  s.rect(-44,-19,18,14,ink);s.rect(-43,-18,16,12,wood)
  s.line(-42,-18,-28,-18,sun)
  for(const k of [-1,1]){
    s.line(-35+k,-16,-35+3*k,-10,light);s.line(-35+2*k,-16,-35+4*k,-11,light)
    s.dot(-35+3*k,-8,sun)
  }
  bush(-37,14,8,true);barrel(-21,14)

  // Salt house. Drain table, drying rack and sea salt in a timber vat.
  start(50,49)
  house({x:-8,y:-9,a:18,b:20,h:22,pitch:19,roof:tile,open:true,smoke:true})
  rack(28,6,16,37)
  for(let i=0;i<5;i++){
    const x=15+6*i,y=-22+rnd(-3,3)
    s.line(x,-29,x,y,ink)
    s.ellipse(x,y+5,3,9,ink);s.ellipse(x,y+5,2,8,skin[i%2+1])
    s.line(x-1,y-2,x-1,y+8,skin[4]);s.line(x-1,y+8,x,y+10,skin[6])
    for(let j=1;j<=3;j++)s.line(x-2,y+j,x+2,y+j-2,cream(j))
  }
  function cream(j){return j%2?milk[4]:milk[2]}
  tray(-33,11,milk);tray(-18,17,milk);barrel(-43,6)
  trough(5,24,36);bush(-38,1)

  // Cooperage. Half assembled staves and iron hoops hang along the forecourt.
  start(51,51)
  house({x:4,y:-9,a:17,b:23,h:25,pitch:18,roof:straw,open:true,loft:true})
  for(const [x,y] of [[26,9],[39,4],[33,13]]) {
    cylinder(x,y,8,16,timber)
    for(const j of [2,12])s.line(x-6,y-j+3,x+5,y-j+3,steel[2])
  }
  for(let i=0;i<6;i++)strut(-44+3*i,5,-36+i*3,-23)
  for(let i=0;i<3;i++)hoop(-23+i*3,11+i*2,9,steel)
  support(42,-3,31);strut(39,-34,51,-34)
  for(let i=0;i<2;i++){
    s.ellipse(47,-26+8*i,6,7,steel[0]);s.ellipse(47,-26+8*i,5,6,steel[4]);s.ellipse(47,-26+8*i,4,5,timber[2])
  }

  // Saddlery and joinery. The display pieces are finished stock.
  start(52)
  house({x:2,y:-9,a:18,b:22,h:26,pitch:18,mirror:true,roof:straw})
  rack(-28,10,16,37)
  for(const x of [-36,-26,-17]){
    for(let r=7;r>=5;r--){
      const color=r==6?bark[4]:ink
      for(let n=0;n<40;n++){
        const a=n*Math.PI/19
        s.line(x+(.65*r)*Math.cos(a),-13+1.6*r*Math.sin(a),
          x+(.65*r)*Math.cos(a+.18),-13+1.6*r*Math.sin(a+.18),color)
      }
    }
    s.rect(x-2,-7,4,5,ink);s.rect(x-2,-6,4,3,brass[4]);s.dot(x-1,-5,light)
  }
  for(const x of [19,28])support(x,14,14)
  s.poly([[12,-3],[22,-10],[34,-6],[32,5],[21,2],[13,7]],skin[2],ink)
  s.line(13,-3,22,-8,sun);s.line(22,-8,32,-5,skin[5])
  s.rect(27,0,3,9,ink);s.rect(27,5,3,2,brass[5])
  tray(-11,20,skin);bush(42,1,7,true)

  start(53,50)
  house({x:-6,y:-11,a:20,b:22,h:25,pitch:17,roof:moss,mirror:true,open:true})
  logs(-46,4);logs(-36,9)
  for(let i=0;i<5;i++)strut(33+2*i,3,38+2*i,-32)
  for(const [x,y] of [[16,13],[27,8]]){
    support(x-5,y,28);support(x+5,y,28)
    for(let j=1;j<4;j++)strut(x-5,y-14-4*j,x+5,y-14-4*j)
    support(x-9,y+3,14);support(x+1,y+4,12)
    s.poly([[x-9,y-9],[x-5,y-13],[x+6,y-12],[x+1,y-7]],timber[5],ink)
    s.line(x-7,y-9,x+1,y-8,light)
  }
  crate(-11,17);bush(-44,13,7)

  // Ironmonger. Riveted bands, a chain sign and a separate firebox.
  start(54,50)
  house({x:-6,y:-9,a:18,b:23,h:25,pitch:17,roof:slate,open:true,loft:true})
  furnace(-26,4,13);crate(-40,10,steel)
  rack(31,7,12,39)
  for(const x of [25,31,37]){
    for(let i=0;i<5;i++){
      const n=-26+i*5+Math.round(Math.sin(x)*2)
      const w=i%2?1:2
      s.ellipse(x,n,w+1,4,ink);s.ellipse(x,n,w,3,steel[4]);s.ellipse(x,n,w-1,2,ink)
      s.dot(x-1,n-2,steel[6])
    }
  }
  hoop(21,16,10,steel);hoop(19,13,9,steel)
  crate(34,12,steel)

  // Glass furnace. Annealing kiln and a rack of tall translucent panes.
  start(55,51)
  house({x:-11,y:-7,a:14,b:19,h:20,pitch:20,open:true,roof:sea,smoke:true})
  cylinder(23,0,20,19,stone)
  cylinder(23,-17,19,31,stone,12)
  cylinder(23,-47,8,19,stone,2)
  hoop(23,-65,8,brass);smoke(23,-67)
  s.ellipse(20,-8,8,10,ink)
  s.illuminated(()=>{
    for(let i=0;i<4;i++)s.ellipse(20,-5-i,7-i,6-i,brass[3+i])
  },true)
  window(20,-7)
  for(let k=0;k<4;k++){
    const x=-42+5*k,y=8+k*3
    s.poly([[x,y],[x-3,y-27],[x+10,y-33],[x+13,y-6]],glass[2],ink)
    for(let i=0;i<11;i++){
      const v=y-4-i*.44
      const color=glass[i%5===0?5:3]
      s.line(x+i+1,v,x+i-1,v-21,color)
    }
    s.line(x-1,y-22,x+8,y-32,glass[6])
  }
  trough(-42,14,18);crate(8,19,steel)

  // Sand beds, a sifting screen and a hand winch over the cut.
  start(56,53)
  house({x:-15,y:-11,a:13,b:16,h:16,pitch:14,open:true,roof:straw})
  rack(27,3,14,48)
  wheel(25,-40,8)
  for(const x of [21,29])s.line(x,-40,x,-16,timber[5])
  cylinder(25,-9,7,9,timber);hoop(25,-18,7,steel)
  for(let n=0;n<3;n++){
    const x=14+n*12,y=17-n*5
    for(let j=0;j<13;j++){
      const w=14-j
      s.ellipse(x,y-j,w,Math.max(1,Math.floor(w*.4)),milk[Math.min(5,2+Math.floor(j/3))])
      for(let k=0;k<3;k++)s.dot(x+rnd(-w,w),y-j,milk[rnd(3,6)])
    }
  }
  for(const x of [-43,-19])support(x,7,14)
  for(let k=0;k<4;k++)strut(-43,-9+k*4,-19,-9+k*4)
  for(let x=-42;x<-18;x+=4)s.line(x,-8,x+4,5,ink)
  strut(-43,-9,-39,6);strut(-19,-9,-15,6);bush(-44,11,5)

  // A low wall protects the silver leaves and an oil press turns in the yard.
  start(57,52)
  house({x:-18,y:-9,a:12,b:17,h:19,pitch:18,roof:tile})
  for(const [x,y,size] of [[11,-11,37],[36,1,39],[15,11,30],[-39,8,26]]){
    const base=y-size+12
    s.ellipse(x,y,12,4,0x263531,146)
    for(const dir of [-1,1]){
      for(let j=0;j<5;j++){
        const color=[ink,bark[4],bark[3],bark[2],ink][j]
        s.line(x-2+j,y,x+1+j,base+8,color)
        s.line(x+1+j,base+8,x+dir*11+j,base-1,color)
      }
    }
    s.exposed=true
    for(let i=0;i<32;i++) {
      const u=x+rnd(-14,14),v=base+rnd(-11,2)+Math.round((u-x)**2/23)
      const blade=rnd(2,5)
      s.ellipse(u,v,blade,4,olive[1])
      s.ellipse(u-1,v-2,blade,3,olive[rnd(2,4)])
      s.line(u-blade,v-3,u,v-5,olive[rnd(4,5)])
      s.dot(u-2,v-5,milk[4])
      if(i%2)s.ellipse(u,v+1,1,2,ink)
    }
    s.exposed=false
  }
  fence(-44,5,6);fence(-2,26,6,-1);tray(-18,16,olive)
  start(58,52)
  house({x:-15,y:-11,a:17,b:20,h:23,pitch:15,roof:tile,open:true,loft:true})
  rack(24,7,18,42)
  cylinder(24,1,16,13,stone)
  hoop(24,-11,15,stone);water(24,-12,13,olive[3])
  cylinder(24,-13,13,6,timber)
  support(24,-17,27,6)
  for(let i=0;i<7;i++)s.line(20,-19-i*4,28,-22-i*4,timber[5])
  strut(1,-29,47,-39)
  for(const x of [1,47])s.ellipse(x,x===1?-27:-37,3,3,ink)
  tray(5,16,olive);tray(-11,17,olive)
  vessel(s,-29,9,7,true);vessel(s,-38,15,6,true);barrel(33,14);bush(44,7)

  // Raised warehouse, projecting hoist and open loading dock.
  start(59,55)
  house({x:-4,y:-12,a:23,b:24,h:33,pitch:23,loft:true,roof:slate})
  house({x:14,y:4,a:14,b:22,h:19,pitch:12,open:true,roof:moss})
  s.poly([[-45,-37],[-29,-29],[-29,-13],[-45,-21]],wood,ink)
  for(let i=0;i<14;i++){
    s.line(-44+i,-36+i*.5,-44+i,-21+i*.5,timber[2+i%3])
  }
  strut(-46,-39,-28,-30);strut(-43,-23,-29,-29)
  support(-32,14,55,5);strut(-37,-44,4,-47)
  strut(-32,-23,-13,-45)
  wheel(-5,-41,6);s.line(-7,-41,-7,-13,wood);s.line(-4,-41,-4,-12,sun)
  crate(-6,-3)
  for(let i=0;i<2;i++)s.line(-7+i,-21,-14+i*14,-10,brass[5])
  for(const [x,y] of [[-40,9],[-27,15],[-34,-3],[32,11],[41,6]])crate(x,y)
  barrel(14,22);barrel(23,18);barrel(32,14)

  // Terraced homes. Morning laundry on a balcony and window boxes.
  start(60,55)
  house({x:6,y:-11,a:20,b:25,h:40,pitch:21,mirror:true,loft:true,stone:true,smoke:true,roof:tile})
  house({x:-17,y:2,a:16,b:20,h:29,pitch:17,loft:true,roof:tile,smoke:true})
  for(const x of [12,26,40]){
    const v=17-x*.5
    support(x,v,32,4)
    for(const d of [-1,1])strut(x,v-20,x+7*d,v-31-3*d)
  }
  strut(6,-13,48,-34);fence(6,-12,6,-1)
  for(let i=0;i<4;i++){
    const x=10+i*8,y=-22-i*4,c=[banner,milk,sea,milk][i]
    s.poly([[x,y],[x+6,y-3],[x+7,y+6],[x+1,y+9]],c[4],ink)
    s.line(x+1,y,x+6,y-3,c[6]);s.line(x+2,y+5,x+6,y+3,c[5])
  }
  bush(34,8,10,true);bush(-35,10,7,true);barrel(-18,20)

  // Caravan contract house with scales and two striped stalls.
  start(61,56)
  house({x:4,y:-13,a:22,b:20,h:37,pitch:25,loft:true,roof:sea,stone:true,smoke:true})
  for(const d of [-1,1]){
    const x=d*28
    rack(x,10,14,30)
    canopy(x,-23,18,17,banner,true)
    for(let i=0;i<2;i++)crate(x-8+i*12,8+i*3)
    tray(x,14,d<0?olive:skin)
    support(x+17*d,6,47)
    flag(x+17*d,-41);lantern(x+17*d,-18)
  }
  support(0,20,37,5,brass);strut(-14,-18,14,-18)
  for(const d of [-1,1]){
    for(const i of [-5,5])s.line(d*11,-15,d*11+i,-6,brass[5])
    s.ellipse(d*11,-5,6,3,brass[2]);s.ellipse(d*11,-6,5,1,brass[5])
  }
  s.ellipse(0,-18,3,3,brass[3]);s.ellipse(0,-19,2,2,light)

  // A road picket. One sentry stands at the foot of the signal mast.
  start(62,41)
  house({x:-10,y:-6,a:11,b:14,h:14,pitch:19,open:true,roof:banner})
  for(let i=-1;i<=1;i++)support(21+i*3,2,i===0?68:47,4)
  strut(19,-44,5,-11);strut(22,-41,36,-4)
  for(const i of [2,13,28,40])strut(16,-i,26,-i)
  strut(4,-52,32,-52);lantern(5,-44);flag(21,-66)
  for(let i=0;i<4;i++){
    const x=-35+i*6
    support(x,4+i*3,14,6);s.ellipse(x,-10+i*3,2,2,milk[4])
  }
  strut(-39,-4,-15,8);fence(21,15,3,-1);barrel(-30,13);bush(34,8)

  // Quartermaster. A canvas packing tent beside the provision shelves.
  start(63,55)
  house({x:-8,y:-10,a:18,b:23,h:25,pitch:16,open:true,loft:true,roof:tile})
  const a=[20,-34],b=[39,-43]
  for(const [x,y] of [b,a])support(x,y+43,47)
  s.exposed=true
  s.poly([[0,8],a,b,[18,-1]],milk[4],ink)
  for(let j=0;j<=20;j++){
    const x=j+19
    s.line(x,-34-(j-1)/2,x+19,10-j/2,j%5===0?banner[4]:milk[3+Number(j%2)])
  }
  s.poly([[1,10],a,[38,10]],bark[1],ink)
  s.poly([[1,10],a,[12,12]],milk[5],ink)
  s.poly([[30,12],a,[38,10]],milk[4],ink)
  s.exposed=false
  strut(19,-36,38,-45);flag(39,-44)
  for(const [x,y] of [[-36,4],[-23,13],[-29,0],[23,14]])crate(x,y)
  tray(-9,18,milk);barrel(31,13);barrel(-43,11);bush(45,5)
}
