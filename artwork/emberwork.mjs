import {woods} from './timber-frame.mjs'
import {tint} from './pixels.mjs'
import {wearer} from './identity.mjs'
import {actor,at,ease,mix,clamp} from './yard.mjs'

// What the trades of the fire share: a masonry hearth of their own, glowing
// metal, sparks, smoke and steam. Until 2026-12-23 the fires of these yards
// hung in the air: they were placed on the hearth of the building, but a yard
// is drawn at five eighths. Lengths are fine pixels, two to a world unit.
const {round,sin,cos,floor,max,min,PI,hypot}=Math
export const noise=(a,b=0)=>{const n=sin(a*127.1+b*311.7)*43758.5453;return n-floor(n)}
const INK=0x241a22

// A translucent dot over whatever is drawn already. Stage.dot would replace
// the pixel and leave a hole in the person behind a cloud of steam.
export function over(s,x,y,c,a){
  const u=round(x)*s.flip+s.pivot[0],v=round(y)+s.pivot[1]
  if(u<0||v<0||u>=s.w||v>=s.h||a<=0)return
  const p=(s.y+v)*s.stride+1+(s.x+u)*4,d=s.data,k=min(255,a)/255,b=d[p+3]/255*(1-k),sum=k+b
  for(let i=0;i<3;i++)d[p+i]=round(((c>>(16-8*i)&255)*k+d[p+i]*b)/sum)
  d[p+3]=round(255*sum)
}

const RAMP=[[0,0x3a3440],[.18,0x4b3238],[.34,0x8c2c22],[.5,0xd6431b],[.66,0xfb7a1e],[.82,0xffc23c],[1,0xfff2b4]]
export function heat(t){
  t=clamp(t)
  let i=1;while(RAMP[i][0]<t)i++
  const [a,c]=RAMP[i-1],[b,d]=RAMP[i],u=(t-a)/(b-a)
  const part=n=>round(mix(c>>n&255,d>>n&255,u))
  return part(16)*65536+part(8)*256+part(0)
}
// The same piece hot or cold: `cold` is its colour when it has cooled.
export function glowing(cold,t,shade=0){
  if(t<=.02)return tint(cold,shade)
  const h=heat(t),u=clamp(t*3.2),part=n=>round(mix(cold>>n&255,h>>n&255,u))
  return tint(part(16)*65536+part(8)*256+part(0),shade*(1-.5*t))
}

// Sparks leave the place of a blow, fly in an arc and go dark on the way.
// `age` counts pictures since the blow. Nothing hangs on the hammer.
export function sparks(s,[x,y],age,count=16,seed=0,force=1,ground=0){
  if(age<0||age>8)return
  s.fine(()=>{
    for(let i=0;i<count;i++){
      const life=2.5+5*noise(i,seed+3)
      if(age>life)continue
      const side=noise(i,seed)<.5?-1:1,lift=noise(i,seed+1)
      const vx=side*(2.2+5.4*noise(i,seed+2))*force,vy=-(1.2+5.2*lift*lift)*force
      const at=t=>[2*x+vx*t*(1-.045*t),2*y+vy*t+.62*t*t]
      const [a,b]=at(age),[c,d]=at(max(0,age-.55))
      if(b>2*ground)continue
      const h=1-.62*age/life
      if(age<2.2)s.line(c,d,a,b,heat(h-.12))
      s.dot(a,b,heat(h+.08))
      if(i%4===0&&age<3)s.dot(a+1,b,heat(h))
    }
  })
}

