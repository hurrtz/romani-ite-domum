import {palette,tint,rnd} from './pixels.mjs'

const ink=0x342235
const canvas=palette('532b3c 865042 c48653 dfac6e f5ca80 ffe9ac fff2ca')
const blue=palette('242035 283050 364870 426489 6a9da7 90c6bb cff1c0')
const cord=0x633435

// A curved canopy over an open shop. Leave the paving between the lower
// posts clear. The merchant and buyer meet at a table on this apron.
export function exchange({s,start,house,bush,barrel,support,crate,strut,banner,
    timber,sea,brass,heritage,window}){
  start(64,51)
  house({x:4,y:-15,a:19,b:18,h:26,pitch:18,roof:sea,loft:true})
  const stripe=[sea,banner,blue,banner][heritage]
  const at=(u,depth)=>[-33+u-depth,-38-u*.28+depth*.46+Math.sqrt(12*depth)]
  for(let i=0;i<5;i++){
    const x=-22+i*12,y=-3-i*3
    for(let n=0;n<3;n++) {
      const t=y-n*9
      s.poly([[x-6,t],[x+5,t-3],[x+5,t-12],[x-6,t-9]],0x341e2b,ink)
      for(let j=0;j<4;j++) {
        const c=[canvas,stripe,timber,blue][rnd(0,3)]
        const u=x+j*2.5-5, v=t-j*.64
        s.ellipse(u,v-3,1.3,2.4,c[3])
        s.speck(u,v-4,c[6]);s.stroke(u-.5,v-2,u+.5,v-2,c[4])
      }
      s.line(x-6,t,x+5,t-3,timber[4]);s.stroke(x-6,t-1,x+5,t-4,timber[6])
    }
  }
  support(-28,9,38,3)
  support(31,2,36,3)
  strut(-28,2,-17,-5);strut(21,-10,31,-5)
  support(-43,6,36,4)
  support(17,-4,39,4)
  strut(-43,-9,-31,-29);strut(17,-15,4,-33)
  s.exposed=true
  for(let k=0;k<18;k++){
    const x=k*3.5
    const dye=Math.floor(k/2)%2?stripe:canvas
    const end=at(x,12)
    for(let u=x;u<x+3.5;u+=.5){
      const scallop=2+2*Math.sin(Math.PI*(u-x)/3.5)
      const [a,b]=at(u,12)
      s.line(a,b,a,b+scallop,ink)
      s.stroke(a,b,a,b+scallop-1,dye[3])
      for(let j=.5;j<=12;j+=.5) {
        const tone=(u===x?1:0)+(j<3?2:j<7?3:4)
        s.stroke(...at(u,j-.5),...at(u,j),u===x&&k===0?ink:dye[tone])
      }
    }
    s.stroke(...end,...at(x+3.5,12),dye[6])
    if(k%2===0)s.stroke(end[0],end[1],end[0],end[1]+4,dye[5])
  }
  s.stroke(...at(0,0),...at(63,0),ink);s.stroke(...at(0,0),...at(0,12),ink)
  s.exposed=false
  // Woven bales with contrasting bands and a hanging scallop-shell sign.
  for(const [x,y,dye] of [[-36,10,stripe],[-45,6,canvas],[-40,-2,banner]]){
    for(let j=0;j<3;j++){
      const v=y-4*j
      s.ellipse(x,v,9,3,ink)
      s.ellipse(x,v-1,8,2,dye[2+j])
      s.line(x-6,v-1,x,v-3,dye[5])
      s.stroke(x+2,v-2,x+7,v-1,dye[4])
    }
    for(const d of [-1,1])s.line(x+d*5,y+2,x+d*5,y-10,canvas[5])
  }
  bush(44,-6,9,true)
  barrel(40,5);crate(50,5);crate(42,12)
  support(34,9,59,4)
  strut(31,-47,53,-43);strut(35,-32,45,-43)
  s.ellipse(34,-51,2,2,brass[6])
  for(const x of [44,51])s.stroke(x,-42,x,-32,cord)
  s.ellipse(47,-28,9,9,ink);s.ellipse(47,-28,8,8,brass[5])
  s.ellipse(47,-28,7,7,stripe[1])
  for(let k=-2;k<=2;k++){
    const x=47+k*2
    s.line(47+k*.5,-24,x,-32+Math.abs(k),brass[4])
    s.stroke(47+k*.5,-25,x,-32+Math.abs(k),tint(brass[6],-5))
  }
  s.line(45,-23,49,-23,brass[5])
  s.line(-40,-20,-40,-8,ink)
  s.ellipse(-40,-15,4,5,ink)
  s.illuminated(()=>{
    s.ellipse(-40,-15,3,4,0xe68c47)
    s.rect(-41,-17,3,5,0xffdd85)
    s.line(-40,-16,-40,-14,0xfff9c5)
  })
  s.line(-43,-12,-37,-12,timber[2])
  window(-40,-15)
}
