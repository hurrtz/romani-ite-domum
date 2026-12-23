import {local} from './elevation.mjs'

// Roman walls carry a small clay oil lamp on an iron hook instead of a
// framed lantern. It hangs beside the door at the height of a hand.
// Only fronts without a lit window need one (2026-12-23).
const ink=0x34222e,iron=0x5d5560,clay=0xb9653a,shade=0x7e3c2b,glaze=0xe39a5c
export function lucerna(s,home,window,side=-1){
  const [u,v,w,h,d]=home.door
  const offset=w+3.5
  let [x,y]=local(home,[u,v])
  x=Math.round(x+offset*side)
  y=Math.round(y-d*offset*side-Math.min(h*.78,17))
  const dot=(a,b,c)=>s.speck(x+a/2,y+b/2,c)
  const bar=(a,b,n,c)=>{for(let i=0;i<n;i++)dot(a+i,b,c)}
  for(let i=-8;i<0;i++){dot(0,i,iron);dot(-1,i,ink)}
  bar(-3,-9,4,ink);bar(-3,-8,2,iron)
  bar(-3,-1,7,ink);bar(-4,0,9,ink);bar(-4,1,9,ink);bar(-3,2,7,ink)
  bar(-2,0,5,glaze);bar(-3,1,6,clay);bar(-2,2,4,shade)
  dot(3,0,clay)
  s.illuminated(()=>{
    dot(4,-1,0xff9634);dot(4,-2,0xffde60);dot(4,-3,0xfffeca);dot(4,-4,0xff9634)
    dot(3,-2,0xff9634);dot(5,-2,0xff9634)
  })
  window(x+2,y-1)
}