// Clouds are born at one place, grow, drift and thin out. from and to say
// during which pictures the place gives off steam or smoke.
export function cloud(s,f,{x,y,from,to,every=1.5,life=14,rise=30,drift=6,size=6,color=0xe9eef0,alpha=120,seed=0,spread=4,low=0}){
  s.fine(()=>{
    for(let e=0,b=from;b<=to;b+=every,e++){
      const age=(f-b)/life
      if(age<=0||age>=1)continue
      const n=noise(e,seed),slow=1-(1-age)**1.6
      const u=2*x+(n-.5)*2*spread+drift*age+3*sin(age*5+7*n)*age
      const v=2*y-rise*slow*(.75+.5*noise(e,seed+1))
      const r=size*(.35+.85*slow)*(.7+.6*noise(e,seed+2)),a=alpha*(1-age)**1.3*min(1,age*6)
      for(let j=-floor(r);j<=r;j++)for(let i=-floor(r);i<=r;i++){
        const q=hypot(i,j*1.15)/r
        if(q>1||low&&v+j>2*low)continue
        over(s,u+i,v+j,j<-r*.25?tint(color,10):j>r*.35?tint(color,-16):color,a*(1-q*q*.8))
      }
    }
  })
}

// Light of a fire on what stands before it: it colours only what is there.
export function warm(s,x,y,r,power){
  s.fine(()=>{
    for(let j=-r;j<=r;j++)for(let i=-r;i<=r;i++){
      const q=hypot(i,j)/r,u=round(2*x+i)*s.flip+s.pivot[0],v=round(2*y+j)+s.pivot[1]
      if(q>=1||u<0||v<0||u>=s.w||v>=s.h)continue
      if(s.data[(s.y+v)*s.stride+4+(s.x+u)*4]===255)over(s,2*x+i,2*y+j,0xff8a2a,105*power*(1-q)*(1-q))
    }
  })
}

// Tongues of fire that sway and lick, one turn in sixteen pictures.
export function flames(s,x,y,w,h,f,seed=0){
  s.fine(()=>{
    const q=2*PI*f/16,count=max(3,round(w/3))
    const tongue=(k,wide,scale,c)=>{
      const u=(k+.5)/count*2-1,base=2*x+u*w*.8
      const high=h*scale*(1-.55*u*u)*(.62+.24*sin(q*2+k*2.4+seed)+.2*sin(q*5+k*4.1))
      for(let j=0;j<high;j++){
        const t=j/high,half=wide*(1-t)**.8*(t<.15?.8:1)
        const mid=base+1.6*sin(q*3-j*.42+k*1.7+seed)*t*1.6
        for(let i=-round(half);i<=round(half);i++)s.dot(mid+i,2*y-j,c(t))
      }
    }
    for(let k=0;k<count;k++)tongue(k,2.6,1,t=>t>.62?0xe2431c:0xf96a1c)
    for(let k=0;k<count;k++)tongue(k,1.7,.72,t=>t>.55?0xff9a26:0xffb832)
    for(let k=0;k<count;k++)tongue(k,.7,.42,()=>0xfff0a0)
  })
}

// A bed of charcoal: dark lumps, glowing seams. The blast makes it bright.
export function embers(s,x,y,rx,ry,power,f){
  s.fine(()=>{
    s.ellipse(2*x,2*y,rx,ry,heat(.18+.55*power))
    for(let i=0;i<rx*ry*.62;i++){
      const a=noise(i,1)*2*PI,d=Math.sqrt(noise(i,2)),u=round(2*x+cos(a)*d*(rx-1)),v=round(2*y+sin(a)*d*(ry-.5))
      const near=1-d,flick=.09*sin(2*PI*f/16*(1+i%3)+i*2.1)
      const t=power*(.45+.6*near)+flick*power-.28*noise(i,5)
      const c=t<.2?[0x2c2630,0x4d4653]:[heat(t-.1),heat(t+.16)]
      s.line(u,v,u+1+i%2,v,c[0]);s.dot(u,v-1,c[1])
    }
  })
}

