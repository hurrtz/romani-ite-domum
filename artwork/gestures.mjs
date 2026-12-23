import {actor,tau,round,sin,cos,mix,clamp} from './yard.mjs'
import {tint} from './pixels.mjs'

// Motion, turned props and falling matter for the yards of food, cloth and
// trade (owner, 2026-12-23: natural pace, nothing floats, nothing slides).
// Time is counted in pictures. Nine of them are one second on the screen.
export const wrap=(f,period)=>((f%period)+period)%period
export const noise=(a,b=0)=>{const n=sin(a*127.1+b*311.7)*43758.5453;return n-Math.floor(n)}
export const bound=(x,low,high)=>Math.max(low,Math.min(high,x))
export const smooth=u=>{u=clamp(u);return u*u*(3-2*u)}

// A path of [picture,value,ease] with values that are numbers or lists. The
// ease names how somebody arrives there: soft (default), fast like a blow
// that lands, slow like a lift, or even.
const eases={soft:smooth,fast:u=>u*u,slow:u=>1-(1-u)*(1-u),even:u=>u}
export function keys(f,...list){
  if(f<=list[0][0])return list[0][1]
  const i=list.findIndex(k=>k[0]>f)
  if(i<0)return list.at(-1)[1]
  const [a,b]=[list[i-1],list[i]],u=eases[b[2]||'soft']((f-a[0])/(b[0]-a[0]))
  return Array.isArray(a[1])?a[1].map((v,j)=>mix(v,b[1][j],u)):mix(a[1],b[1],u)
}
// Three turns, a wave, a stroke: something that comes round every `period`.
export const turning=(f,period,...list)=>keys(wrap(f,period),...list)
// Between two pictures of a walk the feet move, before and after they stand.
export const walking=(f,...spans)=>spans.some(([a,b])=>f>a&&f<b)

// The scenes of two peoples may differ. Whoever leaves in the middle of the
// work steps off from one common place on the ground.
export function marked(s,role,at,draw){
  const own=s.cast
  if(own)s.cast=id=>{if(id===role)own(id,s.pivot[0]+round(at[0])*s.flip,s.pivot[1]+round(at[1]))}
  draw()
  s.cast=own
}

// One fine pixel laid over what is there, so that steam and dust never cut
// holes into a kettle or a coat.
export function veil(s,x,y,c,a){
  const u=round(x)*s.flip+s.pivot[0],v=round(y)+s.pivot[1]
  if(u<1||v<1||u>=s.w-1||v>=s.h-1||a<=0)return
  const at=(s.y+v)*s.stride+1+(s.x+u)*4,d=s.data,A=d[at+3]/255,k=a/255,all=k+A*(1-k)
  for(const [i,shift] of [[0,16],[1,8],[2,0]])
    d[at+i]=round(((c>>shift&255)*k+d[at+i]*A*(1-k))/all)
  d[at+3]=round(255*all)
}

// Somebody whose shadow falls on things too, instead of cutting them out.
export function person(s,n,role,f,[x,y],joints,held){
  const quiet=joints.aloft
  if(!quiet)shade_(s,x,y,9,2.4)
  actor(s,n,role,f,[x,y],{...joints,aloft:true},held)
}
export function shade_(s,x,y,rx,ry,a=100){
  s.fine(()=>{
    const u=round(2*x),v=round(2*y),w=2*rx,h=2*ry
    if(a>59)s.stand(u,v,w)
    for(let j=-Math.ceil(h);j<=h;j++)for(let i=-w;i<=w;i++)if((i/w)**2+(j/h)**2<=1)veil(s,u+i,v+j,0x211c33,a)
  })
}

