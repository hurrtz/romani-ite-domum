import {palette} from './pixels.mjs'

const ink=0x342538
const clay=palette('54253a 793033 a4432d d46434 e6843b f9b449 ffe692')
const wine=palette('552136 731c35 a52734 c33639 eb5652 ff8070 ffb785')
const gold=palette('633333 8a3c22 bb5927 ef8721 f6b82c ffde54 fffaae')
const oak=palette('482739 6b3230 9b452d c96c33 e2873b f4ae4f ffd481')
const iron=palette('292637 33324a 495473 668099 8caab2 cbddce fffada')
const leaf=palette('162335 1a3e34 2a6930 53932a 8dbb35 cddf48 fff796')
const teal=palette('16243e 184c67 006773 18a188 55ceae 89e8cc e5ffed')

export function tradeGoods(s){
  const stroke=(x,y,u,v,pal,w=4)=>{
    for(let i=0;i<w;i++){
      const shade=i===0||i===w-1?ink:i<2?pal[5]:pal[2]
      s.line(x+i,y,u+i,v,shade)
    }
  }
  // Roast and cured joint. The latter is bound for the trail.
  s.frame(44)
  for(const [x,y] of [[7,-8],[9,-11],[13,-7]]){
    s.ellipse(x,y,4,4,ink);s.ellipse(x,y,3,3,0xe8caae)
    s.ellipse(x-1,y-1,2,2,iron[6])
  }
  s.line(6,-6,10,-10,iron[6])
  s.poly([[-14,0],[-4,-9],[5,-9],[10,-5],[10,4],[2,13],[-11,12]],clay[1],ink)
  s.poly([[-11,0],[-3,-7],[6,-7],[7,-5],[1,1]],wine[5])
  for(let i=0;i<5;i++)s.ellipse(-4,5-i,11,9,i===0?ink:wine[1+i])
  s.ellipse(-4,1,10,7,0xffd584);s.ellipse(-4,1,8,6,wine[3])
  s.ellipse(-3,2,5,4,wine[1]);s.ellipse(-1,1,2,2,0xffe6a1)
  s.line(-11,1,-7,-3,wine[5])
  s.frame(45)
  for(let j=0;j<20;j++){
    const u=j-9,v=5-Math.floor(j*.5)
    const w=4+Math.round(6*Math.sin(j*Math.PI/19))
    const b=[4,5,6,12,13,14].includes(j)
    const c=b?gold:clay
    s.line(u,v-w,u,v+w,ink)
    s.line(u,v-w+1,u,v+w-2,c[b?4:2])
    s.line(u,v-w+1,u,v-1,c[b?6:4])
    if(j%3===0)s.dot(u,v-w+2,iron[6])
  }
  s.ellipse(-10,6,5,7,ink);s.ellipse(-10,6,4,6,clay[5]);s.ellipse(-9,6,3,5,wine[2])
  s.line(7,-7,14,-12,gold[6]);s.line(9,-5,15,-5,gold[5])
  s.ellipse(11,-8,3,4,ink);s.ellipse(10,-8,2,3,gold[4])

  for(const x of [-4,3]){
    s.line(x-2,-5,x+3,9-Math.floor(x/2),oak[2])
    s.line(x-1,-6,x+4,9-Math.floor(x/2),iron[6])
  }

  // Joinery and cooperage.
  s.frame(46)
  for(const x of [-10,4])stroke(x,-14,x,11,oak,5)
  for(const y of [-12,-6]){
    s.rect(-8,y,15,5,ink);s.rect(-7,y+1,13,3,oak[3]);s.line(-7,y+1,5,y+1,oak[6])
  }
  for(const x of [-5,9])stroke(x,4,x,15,oak,5)
  s.poly([[-11,0],[7,0],[14,6],[14,9],[-5,9],[-11,3]],oak[2],ink)
  s.poly([[-10,1],[7,1],[12,6],[-4,6]],oak[5])
  s.line(0,1,4,5,oak[3]);s.line(-5,7,12,7,oak[4])
  s.frame(47)
  for(let j=-10;j<=11;j++){
    const w=10+Math.round(2*Math.cos(j*.14))
    for(let i=-w;i<=w;i++){
      const t=j+Math.round(3*(1-i**2/w**2))
      const strap=[-7,-6,-5,6,7,8].includes(j),c=strap?iron:oak
      const rank=i<-8?2:i<-6?5:i<-2?4:i<2?3:i<7?2:1
      s.dot(i,t,Math.abs(i)===w||j===11?ink:c[rank+(strap&&j%3===0?1:0)])
      if(i%5===1&&!strap)s.dot(i,t,oak[1])
    }
  }
  s.ellipse(0,-10,10,4,ink);s.ellipse(0,-10,9,3,oak[5]);s.ellipse(0,-10,7,2,oak[2])
  s.line(-6,-9,4,-11,oak[4]);s.dot(1,-10,oak[6])
  for(const y of [-5,8])s.dot(-4,y,iron[6])

  s.frame(48)
  // Leather harness, with brass strap ends and buckle.
  s.poly([[-13,-1],[-12,-10],[-5,-14],[5,-14],[12,-10],[13,-1],[9,9],[0,13],[-9,9]],clay[2],ink)
  s.poly([[-8,-2],[-7,-8],[0,-10],[8,-7],[8,-1],[5,4],[0,6],[-5,4]],teal[0],ink)
  s.line(-11,-9,-5,-12,clay[5]);s.line(-11,-8,-10,1,clay[5])
  for(const d of [-1,1]){
    s.line(11*d,-4,9*d,5,clay[4])
    s.ellipse(d*11,3,4,4,ink);s.ellipse(d*11,3,3,3,gold[4]);s.ellipse(d*11,3,1,1,clay[2])
    s.dot(d*11-1,1,iron[6])
    s.line(10*d,5,d*3,11,oak[4])
  }
  s.rect(-5,5,11,10,ink);s.rect(-4,6,9,8,gold[5]);s.rect(-2,8,5,4,clay[1])
  s.line(0,8,0,13,iron[6])

  s.frame(49)
  // A pair of hinge leaves.
  for(const d of [-1,1]){
    s.poly([[1*d,-11],[13*d,-6],[13*d,6],[1*d,11]],iron[2],ink)
    s.poly([[3*d,-9],[12*d,-5],[12*d,4],[3*d,8]],iron[d<0?4:3])
    s.line(3*d,-10,12*d,-6,iron[6])
    for(const y of [-3,4]){
      s.ellipse(d*8,y,2,2,ink);s.ellipse(d*8,y-1,1,1,iron[1]);s.dot(d*8-1,y-2,iron[6])
    }
  }
  stroke(-3,-13,-3,13,iron,7)
  for(const h of [-12,-4,4,12]){
    s.line(-3,h,3,h,gold[4]);s.line(-3,h+1,3,h+1,ink);s.dot(-1,h,gold[6])
  }

  s.frame(50)
  for(const [x,y] of [[-13,-8],[-7,-4]]){
    const P=(u,v)=>[x+u,y+v]
    s.poly([P(0,0),P(19,-8),P(22,-6),P(22,12),P(3,20),P(0,18)],teal[1],ink)
    s.poly([P(2,2),P(21,-6),P(21,11),P(2,19)],teal[3],teal[5])
    s.poly([P(3,8),P(3,3),P(13,-1),P(3,12)],teal[4])
    s.line(...P(5,12),...P(16,-1),teal[5]);s.line(...P(4,4),...P(11,1),iron[6])
    s.line(...P(2,2),...P(20,-6),iron[6])
    s.line(...P(17,11),...P(19,9),teal[6])
  }
  s.frame(51)
  s.poly([[-13,3],[-13,-11],[1,-9],[1,8],[-15,9]],clay[2],ink)
  s.poly([[-11,-10],[-5,-15],[0,-9],[-6,-6]],0xffe6a3,ink)
  stroke(12,-11,6,6,oak,4)
  s.rect(10,-14,8,7,ink);s.rect(11,-13,6,4,oak[4]);s.rect(12,-12,4,2,ink)
  s.poly([[-16,10],[-12,0],[-4,-7],[3,0],[11,4],[15,11],[1,15]],0xb87e43,ink)
  s.poly([[-15,8],[-10,0],[-4,-6],[5,4],[12,7],[0,12]],0xebae57)
  s.poly([[-15,8],[-10,0],[-4,-6],[-1,-1],[0,4],[-6,9]],0xffdb8b)
  s.line(-11,1,-5,-5,0xffedb5)
  for(let i=0;i<17;i++)s.dot((i*3)%17-10,((i*11)%7+3),i%3?oak[5]:iron[6])
  s.line(-9,12,-5,13,oak[5]);s.line(-14,12,-12,12,0xffe6a3)

  s.frame(52)
  for(const [x,y] of [[-8,3],[6,7],[0,-3]]){
    s.ellipse(x,y,7,9,ink)
    s.ellipse(x,y-1,6,7,leaf[2]);s.ellipse(x-1,y-2,5,6,leaf[3])
    s.ellipse(x-2,y-3,4,4,leaf[4]);s.ellipse(x-3,y-5,2,2,leaf[5]);s.dot(x-3,y-6,leaf[6])
    s.ellipse(x,y-6,2,2,leaf[1])
  }
  s.line(0,-9,7,-15,leaf[1]);s.poly([[1,-10],[8,-13],[15,-11],[8,-8]],leaf[4],leaf[1])
  s.line(3,-10,11,-11,leaf[5])

  s.frame(53)
  for(const [rx,ry,c] of [[8,8,ink],[6,6,gold[4]],[4,5,ink]])s.ellipse(6,0,rx,ry,c)
  s.ellipse(-3,4,10,12,ink);s.ellipse(-3,4,9,11,oak[2]);s.ellipse(-4,3,8,10,gold[4])
  s.ellipse(-5,2,7,9,gold[5])
  s.rect(-8,-12,10,9,ink);s.rect(-7,-12,8,9,gold[4])
  s.rect(-9,-12,12,4,ink);s.rect(-8,-12,10,2,iron[5]);s.rect(-6,-15,6,4,oak[2])
  s.line(-6,-15,-2,-15,oak[5]);s.line(-8,0,-6,-5,iron[6])
  s.line(-8,1,-7,8,gold[6]);s.dot(-9,2,iron[6])
  s.poly([[-2,0],[3,7],[-2,10],[-5,7]],leaf[3],leaf[1]);s.line(-3,5,-2,7,leaf[5])

  // The two field controls must be legible at 16px on a map.
  s.frame(54)
  s.ellipse(0,11,15,5,ink);s.ellipse(0,11,13,4,oak[3]);s.ellipse(-4,9,7,2,oak[5])
  stroke(-1,12,-2,-9,leaf)
  for(const d of [1,-1]){
    const y=d>0?0:6
    s.poly([[1,y],[d*3,y-9],[d*15,y-14],[d*13,y-3],[d*7,y+1]],leaf[3],ink)
    s.poly([[d*3,y-4],[d*5,y-9],[d*14,y-13],[d*10,y-7]],leaf[5])
    s.line(1,y,d*12,y-10,leaf[1]);s.line(0,y+1,d*10,y-7,leaf[4])
  }
  s.frame(55)
  for(const d of [-1,1]){
    const y=d>0?-3:0
    s.poly([[d*2,y+7],[d*1,y-6],[d*4,y-14],[d*12,y-3],[d*13,y+4],[d*8,y+7]],gold[5],ink)
    s.line(d*5,y-10,d*10,y+4,iron[6]);s.line(d*11,y-1,d*11,y+4,gold[4])
    s.ellipse(d*10,y+12,3,4,ink);s.ellipse(d*10,y+12,2,3,gold[5])
  }
}