// Every people builds with what it has: Roman tile, sun-dried brick, dry
// field stones, grey brick, stones in clay.
const WALLS=[
  {joint:0x6b4437,face:[0x9b4732,0xb1573b,0xc06a48,0xa24b36],brick:9,course:5},
  {joint:0x7c5735,face:[0xb98650,0xc99860,0xd6a970,0xae7b48],brick:10,course:6},
  {joint:0x3a393c,face:[0x77756f,0x8d8a82,0xa09c91,0x68666a],brick:10,course:7,rough:true},
  {joint:0x9c9a90,face:[0x646b72,0x757d84,0x858c90,0x5b6168],brick:11,course:5},
  {joint:0x574836,face:[0x85786a,0x9a8b76,0xac9c84,0x776a5b],brick:11,course:7,rough:true}
]
export const wall=n=>WALLS[wearer(n)]
export function masonry(s,n,x,y,w,h,shade=0,skew=0){
  const {joint,face,brick,course,rough}=wall(n)
  for(let j=0;j<h;j++)for(let i=0;i<w;i++){
    const row=floor(j/course),v=j%course
    const wide=brick+(rough?round(5*noise(row,7)-2):0)
    const u=i+(row%2?floor(wide/2):0)+(rough?round(4*noise(row,3)):0),k=floor(u/wide),a=u%wide
    const c=face[floor(noise(k,row+n)*4)]
    const seam=v===course-1||a===wide-1||rough&&(a===0||a===wide-2)&&(v===0||v===course-2)
    const lit=v===0?16:v===course-2?-14:a===0?9:0
    s.dot(x+i,y+j+round(i*skew),tint(seam?joint:c,shade+(seam?0:lit)+round(7*noise(i,j)-3)))
  }
}

// The raised hearth of a smith. x,y is the middle of its foot; the fire lies
// at FIRE. Its top is as high as a table.
export const FIRE=[-2,-15]
export function hearth(s,n,x,y,power,f,{w=23,h=23,flame=1}={}){
  at(s,x,y,()=>{
    s.fine(()=>{
      const d=11,{joint,face}=wall(n)
      s.ellipse(0,1,w+7,6,0x211810,96)
      masonry(s,n,-w,-h,2*w+1,h+1)
      s.line(-w,-h,-w,0,INK);s.line(w+1,-h,w+1,0,INK);s.line(-w,1,w+1,1,INK)
      // The arch below, where the ash and the charcoal are.
      for(let i=-7;i<=7;i++){const t=round(10*Math.sqrt(1-(i/7.6)**2));s.line(i-4,-t,i-4,0,Math.abs(i)>5?tint(joint,-26):0x1b1418)}
      for(let i=-5;i<=5;i++)if(noise(i,4)>.35)s.dot(i-4,-round(2*noise(i,8)),0x4a4350)
      // The top with its rim, seen from the front.
      for(let j=0;j<=d;j++){
        const k=round(j*.7)
        s.line(-w-k,-h-j,w-k,-h-j,j===0?tint(face[2],22):j===d?INK:tint(face[1],j%4===3?-14:4))
        s.dot(-w-k,-h-j,INK);s.dot(w-k+1,-h-j,INK)
      }
      s.ellipse(-4,-h-6,w-7,5,tint(joint,-34));s.ellipse(-4,-h-6,w-8,4,0x1e171c)
    })
    embers(s,-2,-(h+7)/2,w-9,4,power,f)
    if(flame&&power>.2)flames(s,-2,-(h+6)/2,(w-10)*.75,(5+13*power)*flame,f)
  })
}