// Paint a prop in its own upright coordinates and turn it as a whole. The
// outline is drawn around the turned shape, so it never breaks up.
export function turned(s,[x,y],angle,[l,t,r,b],paint,ink=0x2b1a18){
  s.fine(()=>{
    const c=cos(angle),d=sin(angle),reach=Math.ceil(Math.hypot(Math.max(-l,r),Math.max(-t,b)))+2
    const X=round(2*x),Y=round(2*y),seen=new Map()
    for(let j=-reach;j<=reach;j++)for(let i=-reach;i<=reach;i++){
      const u=c*i+d*j,v=c*j-d*i
      if(u<l-.5||u>r+.5||v<t-.5||v>b+.5)continue
      const q=paint(u,v)
      if(q!=null)seen.set(i*1024+j,[i,j,q])
    }
    if(ink!=null)for(const [i,j] of seen.values())for(const [a,e] of [[1,0],[-1,0],[0,1],[0,-1]])
      if(!seen.has((i+a)*1024+j+e))s.dot(X+i+a,Y+j+e,ink)
    for(const [i,j,q] of seen.values())s.dot(X+i,Y+j,q)
  })
}

// Light from the upper left on something round: -1 left edge, 1 right edge.
export const shade=(p,u)=>p[Math.max(0,Math.min(p.length-1,round((p.length-1)*(1-Math.abs(u+.35)/1.35))))]
export const woody=[0x4a2a1b,0x74472a,0x9c6439,0xc48a52,0xe2b377]
export const clay=[0x7a3420,0xa24c2b,0xc76a3c,0xe08a54,0xf4b27c]
export const straw=[0x7d5527,0xa67a38,0xcda152,0xe8c676,0xfbe5a4]

// A measure, bucket or basket. `at` is the middle of its foot, half widths
// at the mouth and the foot, height, and how full it is of what.
export function vessel(s,at,angle,{mouth=11,foot=9,high=14,wood=woody,bands=[.2,.75],metal=[0x3c3533,0x6d6660,0xa39c90],woven=false,fill=0,what=null,lip=3}={}){
  const wide=v=>mix(foot,mouth,clamp(-v/high))
  turned(s,at,angle,[-mouth-1,-high-lip-7,mouth+1,lip],(u,v)=>{
    // The open mouth and what lies in it, heaped a little when full.
    const e=(u/mouth)**2+((v+high)/lip)**2
    if(what&&fill>.05){
      const k=(u/(mouth-1.5))**2,heap=(fill>.7?(fill-.7)*16:0)*(1-k)
      if(k<1&&v<=-high+lip*(1.3-1.6*fill)*Math.sqrt(1-k)+1.5&&v>=-high-lip*fill*Math.sqrt(1-k)-heap&&(e<.8||v< -high))
        return what[Math.floor(noise(round(u),round(v))*what.length)]
    }
    if(e<=1)return e>.62?tint(wood[4],v>-high?0:-24):wood[0]
    if(v< -high||v>lip*Math.sqrt(Math.max(0,1-(u/foot)**2)))return null
    const w=wide(v)
    if(Math.abs(u)>w)return null
    const q=u/w,bow=v-lip*.8*Math.sqrt(Math.max(0,1-q*q))
    for(const h of bands)if(Math.abs(bow+high*h)<1.1)return shade(metal,q)
    if(woven){
      const row=Math.floor(-bow/2.2),col=Math.floor((Math.asin(q)*mouth+row%2*2.5)/2.5)
      return tint(shade(wood,q),(row+col)%2?-16:8)
    }
    const stave=Math.floor((Math.asin(q)/Math.PI+.5)*8)
    return tint(shade(wood,q),Math.abs((Math.asin(q)/Math.PI+.5)*8-stave-.5)>.42?-26:noise(stave,Math.floor(v/5))*14-7)
  })
}

// Where a point of a turned prop lies, in fine pixels.
export const spot=([x,y],angle,[u,v])=>[2*x+cos(angle)*u-sin(angle)*v,2*y+sin(angle)*u+cos(angle)*v]

