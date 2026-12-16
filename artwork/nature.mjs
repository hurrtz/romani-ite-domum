import { Sheet, reseed, rnd, random, pick, tint, palette } from './pixels.mjs'

let s = new Sheet(128,160,4,4,[64,128])
const bark = palette('322930 573335 814a35 aa6a3b d79545')
const ash = palette('183932 215239 326a38 4b882e 70a032 93ba32 c2da49 e1e75a')
const oak = palette('213834 2d4d34 416229 56802d 81932b 9eb42d c5c93c efe455')
const birch = palette('343333 614125 855624 ad6c24 cc8929 eca930 ffc73a ffea71')
const copper = palette('392733 682e31 933c2b b34924 d96225 e67b28 f19729 ffbb45')
const fir = palette('162e31 1c413b 1c5841 287042 40814a 579a45 80bc52 b1ca50')
const spruce = palette('162c32 1d3938 20504a 286659 347e61 4f9465 7aa65a 9fc667')
const moss = palette('263c35 476133 67883b 95a737 d7c84c')
const ink=0x342b39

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
function branch(x,y,dx,dy,w) {
  for(let i=0;i<=Math.ceil(Math.abs(dy));i++) {
    const t=i/Math.abs(dy), center=x+dx*t+Math.sin(7*t)*w*.12
    const r=w*(1-.5*t)
    const v=y+dy*t
    s.line(center-r,v,center+r,v,bark[0])
    s.line(center-r+1,v,center+r*.6,v,bark[1])
    s.line(center-r*.75,v,center-r*.1,v,bark[2])
    if (i%7!==0) s.dot(center-r*.66,v,bark[3])
  }
}
function leaves(x,y,r,c,l) {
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
}
function deciduous(c,sz) {
  shadow(3,0,Math.round(27*sz)); grass(0,0,18)
  for(let dx of [-13,-7,7,9,15]) {
    const y=rnd(-3,6)
    s.poly([[dx,y],[0,y-3],[0,-14]],bark[1],bark[0])
    s.line(dx,y,0,-12,bark[3])
  }
  branch(0,1,-2,-45*sz,6*sz)
  for(let dx of [-24,21,-15,15]) branch(-2,-18*sz,dx*sz,-rnd(17,34)*sz,3*sz)
  const crowns=[
    [0,57,24,2],[13,40,17,2],[-15,45,19,3],[24,56,16,2],
    [-25,58,14,4],[12,64,18,3],[-13,65,21,4],[0,78,17,5],
    [-6,43,12,3],[4,56,14,4],[-20,51,9,5],[-10,72,10,5]
  ]
  for (let [x,y,r,l] of crowns) {
    leaves(x*sz+rnd(-3,3),-y*sz+rnd(-4,4),Math.round(r*sz),c,l)
  }
  grass(-4,5,11,true)
}
function pine(x,y,height,c) {
  shadow(x,y,Math.round(height*.19))
  branch(x,y,0,-height*.65,3)
  for(let i=0;i<8;i++){
    const r=Math.round((.25-i*.024)*height), v=y-height*(.12+i*.105)
    for(let k=0;k<12;k++) {
      const t=rnd(-r,r), dx=x+t, dy=v+rnd(-4,4)
      const id=t<0?rnd(2,4):rnd(1,3)
      s.poly([[x,v-r*1.45],[dx-4,dy],[dx,dy+2],[dx+5,dy-3]],c[id],c[id-1])
      for(let j=0;j<20;j++){
        const f=random(), a=x+t*f, b=v-r*1.45*(1-f)+(dy-v)*f
        s.line(a-1,b,a+Math.sign(t)*rnd(2,4),b+rnd(2,5),c[id+rnd(0,2)])
      }
    }
  }
  grass(x,y,10)
}
function rock(x,y,r) {
  const colors=palette('373642 50505d 696773 84838a a4a6a0 c4c5b6 e5dec4')
  const p=(a,b)=>[x+a*r,y+b*r]
  const a=p(-1,-.28), b=p(-.8,-1.2), d=p(-.32,-1.58), e=p(.43,-1.51),
        f=p(.96,-1), g=p(1,-.37), h=p(.28,.11), j=p(-.58,0), k=p(.13,-.94)
  s.poly([a,b,d,e,f,g,h,j],colors[1],colors[0])
  s.poly([a,b,k,h,j],colors[3],colors[2])
  s.poly([a,b,d,k,j],colors[4],colors[3])
  s.poly([k,f,g,h],colors[2],colors[1])
  s.poly([b,d,e,f,k],colors[5],colors[4])
  s.poly([d,e,k],colors[6],colors[5])
  s.line(...b,...k,colors[6]);s.line(...k,...h,colors[4])
  for(let i=0;i<r;i++) {
    const dx=rnd(-r+2,0), dy=rnd(-r, -2)
    s.line(x+dx,y+dy,x+dx+rnd(1,3),y+dy,pick(colors.slice(2,6)))
  }
}
function field(){
  for(let j=0;j<10;j++) {
    const x=-43+j*5,y=j*2.5
    s.line(x,y,x+42,y-21,0x714433)
    for(let i=0;i<=42;i++) {
      const u=x+i, v=y-i/2
      const h=rnd(6,14)
      s.line(u,v,u+1,v-h,0xbf7727)
      s.line(u+1,v-h,u,v-h+5,pick([0xffbe27,0xeb9123,0xf5b52c,0xffed76]))
      s.dot(u+1,v-h,0xffec6c)
    }
  }
}
reseed(4839)
s.frame(0);deciduous(ash,1.05)
s.frame(1);deciduous(oak,.94)
s.frame(2);deciduous(copper,.92)
s.frame(3);pine(-7,1,112,fir);pine(17,3,69,spruce)
s.frame(4);pine(0,0,121,spruce)
s.frame(5);deciduous(birch,.86)
for(let j of [6,7]){
  s.frame(j);shadow(0,1,37);grass(0,0,26)
  rock(-7,-3,j===6?21:28); rock(14,3,16); rock(-26,5,11); rock(-6,10,9); rock(30,8,7)
  grass(10,11,13);grass(-24,10,11,true)
}
s.frame(8);shadow(0,0,22);leaves(6,-6,9,ash,3);leaves(-7,-9,12,oak,4);grass(0,0,24,true)
s.frame(9);grass(-17,-6,17,true);grass(9,-1,20,true);grass(-8,8,11)
s.frame(10);field()
s.frame(11); shadow(0,0,16);rock(-4,-2,9);rock(6,2,6);grass(4,4,8)
s.frame(12)
s.ellipse(1,0,6,2,0x162e29,105)
s.rect(-2,-21,4,22,ink);s.rect(-1,-20,2,20,0xa55d36);s.rect(-1,-19,1,18,0xedbe72)
s.poly([[-7,-18],[8,-18],[12,-15],[8,-12],[-7,-12]],0xb05a36,ink)
s.line(-6,-17,8,-17,0xffc767);s.line(-3,-15,6,-15,0x663735)
s.poly([[6,-10],[-7,-10],[-10,-7],[-7,-5],[6,-5]],0x316469,ink);s.line(-7,-9,5,-9,0x78b391)
s.frame(13)
s.ellipse(0,1,43,9,0x184858,125)
s.poly([[-44,-19],[-21,-9],[25,-15],[42,-24],[35,-8],[-14,6],[-34,-2]],0x683135,ink)
s.poly([[-44,-19],[-16,-26],[42,-24],[24,-14],[-16,-8]],0xcf884f,ink)
for(let i of [1,4,8]) {
  s.line(-40,-17+i,-15,-9+i,0xad5a39);s.line(-15,-9+i,38,-21+i,0xde8c42)
}
s.line(-40,-18,-15,-9,0xffdb7d);s.line(-15,-9,39,-22,0xffd878)
s.rect(-2,-81,4,66,ink);s.rect(-1,-80,1,65,0xe89c50)
s.line(-34,-21,0,-79,ink);s.line(0,-79,34,-23,ink)
s.poly([[2,-76],[2,-31],[32,-30]],0xffdb8e,ink)
for(let i=0;i<6;i++) {
  const a=-25+i*7
  s.poly([[a,-68],[a+7,-67],[a+4,-48],[a+7,-32],[a,-33],[a-3,-48]],
         i%2?0xe66139:0xffe6a3,i%2?0xbd4736:0xd9ac68)
}
s.line(-29,-69,20,-67,ink);s.line(-29,-70,20,-68,0xffca72)
s.poly([[-2,-82],[-21,-82],[-15,-78],[-22,-74],[-2,-76]],0x23818a,ink)
s.frame(14)
for(let i=0;i<3;i++){
  const x=i*14-11,y=i===1?4:-3
  s.ellipse(x,y,7,2,0x21342c,130);s.rect(x-4,y-5,2,5,ink);s.rect(x+2,y-5,2,5,ink)
  s.ellipse(x,y-6,6,5,0x514342);s.ellipse(x,y-6,5,4,0xc5ac91);s.ellipse(x-1,y-8,5,3,0xffecc9)
  s.ellipse(x+5,y-6,3,3,0x463537);s.dot(x+5,y-7,0xfdf7ce)
}
s.frame(15)
for(let j=0;j<9;j++) grass(rnd(-38,38),rnd(-9,9),rnd(4,10))
s.save('nature')

