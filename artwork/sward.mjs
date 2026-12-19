// Small plants drawn pixel by pixel at the density of the buildings.
// Coordinates are world units. Every stroke is one device pixel wide.
import {rnd,random,pick,palette} from './pixels.mjs'

export const GREEN=palette('2c5630 3d7634 5a9839 84b743 b7d25a')
export const COOL=palette('234a3b 2d6744 43874a 6dab4c a6cd62')
export const GOLD=palette('5a4025 8a5d29 b58535 d9ac49 f4d577')
export const STRAW=palette('56584b 7c775e 9f9774 c6b98f e8debb')
export const RUSH=palette('1f3f3a 28584a 387a4c 5c9a48 97bd52')
const BLOOM={
  poppy:palette('7a2a30 b8302a e5401f ff7434 ffd158'),
  buttercup:palette('7c5a22 c8961f f7bf27 ffe460 fff6b4'),
  foxglove:palette('5e2f55 85407b b25aa5 de7cc2 fbb4d2'),
  daisy:palette('6a6c66 a8a394 d9d2bf f6efd6 fffff2')
}
const px=n=>Math.round(n*2)
const put=(s,x,y,c,a=255)=>s.speck(x*.5,y*.5,c,a)

function ground(s,x,y,r,a=58){
  for(let j=-1;j<=1;j++){
    const half=Math.round(r*(j?.6:1))
    for(let i=-half;i<=half;i++)put(s,x+i+1,y+j+1,0x1f3d2b,a)
  }
}

// One blade: dark at the root, light at the tip, bending with its lean.
function blade(s,x,y,height,lean,c,tip=4){
  let u=x
  for(let k=0;k<height;k++){
    u=x+Math.round(lean*k*k/(height*1.3))
    put(s,u,y-k,k===0?c[0]:k<height*.45?c[1]:k<height-1?c[2+(x&1)]:c[tip])
  }
  return [u,y-height+1]
}

// A tuft fans out from one root. Returns its blade tips.
export function tuft(s,x,y,size,c=GREEN,count=rnd(4,7),shade=true){
  const X=px(x),Y=px(y),tips=[]
  if(shade)for(let i=-1;i<=1;i++)put(s,X+i,Y+1,c[0],120)
  for(let i=0;i<count;i++){
    const lean=count>1?(i-(count-1)/2)/((count-1)/2):0
    const height=Math.max(2,Math.round(size*(1-.4*Math.abs(lean)))+rnd(-1,1))
    tips.push(blade(s,X+Math.round(lean*2),Y,height,lean,c))
  }
  return tips
}

export function sprig(s,x,y){
  tuft(s,x,y,rnd(2,4),GREEN,rnd(2,3))
}

const HEADS={
  poppy:[' bcb ','bcbba','abdba',' aaa '],
  buttercup:[' c ','cdc',' b '],
  daisy:[' d ','dyd',' c '],
  bell:['ab','bc']
}
function head(s,x,y,kind,c){
  const rows=HEADS[kind],width=rows[0].length
  for(const [j,row] of rows.entries())for(let i=0;i<width;i++){
    const ch=row[i]
    if(ch===' ')continue
    const color=ch==='y'?0xf7bf27:ch==='d'&&kind==='poppy'?c[0]:c['abcde'.indexOf(ch)+1]??c[3]
    put(s,x+i-(width>>1),y+j-rows.length+1,color)
  }
}