// A sack of coarse linen that fills from the bottom. The neck is gathered
// and tied once it is full. `at` is the middle of its foot.
const linen=[0x8a5f38,0xb88a52,0xdcb478,0xf0d49c,0xfdeecb]
export function sack(s,at,full,knot=0,angle=0,content=0xf3e6bd){
  const high=round(19+5*full),belly=7+5*full
  turned(s,at,angle,[-14,-high-5,14,2],(u,v)=>{
    const k=-v/high
    const open=k<.12?belly-2+k*16:k<.55?belly:mix(belly,mix(7.5,2.6,knot),smooth((k-.55)/.3))
    const w=k>.9&&knot>.3?mix(open,6,(k-.9)*6*knot):open
    if(Math.abs(u)>w||v>1.6-Math.abs(u)/8)return null
    if(k>=1&&knot<.5){
      const e=(u/7)**2+((v+high)/2.6)**2
      return e>1?null:e>.55?linen[4]:full>.75&&content?content:0x4a2a1b
    }
    if(k>1.16)return null
    if(knot>.5&&k>.82&&k<.92)return 0x7b3a26
    const fold=noise(round(u/3),round(v/7))<.22?-14:0
    return tint(shade(linen,u/w),fold+(k<.1?-14:0))
  },0x5a2f22)
}

// Matter that falls: every grain starts at its own moment of a round, falls
// faster and faster and is gone when it lands. `when(start)` says whether
// anything came loose in that picture. All numbers in fine pixels.
export function fall(s,f,{count=40,period=12,from,to,spread=4,drift=0,push=0,gravity=1.3,start=.6,tone=[0xffffff],when=null,seed=0,tail=1,big=false}){
  s.fine(()=>{
    for(let i=0;i<count;i++){
      const r=k=>noise(i+seed*61,k),age=wrap(f+r(3)*period,period)
      if(when&&!when(f-age))continue
      const [x,y]=typeof from==='function'?from(f-age,r):from
      const v=y+start*age+gravity*age*age,floor=typeof to==='function'?to(x,r):to
      if(v>=floor)continue
      const u=x+(r(4)-.5)*spread+(drift*(r(5)-.5)+push)*age,c=tone[Math.floor(r(6)*tone.length)]
      s.dot(u,v,c)
      if(big){s.dot(u+1,v,tint(c,-14));s.dot(u,v+1,tint(c,-26));s.dot(u+1,v+1,tint(c,-32))}
      for(let k=1;k<=tail&&age>1&&i%2;k++)s.dot(u,v-k,tint(c,-12*k))
    }
  })
}

// Steam, smoke or flour dust: soft puffs that rise, swell and thin out. The
// round closes after `period` pictures.
export function steam(s,f,[x,y],{count=7,period=36,high=34,wide=10,size=4,power=1,tone=0xe9eee4,wind=5,seed=0}={}){
  if(power<=0)return
  s.fine(()=>{
    const sum=new Map()
    for(let i=0;i<count;i++){
      const a=wrap(f/period+(i+.5*noise(i,seed))/count,1),r=size*(.7+1.35*a)
      const u=x+(noise(i,seed+1)-.5)*wide*2+wind*a*a+2.5*a*sin(tau*(a*1.2+noise(i,seed+2)))
      const v=y-high*(a*1.25-.25*a*a),strength=power*Math.min(1,a*6)*(1-a)**1.3
      for(let j=-Math.ceil(r);j<=r;j++)for(let k=-Math.ceil(r);k<=r;k++){
        const d=Math.hypot(k,j*1.25)/r
        if(d>1)continue
        const key=(round(u)+k)*2048+round(v)+j
        sum.set(key,(sum.get(key)||0)+strength*(1-d*d)*.75)
      }
    }
    for(const [key,q] of sum){
      const b=Math.floor((key+1024)/2048),level=Math.min(6,Math.floor(q*9))
      if(level)veil(s,b,key-b*2048,tone,[0,26,48,70,94,118,140][level])
    }
  })
}

