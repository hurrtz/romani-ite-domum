import {rnd, palette} from './pixels.mjs'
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

export function yards({s,start,house,bush,barrel,fence,support,canopy,
    hoop,water,cylinder,wheel,crate,trough,strut,flag,window,smoke,banner,brass,
    timber,sea,slate,moss,straw,tile,stone}){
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
}
