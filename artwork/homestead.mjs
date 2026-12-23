import {tint} from './pixels.mjs'
import {complexion,grip} from './stage.mjs'
import {actor,mix,clamp} from './yard.mjs'

// What the eight yards of clay, salt, milk, fruit and the kitchen have in
// common (2026-12-23): key pictures, round vessels turned from a profile,
// things that fall, water, fire and steam. All sizes are pixels of the fine
// grid, two to a world unit, unless a place is given in world units.
const {round,floor,ceil,sin,cos,abs,min,max,sqrt,hypot,PI}=Math
export const noise=(a,b=0)=>{const n=sin(a*127.1+b*311.7)*43758.5453;return n-floor(n)}
// Neighbouring values run into each other.
export function drift(x,y=0){
  const a=floor(x),b=floor(y),u=x-a,v=y-b,p=u*u*(3-2*u),q=v*v*(3-2*v)
  return mix(mix(noise(a,b),noise(a+1,b),p),mix(noise(a,b+1),noise(a+1,b+1),p),q)
}

// Key pictures [picture, value, way there]. A lift starts slowly, a blow ends
// fast, and whatever is not said is soft at both ends.
const ways={soft:u=>u*u*(3-2*u),blow:u=>u*u,ease:u=>1-(1-u)**2,even:u=>u}
export function track(f,...keys){
  const i=keys.findIndex(k=>k[0]>f)
  if(i<0)return keys[keys.length-1][1]
  if(!i)return keys[0][1]
  const [a,p]=keys[i-1],[b,q,way='soft']=keys[i],u=ways[way]((f-a)/(b-a))
  return Array.isArray(p)?p.map((v,j)=>mix(v,q[j],u)):mix(p,q,u)
}

// A pixel laid over what is there. The sheet itself only knows how to replace.
export function veil(s,x,y,c,a){
  x=round(x)*s.flip+s.pivot[0];y=round(y)+s.pivot[1]
  if(a<=0||x<0||y<0||x>=s.w||y>=s.h)return
  const o=(s.y+y)*s.stride+1+(s.x+x)*4,d=s.data,under=d[o+3]/255*(1-a),all=a+under
  for(let k=0;k<3;k++)d[o+k]=round(((c>>16-8*k&255)*a+d[o+k]*under)/all)
  d[o+3]=round(255*all)
}
export function shadow(s,x,y,rx,ry,a=.36,flat=false){
  s.fine(()=>{
    s.stand(2*x,2*y,rx,flat)
    for(let j=-ry;j<=ry;j++)for(let i=-rx;i<=rx;i++){
      const d=(i/rx)**2+(j/ry)**2
      if(d<1)veil(s,2*x+i,2*y+j,0x20180f,a*min(1,(1-d)*2.6))
    }
  })
}

// Colours run from the outline to the glint.
export const pine=[0x2d1b17,0x55311f,0x7d4c2c,0xa56a3b,0xc78d50,0xe6b672,0xf8da9c]
export const oakwood=[0x26181a,0x482a22,0x6c412d,0x8d5a38,0xad7848,0xcb9a63,0xe8c48d]
export const willow=[0x33201a,0x5d3b22,0x86582f,0xac7a42,0xcc9c5a,0xe6c07c,0xf9e2a8]
export const terracotta=[0x3a1d1a,0x6b2f22,0x93442b,0xb95f38,0xd87f4d,0xeea672,0xfccfa0]
export const wetclay=[0x34191a,0x5c2723,0x7f3a2b,0x9f5038,0xbd6a48,0xd98d66,0xf6c6a2]
export const iron=[0x1c1a20,0x34323b,0x504d57,0x706c74,0x928d90,0xb9b4b0,0xe6e2d6]
export const curd=[0x6b4a30,0xa98455,0xcfae78,0xe7cf9b,0xf5e6bd,0xfdf5d9,0xfffdf1]
export const linen=[0x57483f,0x8d7c6c,0xb5a591,0xd3c6b0,0xe7ddca,0xf5efe0,0xfffdf4]
export const salt=[0x5c6d80,0x8ea3b5,0xb4c7d4,0xd3e2ea,0xe9f3f6,0xf7fcfb,0xffffff]
const tone=(ramp,v)=>ramp[max(1,min(ramp.length-1,round(v)))]