// The falling trunk and each cluster of branches have different mass and
// height. Project them separately as the crown settles on the grass.
s = new Sheet(208,192,16,6,[60,133])
for(let type=0;type<6;type++){
  const greens=[ash,oak,copper,fir,spruce,birch][type]
  const cone=type===3||type===4, height=[96,87,84,108,118,81][type]
  for(let f=0;f<16;f++){
    s.frame(type*16+f)
    reseed(44213+type*94)
    const drop=Math.min(1,(f+1)/10)
    const trim=Math.max(0,f-9)
    const turn=drop**1.85*Math.PI/2, z=Math.sin(turn), up=Math.cos(turn)
    const main=cone?4:6
    function pos(h,dx=0,dy=0){
      return [2+z*h*.82+dx, -6+(.12*z-up)*h+dy]
    }
    const length=trim>0?Math.max(46,height-11*trim):height
    const base=pos(0)
    s.ellipse(6+z*28,0,14+Math.round(z*21),6,0x24352a,70)
    for(let i=length;i>=0;i--){
      const radius=Math.max(2,Math.round(main*(1-i/(height*1.6))))
      const [x,y]=pos(i)
      s.ellipse(x,y,radius,radius,bark[0])
      s.ellipse(x-1,y-1,radius-1,radius-1,bark[2])
      s.ellipse(x-1,y-2,Math.max(0,radius-2),Math.max(0,radius-3),i%7?bark[3]:bark[2])
    }
    const branches=cone?8:6
    for(let i=0;i<branches;i++){
      const n=i/(branches-1),h=(cone?.22:.39)*height+n*height*(cone?.69:.47)
      if(trim>=5 || h>length+2 || i<trim)continue
      const r=cone?(1-n)*18+4:20-n*4
      const [bx,by]=pos(h-5)
      const reach=z>0?Math.max(0,drop-.55):0
      for(const sign of [-1,1]){
        const spread=(cone?.65:1.04)*r
        const dx=spread*sign*(1-.5*z)
        const dy=spread*sign*z*(.72-.27*reach)
        const [tx,ty]=pos(h,dx,dy)
        s.line(bx,by,tx,ty,bark[0]);s.line(bx,by-1,tx,ty-1,bark[2])
        leaves(tx+rnd(-2,2),ty,Math.round(r*.92),greens,sign===1?2:4)
      }
      const [x,y]=pos(h+5)
      leaves(x,y,Math.round(r*1.15),greens,4)
    }
    if(trim>0){
      for(let j=0;j<trim*6;j++){
        const [x,y]=pos(rnd(12,65),rnd(-6,6),rnd(-12,10))
        s.line(x,y,x+rnd(1,4),y+1,pick(greens.slice(1,5)))
      }
    }
    s.ellipse(...base,main,main,bark[0])
    s.ellipse(...base,main-1,main-1,0xefaa58)
    s.ellipse(...base,main-2,main-2,bark[2])
    s.ellipse(...base,main-3,main-3,0xffcb74)
  }
}
s.save('timber')
