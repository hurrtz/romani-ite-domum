import { rnd, random, pick, palette } from './pixels.mjs'
import { pine, beacon } from './headland.mjs'

const ink=0x1e1a36
const wood=palette("1b1933 321f39 592537 854037 b35832 d17f43 e5a246 ffc36a ffe996")
const snow=palette("25203d 3e2e4a 6b4155 85505f b86759 db925e fbae69 ffd990 ffffad")
const tile=palette("241c39 3e1a37 672035 9b2b2d b64129 d24f22 ec7a2c fca73e ffcc6a")
const blue=palette("201d37 28233e 28334e 254765 235f70 337f84 44a093 72b892 b5ca78")
const ash=palette("211f38 21263a 2a3544 32453c 495a3d 606632 8a8233 bba039 fcc655")

function bush(s,x,y,r){
  s.ellipse(x,y,r,Math.max(1,r-2),ash[0])
  for(let i=0;i<r*3;i++){
    const dx=rnd(-r,r)
    const dy=-Math.round((1-(dx/r)**2)*r*random())
    const k=Math.max(1,Math.min(6,Math.round(1.4-(dx+dy)/r*2.9)))
    s.ellipse(x+dx,y+dy,rnd(1,4),rnd(1,3),ash[k])
    if(k>3)s.line(x+dx-1,y+dy-2,x+dx+1,y+dy-2,ash[k+1])
  }
}

function cottage(s,x,base,w,h,roof,storeys=1){
  const y=base-h,r=Math.floor(.51*w),rise=Math.round(w*.66)
  const edge=x+r
  // Exposed beams, gable and warm reflections under the eaves.
  s.rect(x-r-1,y,w+r+2,h+1,ink)
  s.rect(x-r,y+2,2*r,h-3,snow[6])
  s.rect(x+r,y+2,w-r,h-3,snow[2])
  s.poly([[x-r,y],[x,y-rise],[edge,y]],snow[5],wood[1])
  s.line(x,y-rise+2,x,y,wood[2])
  s.line(x-r/2,y-rise*.5,x+r/2,y-rise*.5,wood[2])
  for(let i=0;i<w;i++){
    const a=x+rnd(-r,w-1)
    s.line(a,y+rnd(2,h-1),a+1,y+rnd(2,h-1),a<edge?snow[rnd(4,6)]:snow[2])
  }
  for(const a of [x-r,x,x+r-1,x+w-1]){
    s.line(a,y,a,base,wood[1]);s.line(a+1,y,a+1,base,wood[3])
  }
  for(let i=0;i<storeys;i++){
    const v=y+Math.round(h*i/storeys)
    s.rect(x-r-1,v,w+r+2,2,wood[1])
    s.line(x-r,v+1,edge-1,v+1,wood[4])
    for(const a of [x-.5*r,x+.5*r,x+r*1.5]){
      const lit=random()<.72
      const floor=Math.min(8,Math.floor(h/storeys)-4)
      s.rect(a-2,v+3,4,floor,ink)
      if(lit){
        s.rect(a-1,v+4,2,floor-2,tile[6])
        s.line(a-1,v+4,a-1,v+floor,snow[8])
      }
      s.line(a-3,v+floor+2,a+2,v+floor+2,wood[2])
    }
  }
  s.rect(x-1,y-rise*.6,3,4,ink);s.dot(x,y-rise*.6+1,snow[8])
  s.rect(x+Math.floor(w*.62),y-rise-rnd(3,8),4,rise+1,ink)
  s.rect(x+Math.floor(w*.62),y-rise-3,2,rise,tile[4])
  for(let i=0;i<=rise+2;i++){
    const a=x+Math.round(i/rise*(r+1)),v=y-rise+i
    s.line(a,v,a+w-r+3,v,roof[i<=1?5:i%3===0?1:3])
    for(let b=0;b<w-r;b+=4){
      if(random()<.7)s.line(a+b,v,a+b+1,v,roof[i%3===0?2:rnd(3,5)])
    }
    s.line(x-(a-x)-1,v,x-(a-x)+2,v,wood[2])
    s.dot(x-(a-x)-2,v,roof[7])
    s.line(a-1,v,a+1,v,wood[1])
    s.dot(a+2,v,roof[6])
  }
  s.line(x-2,y-rise-1,x+w-r+1,y-rise-1,ink)
  s.line(x-2,y-rise,x+w-r+1,y-rise,roof[7])
  s.line(x-2,y-rise-2,x-2,y-rise+2,roof[4])
}

