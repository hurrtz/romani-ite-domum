import { Sheet, palette, reseed } from './pixels.mjs'

const ink=0x342538
const cloth=[
  palette('643033 a03d30 d35132 ff8743 ffb958'),
  palette('213647 245567 2b8a98 44b8ad 9be7ca'),
]
// Tiny goods use distinctive color and shape at both world and menu scales.
const g = new Sheet(32,32,4,4,[16,16])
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
g.frame(9)
for(let [x,y] of [[4,-2],[-5,10],[5,8],[-6,5],[-5,0],[4,3]]){
  g.ellipse(x,y,8,4,ink);g.ellipse(x,y-2,7,4,0xbb5c2c);g.ellipse(x-1,y-3,7,3,gold);g.ellipse(x-1,y-3,4,2,tan);g.line(x-4,y-4,x+2,y-5,cream)
}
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
g.save('goods')