// Bellows of two boards and folded leather on a low stand. The spout points
// to the left, the handle is at the right end; open runs from 0 to 1.
export const HANDLE=open=>[13,-10-5.5*open]
export function bellows(s,n,x,y,open,flip=false){
  at(s,x,y,()=>s.fine(()=>{
    const p=woods(s.joinery??n),end=26,low=-15,top=low-4-round(11*open)
    s.ellipse(2,1,22,5,0x211810,90)
    for(const u of [-10,16]){s.rect(u,-12,5,14,p[0]);s.rect(u+1,-11,3,12,p[2]);s.line(u+1,-11,u+1,0,p[4])}
    s.rect(-10,-6,30,4,p[0]);s.line(-9,-5,18,-5,p[3]);s.line(-9,-4,18,-4,p[1])
    // The leather between the boards folds as they close.
    for(let u=-16;u<=20;u++){
      const t=(u+16)/36,a=round(mix(low-2,top,t))
      for(let v=a;v<=low;v++){
        const fold=((v-low)/max(1,(low-a)))*4
        const c=(fold-floor(fold))<.34?0x3a211c:t>.93?0x6d3b28:0x8c5034
        s.dot(u+(fold-floor(fold)<.34?-1:0),v,c)
      }
      s.dot(u,low+1,p[0])
    }
    const board=(a,b,c,d)=>{for(let j=-2;j<=2;j++)s.line(a,b+j,c,d+j,[p[0],p[4],p[3],p[1],p[0]][j+2])}
    board(-18,low+2,end-2,low+2)
    board(-18,low-3,end,top-1)
    // The spout is bound with iron and carries on into the wall of the hearth.
    for(let j=-2;j<=2;j++)s.line(-30,low+1+j,-17,low-1+j,[INK,0x8d8794,0x6a6371,0x4b4552,INK][j+2])
    s.line(-19,low-6,-19,low+4,INK);s.line(-18,low-5,-18,low+3,0x8d8794)
    s.rect(end-2,top-4,5,4,INK);s.line(end-1,top-3,end+1,top-3,p[4])
  }),flip)
}

// A slim bar between two points: ink on both sides, a lit and a dark half.
export function slim(s,a,b,c=0x8d8794,lit=tint(c,38),wide=0){
  s.fine(()=>{
    const [x,y]=a.map(v=>round(2*v)),[u,v]=b.map(q=>round(2*q))
    const dx=Math.abs(x-u)<Math.abs(y-v)?1:0,dy=1-dx
    for(let j=-1;j<=1+wide;j++)s.line(x+dx*j,y+dy*j,u+dx*j,v+dy*j,INK)
    for(let j=0;j<=wide;j++)s.line(x+dx*j,y+dy*j,u+dx*j,v+dy*j,j?tint(c,-22):wide?lit:c)
  })
}

// Tongs: two legs from the fist, crossed at the rivet, jaws round the piece.
export function tongs(s,hand,tip,gape=1){
  s.fine(()=>{
    const [x,y]=hand.map(v=>2*v),[u,v]=tip.map(q=>2*q),l=max(1,hypot(u-x,v-y))
    const a=(u-x)/l,b=(v-y)/l,p=(t,o)=>[round(x+a*t-b*o),round(y+b*t+a*o)]
    const pin=l-9
    for(const [ink,c] of [[true,INK],[false,0]])for(const side of [-1,1]){
      const legs=[[p(-4,side*2.6),p(pin,0)],[p(pin,0),p(pin+4,-side*2.6)],[p(pin+4,-side*2.6),p(l,-side*gape)]]
      for(const [m,q] of legs){
        if(ink)for(const [i,j] of [[1,0],[-1,0],[0,1],[0,-1]])s.line(m[0]+i,m[1]+j,q[0]+i,q[1]+j,c)
        else s.line(...m,...q,side<0?0xb5afb8:0x7a7480)
      }
    }
    s.dot(...p(pin,0),0xe8e2d6)
  })
}

// A hammer is a haft and a head at right angles to it. `angle` is where the
// haft points, 0 to the right and a quarter turn upwards at -PI/2.
export function hammerhead(s,[x,y],angle,long=5,thick=3,stone=0){
  s.fine(()=>{
    const c=cos(angle),d=sin(angle),p=(t,o)=>[2*x+c*t-d*o,2*y+d*t+c*o]
    const col=stone?[0x6b4026,0x9c6440,0xd4a367]:[0x55505d,0x86808c,0xd9d4cf]
    s.poly([p(-thick,-long),p(thick,-long),p(thick,long),p(-thick,long)],col[0],INK)
    for(let t=-thick+1;t<=thick-1;t++)s.line(...p(t,-long+1),...p(t,long-1),t<0?col[1]:col[0])
    s.line(...p(-thick+1,-long+1),...p(-thick+1,long-1),col[2])
    s.line(...p(-thick+1,-long+1),...p(thick-1,-long+1),col[2])
  })
}
export function haft(s,hand,angle,length,butt=4){
  const c=cos(angle),d=sin(angle)
  slim(s,[hand[0]-c*butt,hand[1]-d*butt],[hand[0]+c*length,hand[1]+d*length],0xa8743f,0xe0b06a)
  return [hand[0]+c*length,hand[1]+d*length]
}

