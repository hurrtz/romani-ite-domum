// Gifts in the pilots' log. Draw on the same integer grid as the cabinet
// treasures, with room for a brighter glaze at the larger storybook scale.
import { Sheet, palette, pick, rnd, reseed } from './pixels.mjs'

const s = new Sheet(96,96,5,1,[48,48])
const ink=0x1e1e33, edge=0x462436, pearl=0xfff8d3
const brass=palette('542433 8f4129 c96627 e49935 fdc960 ffee9a fffad1')
const pewter=palette('232237 353553 4d5372 637d8c 9ec0c8 cbe1d7 e8f8e6')
const red=palette('421d34 732335 a4262f cf3432 eb5933 ff9756 ffe188')
const blue=palette('192747 27326c 404699 5467bd 819fdb bad9ec f3faea')
const pine=palette('132b37 114942 206749 4e8d4a 8eb34a c8d959 ffe389')
const jade=palette('1d2541 11405a 106067 098683 25b797 66dbb7 c4f7d8')
const line=(points,c)=>points.slice(1).forEach((p,i)=>s.line(...points[i],...p,c))
const point=(x,y,r,a)=>[x+Math.round(r*Math.cos(a)),y+Math.round(r*Math.sin(a))]
const ring=(x,y,r,n,t=0)=>Array.from({length:n},(_,i)=>point(x,y,r,Math.PI*2*i/n+t))
function glint(x,y,k=3) {
  s.line(x-k,y,x+k,y,pearl)
  s.line(x,y-k-1,x,y+k+1,pearl)
  s.rect(x-1,y-1,3,3,0xfffffb)
}
function stud(x,y,r,c=brass) {
  s.ellipse(x,y,r,r,c[0])
  s.ellipse(x,y-1,r-1,r-1,c[3])
  s.ellipse(x-.8,y-1.6,Math.floor(r*.6),Math.floor(r*.6),c[4])
  s.rect(x-r*.5-1,y-r*.6-1,r>4?2:1,2,c[6])
}
function hoop(x,y,r,c) {
  const rim=ring(x,y,r,56)
  rim.push(rim[0])
  for (const [radius,shade] of [[3,ink],[2,c[2]],[1,c[4]]])
    for(const [u,v] of rim)s.ellipse(u,v,radius,radius,shade)
  line(rim.slice(24,43),c[6])
}
function band(y,w,thick,c=brass) {
  s.ellipse(0,y+thick,w,6,ink)
  for(let i=thick;i>=0;i--)
    s.ellipse(0,y+i,w,5,i===0?c[5]:c[1])
  for(const [x,shade] of [[-w+1,2],[-w+3,4],[-w+6,3],[-w+8,5],[-w+14,4],[0,3],[w*.32,2],[w*.57,1],[w-5,3],[w-2,1]]){
    const y0=y+Math.round(Math.sqrt(1-(x/w)**2)*5)
    s.rect(x,y0+1,Math.min(w-x,Math.floor(w*.25)),thick-1,c[shade])
  }
}
function lantern(){
  hoop(0,-34,9,brass)
  s.ellipse(0,32,20,7,ink)
  s.ellipse(0,30,18,6,brass[1])
  band(27,24,5)
  s.poly([[-20,-12],[-10,-18],[11,-17],[20,-12],[21,26],[14,30],[-12,31],[-21,26]],0xb94021,edge)
  s.poly([[-19,-10],[18,-11],[19,24],[9,27],[-9,28],[-19,25]],0xf57620)
  s.poly([[-13,-11],[10,-12],[13,26],[-11,25]],0xffaa26)
  // Inside the glass, two flames share a single wick.
  s.poly([[-10,15],[-9,6],[-5,12],[-1,0],[4,-5],[2,4],[8,11],[9,20],[1,24],[-6,21]],0xffe461)
  s.poly([[-5,18],[0,7],[1,15],[4,12],[5,19],[0,22]],pearl)
  s.ellipse(0,25,11,3,brass[0])
  s.ellipse(0,23,10,2,brass[4])
  s.ellipse(0,22,6,2,brass[2])
  s.rect(-3,19,6,4,0xffffbf)
  for(const d of [1,-1]){
    s.flip=d
    for(const x of [10,20]){
      s.rect(x-1,-11,4,39,edge)
      s.rect(x,-10,2,37,brass[d>0?1:3])
      s.line(x-1,-9,x-1,18,brass[d>0?3:6])
      stud(x+1,x===10?28:25,3)
    }
    s.line(13,1,18,-5,brass[5])
    s.line(13,8,18,2,brass[4])
    line([[3,-11],[10,-1],[17,-12]],brass[0])
    stud(11,0,3)
  }
  s.flip=1
  s.poly([[-25,-15],[-22,-20],[-11,-26],[-7,-31],[7,-31],[14,-25],[23,-20],[25,-15]],pewter[1],ink)
  for(const x of [-21,-13,-5,5,13,21]){
    s.poly([[x/4,-29],[x-3,-16],[x+2,-17]],pewter[x<0?3:2])
    s.line(x/4,-28,x-3,-17,pewter[x<0?5:3])
  }
  for(const x of [-16,-8,0,8,16]){
    s.rect(x-1,-20,3,4,brass[0])
    s.line(x,-19,x,-17,brass[3])
  }
  band(-17,25,4)
  for(const x of [-18,-11,-4,3,10,17]){
    const y = Math.floor(-18+5*Math.sqrt(1-(x/25)**2))
    s.rect(x-1,y,4,3,brass[1])
    s.line(x,y,x+1,y+1,brass[3])
    s.line(x,y+3,x+1,y+3,brass[6])
  }
  band(-30,7,2)
  glint(-17,-15)
  glint(-14,32,2)
  s.line(-8,1,-6,-2,brass[6])
  s.line(-8,7,-4,1,brass[5])
}
function sprig(){
  reseed(7119)
  // The cuttings fan from a small folded-paper sleeve.
  const twigs=[
    [[-9,24],[-33,-12]], [[-8,20],[-21,-30]], [[4,15],[29,-26]],
    [[-5,21],[33,0]], [[-8,13],[6,-36]], [[0,3],[-3,-24]],
    [[4,7],[19,-13]], [[-9,13],[-33,3]], [[-11,14],[-9,-13]]
  ]
  for(const [[a,b],[x,y]] of twigs){
    for(let i=-1;i<=1;i++)s.line(a+i,b,x+i,y,i===0?brass[2]:ink)
    const angle=Math.atan2(y-b,x-a)
    for(let i=0;i<25;i++){
      const t=i/25,u=a+(x-a)*t,v=b+(y-b)*t
      const dir=angle+(.58+rnd(0,6)*.1)*(i%2===0?1:-1)
      const size=rnd(6,11)-Math.floor(t*4)
      const end=point(u,v,size+2,dir)
      s.poly([[u,v],point(u,v,size*.72,dir+.27),end,point(u,v,size*.68,dir-.29)],pine[1],pine[0])
      s.line(u,v-1,...point(u,v,size+1,dir),pick([pine[2],jade[3],pine[3]]))
      s.line(...point(u,v,size*.4,dir-.27),...point(u,v,size+1,dir),pick([pine[3],jade[4],pine[4],pine[5]]))
    }
  }
  for(const [x,y,r] of [[-17,-14,5],[-7,-18,6],[-10,-9,6],[9,-4,5],[16,-6,6],[13,1,5],[-23,3,6],[-15,0,5],[-18,9,5]]){
    stud(x,y,r,blue)
    s.line(x+1,y+1,x+3,y+1,blue[1])
    s.dot(x+2,y,ink);s.dot(x+2,y+2,blue[4])
  }
  s.poly([[-25,12],[0,11],[15,17],[-12,41],[-23,37]],brass[4],ink)
  s.poly([[-22,16],[-16,22],[12,17],[-12,39],[-20,37]],brass[3])
  s.poly([[-25,12],[-13,17],[2,13],[-12,25]],brass[5],brass[1])
  s.poly([[11,13],[17,14],[-2,27],[-9,27]],brass[5],edge)
  s.poly([[-14,21],[19,23],[9,29],[16,38],[-10,28]],red[2],ink)
  line([[-10,24],[12,25],[8,27]],red[4])
  s.poly([[-18,19],[-37,15],[-33,23],[-39,29],[-14,28]],red[3],edge)
  s.line(-30,18,-17,23,red[5])
  for(const d of [1,-1]){
    const loop=[[-13,23],[-13+d*11,14],[-13+d*16,15],[-13+d*17,20],[-13+d*13,23],[-13,23]]
    for(let i=3;i>=0;i--)line(loop.map(([x,y])=>[x,y+i]),[ink,red[5],red[3],edge][i])
  }
  stud(-13,24,7,brass)
  stud(-13,24,4,jade)
  glint(-16,21,2)
}
function envoy(){
  // Oiled paper, two folds and a relief in coral wax.
  s.poly([[-40,-17],[29,-32],[40,14],[35,18],[-28,32],[-32,30]],brass[2],ink)
  s.poly([[-39,-17],[29,-32],[39,13],[-29,29]],brass[4],edge)
  s.poly([[-36,-14],[-16,4],[-28,26]],brass[3])
  s.poly([[27,-26],[14,2],[36,11]],brass[3])
  s.poly([[-29,28],[-7,-6],[37,13]],brass[5],brass[1])
  s.poly([[-39,-17],[-2,7],[29,-32]],brass[5],edge)
  line([[-36,-15],[-2,3],[24,-28]],brass[3])
  line([[-35,-16],[-2,1],[22,-28]],brass[4])
  s.line(-36,-16,28,-30,pearl)
  for(const a of [-1,1]){
    s.flip=a
    const c=a>0?blue:jade
    s.poly([[-2,4],[12,4],[31,34],[20,33],[16,41]],c[2],ink)
    s.poly([[6,7],[11,8],[28,32],[17,30],[17,36]],c[3])
    s.line(8,13,17,35,c[5])
    s.line(12,13,26,30,c[4])
    line([[15,33],[18,30],[26,31]],brass[3])
  }
  s.flip=1
  const rim=ring(1,3,23,36).map(([x,y])=>[x+rnd(-2,2),y+rnd(-2,2)])
  s.poly(rim,red[1],ink)
  s.poly(rim.map(([x,y])=>[x,y-3]),red[3],red[0])
  for(const [x,y] of ring(1,0,22,32))s.line(x,y-1,x+1,y-2,y<0?red[5]:red[2])
  s.ellipse(1,0,20,20,red[2])
  s.ellipse(1,0,18,18,red[4])
  s.ellipse(1,0,16,16,red[1])
  s.ellipse(2,1,16,16,red[3])
  for(let i=0;i<2;i++){
    const c=i?red[6]:red[1],u=i-1
    s.poly([[-9,-5-u],[-4,-3-u],[0,2-u],[3,-7-u],[5,-9-u],[9,-8-u],[13,-6-u],[7,-6-u],[4,2-u],[1,6-u],[-10,9-u],[-6,5-u],[-13,3-u],[-5,2-u]],c)
    line([[-8,-10-u],[0,-3-u],[0,2-u]],i?red[5]:red[1])
  }
  s.dot(6,-8,ink)
  glint(-14,-14,2)
}
function glass(){
  // Eight blown panes around an oil-coloured sun. Lead strips cast a
  // separate shadow on the glass to keep the fine tracery at 1x.
  hoop(0,-34,8,brass)
  s.ellipse(0,4,38,38,ink)
  for(const [i,[x,y]] of ring(0,4,35,24).entries())stud(x,y,5,i%3===0?red:brass)
  s.ellipse(0,4,35,35,ink)
  s.ellipse(0,4,34,34,brass[5])
  s.ellipse(0,4,32,32,brass[1])
  s.ellipse(0,4,31,31,ink)
  for(let i=0;i<8;i++){
    const colors=[jade,blue,red,blue][i%4]
    const pt=(r,j=0)=>point(0,4,r,(i+j)*Math.PI/4)
    s.poly([pt(14),pt(26,-.32),pt(31,0),pt(27,.32)],colors[3],colors[0])
    s.poly([pt(9),pt(17,-.37),pt(28),pt(19,.39)],colors[4],ink)
    s.poly([pt(9),pt(17,-.37),pt(28)],colors[5])
    s.line(...pt(17,-.32),...pt(26),colors[6])
    s.poly([pt(14,.29),pt(27,.35),pt(31,.5),pt(26,.68),pt(15,.71)],i%2?blue[2]:jade[2],ink)
    s.line(...pt(17,.50),...pt(30,.5),brass[1])
    s.line(...pt(16,.40),...pt(31,.47),brass[4])
    stud(...pt(28,.5),3,brass)
    s.poly([pt(7),pt(10,-.34),pt(21),pt(10,.34)],brass[1],ink)
    s.poly([pt(8),pt(10,-.24),pt(19)],brass[5])
    s.poly([pt(8),pt(10,.24),pt(19)],brass[3])
  }
  stud(0,4,12,brass)
  stud(0,4,9,red)
  stud(0,4,6,brass)
  glint(-20,-19)
  glint(-4,1,2)
  glint(29,17,2)
}
function pennant(){
  // The crews stitched their four colours under a single white bird.
  s.poly([[-31,-29],[-16,-37],[-1,-36],[14,-30],[23,-27],[31,-28],[42,-33],[31,-18],[25,-9],[31,1],[43,8],[36,13],[25,16],[15,15],[-4,9],[-18,9],[-30,17]],red[2],ink)
  s.poly([[-30,-25],[-14,-35],[0,-33],[16,-26],[28,-25],[38,-29],[22,-9],[30,4],[39,8],[26,13],[12,12],[-12,4],[-28,10]],red[4])
  s.poly([[-30,-26],[-16,-33],[0,-32],[16,-25],[31,-24],[20,-10],[28,3],[37,8],[26,11],[17,11],[-1,5],[-14,4],[-29,10]],blue[2])
  s.poly([[-30,-5],[-19,-10],[10,-5],[25,6],[36,8],[22,12],[-1,6],[-14,6],[-29,11]],jade[3])
  s.poly([[-14,-33],[0,-32],[11,-27],[10,9],[-13,3]],blue[3])
  s.poly([[11,-27],[20,-24],[18,11],[9,9]],blue[1])
  s.poly([[20,-23],[32,-24],[21,-8],[27,3],[34,7],[18,11]],jade[2])
  for(let d=-1;d<=1;d+=2){
    const y=d===1?10:-29
    line([[-28,y],[-15,y-6],[0,y-4],[15,y+1],[24,y+2],[35,y-1]],brass[0])
    line([[-28,y-d],[-15,y-6-d],[0,y-4-d],[15,y+1-d],[24,y+2-d],[35,y-1-d]],brass[4])
  }
  for(const x of [-22,22])stud(x,x<0?-14:-17,3)
  s.ellipse(-5,-14,12,12,brass[0])
  s.ellipse(-6,-15,11,11,brass[3])
  s.ellipse(-6,-16,10,9,brass[4])
  s.ellipse(-6,-18,8,7,red[5])
  s.poly([[-24,-8],[-15,-12],[-21,-24],[-14,-22],[-7,-15],[-2,-16],[6,-23],[15,-21],[4,-17],[11,-16],[16,-13],[9,-13],[3,-9],[-5,-6],[-13,-7],[-19,-4]],pewter[4],ink)
  s.poly([[-18,-9],[-14,-12],[-19,-22],[-13,-19],[-6,-12],[-1,-14],[4,-20],[10,-22],[0,-14],[8,-15],[13,-14],[5,-12],[0,-9],[-6,-7],[-14,-9]],pearl)
  s.dot(8,-15,pewter[0])
  s.line(12,-13,15,-13,brass[3])
  s.rect(-35,-34,7,74,ink)
  s.rect(-34,-34,5,73,brass[1])
  s.rect(-34,-34,2,70,brass[4])
  for(const y of [-27,13,34]){
    s.rect(-37,y,11,5,ink)
    s.rect(-36,y,9,3,brass[2])
    s.rect(-35,y,7,1,brass[5])
  }
  stud(-32,39,5)
  stud(-32,-36,8)
  glint(-35,-40,2)
}
for(const [i,draw] of [lantern,sprig,envoy,glass,pennant].entries()){
  s.frame(i)
  draw()
}
s.save('keepsakes')
