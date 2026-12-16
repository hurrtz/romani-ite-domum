import { palette, pick, rnd, reseed } from './pixels.mjs'

// Tableware, orchard produce and goods from the salt coast. Draw for
// identification even when reduced to the size of one carrier's hands.
export function harvestGoods(g) {
  const edge=0x291e34,white=0xfff6d2, ink=0x372435
  const clay=palette('552431 86332f b44830 d5613c f27b46 ffad64 ffdb90')
  const tin=palette('393453 48546d 677f92 8eaab6 b8d5d9 d4e7df fffdf4')
  const gold=palette('7a361c a4451a c86a19 ee8f20 ffb937 ffde6b fff399')
  const green=palette('1c373c 27503d 34714b 599544 91b349 bbd652 f2f78b')
  const apple=palette('581a2a 982230 c92a22 e94321 fb622a ff983d ffe28a')
  const basket=palette('442634 773c25 a55222 c27030 de9043 f0b657 fcd379')
  reseed(1071)
  g.frame(32)
  for(const [x,y] of [[-8,5],[5,7],[-2,-3]]){
    g.poly([[x-8,y-4],[x+5,y-9],[x+11,y-6],[x+11,y+2],[x-3,y+8],[x-8,y+5]],clay[1],edge)
    g.poly([[x-2,y],[x+10,y-5],[x+10,y],[x-2,y+6]],clay[2])
    g.poly([[x-7,y-4],[x+5,y-8],[x+10,y-6],[x-3,y]],clay[4])
    g.line(x-6,y-3,x+5,y-7,clay[6])
    g.line(x-5,y,x-5,y+4,clay[3])
    g.line(x+3,y,x+7,y-2,clay[3])
  }
  g.frame(33)
  for(const side of [-1,1]){
    g.flip=side
    g.ellipse(10,-6,6,6,edge);g.ellipse(10,-6,5,5,clay[3]);g.ellipse(10,-5,3,4,edge)
    g.line(11,-10,14,-8,clay[6])
  }
  g.flip=1
  g.ellipse(0,4,12,11,ink)
  g.ellipse(0,3,11,10,clay[1])
  g.ellipse(-1,2,10,9,clay[3])
  g.ellipse(-4,1,6,8,clay[4])
  g.ellipse(-6,0,2,5,clay[5])
  for(let i=-11;i<12;i++){
    const a=5-Math.round(i*i*.019)
    g.line(i,a,i,a+2,green[1])
    g.dot(i,a,i<4?0x93d9ba:0x569b93)
    if(i%4===0)g.dot(i,a+1,white)
  }
  g.rect(-7,-12,14,9,edge);g.rect(-6,-12,12,9,clay[2]);g.rect(-5,-12,6,8,clay[4])
  g.ellipse(0,-12,9,4,ink);g.ellipse(0,-12,8,3,clay[5]);g.ellipse(0,-12,6,2,clay[0])
  g.line(-6,-11,-2,-10,white)
  g.frame(34)
  g.poly([[-16,2],[16,2],[12,10],[4,14],[-5,14],[-12,10]],basket[2],edge)
  g.ellipse(0,3,16,6,ink);g.ellipse(0,3,15,5,basket[5]);g.ellipse(0,3,13,4,basket[0])
  g.line(-10,10,-3,12,basket[4])
  for(let y=-13;y<=5;y++){
    const w=2+Math.floor((13+y)*.54)
    for(let i=-w;i<=w;i++){
      const n=i<0?5:i<w*.3?4:3
      g.dot(i,y,tin[Math.max(2,Math.min(6,n+rnd(-1,1)))])
    }
  }
  for(const [x,y] of [[-10,-9],[6,-13],[13,-6]]){
    g.line(x-2,y,x+2,y,tin[6]);g.line(x,y-2,x,y+2,tin[6])
  }
  g.frame(35)
  g.ellipse(3,-1,12,10,edge);g.ellipse(3,-1,11,9,tin[3]);g.ellipse(3,-1,9,7,ink)
  g.ellipse(-2,10,10,5,edge);g.ellipse(-2,10,9,4,tin[2])
  g.poly([[-12,10],[-12,-3],[-8,-9],[-8,-13],[4,-13],[4,-9],[8,-3],[8,10]],tin[2],edge)
  g.rect(-9,-5,14,16,tin[4]);g.rect(-7,-9,10,20,tin[5]);g.rect(-6,-9,4,19,tin[6])
  g.ellipse(-2,-13,9,4,edge);g.ellipse(-2,-13,8,3,tin[3]);g.ellipse(-2,-13,6,2,white)
  g.line(-11,9,-3,11,tin[1]);g.line(-2,11,7,9,tin[1])
  g.line(-9,-8,5,-8,tin[1]);g.line(-9,-7,4,-7,tin[3])
  g.frame(36)
  g.poly([[-15,0],[-7,-7],[6,-11],[15,-4],[15,8],[6,14],[-15,7]],gold[2],edge)
  g.poly([[-14,0],[-7,-6],[5,-10],[14,-4],[5,3]],gold[4])
  g.poly([[-14,0],[5,4],[5,13],[-14,6]],gold[5])
  g.line(-14,-1,4,3,gold[6]); g.line(6,4,14,-3,gold[0])
  for(const [x,y,w] of [[-6,-3,3],[6,-5,2],[-8,4,2],[3,1,1],[0,8,2]]){
    g.ellipse(x,y,w,Math.min(w,2),gold[2]);g.line(x-1,y+1,x+1,y+1,gold[3])
  }
  g.frame(37)
  g.ellipse(0,4,14,9,edge);g.ellipse(0,4,13,8,basket[2])
  for(let i=-10;i<11;i+=4)g.line(i,2,i*.8,11,basket[4])
  for(const [x,y] of [[0,-9],[-9,-4],[9,-4],[0,-1]]){
    g.ellipse(x,y,6,6,edge);g.ellipse(x,y,5,5,apple[1])
    g.ellipse(x-1,y-1,4,4,apple[3]);g.ellipse(x-2,y-2,2,2,apple[4]);g.dot(x-3,y-3,white)
    g.line(x-1,y-3,x+1,y-7,basket[1]);g.ellipse(x+3,y-6,3,2,green[2]);g.line(x+2,y-5,x+5,y-7,green[5])
  }
  for(let i=-13;i<=13;i++){
    const y=5-Math.round(i*i/41)
    g.line(i,y,i,y+2,basket[1]);g.dot(i,y+1,basket[5])
  }
  g.frame(38)
  g.ellipse(0,11,9,5,edge);g.ellipse(0,11,8,4,green[1])
  g.poly([[-9,11],[-9,-1],[-4,-6],[-4,-13],[4,-13],[4,-6],[9,-1],[9,11]],green[2],edge)
  g.rect(-6,-2,9,14,green[3]);g.rect(-5,-2,4,13,green[4]);g.rect(-5,-1,2,11,green[6])
  g.rect(-7,1,15,9,gold[5]);g.rect(-6,2,13,7,white)
  g.ellipse(0,5,3,3,apple[2]);g.dot(-1,4,apple[5]);g.line(0,3,3,2,green[3])
  g.rect(-4,-17,9,6,edge);g.rect(-3,-16,7,4,basket[4]);g.rect(-5,-13,11,5,ink);g.rect(-4,-12,9,3,green[2])
  g.line(-3,-12,2,-12,green[5])
  g.frame(39)
  g.ellipse(0,1,16,11,ink);g.ellipse(0,3,15,9,clay[1]);g.ellipse(0,1,15,9,clay[4]);g.ellipse(0,0,14,8,white)
  g.ellipse(0,0,12,7,clay[1]);g.ellipse(0,0,12,6,gold[3])
  for(let i=0;i<30;i++){
    const x=rnd(-9,9), y=rnd(-4,4)
    if(Math.hypot(x/12,y/6)<.9)g.ellipse(x,y,rnd(1,2),1,pick([green[3],green[4],clay[3],gold[6],gold[5]]))
  }
  g.line(5,0,14,-11,basket[0]);g.line(6,0,15,-11,basket[4]);g.ellipse(15,-12,2,3,basket[2])
  for(const x of [-7,-2]){
    g.line(x,-7,x+2,-10,tin[4]);g.line(x+2,-10,x,-14,white)
  }
}