function causeway(s,path){
  for(let i=1;i<path.length;i++){
    const [a,b]=path[i-1],[x,y]=path[i]
    const n=Math.abs(x-a)
    for(let j=0;j<=n;j++){
      const u=Math.round(a+(x-a)*j/n),v=Math.round(b+(y-b)*j/n)
      s.line(u,v-1,u,v+10,wood[0])
      s.line(u,v+1,u,v+rnd(4,8),snow[rnd(2,3)])
      s.line(u,v,u,v+3,wood[rnd(3,5)])
      s.line(u,v-1,u,v+1,snow[rnd(5,6)])
      if(j%9===1){
        s.line(u,v+2,u,v-3,wood[1]);s.dot(u,v-3,snow[7])
        s.line(u,v-2,u+(x-a)/n*9,v-2+(y-b)*9/n,wood[2])
      }
    }
  }
}

function pier(s,x,y,w){
  s.rect(x,y,w,5,ink)
  for(let i=0;i<w;i+=3)s.rect(x+i,y,3,3,wood[rnd(2,4)])
  s.line(x,y+3,x+w,y+3,wood[5])
  for(let i=0;i<w;i+=10){
    s.line(x+i,y+10,x+i+10,y+3,ink)
    s.rect(x+i,y-3,3,15,ink)
    s.line(x+i,y-4,x+i,y+11,wood[4])
    s.line(x+i,y-4,x+i+2,y-4,wood[6])
    s.line(x+i-1,y+13,x+i+2,y+13,snow[5])
    if(i>10&&random()<.58){
      s.rect(x+i+4,y-4,4,5,wood[2]);s.rect(x+i+4,y-4,2,5,wood[4])
      s.line(x+i+4,y-4,x+i+7,y-4,wood[6])
    }
  }
}

function mill(s,x,y){
  s.poly([[x-10,y],[x-8,y-28],[x,y-38],[x+8,y-28],[x+10,y]],snow[6],ink)
  s.poly([[x+2,y],[x+1,y-31],[x+8,y-28],[x+10,y]],snow[2])
  s.poly([[x-10,y-27],[x,y-41],[x+10,y-27]],tile[5],ink)
  s.poly([[x,y-41],[x+4,y-27],[x+10,y-27]],tile[2])
  s.line(x-9,y-14,x+9,y-14,wood[1])
  s.rect(x-4,y-8,5,8,wood[2])
  s.rect(x-3,y-20,3,4,ink)
  s.rect(x+3,y-11,3,4,ink)
}

