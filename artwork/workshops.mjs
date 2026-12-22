import {reseed,palette} from './pixels.mjs'
import {quarter} from './market-quarter.mjs'

export function workshops({s,turf,bush,flag,trim,ink,light,smoke,window,heritage=0}){
  const brass=palette('562735 832f2c 9b4524 be6526 db8a2e fab834 ffe369')
  const timber=palette('352333 603334 7d4030 964b32 b96636 da8741 efb45f')
  const start=(n,r=47)=>{s.frame(n);reseed(n*299);turf(r)}
  // An old cache on the far shore. Its villages are in village.mjs.
  start(38,28)
  for(let i=0;i<4;i++)bush(-21+i*11,-5,9,i%2===0)
  s.ellipse(1,1,17,8,ink)
  s.rect(-16,-11,32,17,ink);s.rect(-15,-11,30,15,timber[3])
  for(let y=-10;y<5;y+=4)s.line(-15,y,15,y,timber[2])
  s.ellipse(0,-11,16,8,ink);s.ellipse(0,-11,15,7,timber[5]);s.rect(-15,-13,30,6,timber[4])
  for(let x of [-11,9]){s.rect(x,-17,3,21,brass[3]);s.line(x,-17,x,3,light)}
  s.line(-15,-6,15,-6,brass[6]);s.rect(-3,-8,7,7,ink);s.rect(-2,-7,5,6,brass[5]);s.rect(0,-6,1,3,ink)
  bush(-19,3,8);bush(14,7,7)
  quarter(s,heritage,turf,window,smoke,flag)
}