// One blow in `beat` pictures. 0 is the contact, 1 the hammer at its highest.
// It rests a moment on the metal, springs a little, is lifted slowly and
// comes down in three pictures, faster and faster.
export function swing(u,beat,down=3){
  u=((u%beat)+beat)%beat
  if(u<1)return .06*u
  const up=beat-down-1
  if(u<up){const t=(u-1)/(up-1);return .06+.94*(t*t*(3-2*t))}
  if(u<beat-down)return 1
  return 1-((u-beat+down)/down)**2
}

// Somebody's way over the yard: [picture,x,y] one after the other.
// → [x, y, walking].
export function way(keys,f){
  let i=keys.findIndex(k=>k[0]>f)
  if(i<0)return [...keys.at(-1).slice(1,3),false]
  if(!i)return [...keys[0].slice(1,3),false]
  const [a,b]=[keys[i-1],keys[i]],u=(f-a[0])/(b[0]-a[0])
  return [mix(a[1],b[1],u),mix(a[2],b[2],u),a[1]!==b[1]||a[2]!==b[2]]
}
// The same for a hand or a thing: smooth from key to key.
export function track(keys,f){
  let i=keys.findIndex(k=>k[0]>f)
  if(i<0)return keys.at(-1).slice(1)
  if(!i)return keys[0].slice(1)
  const [a,b]=[keys[i-1],keys[i]],t=(f-a[0])/(b[0]-a[0]),u=t*t*(3-2*t)
  return a.slice(1).map((v,k)=>mix(v,b[k+1],u))
}

// The striker with the sledge, facing left. `lift` is what swing() says,
// [x,y] is where the head meets the metal. The feet stand still, knees and
// back go with the blow. → where the feet are.
export const STANCE=[[-4.5,.5,0],[4,-1,0]]
export const stand=([x])=>x+19
export function sledging(s,n,role,f,ground,[x,y],lift,held=null){
  const angle=PI*(1+.68*lift),low=y+17.2
  const near=[mix(x+11.6,x+16,lift)-3*sin(PI*lift),mix(y-.2,ground-32,lift)]
  const c=cos(angle),d=sin(angle),far=[near[0]-c*5,near[1]-d*5]
  actor(s,n,role,f,[x+19,ground],{near,far,left:true,lean:1+3.4*(1-lift),dip:(3+max(0,low)*.5)*(1-lift)-.5*lift,nod:1-lift,boots:STANCE,grips:2},()=>{
    if(held)held()
    const tip=haft(s,near,angle,11.5,6.5)
    hammerhead(s,tip,angle,6,4)
  })
}
// A sledge that nobody holds leans with its haft against a block.
export function leaning(s,[x,y],tilt=-.5,length=14){
  haft(s,[x,y],-PI/2+tilt,length,0)
  hammerhead(s,[x-.5,y-1.5],-PI/2+tilt,5,4)
}

// The helper at the bellows of [x,y]: the weight of the body closes them.
export function blowing(s,n,role,f,feet,[x,y],open){
  const [u,v]=HANDLE(open)
  actor(s,n,role,f,feet,{near:[x+u+1,y+v],far:[x+u-2,y+v-.5],left:true,lean:1+3*(1-open),dip:3.6*(1-open),nod:1-open,boots:STANCE,grips:2},()=>{})
}
// One push in `beat` pictures: closed in five of them, open again slowly.
export function pumping(u,beat=16){
  u=((u%beat)+beat)%beat
  return u<5?1-ease(-.5,5,u):ease(5,beat-1,u)
}
export function blast(u,beat=16){
  u=((u%beat)+beat)%beat
  return ease(0,5,u)-ease(6,beat-1,u)
}
