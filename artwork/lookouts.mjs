import {chamber} from './bells.mjs'
import {palette,tint} from './pixels.mjs'

const ink=0x291e2b
const brass=palette('542832 75382c a95a30 cd7933 e8ac37 ffdb75 fffaad')
const oak=palette('321f2a 45202c 773734 a05030 bd7133 eda350 ffdf8d')
const slates=palette('212234 292c45 3c4864 4b6884 6185a1 86aabb abd2d1')
const flame=palette('543040 a74130 df6433 ff982f ffd047 fff798 fffff0')
const glazing=palette('212238 223444 21435a 286076 529098 91c9bc f7e49e')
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

export function face(u,r,shape){
  return half(.41*r*depth(u/r,shape))
}

export function moulding(s,x,y,r,shape,tone,profile){
  for(let i=-r;i<=r;i+=.5){
    const j=y+face(i,r,shape)
    const sun=sunlight(i/r,shape)
    for(let k=0;k<profile.length;k++){
      const n=profile[k]
      const c=n===null||abs(i)>=r?ink:tone[clip(n+sun-4)]
      s.speck(x+i,j-k*.5,c)
    }
  }
}

export function pier(s,{x,y,r,h,top,shape,stone,bands,wood=false}){
  // Fill the vertical seams under the slight taper. Offset the vertical
  // joints every course and the short shadow below each projecting stone.
  const previous=[]
  for(let k=0;k<=h*2;k++){
    const z=k/2
    const radius=half(r-(r-top)*z/h)
    const row=floor(z/4.5)
    const colors=bands&&floor((z+2)/16)%2?bands:stone
    for(let t=-radius;t<=radius;t+=.5){
      const u=t/radius
      const v=y+face(t,radius,shape)-z
      const a=round((t+r)*2)
      const meridian=round(Math.asin(u)*r*2)+row%2*9
      const seam=(meridian+512)%17
      const cracks=(k%9===0||seam===0)
      const edge=abs(t)===radius
      const noise=sin(row*41+floor(meridian/17)*44)*11+sin(t*.72+z*2.7)*3
      let level=sunlight(u,shape)
      if(!wood){
        if(cracks)level-=1.46
        else if(k%9===8||seam===1)level+=1
        else if(k%9===1)level-=.6
        if(t===0&&shape!==0)level-=1
        if(t===-.5&&shape!==0)level+=1
        if(z<4||z>h-6)level-=1
      }else{
        const o=(round(2*r*Math.asin(u))+1024)%9
        level+=o===0?-2:o===1?1.12:o===8?-1:0
      }
      const c=edge||k===0?ink:tint(colors[clip(level)],noise)
      const last=previous[a]??v
      s.stroke(x+t,min(last-.5,v),x+t,v,c)
      if(last-v>1)s.stroke(x+t,last-.5,x+t,v,c)
      previous[a]=v
    }
  }
}