// Flowers on thin stems above a tuft of their own leaves.
export function flowers(s,x,y,kind,count=rnd(4,7),c=GREEN){
  const X=px(x),Y=px(y),bloom=BLOOM[kind]
  ground(s,X,Y,7)
  tuft(s,x,y,rnd(6,9),c,rnd(6,8),false)
  for(let i=0;i<count;i++){
    const lean=count>1?(i-(count-1)/2)/((count-1)/2):0
    const height=kind==='foxglove'?rnd(19,30):rnd(11,21)
    const [u,v]=blade(s,X+Math.round(lean*4),Y,height,lean*.9+(random()-.5)*.5,[c[0],c[1],c[1],c[2],c[2]],2)
    if(kind==='foxglove'){
      // Bells hang down the upper two thirds, largest at the bottom.
      const bells=Math.floor(height*.33)
      for(let b=0;b<bells;b++){
        const side=b%2?1:-2,at=v+b*2
        put(s,u+side,at,bloom[b<2?4:3]);put(s,u+side+1,at,bloom[3])
        put(s,u+side,at+1,bloom[2]);put(s,u+side+1,at+1,bloom[b>bells-2?1:2])
      }
      put(s,u,v-1,bloom[3])
    }else head(s,u,v,kind,bloom)
  }
}

// A frond: a curved rib with leaflets that shorten towards the tip.
function frond(s,x,y,reach,rise,c,back){
  const steps=Math.max(6,Math.abs(reach)+rise)
  let last=[x,y]
  for(let k=0;k<=steps;k++){
    const t=k/steps
    const u=x+Math.round(reach*t)
    const v=y-Math.round(rise*Math.sin(t*2.25)*1.06)
    const leaf=Math.round((1-t)*(t<.18?t*26:4.6))
    for(let d=1;d<=leaf;d++){
      put(s,u,v-d,c[back?1:d===leaf?4:3])
      if(d<leaf)put(s,u,v+d,c[back?0:d>1?1:2])
    }
    put(s,u,v,c[back?0:1])
    last=[u,v]
  }
  put(s,last[0],last[1],c[back?2:4])
}
export function fern(s,x,y,size,c=GREEN){
  const X=px(x),Y=px(y)
  ground(s,X,Y,size)
  const fronds=[]
  for(let i=0;i<8;i++){
    const side=i%2?1:-1,spread=rnd(Math.round(size*.5),size)
    fronds.push([side*spread,rnd(Math.round(size*.35),Math.round(size*.8)),i<4])
  }
  for(const [reach,rise,back] of fronds)frond(s,X,Y,reach,rise,c,back)
  frond(s,X,Y,rnd(-2,2),Math.round(size*.85),c,false)
}

const CAPS=[
  ['  ooooo  ',' ohrrwro ','ohrrrrrro','orwrrrrdo','odddddddo',' oo.s.oo ','   sSt   ','   sSt   ','   ooo   '],
  [' ooooo ','ohrrwro','orrrrdo','oddddoo','  sSt  ','  sSt  ','  ooo  '],
  [' ooo ','ohrro','orrdo',' sSt ',' sSt ']
]
export function mushroom(s,x,y,size=0){
  const X=px(x),Y=px(y),rows=CAPS[size],width=rows[0].length
  const ink={o:0x4a2026,h:0xf08a4a,r:0xc8402a,w:0xfff0cf,d:0x8e2c2a,s:0xfff2d2,S:0xe6cf9f,t:0xb89a70,'.':0x6b3a30}
  for(let i=-(width>>1);i<=(width>>1)+1;i++)put(s,X+i+1,Y+1,0x1f3d2b,70)
  for(const [j,row] of rows.entries())for(let i=0;i<width;i++)
    if(row[i]!==' ')put(s,X+i-(width>>1),Y+j-rows.length+1,ink[row[i]])
}

// Bulrush: a stiff stem, a brown club and long leaves either side.
export function bulrush(s,x,y,height,c=RUSH){
  const X=px(x),Y=px(y)
  blade(s,X-2,Y,Math.round(height*.8),-.9,c)
  blade(s,X+2,Y,Math.round(height*.7),1,c)
  for(let k=0;k<height;k++)put(s,X,Y-k,k<height*.5?c[1]:c[2])
  const top=Y-height
  for(let k=0;k<9;k++){
    put(s,X-1,top-k,k===0||k===8?0x3a2018:0x9a5a2c)
    put(s,X,top-k,k===0||k===8?0x4a2a1c:0x7a4324)
    put(s,X+1,top-k,k===0||k===8?0x3a2018:0x532b1b)
  }
  put(s,X-1,top-5,0xc98a48);put(s,X-1,top-6,0xc98a48)
  for(let k=9;k<13;k++)put(s,X,top-k,k<12?c[3]:c[4])
}

