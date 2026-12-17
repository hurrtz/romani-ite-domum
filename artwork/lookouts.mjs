import {palette,tint} from './pixels.mjs'

const ink=0x291e2b
const brass=palette('542832 75382c a95a30 cd7933 e8ac37 ffdb75 fffaad')
const oak=palette('321f2a 45202c 773734 a05030 bd7133 eda350 ffdf8d')
const {sqrt,abs,round,floor,min,max,sin,cos}=Math
const clip=i=>min(6,max(0,round(i)))
const half=i=>round(i*2)/2

// Four-sided, eight-sided and round sections seen from above.
function depth(u,shape){
  const n=abs(u)
  if(shape===4)return 1-n
  if(shape===8)return min(1-n*.414,2.414*(1-n))
  return sqrt(max(0,1-n*n))
}

function sunlight(u,shape){
  if(shape===4)return u<0?4.7:2.6
  if(shape===8)return u<-.707?4:u<0?5:u<.707?3.1:2.0
  return 3.27-1.42*u+cos(u*3.1+.92)
}

function face(u,r,shape){
  return half(.41*r*depth(u/r,shape))
}

// Round tiled roofs and the curved eaves of the glazed roofs share one
// set of ridges. Each course narrows towards the copper finial.
export function spire(s,x,y,r,h,tone,shape=0,style='tiles'){
  s.exposed=true
  const raised=style==='sweep'
  for(let i=-r;i<=r;i+=.5){
    const u=i/r,n=abs(u)
    const lift=raised?6*n**4:0
    const peak=y-h*(raised?(1-n)**1.68:1-n)-lift
    const foot=y+face(i,r,shape)-lift
    const a=half(peak),b=half(foot)
    for(let j=b;j>=a;j-=.5){
      const row=floor((b-j)/3.2)
      const rel=(j-y+h+lift)/h
      const tangent=round(abs(i)*2/max(.1,rel))
      const seam=(tangent+(style==='shake'?row%2*4:0))%9
      const edge=round((b-j)*2)%6
      const sun=sunlight(u,shape)
      let k=sun
      if(seam===0)k-=1.3
      if(seam===1)k+=.65
      if(edge===1)k-=.8
      if(!edge)k+=.8
      let color=tint(tone[clip(k)],sin(row*17+floor(tangent/9)*24)*8)
      if(j===a||j===b)color=ink
      else if(j===b-.5)color=sun>3?brass[6]:brass[4]
      else if(j===b-1)color=oak[2]
      else if(j===a+.5)color=tone[clip(sun+1)]
      s.speck(x+i,j,color)
    }
    const eave=y+face(i,r,shape)-lift
    s.stroke(x+i,eave+.5,x+i,eave+1.5,oak[u<0?2:1])
    s.speck(x+i,eave+1.5,ink)
  }
  for(const d of [-1,0,1]){
    let previous=[x,y-h]
    for(let j=1;j<=32;j++){
      const a=j/32
      const u=d*.71*a
      const end=[x+u*r,y-h*(raised?(1-a)**1.6:1-a)+a*face(.71*r*abs(d),r,shape)]
      s.stroke(...previous,...end,tone[d>0?4:6])
      s.stroke(previous[0]+.5,previous[1],end[0]+.5,end[1],tone[2])
      previous=end
    }
  }
  if(raised)for(const d of [-1,1]){
    s.line(x+d*(r-1),y-6,x+d*(r+3),y-10,ink)
    s.stroke(x+d*(r-1),y-6,x+d*(r+3),y-10,brass[5])
    s.ellipse(x+d*(r+3),y-10,.5,1,brass[6])
  }
  s.exposed=false
  s.ellipse(x,y-h,2,2,ink);s.ellipse(x,y-h,1.5,1.5,brass[3])
  s.ellipse(x-.5,y-h-.5,.5,.5,brass[5]);s.speck(x-1,y-h-1,brass[6])
}