export function harbour(s){
  for(const [x,y,h] of [[789,223,31],[830,223,38],[841,226,65],[874,245,48],[902,244,76],[931,247,56],[740,232,26],[713,252,31]]){
    pine(s,x,y,h)
    pine(s,x-9,y,h*.66)
    pine(s,x+7,y,h*.83)
  }
  for(let i=0;i<42;i++)pine(s,rnd(50,427),rnd(211,233),rnd(35,87))
  for(let i=0;i<40;i++)pine(s,rnd(897,1119),rnd(190,230),rnd(32,107))
  for(let x=45;x<496;x+=rnd(15,24)){
    const y=218+Math.round(.31*Math.max(0,x-370))+rnd(-4,6)
    if(random()<.37)bayside(s,x-2,y,rnd(25,34),rnd(17,26),3,blue)
    else cottage(s,x,y,rnd(12,21),rnd(13,25),pick([tile,blue]))
    bush(s,x-4,y,rnd(4,8))
  }
  bell(s,396,230)
  mill(s,463,237)
  for(let x=36;x<480;x+=rnd(8,23)){
    const y=246+Math.round((x-338)*.191)
    if(random()<.5)pine(s,x,y,rnd(28,55))
    else cottage(s,x,y,rnd(16,26),rnd(20,29),pick([tile,blue]),2)
    bush(s,x-7,y,7)
  }
  // The headland carries the light, a hamlet and a road down to the piers.
  for(let x=921;x<1100;x+=rnd(14,22)){
    cottage(s,x,rnd(224,236),rnd(17,23),rnd(20,34),pick([tile,blue]),2)
  }
  bell(s,889,243)
  cottage(s,820,220,17,21,blue)
  mill(s,859,230)
  cottage(s,798,230,21,20,tile)
  cottage(s,722,247,17,15,blue)
  cottage(s,739,238,17,17,tile)
  beacon(s)
  for(let x=772;x<940;x+=rnd(6,23))bush(s,x,rnd(225,234),rnd(5,12))
  causeway(s,[[763,223],[717,250],[744,260],[723,271],[778,295]])
  for(const [x,y,h] of [[756,275,41],[767,284,54],[725,255,12],[704,274,17],[784,279,28],[874,270,50]]){
    pine(s,x,y,h)
    pine(s,x+7,y,h*.8)
    bush(s,x,y,6)
  }
  for(let x=792;x<1100;x+=rnd(19,31)){
    if(x>844&&x<900)bayside(s,x-5,262,34,25,3,tile)
    else cottage(s,x,rnd(252,268),rnd(16,23),rnd(24,36),pick([tile,blue]),2)
    bush(s,x-2,263,rnd(5,9))
  }
  for(let x=813;x<1096;x+=rnd(21,27)){
    if(x<835)bayside(s,x-8,280,42,27,4,tile)
    else cottage(s,x,rnd(279,293),rnd(18,29),rnd(21,34),pick([tile,blue]),2)
    bush(s,x+8,rnd(278,293),rnd(7,12))
  }
  cottage(s,785,301,23,32,tile,2)
  bayside(s,803,306,37,27,3,blue)
  cottage(s,852,313,20,19,tile,1)
  for(let x=882;x<1098;x+=rnd(22,33)){
    cottage(s,x,rnd(305,315),rnd(24,33),rnd(25,41),pick([tile,blue]),2)
  }
  bayside(s,886,314,44,31,4,tile)
  bush(s,873,306,9);bush(s,880,309,6)
  bayside(s,414,284,35,25,3,tile)
  pier(s,733,305,104)
  pier(s,803,316,134)
  pier(s,933,310,134)
  pier(s,348,288,115)
  pier(s,469,273,46)
  hoist(s,765,305,-1);hoist(s,887,316,-1);hoist(s,424,288,1)
}