// Seed grass: arching stalks with nodding grains on alternate sides.
export function oats(s,x,y,size,c=GOLD,count=rnd(5,8)){
  const X=px(x),Y=px(y)
  ground(s,X,Y,6)
  tuft(s,x,y,Math.round(size*.45),c,rnd(5,7),false)
  for(let i=0;i<count;i++){
    const lean=count>1?(i-(count-1)/2)/((count-1)/2):0
    const height=Math.round(size*(1-.25*Math.abs(lean)))+rnd(-2,2)
    const [u,v]=blade(s,X+Math.round(lean*3),Y,height,lean*1.5,c,3)
    const way=lean<0?-1:1
    for(let g=0;g<4;g++){
      put(s,u+way*(g%2),v+g*2,c[4]);put(s,u+way*(g%2),v+g*2+1,c[3])
    }
  }
}

const LEAVES=[0xb6461a,0xe29d31,0x9c5d24,0xe5ca56,0xc9702a,0x8c3b1f]
export function litter(s,x,y,rx,ry,count){
  for(let i=0;i<count;i++){
    const u=rnd(-rx,rx),v=rnd(-ry,ry)
    if(u*u/(rx*rx)+v*v/(ry*ry)>1)continue
    const X=px(x)+u,Y=px(y)+v,color=pick(LEAVES),turn=rnd(0,1)?1:-1
    for(let i=0;i<3;i++)put(s,X+i+1,Y+1,0x3a3021,110)
    for(let i=0;i<4;i++)put(s,X+i*turn,Y,color)
    put(s,X+turn,Y-1,color);put(s,X+2*turn,Y-1,pick([0xf3b04a,0xf0d072]));put(s,X+turn,Y+1,color)
    put(s,X+4*turn,Y,0x5a3a22)
  }
}

// A low drift with a lit crest and a cool shaded foot.
export function drift(s,x,y,width){
  const X=px(x),Y=px(y),half=width>>1
  for(let i=-half;i<=half;i++){
    const rise=Math.round(Math.sqrt(1-(i*i)/(half*half+1))*Math.max(2,width*.22))
    put(s,X+i+1,Y+1,0x6f8e9f,130)
    for(let k=0;k<=rise;k++)
      put(s,X+i,Y-k,k===rise?0xffffee:k>=rise-1&&i<half*.4?0xeef7f0:k===0?0x9fb9c6:i>half*.45?0xb5ccd4:0xd6e6e8)
  }
}

export function grass(s,x,y,r,bloom=false,size=[5,10],c=GREEN){
  const tufts=[]
  for(let i=0;i<Math.max(2,Math.round(r*1.1));i++){
    const dx=rnd(-r,r),dy=rnd(-Math.ceil(r/3),Math.ceil(r/3))
    if(dx*dx+dy*dy*8>r*r)continue
    tufts.push([x+dx,y+dy,rnd(size[0],size[1]),bloom&&random()<.4])
  }
  tufts.sort((a,b)=>a[1]-b[1])
  for(const [u,v,height,flower] of tufts){
    const tips=tuft(s,u,v,height,c,rnd(5,9))
    if(!flower)continue
    const [a,b]=tips[tips.length>>1]
    const kind=pick(['daisy','buttercup','daisy'])
    head(s,a,b-1,kind,BLOOM[kind])
  }
}