// A body turned from a profile and seen from a little above: `radius` gives
// its half width at each height over the foot. The light stands to the upper
// left. `skin(angle,height)` lifts or lowers the tone: staves, hoops, weave.
export function lathe(s,x,y,height,radius,ramp,{flat=.34,skin=null,rim=null}={}){
  s.fine(()=>{
    const u=2*x,v=2*y,last=new Map()
    for(let j=0;j<height;j++){
      const r=radius(j),slope=Math.atan(radius(max(0,j-1))-radius(min(height-1,j+1))),w=round(r)
      for(let i=-w;i<=w;i++){
        const n=clamp((i/(r+.4)+1)/2)*2-1,z=sqrt(max(0,1-n*n))
        const row=round(v-j+flat*r*z),lit=(-.6*n+.62*z)*cos(slope)*.95+.62*sin(slope)
        let c=abs(i)===w||!j?ramp[0]:tone(ramp,1.1+4.6*max(0,lit)+(skin?skin(Math.asin(n),j):0))
        const below=last.get(i)??row
        for(let k=row;k<=max(row,below-1);k++)s.dot(u+i,k,c)
        last.set(i,row)
      }
    }
    if(rim)rim(u,v-height,radius(height-1))
  })
}
// The open mouth of a vessel: a lip and what stands in it, `depth` below.
// `paint(p,q)` colours the surface, p and q from -1 to 1 across it.
export function mouth(s,x,y,r,ramp,depth=0,paint=null,{flat=.34,lip=2}={}){
  s.fine(()=>{
    const u=2*x,v=round(2*y),h=max(1,flat*r)
    for(let j=-round(h)-1;j<=round(h)+1;j++)for(let i=-round(r);i<=round(r);i++){
      const d=hypot(i/(r+.4),j/(h+.5))
      if(d>1)continue
      const e=hypot(i/(r-lip+.4),j/(h-lip*.5+.35))
      if(e>1){s.dot(u+i,v+j,hypot((i-1)/(r+.4),(j-1)/(h+.5))>1||d>.985?ramp[0]:tone(ramp,i<0||j>0?6:4.6));continue}
      const q=(j-depth)/max(1,h-lip*.5),p=i/(r-lip)
      const c=paint&&p*p+q*q<=1.02?paint(p,q,i,j):null
      s.dot(u+i,v+j,c??tone(ramp,1+1.5*clamp(i/r+.35)))
    }
  })
}
const angles=(count,a)=>{const k=a/PI*count;return k-floor(k)}
// Staves with two bands of split willow or of iron.
export const staves=(height,count=11,bands=[.24,.78])=>(a,j)=>{
  const k=angles(count,a),band=bands.some(b=>abs(j-b*height)<1.3)
  return band?(k<.5?-2.3:-1.7):k<.13?-1.5:k<.3?.7:0
}
export const wicker=(count=13)=>(a,j)=>{
  const row=floor(j/2),k=angles(count,a+(row%2)*PI/count/2)
  return j%2?(k<.5?.9:-.6):(k<.5?-.4:-1.7)
}

export function tub(s,x,y,r,height,ramp=pine,{depth=5,paint=null,spread=.12,bands,flat=.34,count}={}){
  const wide=j=>r*(1-spread*(1-j/height))
  lathe(s,x,y,height,wide,ramp,{flat,skin:staves(height,count,bands)})
  mouth(s,x,y-height/2,r,ramp,depth,paint,{flat})
}
export function basket(s,x,y,r,height,{depth=4,paint=null,ramp=willow,flat=.36}={}){
  const wide=j=>r*(.74+.26*sin(min(1,j/height*1.15)*PI/2))
  lathe(s,x,y,height,wide,ramp,{flat,skin:wicker()})
  mouth(s,x,y-height/2,r,ramp,depth,paint,{flat,lip:2})
}

