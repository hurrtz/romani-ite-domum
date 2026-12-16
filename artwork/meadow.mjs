// Sixteen kinds of open ground. Small plants use the same upper-left
// daylight as the buildings. Every group fits between two road centres.
import {palette, random, rnd, pick, reseed} from './pixels.mjs'

const shoots = [
  palette('293733 385137 567030 709336 99b636 c3d956 ebe86f'),
  palette('293636 31513b 416c45 529348 80b03c aecc58 d8df6d'),
  palette('433631 735130 9e6d34 b98e37 d5a448 f3cb63 fbe48b'),
  palette('3e443c 555b44 7b775d 918966 b9ab7f cec6a4 eae3c2')
]
const flower=[
  palette('743035 b6322a e33e23 ff6c30 ffd158'),
  palette('7c512c b3882b f7ba27 ffe460 fff6b4'),
  palette('633254 813d78 b057a3 df78c1 fcb0cf'),
  palette('5b5d58 877e6d ccc3ad f3eaca fffff0')
]
function shadow(s,x,y,r){
  s.ellipse(x+r*.31,y+1,r,Math.round(r*.31),0x293d32,55)
  s.ellipse(x+1,y,r*.66,Math.round(r*.23),0x213329,90)
  for(let n=0;n<r;n++)s.line(x+rnd(-r,r),y+rnd(-2,2),x+rnd(-r,r),y+rnd(-2,2),0x2d441f,rnd(38,76))
}

function blades(s,x,y,n,h,c,spike=false){
  shadow(s,x,y,Math.round(n*.6))
  for(let j=0;j<n;j++){
    const a=x+rnd(-n*.55,Math.floor(n*.6)), b=y+rnd(-3,3)
    const ht=rnd(2,h)
    const lean = rnd(-3,4)
    const light=rnd(1,3)
    s.line(a,b,a+lean,b-ht,c[light])
    s.line(a+lean*.4-1,b-ht*.5,a+lean-1,b-ht,c[light+2])
    s.dot(a+lean,b-ht-1,c[light+3])
    if(spike && ht>h*.64){
      const u=a+lean,v=b-ht
      const color=pick([0x94612b,0x96492b,0xc17b35])
      s.line(u,v,u+1,v-4,color);s.line(u-1,v-1,u,v-4,0xf5c862)
      s.dot(u,v-5,0xffe6a1)
    }
  }
}

function wildflowers(s,c,fox=false){
  const n=fox?4:rnd(4,8)
  for(let j=0;j<n;j++){
    const x=rnd(-22,20),y=rnd(-7,7)
    blades(s,x,y,rnd(4,10),rnd(4,8),pick([shoots[0],shoots[1]]))
    for(let k=0;k<(fox?3:4);k++){
      const a=x+rnd(-8,8),b=y+rnd(-3,4),h=fox?rnd(11,21):rnd(4,11)
      const u=a+rnd(-2,2),v=b-h
      s.line(a,b,u,v,shoots[0][2]);s.line(a,b-2,u+2,v+2,shoots[1][3])
      for(let d=0;d<(fox?5:1);d++){
        const l=u+((d%2===0)?-1:1),t=v+d*2
        s.line(l-1,t+1,l+1,t+1,c[0])
        s.line(l-1,t,l+1,t,c[2]);s.dot(l,t-1,c[3]);s.dot(l-1,t,c[4])
        if(!fox && c===flower[3]) s.dot(l,t,flower[1][2])
      }
    }
  }
}

function fern(s,x,y,r,c){
  shadow(s,x,y,r)
  for(let j=0;j<10;j++){
    const sign = j%2===0?-1:1
    const a=sign*rnd(Math.round(r*.38),r)
    const b=rnd(2,Math.round(r*.57))
    for(let i=0;i<r;i+=2){
      const t=i/r, u=x+t*a, v=y-t*b-Math.sin(t*2.9)*r*.47
      const d=Math.round((1-t)*2.8)
      s.line(u-d,v+1,u+d+1,v+2,c[0]);s.line(u-d,v,u+d,v+1,c[2])
      s.line(u,v,u-2,v-d,c[rnd(3,5)])
      s.dot(u,v-1,c[rnd(4,6)])
    }
  }
}
function cap(s,x,y,r){
  s.ellipse(x+2,y,r,1,0x2e3626,173)
  s.rect(x-1,y-r,3,r,0x7b563d);s.rect(x-1,y-r,2,r,0xf2da9c)
  s.ellipse(x,y-r,r,Math.round(r*.65),0x612c2a)
  s.ellipse(x-1,y-r-1,r-1,Math.floor(r*.49),0xc43e22)
  s.line(x-r+1,y-r-1,x-1,y-r-2,0xf28133)
  s.dot(x-r+1,y-r,0xffde9d);s.dot(x,y-r-2,0xffde9d)
}

function oakLeaves(s){
  for(let i=0;i<52;i++){
    const x=rnd(-26,26),y=rnd(-10,10)
    if(x*x+y*y*6>705)continue
    s.line(x-1,y+1,x+1,y+1,0x523b28,119)
    s.line(x-2,y,x+1,y,pick([0x9c5d24,0xe29d31,0xb6461a,0xe5ca56]))
    s.dot(x,y-1,pick([0xf19c39,0xedc546]))
  }
}

export function meadow(s){
  reseed(795911)
  for(let i=0;i<4;i++){s.frame(24+i);wildflowers(s,flower[i],i===2)}
  s.frame(28);fern(s,-13,4,11,shoots[0]);fern(s,2,2,19,shoots[1]);blades(s,10,5,12,7,shoots[0])
  s.frame(29);fern(s,3,-4,12,shoots[1]);fern(s,-6,4,16,shoots[0]);cap(s,9,4,4);cap(s,15,2,3);cap(s,-7,7,3)
  s.frame(30);fern(s,10,0,13,shoots[1]);blades(s,-8,3,18,14,shoots[1],true);blades(s,8,7,11,9,shoots[0])
  s.frame(31);blades(s,-17,-4,12,14,shoots[0],true);blades(s,-4,3,19,16,shoots[2],true);blades(s,16,2,12,8,shoots[0])
  for(let j=0;j<3;j++){
    s.frame(32+j)
    for(let i=0;i<6;i++)blades(s,rnd(-25,25),rnd(-9,9),rnd(4,11),rnd(3,8),shoots[rnd(0,1)])
  }
  s.frame(35);oakLeaves(s);fern(s,-9,-3,11,shoots[2])
  s.frame(36);blades(s,0,0,12,10,shoots[2]);oakLeaves(s);cap(s,-12,4,5);cap(s,-6,8,4);cap(s,12,-2,3)
  s.frame(37);oakLeaves(s);blades(s,-16,-4,14,8,shoots[2]);blades(s,5,3,17,8,shoots[2],true)
  for(let j=0;j<2;j++){
    s.frame(38+j)
    for(let i=0;i<5;i++){
      const x=rnd(-20,19),y=rnd(-6,6)
      blades(s,x,y,rnd(5,11),rnd(6,13),shoots[3],!!j)
      s.ellipse(x+5,y+1,7,2,0x819d9b,175)
      s.ellipse(x+3,y,6,2,0xc1cfcd);s.ellipse(x+2,y-1,4,1,0xe2ebdd)
    }
  }
}
