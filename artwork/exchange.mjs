import {palette} from './pixels.mjs'

// A medal, packed panniers, the pulling rope and scales for a contract.
export function exchangeIcons(s){
  const ink=0x332333, pale=0xffefb8
  const brass=palette('53222b 893326 b54c18 d56919 f49f1d ffd954 fff5a9')
  const indigo=palette('262445 354582 35649b 4981ae 64b9d1 97ded1 cbfad9')
  const oak=palette('441f2c 673130 8d4127 b4592c cc7740 e9a250 ffdb79')
  s.frame(40)
  for(const d of [1,-1]){
    s.flip=d
    s.poly([[1,0],[6,-17],[16,-17],[6,4]],indigo[1],ink)
    for(let i=0;i<6;i++)s.line(7+i,-16,1+i,-1,indigo[i===2?6:i<3?4:3])
  }
  s.flip=1
  s.rect(-5,-6,11,5,ink);s.rect(-4,-5,9,3,brass[4]);s.line(-3,-5,1,-5,pale)
  for(const [x,y,r,k] of [[0,6,11,0],[0,5,10,3],[0,4,10,5],[0,4,8,2],[0,5,7,4]])s.ellipse(x,y,r,r,brass[k])
  for(let i=0;i<14;i++){
    const a=2*Math.PI*i/14
    s.dot(Math.cos(a)*9,4+Math.sin(a)*9,brass[i>7?6:3])
  }
  s.poly([[0,-2],[2,2],[6,3],[3,6],[4,10],[0,8],[-4,10],[-3,6],[-6,3],[-2,2]],brass[2])
  s.poly([[0,-3],[2,1],[6,2],[3,5],[4,9],[0,7],[-4,9],[-3,5],[-6,2],[-2,1]],brass[6])
  s.line(-9,-2,-6,-5,pale);s.line(-8,-5,-5,-5,pale)
  s.frame(41)
  s.rect(-13,-3,27,15,ink)
  s.rect(-11,-1,23,11,oak[2])
  s.ellipse(0,-6,12,8,ink);s.ellipse(0,-6,11,7,0xa8312a)
  s.line(-6,-11,7,-10,0xf17a3c)
  for(const d of [-1,1]){
    s.flip=d
    s.rect(3,-2,14,17,ink);s.rect(4,-1,12,14,oak[3]);s.rect(4,1,6,11,oak[4])
    s.poly([[2,-5],[15,-4],[17,0],[15,5],[5,4],[2,2]],oak[4],ink)
    s.line(3,-4,14,-3,oak[6]);s.line(5,2,12,3,oak[5])
    s.rect(8,-5,4,17,oak[1]);s.rect(9,-4,2,16,ink)
    s.rect(7,3,6,6,ink);s.rect(8,4,4,4,brass[4]);s.rect(8,4,3,2,pale)
  }
  s.frame(42)
  for(const d of [1,-1]){
    s.flip=d
    for(let k=0;k<8;k++)s.line(0,k+1,17,k-6,[ink,oak[6],oak[5],oak[4],oak[4],oak[3],oak[2],ink][k])
    for(let i=1;i<17;i+=4){
      s.line(i,2-i*.43,i+3,7-i*.43,oak[1])
      s.line(i+1,2-i*.43,i+4,7-i*.43,oak[5])
    }
  }
  s.flip=1
  s.poly([[0,1],[-1,-13],[5,-14],[12,-9],[16,-11],[13,-3],[6,-4],[2,-7],[2,3]],0xd63928,ink)
  s.line(1,-12,6,-11,0xff8840);s.line(7,-10,11,-8,0xff8840)
  s.ellipse(0,4,6,6,ink);s.ellipse(0,4,5,5,0xbf3028)
  s.line(-4,3,-1,0,0xffa646);s.line(1,0,4,4,0xfc6636)
  s.frame(43)
  s.rect(-2,-15,5,29,ink);s.rect(-1,-14,3,26,brass[4]);s.line(-1,-13,-1,11,brass[6])
  for(const d of [1,-1]){
    s.flip=d
    s.poly([[0,-10],[12,-12],[14,-9],[0,-6]],brass[4],ink)
    s.line(2,-10,11,-11,brass[6])
    s.line(11,-9,5,3,oak[4]);s.line(11,-9,17,3,oak[4])
    s.ellipse(11,3,6,5,ink);s.ellipse(11,3,5,4,brass[4])
    s.line(5,3,17,3,pale);s.line(10,6,13,6,brass[2])
  }
  s.ellipse(0,-10,4,4,ink);s.ellipse(0,-10,3,3,brass[5]);s.ellipse(0,-10,1,1,indigo[2])
  s.ellipse(0,13,10,3,ink);s.ellipse(0,13,9,2,brass[3]);s.line(-7,12,6,12,brass[6])
}