// A round pole or handle of any slope from a to b in world units, thinner at
// the end if asked. Lit from the upper left like everything else.
export function rod(s,a,b,r=1.2,ramp=pine,end=r){
  s.fine(()=>{
    const [x,y]=a.map(n=>2*n),[u,v]=b.map(n=>2*n),dx=u-x,dy=v-y,l=dx*dx+dy*dy||1,len=sqrt(l)
    const side=(-dy*-.6+dx*-.8)/len>0?1:-1,R=max(r,end)+1.2
    for(let j=floor(min(y,v)-R);j<=max(y,v)+R;j++)for(let i=floor(min(x,u)-R);i<=max(x,u)+R;i++){
      const k=clamp(((i-x)*dx+(j-y)*dy)/l),d=hypot(i-x-k*dx,j-y-k*dy),w=mix(r,end,k)
      if(d>w+1)continue
      const across=((i-x)*-dy+(j-y)*dx)/len*side
      s.dot(i,j,d>w+.05?ramp[0]:tone(ramp,3.4+2.2*across/max(.8,w)))
    }
  })
}
export const along=(a,b,k)=>[mix(a[0],b[0],k),mix(a[1],b[1],k)]
export const turn=([x,y],angle,[u,v])=>[x+u*cos(angle)-v*sin(angle),y+u*sin(angle)+v*cos(angle)]

// Whatever leaves a place in the air falls faster and faster and lies still.
// A grain starts in its own picture between `from` and `to`; a person's
// height is 64 pixels, so a second of falling adds 372 of them to its speed.
export function fall(s,f,{from,to,count,origin,push=[0,0],spread=[1,1],floor:ground,colors,size=1,rest=3,g=3.6,seed=0}){
  s.fine(()=>{
    for(let i=0;i<count;i++){
      const born=from+(to-from)*(i+noise(i,seed))/count,age=f-born
      if(age<0)continue
      const [ox,oy]=origin(born)
      const vx=push[0]+(noise(i,seed+1)-.5)*2*spread[0],vy=push[1]+(noise(i,seed+2)-.5)*2*spread[1]
      const base=typeof ground==='function'?ground(i):2*ground+round((noise(i,seed+3)-.5)*5)
      const drop=base-2*oy,time=(-vy+sqrt(max(0,vy*vy+2*g*drop)))/g
      if(age>time+rest)continue
      const t=min(age,time),x=2*ox+vx*t,y=2*oy+vy*t+g*t*t/2,c=colors[floor(noise(i,seed+4)*colors.length)]
      const n=typeof size==='function'?size(i):size
      if(n>1){s.ellipse(x,y,n,max(1,n-1),tint(c,-34));s.ellipse(x,y-1,n-1,max(1,n-2),c)}
      else{s.dot(x,y,c);if(age<time&&noise(i,9)>.5)s.dot(x,y-1,tint(c,-18))}
    }
  })
}

// Runs from a lip to a level below, thinner on the way, with moving glints.
export function stream(s,f,a,b,width,ramp,{start=0,end=1}={}){
  s.fine(()=>{
    const [x,y]=a.map(n=>2*n),[u,v]=b.map(n=>2*n),h=max(1,v-y)
    for(let j=round(h*start);j<=round(h*end);j++){
      const k=j/h,w=width*(1-.35*k),cx=x+(u-x)*sqrt(k)+.5*sin(j*.35-f*1.7)
      for(let i=-round(w);i<=round(w);i++){
        const lit=i<0?1:0,glint=(j-round(f*5)+400)%9<3
        s.dot(cx+i,y+j,ramp[min(ramp.length-1,2+lit+(glint&&i<=0?1:0))])
      }
    }
  })
}

// Tongues of fire over a bed of embers: every column burns to a height of its
// own that flickers, dark at the tip and pale where it is hottest.
const heat=[0x7a1f1b,0xb93a1d,0xe9661d,0xff9a2c,0xffc84a,0xffee9a]
export function fire(s,f,x,y,w,h,power=1){
  s.fine(()=>{
    const u=2*x,v=2*y
    for(let i=-w-2;i<=w+2;i++){
      const edge=1-(i/(w+1.5))**2
      if(edge<=0)continue
      const high=h*power*edge**.6*(.22+.62*drift(i*.23+7,f*.42)+.5*drift(i*.61+31,f*.7+i*.1))
      for(let j=-2;j<high;j++){
        const d=1-j/high,k=min(d*1.25,edge*1.5)-.16*noise(i,j+f)
        s.dot(u+i+1.6*(j/h)*sin(j*.24-f*1.1+x),v-j,heat[k<.13?0:k<.3?1:k<.56?2:k<.82?3:k<1.04?4:5])
      }
    }
    // Now and then a spark is carried up.
    for(let i=0;i<4;i++){
      const u0=((f*.11+noise(i,x))%1),a=noise(i,floor(f*.11+noise(i,x))+9)
      if(a>.55&&u0<.7)s.dot(2*x+(a-.77)*2*w+3*sin(u0*9+i),v-h*.7-u0*h*1.5,heat[u0<.3?4:u0<.5?3:2])
    }
  })
}
export function embers(s,f,x,y,w,h){
  s.fine(()=>{
    for(let i=-w;i<=w;i++)for(let j=-h;j<=h;j++){
      if((i/w)**2+(j/h)**2>1)continue
      const n=noise(floor(i/2)+50,floor(j/2)),g=.5+.5*sin(f*.5+n*20)
      s.dot(2*x+i,2*y+j,n<.35?0x2a1b1c:n<.6?0x57231d:heat[min(4,1+floor(g*2.4+n))])
    }
  })
}

