import { Seasonal } from './winter.mjs'
import { palette, pick, rnd, reseed, tint } from './pixels.mjs'

// A wetland, a ruined landing and a bell garden. The same scout can reach
// the lock of each chest from the clearing to the left of the lid.
const s = new Seasonal(128,112,10,3,[64,85])
const ink=0x291e32, night=0x302238
const grass=palette('243427 384527 536825 6c8636 94ae47 b4c859 f4df80')
const stone=palette('342f3b 49424a 66585a 857269 a89375 c7b490 e7dfb0 fff6ce')
const oak=palette('281f29 462231 6e3530 90482c b35e30 d98742 ecb065 ebd188')
const brass=palette('4b2230 79402d ab5c2c d38433 f5ba49 fcdc6c ffeaa2 fff9d1')
const gems=[0xff8234,0x4abde0,0x52d19d]
function tuft(x,y,h,petal=false){
  s.ellipse(x,y+1,6,2,ink,96)
  for(let i=0;i<20;i++){
    const a=rnd(-5,5),b=rnd(2,h)
    s.line(x+Math.round(a*.4),y,x+a,y-b,grass[rnd(1,3)])
    s.line(x+a,y-b,x+a,y-b+2,grass[rnd(3,5)])
    if(petal&&i%5===0){
      const c=pick([0xffc549,0xfffcce,0xff8653])
      s.line(x+a-1,y-b,x+a+1,y-b,c)
      s.dot(x+a,y-b-1,0xffffde)
    }
  }
}
function reed(x,y){
  tuft(x,y,12)
  for(let i=0;i<5;i++){
    const h=rnd(14,32),a=rnd(-7,7), top=x+a
    s.line(x,y,top,y-h,grass[i%3+2])
    s.line(top-1,y-h,top-1,y-h+5,oak[2])
    s.line(top,y-h+1,top,y-h+4,oak[5])
    s.dot(top-1,y-h-1,grass[6])
    s.line(top,y-h+5,x-3,y-4,grass[4])
  }
}
function block(x,y,w,h,top=5){
  const a=x-w,b=x+w,l=y-top-h,r=y+top-h
  s.poly([[a,l+top],[x,l],[b,l+top],[b,y],[x,y+top],[a,y]],stone[2],ink)
  for(let i=-w+1;i<w;i++){
    const j=Math.round(top*(1-Math.abs(i)/w))
    for(let k=0;k<h;k++){
      const n=(i<0?4:2)+Number(k<2)-Number(k>=h-2)
      s.dot(x+i,y-h+j+k,tint(stone[n],rnd(-7,7)))
    }
  }
  s.exposed=true
  s.poly([[a,l+top],[x,l],[b,l+top],[x,r]],stone[5],stone[2])
  s.line(a+2,l+top,x,r-1,stone[6])
  for(let k=0;k<w;k++){
    const i=rnd(-w+2,w-2),j=Math.round((top-2)*(1-Math.abs(i)/w))
    s.dot(x+i,y-h+rnd(-j,j),pick([stone[4],stone[5],stone[6],grass[4]]))
  }
  s.exposed=false
  for(let k=0;k<8;k++){
    const i=x+rnd(2,w-1)
    const j=rnd(1,6)
    s.line(i,r-2,i,r-2+j,grass[rnd(1,4)])
  }
}
function cylinder(x,y,w,h) {
  s.ellipse(x,y,w+1,4,ink)
  for(let j=0;j<h;j++){
    s.line(x-w,y-j,x+w,y-j,oak[2])
    for(const i of [-w+1,-w+2,-1,2])s.dot(x+i,y-j,oak[rnd(3,5)])
    if(j==h-5||j==h-4||j==h-8){
      s.line(x-w-1,y-j,x+w+1,y-j,oak[1])
      s.line(x-w+1,y-j+1,x+1,y-j+1,oak[6])
    }
  }
  s.ellipse(x,y-h,w,3,ink)
  s.exposed=true
  s.ellipse(x,y-h,w-1,2,oak[5])
  s.line(x-w+2,y-h+1,x,y-h-1,oak[3])
  s.exposed=false
}
function bed(id) {
  s.ellipse(4,4,47,14,ink,55)
  s.ellipse(2,0,45,13,grass[1],150)
  for(let i=0;i<780;i++){
    const x=rnd(-42,42), y=rnd(-15,12)
    if(Math.hypot(x/45,y/15)<1) s.dot(x,y,grass[rnd(0,4)])
  }
  if(id===0){
    for(const x of [-35,-24,-17,-9,4,22,32,36])reed(x,rnd(-10,-5))
    for(let i=0;i<4;i++)tuft(rnd(12,39),rnd(4,11),10,true)
  }
  if(id===1){
    cylinder(-30,-6,5,21)
    cylinder(35,-2,6,26)
    for(let i=-28;i<35;i++) s.dot(i,-21+Math.round(Math.sin((i+28)*.05)*8),oak[5])
    for(let i=-16;i<=17;i+=15)block(i,-10,11,8)
    block(-12,-19,12,8);block(-12,-27,11,7)
    block(21,-12,12,10);block(20,-22,13,12);block(21,-34,11,7)
    s.line(13,-32,19,-28,stone[6])
    s.line(19,-28,16,-26,stone[5])
    tuft(-32,-2,8);tuft(28,1,7)
  }
  if(id===2){
    for(const x of [-28,-16,-4,10,16,31]){
      tuft(x,-9,rnd(12,20),true)
      for(let j=1;j<=4;j++)s.ellipse(x+rnd(-5,4),rnd(-21,-10),1,2,pick([0xea7669,0xf6a3a2,0xf8ddbf]))
    }
    for(const x of [-20,20]){
      block(x,-11,11,7)
      for(let j=0;j<4;j++)block(x,-17-j*9,8,9,3)
      block(x,-53,11,5,4)
    }
    for(let x=-28;x<=28;x+=7)block(x,-59-rnd(0,1),6,7,3)
    s.line(0,-62,0,-52,oak[1]); s.line(1,-62,1,-52,brass[4])
    s.ellipse(0,-46,6,7,brass[0])
    s.ellipse(0,-46,5,6,brass[3])
    s.line(-3,-48,-3,-43,brass[6])
    s.ellipse(0,-40,8,3,brass[1])
    s.line(-7,-41,6,-41,brass[5])
    s.ellipse(0,-38,2,2,brass[4])
    for(let i=0;i<9;i++)tuft(rnd(16,43),rnd(3,12),11,true)
  }
  s.ellipse(4,6,25,7,night,131)
}
function coffer(id,step){
  const A=[-17,-2],B=[7,10],C=[19,4],D=[-5,-8]
  const up=([x,y])=>[x,y-14]
  const front=(p,q,side)=>{
    s.poly([p,q,up(q),up(p)],oak[3],ink)
    const d=q[0]-p[0], k=(q[1]-p[1])/d
    for(let i=1;i<d;i++){
      const x=p[0]+i,y=p[1]+i*k
      for(let j=1;j<=13;j++){
        const color=j%4===0?oak[1]:oak[(side?2:4)+Number(j%4===3)]
        s.dot(x,y-j,tint(color,rnd(-9,9)))
      }
      s.dot(x,y-13,brass[side?2:4])
      s.dot(x,y-1,brass[side?1:3])
      if((!side&&[2,3,4,d-4,d-3,d-2].includes(i))||(side&&[2,d-2].includes(i))){
        s.line(x,y-1,x,y-14,brass[side?2:i%3===0?5:3])
        s.dot(x,y-3,brass[0]);s.dot(x,y-11,brass[0])
      }
    }
  }
  front(A,B,false);front(B,C,true)
  s.poly([A,B,C,D].map(up),ink,brass[4])
  s.poly([[-7,-11],[-1,-8],[-1,-2],[-7,-5]],brass[2],oak[0])
  s.line(-6,-9,-2,-7,brass[5])
  s.ellipse(-4,-7,1,1,ink)
  s.line(-4,-7,-4,-5,ink)
  const angle=step/9*1.95
  const lid=(i,j)=>{
    const dome=4*Math.sin(j/12*Math.PI)
    const extent=j*Math.cos(angle)-dome*Math.sin(angle)
    return [-5+i-extent,-22+i*.5+extent*.5-j*1.3*Math.sin(angle)-dome*Math.cos(angle)]
  }
  for(const x of [0,24]){
    const face=[]
    for(let j=0;j<=12;j++)face.push(lid(x,j))
    s.poly(face,oak[2],ink)
  }
  for(let j=0;j<=12;j++){
    const c=j===12||j===0?brass[2]:j%4===0?oak[2]:oak[j<6?5:4]
    const line=lid(0,j),end=lid(24,j)
    s.exposed = j<9 && step<4
    if(j){
      s.poly([lid(0,j-1),lid(24,j-1),end,line],c)
      for(const x of [2,20]) s.poly([lid(x,j-1),lid(x+2,j-1),lid(x+2,j),lid(x,j)],brass[4])
      for(let x=0;x<=24;x++){
        const binding=[2,3,4,20,21,22].includes(x)
        const metal=brass[2+Number(j<8)+Number(j<6)+Number(x%3===0)]
        const color=(!x||x===24)?ink:binding?metal:c
        s.line(...lid(x,j-1),...lid(x,j),color)
      }
    }
    s.exposed=false
  }
  if(step>=3){
    s.poly([lid(0,0),lid(24,0),lid(24,12),lid(0,12)],oak[2],ink)
    s.poly([lid(2,2),lid(22,2),lid(22,10),lid(2,10)],0x5c2030,brass[2])
    s.line(...lid(1,11),...lid(23,11),brass[5])
    s.line(...lid(10,8),...lid(14,10),brass[4])
    reseed(1138+id)
    const points=[]
    for(let i=0;i<48;i++){
      const x=rnd(2,22),y=rnd(2,10)
      points.push([-5+x-y,-23+(x+y)*.5+rnd(-3,0)])
    }
    points.sort((a,b)=>a[1]-b[1])
    for(const [x,y] of points){
      s.ellipse(x,y,2,1,brass[1])
      s.ellipse(x,y-1,2,1,brass[rnd(3,5)])
      s.dot(x-1,y-2,brass[6])
    }
    s.ellipse(2,-20,3,3,ink)
    s.ellipse(2,-21,2,2,gems[id])
    s.dot(1,-22,brass[7])
  }else{
    s.line(...lid(0,12),...lid(24,12),brass[6])
    s.rect(-6,-12,4,4,brass[0])
    s.rect(-5,-11,2,2,gems[id])
  }
}
for(let id=0;id<3;id++)for(let frame=0;frame<10;frame++){
  s.frame(id*10+frame)
  reseed(195+id)
  bed(id)
  coffer(id,frame)
  reseed(600+id)
  tuft(-33,4,7,true)
  tuft(16,10,7,id!==1)
  tuft(14,12,4)
  tuft(-14,4,3)
}
s.winter('house')
s.save('finds')
