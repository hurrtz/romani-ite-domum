import {at,ink,wood,oak,sun,light,iron,steel,silver,shine,round,sin,cos} from './yard.mjs'

const fire=[0x982837,0xf64e19,0xff8622,0xffcc37,0xffffa7]

// A firebox, fuel door and a stone hearth for either food or metal.
export function hearth(s,x,y,t){
  at(s,x,y,()=>s.fine(()=>{
    s.ellipse(2,1,39,7,0x211c33,128)
    const w=30
    s.rect(-w,-48,2*w+1,48,ink);s.ellipse(0,-46,w,22,ink)
    for(let i=0;i<10;i++){
      const span=i<7?w-1:round(Math.sqrt(1-((i-6)*.31)**2)*(w-1))
      const top=-6-i*6
      for(let u=-span;u<=span;u++){
        const j=(u+40+(i%2)*7)%14
        s.line(u,top,u,top+4,j<1?wood:u<-16?0xd37444:u<7?0xaa4631:0x732f31)
        if(j>0)s.dot(u,top,u<-15?light:u<13?sun:oak)
        if(j===4)s.dot(u,top+3,u<10?oak:wood)
      }
    }
    s.ellipse(0,-44,23,17,wood);s.ellipse(0,-44,21,15,ink)
    s.rect(-21,-44,43,14,ink);s.rect(-25,-33,51,5,ink)
    s.ellipse(0,-43,18,14,0x221726);s.rect(-18,-43,37,11,0x221726)
    for(let i=-16;i<=16;i+=4){
      const h=round(-43-Math.sqrt(1-(i/19)**2)*14)
      s.dot(i,h-1,oak);s.dot(i-1,h-2,sun)
    }
    if(t>=0)for(let i=-17;i<=17;i++){
      const v=.75+.21*cos(i*.75+t*91)+.12*sin(i*1.68-t*68)
      const reach=round((19-Math.abs(i))*v)
      for(let j=0;j<reach;j++){
        const k=round(i+j*.19*sin(.35*j+t*68+i*.1))
        s.dot(k,-34-j,fire[round(Math.min(4,4*(1-j/reach)))])
      }
      if(i%4===0){
        const lift=(t*4+.83*i+19)%1
        s.dot(i+sin(t*84+i),-34-lift*19,lift<.4?shine:sun)
      }
    }
    s.rect(-32,-32,65,6,ink);s.rect(-31,-31,63,4,iron)
    s.line(-29,-31,21,-31,silver);s.line(-29,-30,29,-30,steel)
    s.rect(-21,-20,43,15,ink);s.rect(-19,-18,39,11,0x20182c)
    for(let i=-16;i<=16;i+=4){
      if(t>=0)s.rect(i,-15,3,7,fire[1+round(.6+.58*sin(i*15+t*59))])
      s.line(i+3,-18,i+3,-7,steel)
      s.dot(i+1,-6,light)
    }
    for(const z of [-29,29]){
      s.rect(z-1,-31,3,4,ink);s.dot(z,-30,silver)
    }
  }))
}