// Steam and smoke: curls that rise from a place, swell, bend with the wind and
// thin out. They are added up before they are painted, so no curl has an edge.
export function vapour(s,f,x,y,{height=44,life=26,count=9,width=3,swell=9,wind=9,color=[0xd9d6cf,0xf4f1e8],strength=.55,seed=0}={}){
  s.fine(()=>{
    const field=new Map()
    for(let i=0;i<count;i++){
      const u=((f/life+i/count+noise(i,seed)*.05)%1+1)%1
      const cx=(noise(i,seed+2)-.5)*2*width*(1-u)+wind*u**1.5+2.6*sin(u*7+i*2.1+seed)*u
      const cy=-height*u**.85,r=3+swell*u**.7,power=(1-u)**1.5*min(1,u*5)
      for(let b=floor(cy-r);b<=cy+r;b++)for(let a=floor(cx-r);a<=cx+r;a++){
        const d=((a-cx)/r)**2+((b-cy)/(r*.86))**2
        if(d<1)field.set(b*1000+a,(field.get(b*1000+a)??0)+(1-d)*power)
      }
    }
    for(const [k,p] of field){
      const b=round(k/1000),a=k-b*1000,q=round(min(1,p*(.55+.9*drift(a*.16+seed,b*.13+f*.35)))*8)/8
      if(q>0)veil(s,2*x+a,2*y+b,q>.55?color[1]:color[0],q*strength)
    }
  })
}

// Somebody walks along [picture,x,y] marks. One stride of eight pictures is
// twenty units long, so that the boots stay where they are set down.
export function walk(f,marks){
  let i=marks.findIndex(m=>m[0]>f)
  if(i<0)i=marks.length-1
  i=max(1,i)
  let gone=0
  for(let k=1;k<i;k++)gone+=hypot(marks[k][1]-marks[k-1][1],marks[k][2]-marks[k-1][2])
  const [a,b]=[marks[i-1],marks[i]],u=clamp((f-a[0])/(b[0]-a[0]))
  const x=mix(a[1],b[1],u),y=mix(a[2],b[2],u)
  gone+=hypot(x-a[1],y-a[2])
  const moving=u<1&&f>marks[0][0]&&hypot(a[1]-b[1],a[2]-b[2])>.5
  return {x,y,moving,beat:round(gone/2.5)%8,left:b[1]<a[1]}
}
// Somebody at work. The shadow is laid over what is there: a yard has mats,
// planks and heaps, and the plain one of the older yards cuts holes in them.
export function person(s,n,role,beat,at,joints,held=null){
  if(!joints.aloft)shadow(s,at[0]+(joints.left?-1:1),at[1]+.5,17,5)
  actor(s,n,role,beat,at,{...joints,aloft:true},held)
}
// Arms swing against the legs when they carry nothing.
export function stroll(s,n,role,at,{left=at.left,lean=1}={}){
  // Whoever stands would bend the knees for a hand that hangs too low.
  const d=left?-1:1,c=at.moving?3.2*cos(at.beat*PI/4):0,h=at.moving?12.5:15
  person(s,n,role,at.beat,[at.x,at.y],{near:[at.x+d*(1.5-c),at.y-h],far:[at.x+d*(2.5+c),at.y-h-.5],left,step:at.moving,lean:at.moving?lean:0,grips:0})
}

