import {rnd} from './pixels.mjs'

// A little snow on what lies there, as a picture of its own that the game lays over it: along the upper edges, in
// patches on what is flat, and a drift here and there along the lower edge.
const SNOW=[0xcfdde9,0xe4edf3,0xf8fbfd]
export function snowed(s,draw){
  draw()
  const {w,h,stride,data}=s,row=y=>(s.y+y)*stride+1+s.x*4
  const solid=new Uint8Array(w*h),dark=new Uint8Array(w*h)
  for(let y=0;y<h;y++)for(let x=0;x<w;x++){
    const o=row(y)+x*4
    solid[y*w+x]=data[o+3]===255?1:0
    dark[y*w+x]=data[o]+data[o+1]+data[o+2]<190?1:0
  }
  for(let y=0;y<h;y++)data.fill(0,row(y),row(y)+w*4)
  const grid=Array.from({length:40*30},()=>rnd(0,100)/100)
  const noise=(x,y)=>{
    const u=x/6,v=y/4,i=Math.floor(u),j=Math.floor(v),a=u-i,b=v-j,at=(p,q)=>grid[(j+q)*40+i+p]
    return (at(0,0)*(1-a)+at(1,0)*a)*(1-b)+(at(0,1)*(1-a)+at(1,1)*a)*b
  }
  const own=s.pivot
  s.pivot=[0,0]
  for(let y=1;y<h-1;y++)for(let x=1;x<w-1;x++){
    const k=y*w+x
    if(!solid[k])continue
    const n=noise(x,y)
    let top=1
    while(top<4&&solid[k-top*w])top++
    if(n>.4&&top<=1+2.6*(n-.4)/.4&&top<4)s.dot(x,y,SNOW[top===1?2:1])
    else if(n>.55&&!solid[k+w])s.dot(x,y,SNOW[0])
    else if(n>.74&&!dark[k])s.dot(x,y,SNOW[n>.8?2:1])
  }
  s.pivot=own
}