function lance(s,x,foot,bright,tone,window){
  x=round(x);foot=round(foot)
  s.ellipse(x,foot-8,3,3,tone[1]);s.rect(x-3,foot-8,6,9,tone[1])
  s.ellipse(x,foot-8,2,2,ink);s.rect(x-2,foot-8,4,8,ink)
  s.illuminated(()=>{
    s.rect(x-1,foot-8,2,7,0xd66a33)
    s.stroke(x-.5,foot-8.5,x-.5,foot-2,0xffcb5b)
    s.stroke(x,foot-7.5,x,foot-2,0xffed91)
  })
  s.stroke(x-2.5,foot-8,x-2.5,foot,bright?tone[5]:tone[3])
  s.stroke(x-2,foot-9.5,x,foot-11,tone[5])
  s.stroke(x+2,foot-9,x,foot-10.5,tone[2])
  s.stroke(x-2,foot-5,x+2,foot-5,0x542738)
  s.line(x-3,foot,x+3,foot,tone[1])
  s.stroke(x-3,foot-.5,x+3,foot-.5,tone[5])
  window(x,foot-4)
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

export function parapet(s,x,y,r,shape,tone,banner){
  s.exposed=true
  for(let j=-r;j<=r;j+=.5){
    const a=face(j,r,shape)
    s.stroke(x+j,y-a-1,x+j,y+a,tone[4])
    s.stroke(x+j,y+a,x+j,y+a+3,tone[2])
    s.speck(x+j,y-a-1,ink)
  }
  for(let row of [-1,1])for(let i=-r+2;i<r;i+=6){
    const u=x+i, base=y+row*face(i,r,shape)
    s.poly([[u-2.5,base],[u-1.5,base-8],[u+1,base-8],[u+2.5,base]],tone[i<0?4:3],tone[1])
    s.stroke(u-2,base-1,u-1.5,base-7,tone[5])
    s.stroke(u-2,base-8,u+1,base-8,brass[6])
    s.speck(u,base-5,banner[3])
    s.speck(u+.5,base-4,brass[5])
  }
  s.exposed=false
  moulding(s,x,y+5,r+.5,shape,banner,[null,2,4,5,1,6])
}

function lanternRoom(s,{x,y,r,shape,tone,band,beacon,window}){
  const glass=beacon?flame:glazing
  const panes=2*round(r/5)
  for(let i=0;i<panes;i++){
    const a=-r+i*2*r/panes,b=-r+(i+1)*2*r/panes
    const mx=half((a+b)*.5)
    const high=y-15+face(mx,r,shape)*.43
    const low=y+face(mx,r,shape)
    for(let k=half(a);k<=b;k+=.5){
      const dr=face(k,r,shape)
      const u=half(y-15+dr*.43),v=half(y+dr)
      const near=k<a+.9||k>b-.75
      if(near){
        s.stroke(x+k,u-1,x+k,v+1,tone[k>a?1:4])
        continue
      }
      s.illuminated(()=>{
        for(let z=0;z<=v-u;z+=.5){
          const beam=beacon?2.45*sin(z*.21):1
          let c=glass[clip(2.15+beam+cos(k*.41)*.8+(k<mx?.5:-.3))]
          if(k-a<=1.5)c=glass[5]
          if(abs(u+z-low+4)<.26)c=glass[4]
          if(!beacon&&abs(z+(k-mx)*1.5-6)<.7)c=glass[5]
          s.speck(x+k,u+z,c)
        }
      })
    }
    s.stroke(x+half(a),y-15,x+half(a),y+face(a,r,shape),tone[i<panes/2?5:3])
    s.stroke(x+a,high+3,x+b,high+3,oak[1])
    window(x+mx,round((high+low)*.5))
  }
  moulding(s,x,y+3,r+1,shape,band,[null,2,3,5,6,2,1,5,3])
  moulding(s,x,y+4.5,r-.5,shape,oak,[null,2,3,1])
  for(let i=0;i<=panes;i++){
    const t=-r+i*2*r/panes
    const base=y+5+face(t,r,shape)
    s.stroke(x+t,base-.5,x+t*.75,base+3,oak[1])
    s.stroke(x+t-.5,base-.5,x+t*.75-.5,base+3,oak[4])
    s.speck(x+t,base-2,brass[5])
  }
}

export function lookout({s,x,y,r,h,heritage,tone,trim,roof,beacon,hall,red,jade,lantern,window}){
  const sahel=heritage===1,north=heritage===2,east=heritage===3
  const top=round(r*(sahel?.72:north?.74:.82))
  const v=y-h
  const shape=sahel?4:north?0:8
  const color=north?slates:tone
  pier(s,{x,y,r,h,top,shape,stone:color,bands:beacon&&heritage!==1&&heritage!==3?red:null})
  const level=sahel?17:21
  for(let z=3;z<h-9;z+=level){
    const rad=half(r+(top-r)*z/h)
    moulding(s,x,y-z,rad+1,shape,trim,[null,1,4,3,5,6,2])
    if(z+16<h)for(const d of [-1,1]){
      const u=round(d*rad*.47)
      lance(s,x+u,y-z-6+face(u,rad,shape),d<0,color,window)
    }
    if(east&&z>=21&&z<h-14)spire(s,x,y-z-2,rad+4,10,jade,8,'sweep')
  }
  if(sahel){
    for(const d of [-1,0,1]){
      const u=x+d*(r-2),t=x+d*(top-2),base=y+face(d*(r-2),r,shape)
      const left=d===1?2:4
      s.poly([[u-2.5,base],[t-1,v-1],[t+1,v],[u+3,base]],tone[left],tone[1])
      s.stroke(u-2,base-1,t-1,v,tone[6])
      for(let z=6;z<h;z+=8){
        const px=u+(t-u)*z/h,py=base-z
        s.rect(px-2,py-2,4,2,ink)
        s.stroke(px-1.5,py-2,px+.5,py-2,oak[5])
      }
    }
  }else if(north){
    for(let d of [-1,1]){
      const t=x+d*(top*.95)
      s.line(t-1,v+1,t-3*d,v+12,oak[1])
      s.stroke(t-.5,v+1,t-3*d,v+11,oak[5])
    }
  }
  const radius=top+3
  lanternRoom(s,{x,y:v,r:radius,shape,tone:north?oak:tone,band:trim,beacon,window})
  if(hall)chamber(s,x,v-6,oak)
  if(sahel){
    parapet(s,x,v-18,radius+2,4,tone,trim)
  }else{
    const cover=east?jade:beacon?red:north?roof:jade
    spire(s,x,v-15,radius+(east?6:3),north?18:16,cover,shape,north?'shake':east?'sweep':'tiles')
    if(east)for(const d of [-1,1])lantern(x+d*(radius-1),v-4,true)
  }
}