// A vessel leaning over in somebody's hands, `angle` to the right. What is in
// it stays level and gathers at the lower lip. [x,y] is the middle of the body.
export function tipped(s,[x,y],angle,{r,height,ramp=pine,spread=.12,skin=null,fill=0,colors=null,flat=.36}){
  s.fine(()=>{
    const c=cos(angle),z=sin(angle),R=ceil(hypot(r,height/2)+r*flat)+2,e=r*(flat+.12*abs(z))
    for(let j=-R;j<=R;j++)for(let i=-R;i<=R;i++){
      const u=i*c+j*z,h=i*z-j*c+height/2,w=r*(1-spread*(1-clamp(h/height)))
      const lip=hypot(u/(r+.3),(h-height)/e),inner=hypot(u/(r-1.8),(h-height)/(e-1.3))
      let k
      if(inner<=1){
        // Level is what the eye sees as level, however the vessel hangs.
        const low=r*abs(z)+e*abs(c),deep=j+c*height/2
        k=fill>.02&&deep>low*(1-2.1*fill)?colors[noise(i,j)>.7?1:0]:ramp[deep<0?1:2]
      }else if(lip<=1)k=lip>.93?ramp[0]:ramp[6]
      else{
        const sag=flat*sqrt(max(0,1-(u/w)**2))*w
        if(abs(u)>w+.2||h>height||h<-sag)continue
        const n=clamp((u/(w+.4)+1)/2)*2-1,lit=-.6*(n*c+z*.4)+.62*sqrt(max(0,1-n*n))
        k=abs(u)>w-.8||h<-sag+1?ramp[0]:tone(ramp,1.1+4.6*max(0,lit)+(skin?skin(Math.asin(n),h):0))
      }
      s.dot(2*x+i,2*y+j,k)
    }
  })
  // Where it runs over the lip, in world units.
  return [x+(sin(angle)*height/2+Math.sign(angle)*cos(angle)*r)/2,y+(-cos(angle)*height/2+abs(sin(angle))*r)/2]
}

// A trunk or a branch through several points, without joints.
export function limb(s,points,radii,ramp,rough=0){
  s.fine(()=>{
    const p=points.map(q=>q.map(n=>2*n)),R=max(...radii)+2
    const xs=p.map(q=>q[0]),ys=p.map(q=>q[1])
    for(let j=floor(min(...ys)-R);j<=max(...ys)+R;j++)for(let i=floor(min(...xs)-R);i<=max(...xs)+R;i++){
      let best=9,side=0,length=0
      for(let k=1;k<p.length;k++){
        const [x,y]=p[k-1],dx=p[k][0]-x,dy=p[k][1]-y,l=dx*dx+dy*dy||1,t=clamp(((i-x)*dx+(j-y)*dy)/l)
        const w=mix(radii[k-1],radii[k],t),d=hypot(i-x-t*dx,j-y-t*dy)-w
        if(d<best){best=d;side=((i-x)*-dy+(j-y)*dx)/sqrt(l)/w*(dy<0?-1:1);length=k*40+t*sqrt(l)}
      }
      if(best>1)continue
      s.dot(i,j,best>.05?ramp[0]:tone(ramp,3.5+1.9*side+rough*(noise(round(side*2),floor(length/4))-.5)))
    }
  })
}

// A table seen a little from above, and the hands of whoever stands behind it:
// they lie over what is on the board, the body stays behind it.
export function trestle(s,[x,y],half,tall=13){
  shadow(s,x+1,y-.5,2*half,7,.36)
  const w=2*half,top=2*(y-tall)
  for(const [a,b] of [[3.5-half,-3],[half-3.5,-3],[1.5-half,.5],[half-2.5,.5]])rod(s,[x+a,y-tall+3],[x+a,y+b],2,pine)
  s.fine(()=>{
    for(let j=0;j<17;j++)for(let i=-w;i<=w;i++){
      const front=j>11,seam=j===5||j===11,edge=!j||j===16||abs(i)===w
      s.dot(2*x+i,top-6+j,edge?pine[0]:seam?pine[2]:tint(pine[front?3:j<2?6:5],-round(16*noise(floor((i+j*31)/16),j))))
    }
  })
}
export function hands(s,n,role,near,far){
  const skin=complexion(n,role)
  grip(s,far,skin,false);grip(s,near,skin)
}
