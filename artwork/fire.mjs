import {round,sin,cos,tau,mix} from './yard.mjs'

// A few tongues above the actual bed of coals. The source centre
// may be on a half pixel in the village's coordinate system.
export const hot=[0xab3030,0xff6820,0xffbc2c,0xffff8c]
export function blend(c,d,t){
  const channel=i=>round(mix(c>>i&255,d>>i&255,t))
  return channel(16)*65536+channel(8)*256+channel(0)
}

export function coals(s,[x,y],t,power=1,r=7){
  s.fine(()=>{
    const a=round(2*x),b=round(2*y),q=t*tau*13
    s.ellipse(a,b,r+2,r,hot[1],round(55+85*power))
    s.ellipse(a,b+1,r-1,round(.58*r),hot[0])
    for(let i=1-r;i<r;i++){
      const high=(1-Math.abs(i)/r)*(.64+.36*sin(q+i*.83)+.23*cos(i*2-3*q))
      const reach=2+round(r*power*high)
      s.line(a+i,b+2,a+i,b+2-reach,hot[1])
      s.line(a+i,b+2,a+i,b+2-round(reach*.56),hot[2])
      if((i+round(70*t))%4)s.dot(a+i,b+1,hot[3])
    }
  })
}
