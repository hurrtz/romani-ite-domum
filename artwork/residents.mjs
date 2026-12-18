import { Sheet, palette, reseed } from './pixels.mjs'

import {rgba} from './source.mjs'
import {tradeGoods} from './trade-goods.mjs'
import { harvestGoods } from './harvest-goods.mjs'

const ink=0x342538
const cloth=[
  palette('643033 a03d30 d35132 ff8743 ffb958'),
  palette('213647 245567 2b8a98 44b8ad 9be7ca'),
]
// Tiny goods use distinctive color and shape at both world and menu scales.
import {exchangeIcons} from './exchange.mjs'
const g = new Sheet(40,40,4,20,[20,20])
reseed(816)
const gold=0xffd96c, cream=0xffedad, brown=0x91452a, tan=0xf09a43
g.frame(0)
for(const [x,y] of [[-9,3],[-1,8],[-7,-4]]){
  for(let i=-5;i<=5;i++)
    g.line(x,y+i,x+14,y+i-7,[ink,0xa65733,tan,0xd37334,0x9d482e,0x743632,0x70342e,0x86412e,0x613231,ink,ink][i+5])
  g.ellipse(x,y,5,5,ink);g.ellipse(x,y,4,4,0xffb95c);g.ellipse(x,y,2,3,0xb05a2a);g.ellipse(x-1,y,1,2,gold)
}
g.frame(1)
for(let j of [7,2,-3]){
  g.poly([[-14,j+2],[6,j-8],[14,j-4],[14,j],[-6,j+10],[-14,j+6]],brown,ink)
  g.poly([[-14,j+2],[6,j-8],[14,j-4],[-6,j+6]],tan,ink)
  g.line(-12,j+2,6,j-7,cream);g.line(-7,j+4,10,j-5,0xca692e)
  g.line(-4,j+6,12,j-2,0xf3b84e)
}
g.frame(2)
for(let [x,y] of [[-7,3],[6,5],[0,-4]]) {
  g.poly([[x-7,y],[x-3,y-7],[x+5,y-6],[x+8,y+1],[x+5,y+6],[x-5,y+6]],0x787987,ink)
  g.poly([[x-5,y-1],[x-2,y-6],[x+4,y-5],[x+1,y-1]],0xd7d0bc)
  g.poly([[x+2,y],[x+6,y-3],[x+6,y+2],[x+3,y+5]],0x505568)
  g.line(x-5,y,x+1,y,0xa1a3ae)
}
g.frame(3)
for(let dx of [-5,1,6]){
  for(let i=-1;i<2;i++)g.line(i-4,13,dx+5+i,-11,i?brown:gold)
  for(let z=0;z<4;z++){
    const x=dx+5-z*1.6,y=-11+z*4
    g.ellipse(x,y,3,3,0x904120);g.ellipse(x-1,y-1,2,2,0xffb823);g.dot(x-1,y-2,cream)
  }
}
g.rect(-5,5,9,3,brown);g.rect(-5,5,8,1,0xfc6344)
g.frame(4)
g.poly([[-6,-12],[6,-12],[4,-6],[10,0],[12,9],[7,13],[-8,13],[-12,8],[-10,1],[-4,-6]],0xb3754c,ink)
g.ellipse(-1,5,9,7,0xf0c988);g.ellipse(-3,4,5,6,0xffe6aa)
g.rect(-5,-7,11,3,brown);g.ellipse(0,-12,6,2,0xffebc8);g.ellipse(-1,5,4,3,0xfffbda)
g.frame(5)
g.ellipse(0,3,14,9,ink);g.ellipse(-1,2,13,8,brown);g.ellipse(-1,0,12,7,0xf79837)
g.ellipse(-2,-2,10,5,0xfdb84e)
for(let x of [-7,0,7]){g.line(x,-5,x-3,0,0xb05325);g.line(x+1,-5,x-2,1,cream)}
g.frame(6)
g.poly([[-14,3],[-7,-6],[3,-5],[11,1],[14,-4],[14,9],[8,5],[0,9],[-8,8]],0x4589a0,ink)
g.ellipse(-4,2,8,5,0x76c4c6);g.line(-10,5,2,5,0xffecb4)
g.ellipse(-8,1,2,2,0xfaf2cc);g.dot(-9,1,ink);g.dot(-9,2,ink)
g.poly([[-3,-6],[1,-10],[5,-4]],0xe16e3b,ink)
g.frame(7)
for(let [x,y] of [[0,5],[-5,4],[5,4],[-6,-2],[6,-2],[0,-5],[0,2]]){
  g.ellipse(x,y,7,7,0x65525a);g.ellipse(x,y,6,6,0xcab5a5);g.ellipse(x-1,y-2,5,4,0xfff0cf)
}
g.frame(8)
g.poly([[-12,-7],[8,-13],[13,-6],[13,9],[-8,14],[-8,1]],0x245876,ink)
g.poly([[-7,2],[12,-5],[12,4],[-7,10]],0x329eaf)
g.line(-7,9,12,3,cream);g.ellipse(-10,-2,5,6,ink);g.ellipse(-10,-2,4,5,0x76c5cb)
g.ellipse(-10,-2,2,3,0x295880);g.line(-9,-7,8,-12,0x89edf0)
g.frame(9) // traded shells, distinct from struck coins
g.poly([[-4,12],[-14,-3],[-13,-7],[-8,-10],[-1,-13],[7,-12],[12,-7],[14,-3],[6,10],[5,13],[-5,13]],0xd34f49,ink)
for(let i=-3;i<=3;i++){
  const x=i*4,y=-11+Math.abs(i)*2
  g.ellipse(x,y,3,3,ink)
}
for(let i=-3;i<=3;i++){
  const x=i*4,y=-11+Math.abs(i)*2
  g.ellipse(x,y,2,2,cream)
  g.poly([[x-2,y],[x+2,y],[2+i,9],[-1+i,10]],0xff9565,0xed7657)
  g.line(x-1,y,x*.25,6,0xffd989)
  g.line(x-1,y,x,y+3,0xffedb5)
}
g.ellipse(0,10,5,3,ink);g.ellipse(0,10,4,2,0xf69072);g.line(-2,9,1,9,cream)
g.frame(10)
for(let [x,y,c] of [[6,-3,0],[-5,1,1]]){
  g.ellipse(x,y,6,8,ink);g.ellipse(x,y+9,8,6,ink)
  g.ellipse(x,y+9,7,5,cloth[c][2]);g.ellipse(x,y,5,6,0xe5a266);g.ellipse(x,y-5,6,4,cloth[c][3])
  g.rect(x-6,y-4,13,2,cloth[c][1]);g.rect(x-2,y,1,2,ink);g.rect(x+2,y,1,2,ink)
}
g.frame(11)
for(let x=-13;x<=13;x++){
  const y=Math.sin((x+5)*.24)*5
  g.line(x,y-4,x,y+4,ink);g.line(x,y-3,x,y+3,0xb67842);g.line(x,y-1,x,y+1,gold)
}
g.rect(-10,-12,3,15,brown);g.rect(-12,-11,11,6,ink);g.rect(-11,-10,9,4,0xe96c31)
g.frame(12)
g.poly([[-13,-11],[13,-11],[13,11],[-13,11]],0x814231,ink)
g.rect(-11,-9,22,18,0xf1d697)
for(let j=0;j<3;j++) {
  g.rect(-8+j*6,2-3*j,4,5+3*j,[0xad5132,0x437579,0x4e874b][j])
}
g.frame(13)
g.poly([[-13,-2],[0,-13],[13,-2],[10,-2],[10,11],[-10,11],[-10,-2]],0xffd989,ink)
g.rect(-3,2,6,10,0x804332)
for(let i=-2;i<=1;i++) {g.line(-14,-1+i,0,-13+i,i===-2?ink:0xe45831);g.line(0,-13+i,14,-1+i,i===-2?ink:0xcd3c2e)}
g.frame(14)
for(let i=-2;i<=2;i++)g.line(-11+i,11,9+i,-9,i===-2?ink:0xc67839)
g.poly([[-4,-11],[2,-14],[13,-3],[9,2]],0x889299,ink)
g.line(-2,-11,9,0,0xffeaaf)
g.frame(15)
g.rect(-12,-11,24,24,ink);g.rect(-10,-9,20,20,0xffe3a8)
for(let i=-5;i<=9;i+=4)g.rect(-6,i,12,2,0xb7703b)
g.rect(3,-11,4,9,0xe15538)
g.frame(16)
g.poly([[0,-15],[6,-6],[10,2],[9,9],[4,13],[-4,13],[-9,9],[-10,1]],0x285485,ink)
g.ellipse(0,3,8,8,0x3784b6);g.ellipse(-1,1,7,7,0x48bcdb);g.ellipse(-3,0,3,4,0x93f1ee)
g.line(-4,1,-2,-3,0xf0ffdd);g.line(1,11,6,9,0x9fe5dc)
g.frame(17)
g.ellipse(8,1,7,8,ink);g.ellipse(8,1,6,7,gold);g.ellipse(8,1,4,5,ink);g.ellipse(8,1,3,4,0,0)
g.ellipse(-3,10,10,4,ink);g.rect(-13,-8,21,19,ink)
for(let x=-11;x<7;x+=4){g.rect(x,-6,3,16,x<0?0xc77335:0x9c4221);g.line(x,-3,x,7,tan)}
for(let y of [-4,6]){g.rect(-12,y,19,3,brown);g.line(-11,y,6,y,gold);g.line(-9,y+1,-4,y+1,cream)}
for(const [x,y] of [[-8,-10],[3,-9],[-2,-11],[-10,-6]]){
  g.ellipse(x,y,5,4,ink);g.ellipse(x,y,4,3,0xe29b49);g.ellipse(x-1,y-1,4,3,0xffe6aa)
}
g.rect(-8,-7,4,9,cream);g.rect(-7,-8,2,7,0xfffdf1)
g.frame(18)
g.poly([[-14,-10],[-8,-11],[-4,-13],[2,-9],[9,-14],[14,-11],[8,-4],[8,3],[14,9],[11,14],[4,10],[0,13],[-5,10],[-12,14],[-14,10],[-9,5],[-8,-2]],0x99533c,ink)
g.poly([[-12,-9],[-5,-11],[1,-7],[10,-12],[6,-4],[7,4],[12,10],[3,8],[-1,11],[-6,8],[-12,11],[-7,5],[-6,-3]],0xd88847)
for(const [x,y] of [[-3,-5],[-1,2],[7,7]])g.ellipse(x,y,3,3,0x753634)
g.line(-9,-9,-5,-11,cream);g.line(-5,-1,-6,6,tan)
g.frame(19)
for(let j of [6,-1,-8]){
  g.poly([[-13,j],[3,j-6],[13,j-1],[13,j+3],[-5,j+9],[-13,j+4]],0x90392e,ink)
  g.poly([[-12,j],[4,j-5],[12,j-1],[-5,j+5]],0xbf5635)
  g.line(-11,j,4,j-5,0xf59144);g.line(-5,j+5,12,j-1,0xffad59)
}
g.poly([[-6,-8],[-3,-9],[6,-5],[6,11],[3,12],[3,-3]],gold,brown)
g.frame(20)
g.poly([[-10,-13],[-5,-9],[-4,-3],[2,-5],[7,-14],[9,-14],[9,-8],[6,-3],[8,2],[14,8],[12,13],[6,14],[-1,11],[-10,13],[-8,4],[-8,-2],[-13,-11]],0x764039,ink)
g.poly([[-7,-1],[2,-4],[6,-1],[7,4],[10,7],[3,8],[0,5],[-7,6]],0xc77641)
g.line(-11,-10,-7,-4,0xf19e72);g.line(7,-11,4,-4,0xf19e72)
g.ellipse(7,9,6,4,ink);g.ellipse(7,9,5,3,0xf2bc74);g.ellipse(10,9,1,1,ink)
g.ellipse(0,1,2,2,ink);g.dot(0,0,0xffffff);g.line(-8,4,5,7,0xe44a2b);g.rect(-1,5,3,2,gold)
for(const [id,cs] of [[21,'161528 282539 393853 5a5978 929bb5'],[22,'4f2835 7f4336 a25336 d8733d ffa747'],[25,'8c4825 c56c23 e69422 fbc333 fff6a0']]){
  g.frame(id)
  const p=palette(cs)
  for(const [x,y] of [[-7,4],[6,5],[-2,-4],[2,9]]){
    g.poly([[x-8,y+2],[x-5,y-6],[x+1,y-8],[x+7,y-4],[x+7,y+3],[x+1,y+6]],p[1],ink)
    g.poly([[x-6,y+1],[x-4,y-5],[x+1,y-6],[x+4,y-2],[x,y+3]],p[2])
    g.poly([[x-5,y-1],[x-3,y-5],[x+1,y-6],[x,y-2]],p[3])
    g.line(x-4,y-4,x-2,y-5,p[4]);g.dot(x+3,y,p[4])
  }
}
g.frame(23)
for(const [x,y] of [[-4,2],[2,6],[0,-3]]){
  g.poly([[x-11,y+3],[x-9,y-4],[x+4,y-9],[x+11,y-6],[x+13,y+1],[x-4,y+7]],0x575778,ink)
  g.poly([[x-10,y+3],[x-9,y-3],[x-4,y],[x-4,y+6]],0x959bb1)
  g.poly([[x-9,y-4],[x+4,y-8],[x+10,y-6],[x-4,y-1]],0xc7d5d4)
  g.line(x-4,y-1,x+9,y-6,0xfff3d9)
}
g.frame(24)
for(let i=0;i<2;i++){
  g.flip=i?1:-1
  for(let dx=-3;dx<=2;dx++)g.line(-9+dx,11,7+dx,-7,[ink,brown,tan,0xd97532,brown,ink][dx+3])
  g.poly([[-2,-12],[2,-15],[14,-6],[11,0],[6,-5],[1,-6]],0x777e97,ink)
  g.line(-1,-12,2,-14,0xc0c8ce);g.line(4,-12,13,-6,0xfff1cc)
}
g.frame(26)
for(const [x,y] of [[-5,7],[-5,3],[5,5],[5,1],[-1,-6]]){
  g.ellipse(x,y+2,9,6,ink);g.ellipse(x,y+1,8,5,0xbd6126);g.ellipse(x,y,9,6,ink)
  g.ellipse(x,y,8,5,gold);g.ellipse(x,y,6,4,0xdf8521);g.ellipse(x,y,5,3,0xffb52c)
  g.line(x-5,y-4,x+2,y-5,0xfffee1);g.line(x-2,y,x+1,y-2,cream);g.line(x,y+2,x+2,y,cream)
}
g.frame(27)
g.ellipse(0,3,11,11,ink);g.ellipse(0,3,10,10,0x974126);g.ellipse(0,2,9,9,0xdc7021)
g.ellipse(-2,1,6,8,0xffb41b);g.ellipse(-5,-1,2,4,0xffea81)
g.rect(-8,-11,17,6,ink);g.rect(-7,-11,14,5,0xdf9a43);g.line(-6,-11,6,-11,cream)
g.ellipse(0,-11,9,3,ink);g.ellipse(0,-11,8,2,0xf89613);g.line(-5,-12,3,-12,gold)
g.rect(3,-10,3,9,gold);g.ellipse(4,0,2,2,gold)
g.frame(28)
g.poly([[-12,-4],[-3,-11],[12,-6],[13,7],[3,14],[-12,8]],0x91352a,ink)
g.poly([[-10,-4],[-3,-9],[11,-6],[4,0]],0xd88648)
g.poly([[-10,-2],[3,2],[3,12],[-10,7]],0xc7592d)
g.line(-10,4,3,9,0xf68941);g.line(4,2,11,-4,brown)
g.line(-4,9,-4,-1,gold);g.line(-4,-2,4,-8,gold);g.line(-9,-6,9,-2,cream)
g.line(9,-2,9,9,cream);g.ellipse(1,-5,2,2,0xfed583)
g.frame(29)
g.poly([[-13,-11],[0,-14],[13,-11],[12,3],[8,9],[0,15],[-9,9],[-12,3]],gold,ink)
g.poly([[-11,-9],[0,-12],[10,-9],[9,3],[6,8],[0,12],[-7,7],[-10,2]],0x892932,0x793636)
g.poly([[-10,-9],[0,-11],[0,11],[-8,4]],0xce412e)
g.poly([[0,-8],[2,-2],[7,0],[2,2],[0,8],[-2,2],[-7,0],[-2,-2]],cream)
g.line(-11,-11,-1,-13,0xfffae3);g.line(0,-8,0,8,gold)
g.frame(30)
g.poly([[-14,-8],[-10,-12],[10,-12],[14,-7],[14,10],[2,14],[-14,9]],0x7f3529,ink)
g.rect(-12,-7,14,16,0xaa502b)
for(let y of [-7,-2,3,7])g.line(-11,y,0,y+3,tan)
g.line(-11,-9,10,-10,cream);g.line(-12,-2,2,2,gold);g.line(2,2,13,-2,gold)
for(let x of [-10,0,10])g.line(x,-8,x,x===0?12:9,gold)
g.rect(-7,1,6,6,ink);g.rect(-6,1,5,5,gold);g.dot(-4,3,ink)
g.frame(31)
g.poly([[-14,11],[-11,-11],[8,-13],[14,8],[-6,14]],0xe6b55f,ink)
g.poly([[-12,9],[-10,-10],[7,-12],[12,7],[-5,12]],cream)
for(let i=0;i<4;i++)g.line(-7,-6+i*3,5,-8+i*3,0xba7549)
g.ellipse(6,7,5,5,ink);g.ellipse(6,7,4,4,0xca302c);g.ellipse(5,6,2,2,0xff6d45)
harvestGoods(g)
exchangeIcons(g)
tradeGoods(g)
const wares=["reeds","paper","ink","prints","books","madder","dyed","clothes","pennant","malachite","copper","compass","charts","pastry","rosette","host",
  "buckler","sword","mail","helm","boots","longbow","woodkit","spyglass"]
for(const [i,name] of wares.entries()){
  const data=rgba('wares/'+name+'.png',40,40)
  g.frame(56+i)
  for(let y=0;y<40;y++)for(let x=0;x<40;x++){
    const p=(y*40+x)*4
    if(data[p+3])g.dot(x-20,y-20,data.readUIntBE(p,3),data[p+3])
  }
}
g.save('goods')