// A pole, handle or beam of any thickness between two points in world units.
export function rod(s,[x,y],[u,v],width=3,wood=woody,ink=0x2b1a18){
  s.fine(()=>{
    const a=[2*x,2*y],d=[2*u-a[0],2*v-a[1]],long=Math.hypot(...d)||1,n=[-d[1]/long,d[0]/long]
    const flip=n[1]<0||n[1]===0&&n[0]<0?-1:1,r=width/2,seen=new Map()
    const x0=Math.floor(Math.min(a[0],2*u)-r-1),x1=Math.ceil(Math.max(a[0],2*u)+r+1)
    const y0=Math.floor(Math.min(a[1],2*v)-r-1),y1=Math.ceil(Math.max(a[1],2*v)+r+1)
    for(let j=y0;j<=y1;j++)for(let i=x0;i<=x1;i++){
      const p=[i-a[0],j-a[1]],along=(p[0]*d[0]+p[1]*d[1])/long,off=(p[0]*n[0]+p[1]*n[1])*flip
      if(along<-.6||along>long+.6||Math.abs(off)>r+.05)continue
      const q=(off+r)/width
      seen.set(i*4096+j,[i,j,width<2.5?wood[3]:tint(wood[Math.max(1,Math.min(4,round(4.2-3.4*q)))],noise(Math.floor(along/7),round(off))<.2?-10:0)])
    }
    if(ink!=null)for(const [i,j] of seen.values())for(const [g,h] of [[1,0],[-1,0],[0,1],[0,-1]])
      if(!seen.has((i+g)*4096+j+h))s.dot(i+g,j+h,ink)
    for(const [i,j,q] of seen.values())s.dot(i,j,q)
  })
}

// A jar with two handles, standing on its foot. It can be tipped and lifted.
const bands=[[0x23566b,0x3f8b93],[0x2d4b86,0xd9a43c],[0x5a3a2a,0xe0c08a],[0x20615c,0xe0c08a]]
export function jar(s,at,angle=0,{nation=0,high=22,belly=8,neck=3.4,mouth=4.6,fill=0,what=null}={}){
  const wide=k=>k<.08?belly*.45:k<.58?belly*Math.sqrt(Math.max(.18,1-((k-.55)/.62)**2)):k<.8?mix(belly,neck,smooth((k-.58)/.22)):k<.93?neck:mouth
  turned(s,at,angle,[-belly-3,-high-2,belly+3,1],(u,v)=>{
    const k=-v/high,q=Math.abs(u)
    if(k>.97){
      const e=(u/mouth)**2+((v+high)/1.7)**2
      return e>1?null:e>.5?clay[4]:what&&fill>.8?what:0x4a2018
    }
    if(k<-.03)return null
    const w=wide(k)
    if(q<=w){
      if(k>.93)return u<0?clay[4]:clay[2]
      if(k>.5&&k<.56)return bands[nation%4][0]
      if(k>.6&&k<.64)return bands[nation%4][1]
      return tint(shade(clay,u/w),noise(round(u/2),round(v/3))<.12?-10:0)
    }
    // The handles run from the neck to the shoulder.
    const h=(k-.72)/.2,ring=((q-neck-.6)/(belly*.52))**2+h*h
    return k>.55&&ring<1&&ring>.35?u<0?clay[3]:clay[1]:null
  },0x4a2018)
}

// Something runs out of a lip and bends down under its own weight. The
// highlights travel with it, so the stream is seen to move.
export function stream(s,f,from,to,{tone=[0x3c8fb0,0x6cc3d6,0xbdeef0],wide=2,push=0,period=8,power=1}={}){
  if(power<=.05)return
  s.fine(()=>{
    const [x,y]=from,[u,v]=to,n=Math.max(2,round(v-y))
    for(let j=0;j<=n;j++){
      const k=Math.sqrt(j/n),px=mix(x,u,push?k:j/n),w=Math.max(1,round(wide*power*(1-.35*j/n)))
      for(let i=0;i<w;i++){
        const q=wrap(j/9-f/period*Math.max(1,round(period/3)),1)
        s.dot(px+i-(w>>1),y+j,q<.3?tone[2]:i===w-1&&w>1?tone[0]:tone[1])
      }
    }
  })
}

