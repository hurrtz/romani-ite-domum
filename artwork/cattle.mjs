import {at,tau,sin,cos,round} from './yard.mjs'
import {palette} from './pixels.mjs'

// A pied cow, a red zebu, a long-coated dun and a golden draught cow.
// Draw the far legs behind the belly. Feet share their contact plane
// with the people and hooves on the road, at two pixels per world unit.
const herds=[
  '30222b 463135 5c4039 81533d a17250 c3996b',
  '41252c 643831 8a462d aa603b c6824d e4a665',
  '402d27 664632 865837 9c7042 be8f4e e2b56f',
  '402837 65432f 92663e b8874c d5a963 efcd86'
].map(palette)
const ivory=palette('5a4446 8d6956 ae8e78 d1b295 ebd9b3 fff5d3')
const rose=palette('4e2c36 81453d b67565 d89c85 eac49c')
const horn=palette('4b2930 896249 d1ac78 ffd887 fff1c6')
const eye=0x221b26

export function cow(s,nation,x,y,time,bow=0,steps=-1){
  const [ink,shade,rust,red,ochre,light]=herds[nation]
  const spotted=nation===0, hump=nation===1, shag=nation===2
  const p=time*tau,walk=steps>=0
  const weight=walk?Math.max(0,4*steps*(1-steps)):0
  const v=walk?-Math.abs(sin(steps*tau))*2*weight:0
  const tilt=(u,j)=>[round(u),round(j+u*.195+v)]
  const haunch=tilt(-19,-32),shoulder=tilt(11,-32)
  const sway=round(sin(p)*6+cos(p*2)*2)
  const ear=round(sin(p*2)*2)
  const breath=round(1.5*sin(p*1.5))
  const skull=tilt(34+6*bow,-44+round(17*bow)+breath)
  const jaw=[skull[0]+8-round(3*bow),skull[1]+10+round(3*bow)+round(sin(p*4))]
  at(s,x,y,()=>s.fine(()=>{
    const line=(u,j,a,b,c)=>s.line(...tilt(u,j),...tilt(a,b),c)
    const panel=(points,c,edge=c)=>s.poly(points.map(q=>tilt(...q)),c,edge)
    const oval=(u,j,w,h,c)=>s.ellipse(...tilt(u,j),w,h,c)
    const bell=()=>{
      const u=22+round(sin(p)*2),j=-17+round(bow*3)
      panel([[15,-49],[19,-48],[25,-22],[23,-17],[20,-17]],0x235a58,ink)
      line(17,-48,23,-22,0x6bb2a0)
      line(22,-22,u,j,ink)
      oval(u,j,4,4,ink);oval(u,j,3,3,0xe68c23)
      line(u-2,j-1,u,j-2,0xffffae)
      line(u-3,j+2,u+3,j+2,0xffd544);oval(u,j+4,1,1,ink)
    }
    function leg(front,near){
      const hip=front?13:-21
      const u=hip+(near?-4:front?7:4)
      const beat=walk?(steps+(front?.75:0)+(near?0:.5))%1:0
      const lift=walk?round(Math.max(0,-sin(beat*tau))*7*weight):0
      const rest=(near?2:-2)*(front?-1:1)
      const reach=beat<=.5?5-20*beat:5*cos(beat*tau)
      const stride=round(rest+(reach-rest)*weight)
      const a=u+stride,j=round(.195*a)+(near?1:-4)-lift
      const knee=u+round(stride*.42)+(front?1:-4)+(front?lift:0)
      const top=(front?shoulder:haunch)[1]+(near?5:-1)
      const mid=round((top+j)*.5)
      const c=near?red:rust,high=near?ochre:red
      if(!lift)s.ellipse(a+1,j+1,7,2,ink,117)
      s.poly([[u-6,top],[u+6,top-2],[knee+3,mid],[a+2,j-3],[a-3,j-3],[knee-3,mid]],c,ink)
      s.line(u-4,top,knee-2,mid,high);s.line(u-3,top,knee-1,mid,high)
      s.line(knee-1,mid,a-1,j-3,near?ivory[3]:ivory[1])
      if(spotted||shag)for(let k=-2;k<=2;k++)
        s.line(knee+k,mid+4,a+k,j-4,ivory[(near?4:2)-Number(k>=1)])
      s.poly([[a-3,j-5],[a+2,j-5],[a+5,j-1],[a+4,j],[a-3,j]],0x49323b,eye)
      s.line(a-1,j-4,a+2,j-4,0xa27365);s.line(a+2,j-2,a+3,j,eye)
    }
    s.ellipse(-1,0,45,9,0x25192d,55)
    s.ellipse(-3,0,32,5,0x271c2f,71)
    const tail=-41+sway
    for(let i=-2;i<=2;i++){
      const c=[ink,ochre,red,rust,ink][i+2]
      line(-30+i,-42,-37+i,-32,c)
      line(-37+i,-32,tail+i,-12,c)
      line(tail+i,-13,tail-1+i*1.4,-5+i%2,shade)
    }
    line(tail-1,-9,tail-2,-6,light)
    leg(false,false);leg(true,false)
    oval(-13,-18,10,6,ink);oval(-13,-18,9,5,rose[2]);oval(-16,-18,5,4,rose[3])
    for(const a of [-17,-11,-7]){
      line(a,-15,a,-11,ink);line(a+1,-15,a+1,-12,rose[3])
    }
    // Continuous barrel and shoulder, with a warmer highlight over the flank.
    const bottom=-16+breath
    panel([[-34,-42],[-24,-51],[-5,-50],[9,-52],[21,-50],[29,-41],
      [25,-24],[13,-16],[2,bottom],[-20,bottom-1],[-32,-24]],rust,ink)
    oval(-20,-34,17,18,ink);oval(10,-34,17,18,ink)
    oval(-19,-34,17,17,rust);oval(10,-34,16,17,rust)
    oval(-5,-33,23,17,red)
    oval(-16,-37,17,12,red);oval(9,-37,15,12,red)
    oval(-20,-40,14,9,ochre);oval(9,-42,11,7,ochre)
    line(-20,-49,7,-50,light)
    oval(-23,-44,7,3,light);line(-31,-42,-29,-45,light)
    // A ridge of short hair follows the shoulder and the flank.
    for(let i=0;i<29;i++){
      const x=-30+(i*29)%50,y=-42+(i*11)%16
      const c=y<-37?light:y<-34?ochre:rust
      line(x,y,x-2,y+(i%3),c)
    }
    if(spotted){
      panel([[-32,-29],[-28,-24],[-15,-24],[-12,-30],[-15,-37],[-8,-42],[-7,-49],
        [4,-50],[12,-45],[11,-39],[18,-35],[11,-28],[12,-16],[6,bottom],[0,bottom],[-18,-16]],ivory[4])
      panel([[-13,-30],[-9,-42],[-5,-48],[3,-47],[1,-41],[-8,-39],[-8,-31]],ivory[5])
      oval(-1,-30,6,5,rust);oval(-2,-31,5,4,red);oval(6,-35,2,3,red)
      line(-16,-18,5,bottom-1,ivory[2])
    }
    if(hump){
      oval(13,-46,10,15,ink);oval(13,-45,9,15,red);oval(10,-53,6,6,ochre)
      line(10,-58,14,-59,light);line(9,-52,5,-45,ochre)
    }
    leg(false,true);leg(true,true)
    oval(-23,-31,10,10,red);oval(-27,-32,6,7,ochre)
    line(-31,-38,-34,-32,light)
    oval(10,-30,8,10,red);oval(8,-33,5,5,ochre)
    line(12,-34,14,-22,rust);line(16,-26,13,-21,shade)
    if(shag){
      for(let u=-33;u<19;u+=2){
        const j=-18-Math.abs(u+6)*.14+sin(u*2.7)*3
        line(u,-31,u-1,j,rust);line(u,-33,u-1,j-2,u%3?red:ochre)
        line(u+1,-29,u,j-1,u%4?red:rust)
        line(u+1,-36+u%3,u+1,-26+sin(u)*3,u%4?ochre:red)
        line(u-1,-42+3*sin(u),u-3,-36,ochre)
      }
    }
    panel([[16,-48],[29,-54+17*bow],[35,-43+16*bow],[34,-32+12*bow],
      [23,-20+8*bow],[17,-20],[14,-30]],rust,ink)
    panel([[16,-47],[26,-51+17*bow],[31,-45+17*bow],[24,-27+8*bow],[16,-26]],red)
    if(hump){
      for(let k=0;k<4;k++)line(24+k*2,-26+7*bow,22+k*2,-17+5*bow-k,shade)
    }
    bell()
    const [hx,hy]=skull
    const here=(u,j)=>[hx+u,hy+j]
    const tuft=(u,j,w,h,c)=>s.ellipse(...here(u,j),w,h,c)
    for(const d of [1,-1]){
      const len=shag?24:hump?10:nation===3?18:12
      const bend=hump?20:shag?10:14
      const a=here(6*d,-8),b=here(len*d,-11),c=here((len+2)*d,-bend-2)
      const edge=here((len+1)*d,-bend)
      s.poly([a,here(len*d,-14),c,edge,b,here((len-3)*d,-8),here(6*d,-3)],horn[2],ink)
      s.line(...a,...here(len*d,-13),horn[4]);s.line(...edge,...c,ink)
      if(hump){
        s.line(...here((len-1)*d,-11),...here((len+1)*d,-bend),horn[3])
        s.line(...here((len-2)*d,-10),...here((len-1)*d,-bend+4),horn[1])
      }
      const swing=d*ear
      s.poly([here(7*d,-4),here(16*d,-6+swing),here(19*d,-4+swing),here(15*d,1+swing),here(8*d,2)],red,ink)
      s.line(...here(10*d,-2),...here(16*d,-4+swing),rose[3])
    }
    tuft(0,0,12,12,ink);tuft(0,0,11,11,red)
    tuft(-3,-4,7,6,ochre)
    const [jx,jy]=jaw
    s.poly([here(-8,0),here(7,-7),[jx+9,jy-4],[jx+3,jy+2],[jx-7,jy+3],here(-6,7)],red,ink)
    s.line(...here(6,-5),jx+7,jy-3,ochre)
    s.poly([here(-6,-7),here(1,-10),here(5,-6),[jx+3,jy],[jx-3,jy],here(1,1)],spotted?ivory[5]:light)
    tuft(-4,-1,3,3,rust);tuft(-4,-1,3,2,eye)
    if(cos(p*1.4)<-.978)tuft(-4,-2,3,2,ochre)
    else s.dot(...here(-5,-2),0xfffbe0)
    if(shag)for(let i=-9;i<10;i+=2){
      s.line(...here(i,-10),...here(i-4,-2+round(sin(i)*3)),rust)
      s.line(...here(i-1,-11),...here(i-5,-3+round(sin(i)*3)),light)
    }
    s.ellipse(jx,jy+3,8,5,ink);s.ellipse(jx,jy+3,7,4,ivory[2])
    s.ellipse(jx,jy,10,5,ink);s.ellipse(jx,jy,9,4,rose[3])
    s.line(jx-6,jy-2,jx+3,jy-3,rose[4])
    for(const i of [-4,6])s.ellipse(jx+i,jy,2,1,shade)
    if(bow>.87)for(let k=0;k<4;k++)
      s.line(jx-4+k,jy+4,jx-9+k,jy+2+round(sin(p*4)*2+k),k%2?0xeabc4a:0xb8ab42)
  }))
  return [x+jaw[0]/2,y+jaw[1]/2]
}