function bayside(s,x,y,w,h,panes,roof){
  // A warehouse looks broadside over the harbour. The loading door is
  // recessed between arcades. Lit upper windows share a slate balcony.
  const top=y-h,tileHeight=Math.round(w*.32)
  s.rect(x-1,top,w+2,h,ink)
  s.rect(x,top+1,w,h-3,snow[3])
  s.rect(x,top+1,w-5,h-3,snow[5])
  s.rect(x+w-6,top+3,1,h-3,wood[1])
  const step=Math.floor((w-6)/panes)
  for(let i=0;i<panes;i++){
    const u=x+i*step
    const c=u+Math.round(.5*step)
    const r=Math.floor(step*.37)
    s.ellipse(c,y-8,r,r,ink)
    s.rect(c-r,y-8,r*2+1,8,ink)
    s.line(c-r+1,y-7,c-r+1,y-1,wood[2])
    if(i>0){
      s.rect(c-1,y-7,3,7,wood[4])
      s.line(c-2,y-2,c+2,y-2,wood[1])
    }
    const a=top+4,b=y-14
    s.rect(c-2,a,5,b-a,ink)
    s.rect(c-1,a+1,3,b-a-2,random()<.7?wood[7]:snow[2])
    s.line(c,a,c,b,wood[2])
    s.rect(c-3,b,7,1,wood[1])
    s.rect(u,top+2,1,h-2,wood[2])
  }
  s.rect(x-2,top-1,w+5,4,ink)
  s.rect(x-2,top+2,w,1,tile[5])
  for(let i=0;i<tileHeight;i++){
    const off=Math.floor(i*.57),a=x+off-2,b=x+w-off+2,v=top-i
    s.line(a,v,b,v,roof[i%3===0?2:4])
    s.line(a,v,a+off,v,roof[5])
    for(let n=0;n<5;n++){
      const u=rnd(a,b-1)
      s.dot(u,v,roof[i%3===0?3:rnd(3,5)])
    }
    s.dot(a-1,v,ink);s.dot(b+1,v,ink)
    s.dot(a,v,roof[7])
  }
  s.line(x+3,top-tileHeight,x+w-5,top-tileHeight,roof[7])
  s.line(x+3,top-tileHeight-1,x+w-5,top-tileHeight-1,ink)
  s.rect(x+w-13,top-tileHeight-5,5,8,ink)
  s.rect(x+w-13,top-tileHeight-4,2,7,tile[4])
  s.rect(x+w-14,top-tileHeight-6,7,2,wood[1])
  s.rect(x+w-14,top-tileHeight-6,5,1,wood[6])
}
function bell(s,x,y){
  s.rect(x-9,y-53,19,53,ink)
  s.rect(x-8,y-51,11,51,snow[5])
  s.rect(x+3,y-51,6,51,snow[3])
  for(let a=-3;a<=4;a++){
    s.line(x+a,y-45,x+a,y-34,ink)
    s.line(x+a-3,y-45,x+a-3,y-34,ink)
  }
  s.ellipse(x-2,y-41,2,3,wood[6])
  s.line(x-6,y-38,x+1,y-38,wood[7])
  s.rect(x-10,y-35,21,3,ink)
  s.line(x-9,y-34,x+2,y-34,wood[6])
  s.rect(x-6,y-26,3,9,wood[2])
  s.rect(x-2,y-26,3,9,wood[2])
  s.poly([[x-12,y-51],[x-3,y-68],[x+5,y-68],[x+12,y-51]],blue[2],ink)
  s.poly([[x-11,y-52],[x-3,y-67],[x+4,y-52]],blue[5])
  s.line(x-11,y-52,x-3,y-68,blue[7])
  s.line(x-2,y-67,x-2,y-76,wood[2])
  s.ellipse(x-2,y-76,1,1,wood[7])
}

function hoist(s,x,y,dir){
  const point=(u,v)=>[x+dir*u,y-v]
  const line=(u,v,a,b,c)=>s.line(...point(u,v),...point(a,b),c)
  for(let i=0;i<4;i++){
    line(i,0,i,26,wood[i===0?5:i===1?4:1])
    line(i,8,i+17,21,wood[i===0?6:i===1?4:1])
  }
  line(1,26,20,21,ink);line(1,25,20,20,wood[4])
  line(0,7,-5,1,ink);line(-1,7,-6,1,wood[4])
  line(18,21,18,6,ink)
  line(17,21,17,6,wood[4])
  line(18,8,15,4,ink)
  line(18,8,21,4,ink)
  s.ellipse(...point(19,21),2,2,ink)
  s.dot(...point(18,22),wood[5])
  const [u,v]=point(18,5)
  s.rect(u-3,v,7,6,ink)
  s.rect(u-2,v+1,5,4,wood[4])
  s.line(u-2,v+1,u+2,v+4,wood[2])
}
