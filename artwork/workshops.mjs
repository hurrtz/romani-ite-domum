import {reseed,palette} from './pixels.mjs'
import {quarter} from './market-quarter.mjs'

export function workshops({s,turf,bush,barrel,fence,flag,house,trim,ink,light,straw,smoke,window,heritage=0}){
  const brass=palette('562735 832f2c 9b4524 be6526 db8a2e fab834 ffe369')
  const timber=palette('352333 603334 7d4030 964b32 b96636 da8741 efb45f')
  const banner=trim
  const start=(n,r=47)=>{s.frame(n);reseed(n*299);turf(r)}
  // An old cache and a small meeting hall on the far shore.
  start(38,28)
  for(let i=0;i<4;i++)bush(-21+i*11,-5,9,i%2===0)
  s.ellipse(1,1,17,8,ink)
  s.rect(-16,-11,32,17,ink);s.rect(-15,-11,30,15,timber[3])
  for(let y=-10;y<5;y+=4)s.line(-15,y,15,y,timber[2])
  s.ellipse(0,-11,16,8,ink);s.ellipse(0,-11,15,7,timber[5]);s.rect(-15,-13,30,6,timber[4])
  for(let x of [-11,9]){s.rect(x,-17,3,21,brass[3]);s.line(x,-17,x,3,light)}
  s.line(-15,-6,15,-6,brass[6]);s.rect(-3,-8,7,7,ink);s.rect(-2,-7,5,6,brass[5]);s.rect(0,-6,1,3,ink)
  bush(-19,3,8);bush(14,7,7)
  start(39,53)
  house({x:8,y:-6,a:18,b:23,h:32,pitch:25,roof:banner,loft:true,smoke:true})
  house({x:-22,y:2,a:14,b:14,h:18,pitch:16,roof:straw})
  fence(2,22,5,-1);bush(32,8,10,true);barrel(-30,12);flag(6,-78,banner)

  quarter(s,heritage,turf,window,smoke,flag)
}