// Flames over a bed of embers. Every tongue licks at its own whole number of
// beats, so the fire closes after `period` pictures. All in fine pixels.
export function flames(s,f,[x,y],wide,high,power=1,{period=14,seed=0,sparks=5}={}){
  s.fine(()=>{
    const w=round(wide),q=tau*f/period
    for(let i=-w;i<=w;i++){
      const env=(1-(i/(w+1))**2)**.7,k=noise(i>>1,seed),lick=.62+.24*sin(q*(1+(i&1))+i*.9+seed)+.2*sin(q*2-i*.55)
      const h=round(high*power*env*Math.max(.12,lick)*(.75+.45*k)),sway=sin(q+i*.4)*1.4
      for(let j=0;j<=h;j++){
        const r=j/Math.max(1,h),c=r>.82?0xb5361c:r>.55?0xf06a1f:r>.24?0xffae34:0xffe88a
        s.dot(x+i+sway*r,y-j,c)
      }
      if(power>.02)s.dot(x+i,y+1,noise(i,Math.floor(f*4/period)+seed)<.4?0xff9a3c:0x9c2f18)
      s.dot(x+i,y+2,i%3?0x4a2019:0x2b1512)
    }
    for(let i=0;i<sparks*power;i++){
      const a=wrap(f/period+noise(i,seed+5),1),u=x+(noise(i,seed+6)-.5)*w*1.4+4*sin(a*6+i),v=y-high*.6-a*high*1.9
      if(a<.85)veil(s,u,v,a<.4?0xffd76a:0xf0702a,round(235*(1-a)))
    }
  })
}
// A split log for the fire, seen from the side.
export const billet=(s,a,b)=>rod(s,a,b,5,[0x3a261a,0x5c3f29,0x80593a,0xa67b4e,0xcaa06b])

// A mug made of staves with two hoops, x,y the middle of its foot. The foam
// stands higher the fuller it is.
export function tankard(s,[x,y],fill){
  s.fine(()=>{
    const u=round(2*x),v=round(2*y)
    for(const [i,j] of [[7,-12],[8,-12],[9,-11],[10,-10],[10,-9],[10,-8],[10,-7],[9,-6],[8,-5],[7,-5]])s.rect(u+i-1,v+j-1,3,3,0x3a2118)
    for(const [i,j] of [[7,-12],[8,-12],[9,-11],[10,-10],[10,-9],[10,-8],[10,-7],[9,-6],[8,-5],[7,-5]])s.dot(u+i,v+j,j<-9?0xe2b377:0x9c6439)
    for(let i=-7;i<=7;i++)for(let j=-15;j<=1;j++){
      const edge=Math.abs(i)===7||j===1&&Math.abs(i)<7||j===1
      if(j===1&&Math.abs(i)>5)continue
      s.dot(u+i,v+j,edge?0x3a2118:j===-3||j===-11?shade([0x3c3533,0x6d6660,0xa39c90],i/7):tint(shade(woody,i/7),i%3===0?-20:0))
    }
    s.ellipse(u,v-15,7,2,0x3a2118);s.ellipse(u,v-15,6,1,0x5a3420)
    if(fill>.1)s.ellipse(u,v-15,6,1,0xe6921e)
    if(fill>.5){
      const h=round(4*(fill-.5)*2)
      for(let i=-6;i<=6;i++)for(let j=-h-(noise(i,3)>.5?1:0);j<=1;j++)s.dot(u+i,v-15+j,j<-h+1?0xfffff0:i>2?0xe9d9a8:0xfff3cd)
      if(fill>.9)for(const [i,l] of [[-4,5],[-3,3],[2,4]])for(let j=0;j<l;j++)s.dot(u+i,v-14+j,0xfff3cd)
    }
  })
}

// A curved blade between two grips, for scraping hides.
export function knife(s,[x,y],[u,v]){
  s.fine(()=>{
    const a=Math.min(x,u)*2,b=Math.max(x,u)*2,left=x<u?y*2:v*2,right=x<u?v*2:y*2,n=round(b-a)
    for(let i=0;i<=n;i++){
      const q=i/Math.max(1,n),w=round(mix(left,right,q)+3.4*Math.sin(Math.PI*q))
      s.dot(a+i,w-2,0x2a2529);s.dot(a+i,w-1,0x77717a);s.dot(a+i,w,0xb9b4b0);s.dot(a+i,w+1,0xf1ecdc);s.dot(a+i,w+2,0x2a2529)
    }
    for(const [p,q] of [[a,left],[b,right]]){s.rect(p-2,q-3,5,7,0x2b1a18);s.rect(p-1,q-2,3,5,0x9c6439);s.dot(p-1,q-2,0xe2b377)}
  })
}