// Plume grass of the dry shore: arching blades under feathered seed heads.
export function plumes(s,x,y,size,count=rnd(4,6)){
  const X=px(x),Y=px(y)
  ground(s,X,Y,9,70)
  tuft(s,x-1,y,Math.round(size*.55),GOLD,rnd(7,9),false)
  tuft(s,x+1.5,y+.5,Math.round(size*.45),GOLD,rnd(6,8),false)
  for(let i=0;i<count;i++){
    const lean=count>1?(i-(count-1)/2)/((count-1)/2):0
    const height=Math.round(size*(1-.2*Math.abs(lean)))+rnd(-2,2)
    const [u,v]=blade(s,X+Math.round(lean*3),Y,height,lean*.8+.25,[GOLD[0],GOLD[1],GOLD[2],GOLD[2],GOLD[3]],3)
    // The plume leans with the prevailing wind from the west.
    for(let k=0;k<9;k++){
      const width=k<2?1:k<6?2:1,drift=Math.round(k*.45)
      for(let w=0;w<=width;w++)put(s,u+drift+w,v-k,w===0?0xd9b872:k>5||w===width?0xfff3c4:0xf4dd9a)
    }
  }
}

// A stand of bulrushes and sedge at the water's edge.
export function rushes(s,x,y,size,count=rnd(6,8)){
  const X=px(x),Y=px(y)
  ground(s,X,Y,10,75)
  tuft(s,x-2,y-.5,Math.round(size*.6),RUSH,rnd(7,9),false)
  tuft(s,x+2.5,y,Math.round(size*.5),RUSH,rnd(6,8),false)
  const stems=[]
  for(let i=0;i<count;i++)stems.push([rnd(-11,11),rnd(-3,3),Math.round(size*(.62+.38*random()))])
  stems.sort((a,b)=>a[1]-b[1])
  for(const [dx,dy,height] of stems)bulrush(s,x+dx*.5,y+dy*.5,height)
}

// A bleached trunk left by the tide, with one broken limb.
export function driftwood(s,x,y){
  const X=px(x),Y=px(y)
  const wood={o:0x3b2f2c,d:0x6d5340,m:0x9b7a58,l:0xc4a47a,h:0xe9d2a4,k:0x4f3d33}
  for(let i=-22;i<=24;i++)for(let j=0;j<2;j++)put(s,X+i+2,Y+3+j-Math.round(i*.14),0x1f3d2b,66)
  // The trunk tapers from the root end on the left towards the crown.
  for(let i=-22;i<=22;i++){
    const centre=Y-Math.round(i*.16),half=i<-16?4:i<4?3:2
    for(let j=-half;j<=half;j++){
      const grain=(i*7+j*13)%11===0
      put(s,X+i,centre+j,j===-half||j===half?wood.o:j===-half+1?wood.h:j<0?(grain?wood.m:wood.l):j===half-1?wood.d:grain?wood.d:wood.m)
    }
  }
  for(let j=-4;j<=4;j++)put(s,X-23,Y+4+j,Math.abs(j)===4?wood.o:Math.abs(j)>2?wood.d:wood.l)
  put(s,X-23,Y+4,wood.k);put(s,X-22,Y+3,wood.h)
  for(const [at,knot] of [[-8,-1],[9,0]]){put(s,X+at,Y-Math.round(at*.16)+knot,wood.k);put(s,X+at+1,Y-Math.round(at*.16)+knot,wood.d)}
  // The limb rises from the upper side and ends in a splintered stub.
  for(let k=0;k<13;k++){
    const u=X+6+Math.round(k*.75),v=Y-4-k
    put(s,u-1,v,wood.o);put(s,u,v,k<11?wood.l:wood.h);put(s,u+1,v,wood.m);put(s,u+2,v,wood.o)
  }
  put(s,X+15,Y-17,wood.o);put(s,X+16,Y-18,wood.h);put(s,X+13,Y-17,wood.h)
  for(let k=0;k<6;k++){put(s,X+12-k,Y-12-Math.round(k*.6),wood.l);put(s,X+12-k,Y-11-Math.round(k*.6),wood.o)}
}
