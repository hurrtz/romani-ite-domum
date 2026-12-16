import {apple, vessel, round} from './harvest.mjs'
import {pick,rnd,reseed,palette} from './pixels.mjs'

const ink=0x342333,wood=0x71322c,sun=0xf5b455,light=0xffe6a1,oak=0xab5c2e
const ash=palette('462837 603636 844337 b66a3c d28141 ffb760 f6d384')
const slate=palette('272231 342939 534856 7d7277 a5958e d3c6b6 fff4de')
export function harvestTools(s,{post,tub,board,cow}){
  s.frame(24)
  for(const z of [-3,-4,-10]){
    s.ellipse(0,z,12,4,ink);s.ellipse(0,z,10,3,z===-10?sun:oak)
    if(z===-4)post(-3,-3,6,9)
  }
  s.ellipse(0,-11,6,2,oak);s.dot(-3,-11,light)
  s.frame(25)
  for(const x of [-4,3])post(x,2,3,7)
  s.ellipse(0,-5,7,3,ink);s.ellipse(0,-5,6,2,sun)
  s.frame(26)
  tub(0,-1,6,7,slate);s.ellipse(0,-8,4,1,0xfef5d6)
  s.line(-6,-8,0,-12,ink);s.line(0,-12,6,-8,ink)
  s.frame(27)
  tub(0,0,13,12,ash)
  s.ellipse(0,-12,10,3,0xf4cb81);s.ellipse(1,-12,9,2,0xffffc9)
  s.line(-9,-12,-4,-11,0xf6eaae)
  for(let i=0;i<5;i++)s.dot(-8+i*4,-11-i%2*2,0xd99029)
  s.frame(28)
  round(s,0,-2,8)
  s.frame(29)
  for(const [x,y] of [[-8,-2],[3,-5],[-4,-7],[9,-1],[0,-1],[-3,-2]])apple(s,x,y)
  s.frame(30)
  tub(0,-1,11,8,ash)
  for(let i=0;i<4;i++)s.line(-7+i*5,-1,-9+i*6,-7,sun)
  s.frame(31)
  for(let x of [-6,6]){
    for(let i=-1;i<2;i++)s.line(x+i,0,x+i+8,-35,[ink,sun,wood][i+1])
  }
  for(let i=0;i<6;i++)for(let j=0;j<3;j++)
    s.line(-5+i*1.4,-3-i*6-j,7+i*1.4,-3-i*6-j,[ink,oak,sun][j])
  for(let f=0;f<8;f++){
    s.frame(32+f)
    vessel(s,0,0,f,false,f*.82)
    s.frame(40+f)
    // Slotted basket, threaded shaft, strainers and runnel.
    for(const x of [-14,10])post(x,2,5,36)
    board(-18,-6,32);board(-18,-35,32)
    tub(0,-5,12,11,ash)
    for(let i=-10;i<11;i+=4){
      const offset=Math.round((1-(i/10)**2)*3)
      s.line(i,-17+offset,i+2,-7+offset,ink)
      s.line(i+1,-16+offset,i+3,-8+offset,sun)
    }
    for(const h of [-14,-8])s.line(-10,h,10,h,wood)
    if(f<5)for(let i=0;i<5;i++)apple(s,i*4-8,-16-i%2*3)
    const z=-24+f
    s.rect(-3,-41,7,42+z,ink);s.rect(-2,-41,5,41+z,oak)
    for(let i=0;i<41+z;i+=3)s.line(-2,-39+i,2,-40+i,sun)
    s.ellipse(0,-41,6,3,ink);s.ellipse(0,-42,5,2,sun)
    board(-15,-35,23)
    s.ellipse(0,z+2,11,3,ink);s.ellipse(0,z,11,3,ink);s.ellipse(0,z,10,2,sun)
    s.rect(-3,z-3,7,4,wood);s.line(-2,z-3,-2,z,light)
    s.line(6,-8,24,-10,ink);s.line(6,-7,24,-9,sun);s.line(6,-6,24,-8,wood)
  }
  s.frame(48)
  // Low stone hearth with a shallow enamel pan.
  for(let i=0;i<5;i++){
    s.rect(-14+i*6,-9,6,9,ink)
    s.rect(-13+i*6,-8,5,7,slate[i%3+2])
    s.line(-13+i*6,-7,-13+i*6,-3,slate[4])
  }
  s.ellipse(0,-3,7,5,ink);s.ellipse(0,-2,5,3,0x972d24)
  s.line(-4,-2,3,-2,0xf55c29);s.line(-2,-2,1,-2,sun)
  tub(0,-7,15,10,slate)
  for(let x of [-15,15]){
    s.ellipse(x,-15,4,3,ink);s.ellipse(x,-15,3,2,sun);s.ellipse(x,-15,2,1,ink)
  }
  s.ellipse(0,-17,12,4,0xc05822)
  s.ellipse(-1,-17,10,3,0xf78e21)
  for(let i=0;i<8;i++){
    const u=i*2-8
    s.rect(u,-19+(i%3)*1.5,2,2,[0xffd26e,0x69932c,0xfbe9ad][i%3])
  }
  s.frame(49);vessel(s,0,0,7,true)
  s.frame(50)
  s.ellipse(0,-4,9,5,ink);s.ellipse(0,-5,9,4,0xebcf93);s.ellipse(0,-5,7,3,0xf48127)
  for(let i=0;i<6;i++)s.ellipse(i*2-5,-6-i%2,1,1,[0x658237,light,0xff5322][i%3])
  s.frame(51)
  for(let i=0;i<2;i++){
    const x=-8+i*7,y=1-i*3
    s.poly([[x,y-6],[x+10,y-9],[x+14,y-7],[x+14,y-2],[x+3,y+1],[x,y]],0xa73827,ink)
    s.poly([[x,y-6],[x+10,y-9],[x+14,y-7],[x+3,y-4]],0xf27238)
    s.line(x+3,y-4,x+14,y-7,0xfcb968)
  }
  s.frame(52)
  reseed(91)
  for(let y=0;y<13;y++){
    for(let i=y-12;i<=12-y;i++){
      s.dot(i,-y,pick(i<=0?[0xfff6d5,0xffffef,0xe4f7f1]:[0xc4dada,0x8db1c1,0xa2c3cf]))
      s.dot(13-y,-y,slate[4])
    }
  }
  s.frame(53)
  for(let i=0;i<22;i++){
    const x=rnd(-9,8),y=rnd(-4,0)-Math.round((10-Math.abs(x))*.5)
    s.ellipse(x,y,3,2,0x6a2c2d);s.ellipse(x,y-1,2,1,pick([0xe55c32,0xc44926,0xcc5835]))
    s.dot(x-1,y-2,0xffab5c)
  }
  s.frame(54);apple(s,0,0)
  s.frame(55)
  s.ellipse(0,0,9,3,ink);s.ellipse(0,-1,8,2,wood)
  s.line(-7,-2,6,-3,sun);s.line(-6,-1,1,-1,0xeab432)
  for(let f=0;f<8;f++){
    s.frame(56+f)
    cow(f,true)
  }
}
