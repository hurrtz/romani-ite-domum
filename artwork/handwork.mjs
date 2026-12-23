import {actor,round,sin,cos,mix,clamp,ease} from './yard.mjs'
import {woods} from './timber-frame.mjs'
import {tint} from './pixels.mjs'

// What the single craftsmen share (owner, 2026-12-23: quality of the work at
// the workplaces): poses between key pictures, tools that turn about the hand,
// and matter that comes from somewhere, falls and stays. Places are world
// units, two fine pixels each. All of it is drawn for nine pictures a second.
export const {PI,floor,abs,min,max,hypot,atan2}=Math
export const noise=(a,b=0)=>{const n=sin(a*127.1+b*311.7)*43758.5453;return n-floor(n)}
export const fine=v=>round(2*v)

// The outline of tools and goods, then the ramps from the shade to the light.
export const edge=0x2a1a1e
export const timber=woods(0).slice(0,5)
export const fresh=[0x4a2a1b,0x8a5a30,0xc08548,0xeabd74,0xffe3a4]
export const ironware=[0x26262c,0x46464e,0x6b6b72,0x97979a,0xcfcfc8]
export const steelware=[0x33363f,0x676d78,0x9299a0,0xc2c6c6,0xf2f0e2]
export const hide=[0x3a1a17,0x6d2d20,0x8f4329,0xb05f38,0xd38a55]
export const brass=[0x4a2a18,0x8a5520,0xb87a2c,0xdca546,0xffdf8c]

// Colours by a number from the shade (0) to the light (1).
export const shade=(ramp,u)=>ramp[min(ramp.length-1,max(0,floor(u*ramp.length)))]
export function blend(a,b,t){
  const at=n=>round(mix(a>>n&255,b>>n&255,clamp(t)))
  return at(16)*65536+at(8)*256+at(0)
}
// Iron from cold to white hot.
const HEAT=[0x3c3a42,0x5a2a2c,0x9c2a1c,0xdd4a18,0xff8a24,0xffc848,0xfff2ae]
export function glowing(u){
  const x=clamp(u)*(HEAT.length-1),i=min(HEAT.length-2,floor(x))
  return blend(HEAT[i],HEAT[i+1],x-i)
}

// Everything numeric between two key pictures. A key is [picture, values,
// how]: 'in' gathers speed up to the key like a blow, 'out' comes to rest,
// 'even' keeps the pace and 'cut' waits for the key.
export function between(a,b,t){
  if(typeof a==='number')return typeof b==='number'?mix(a,b,t):a
  if(Array.isArray(a))return Array.isArray(b)?a.map((v,i)=>between(v,b[i],t)):a
  if(a&&typeof a==='object'){
    const out={...a}
    for(const k in a)if(b&&k in b)out[k]=between(a[k],b[k],t)
    return out
  }
  return a
}
const PACE={in:u=>u*u,out:u=>1-(1-u)*(1-u),even:u=>u,cut:()=>0,smooth:u=>u*u*(3-2*u)}
export function keyed(f,keys){
  let i=0
  while(i<keys.length-1&&f>=keys[i+1][0])i++
  if(i===keys.length-1)return keys[i][1]
  const [a,from]=keys[i],[b,to,how='smooth']=keys[i+1]
  return between(from,to,PACE[how](clamp((f-a)/(b-a))))
}

// A person by the places of feet and hands. `walk` counts pictures of the
// step, `boots` are planted feet. Hands lie on whole world units, and so do
// the tools in them.
export function person(s,n,role,f,p,held=()=>{}){
  const near=p.near.map(round),far=p.far.map(round)
  actor(s,n,role,p.walk===undefined?f:((floor(p.walk)%8)+8)%8,p.at,{lean:0,dip:0,nod:0,...p,near,far,step:p.walk!==undefined,grips:p.grips??2},()=>held(near,far))
}
// The near arm of the same person once more, over what was drawn before the
// body: an animal at the knees, a sack in the lap.
export function overarm(s,n,role,f,p,held=()=>{},parts=[9,11]){
  const {cast}=s
  s.cast=null;s.limbs=p.left?parts.map(k=>k^1):parts
  person(s,n,role,f,{...p,aloft:true,grips:0})
  s.cast=cast;s.limbs=undefined
  held(p.near.map(round),p.far.map(round))
}
// Feet of somebody who walks the way from a to b, about 2.6 units a picture.
export const pictures=(a,b)=>max(2,round(hypot(b[0]-a[0],b[1]-a[1])/2.6))

// The rhythm of a heavy blow in ten pictures, from one contact to the next: a
// moment of rest on the work, up over the shoulder, a breath, and down in two.
// Offsets of the hand from its place at the contact, the angle of the haft
// (0 lies to the right), then lean, dip and nod of the body.
export const BLOW=10,TAP=8
const SWING=[[0,0,.06,3.5,3,1],[0,-.4,-.05,3.5,3,1],[-1,-2.5,-.4,3,2,1],[-3,-7,-.95,1.5,1,0],[-6,-12,-1.6,.5,0,0],[-8,-15,-2.1,-.5,0,0],
  [-9,-16.5,-2.4,-1,0,0],[-9,-17,-2.5,-1,0,0],[-7,-15,-2,.5,0,0],[-2,-8,-.9,3,1.5,1]]
// A light one from the elbow in eight.
const TAPS=[[0,0,.05,1,.5,1],[0,-.6,-.1,1,.5,1],[0,-1.5,-.35,.5,0,1],[-1,-2.6,-.7,0,0,1],[-1.4,-3.6,-.95,0,0,1],[-1.4,-3.7,-1,0,0,1],[-1,-3,-.75,.5,0,1],[0,-1.5,-.35,1,.5,1]]
const step=(table,k)=>table[((floor(k)%table.length)+table.length)%table.length]
export const swing=(k,size=1)=>{const [x,y,a,...body]=step(SWING,k);return [x*size,y*size,.06+(a-.06)*mix(size,1,.4),...body]}
export const tap=(k,size=1)=>{const [x,y,a,...body]=step(TAPS,k);return [x*size,y*size,a,...body]}

// Fills what `paint(x,y)` returns a colour for and draws one line around it.
// Coordinates are fine pixels.
export function shape(s,[x0,y0,x1,y1],paint,line=edge){
  s.fine(()=>{
    x0=floor(x0)-1;y0=floor(y0)-1
    const w=Math.ceil(x1)-x0+2,h=Math.ceil(y1)-y0+2,cells=new Array(w*h).fill(null)
    for(let j=1;j<h-1;j++)for(let i=1;i<w-1;i++)cells[j*w+i]=paint(x0+i,y0+j)??null
    for(let j=0;j<h;j++)for(let i=0;i<w;i++){
      const c=cells[j*w+i]
      if(c!==null){s.dot(x0+i,y0+j,c);continue}
      if(line===null)continue
      const next=(a,b)=>a>=0&&b>=0&&a<w&&b<h&&cells[b*w+a]!==null
      if(next(i-1,j)||next(i+1,j)||next(i,j-1)||next(i,j+1))s.dot(x0+i,y0+j,line)
    }
  })
}

// A round bar from p along an angle: haft, stave, blade. `half` is its half
// width along the way, the ramp is lit from the upper left. `paint(u,v)` may
// choose another colour for a place on it.
export function bar(s,[x,y],angle,length,half,ramp,{line=edge,paint=null,floor:ground=Infinity}={}){
  const a=cos(angle),b=sin(angle),X=2*x,Y=2*y,L=2*length
  const wide=typeof half==='function'?half:()=>half
  let widest=0
  for(let u=0;u<=length;u+=.5)widest=max(widest,2*wide(u))
  const xs=[X,X+a*L],ys=[Y,Y+b*L],pad=widest+1
  const light=.45*b-.9*a
  shape(s,[min(...xs)-pad,min(...ys)-pad,max(...xs)+pad,max(...ys)+pad],(px,py)=>{
    if(py>2*ground)return null
    const dx=px-X,dy=py-Y,u=dx*a+dy*b,v=dy*a-dx*b
    if(u<-.4||u>L+.4)return null
    const w=2*wide(clamp(u/L)*length)
    if(w<=0||abs(v)>w+.25)return null
    const side=v/max(w,.8)
    const own=paint?.(u/2,side)
    if(own!==undefined&&own!==null)return own
    return shade(ramp.slice(1),.5+.49*side*light/hypot(.45,.9)*1.1)
  },line)
}
// A flat thing cut out of cloth, hide or board: points in world units from p,
// turned by an angle and mirrored when `side` is -1. `paint(u,v)` gets the
// place on it in world units.
export function piece(s,[x,y],angle,points,paint,{side=1,line=edge}={}){
  const c=cos(angle),d=sin(angle),out=points.map(([u,v])=>[2*(x+side*(u*c-v*d)),2*(y+u*d+v*c)])
  const xs=out.map(p=>p[0]),ys=out.map(p=>p[1])
  shape(s,[min(...xs),min(...ys),max(...xs),max(...ys)],(px,py)=>{
    let inside=false
    for(let i=0,j=out.length-1;i<out.length;j=i++){
      const [ax,ay]=out[i],[bx,by]=out[j]
      if(ay>py!==by>py&&px<(bx-ax)*(py-ay)/(by-ay)+ax)inside=!inside
    }
    if(!inside)return null
    const dx=side*(px/2-x),dy=py/2-y
    return paint(dx*c+dy*d,dy*c-dx*d)
  },line)
}
// The end of a peg that points at the viewer.
export function knob(s,[x,y]){
  const a=2*x,b=2*y
  shape(s,[a-3,b-3,a+3,b+3],(u,v)=>(u-a)**2+(v-b)**2>4.5?null:u+v<a+b-1?timber[4]:u+v<a+b+2?timber[3]:timber[2],timber[0])
}
// A piece of trunk to work on, its face hacked by many blows.
export function stump(s,[X,Y],face){
  const x=fine(X),y=fine(Y),top=2*face
  shadow(s,X+.5,Y+1,8,2.4)
  shape(s,[x-13,top-6,x+13,y+4],(a,b)=>{
    const u=(a-x)/12
    if(abs(u)>1)return null
    const bow=4*Math.sqrt(1-u*u)
    if(b<top-bow+1||b>y+bow-1)return null
    if(b<=top+bow){
      const d=hypot(u,(b-top)/4)
      return d>.88?0x6a4527:(noise((a-x)>>1,b-y)<.13?0x8a5a30:floor(d*5)%2?0xc79556:0xdaac6b)
    }
    const furrow=noise(floor((a-x+(b>>3))/2),3+floor((b-y)/7))
    return shade([0x3b2418,0x573521,0x74492c,0x8f5f3a],.62-.42*u+(furrow-.5)*.45)
  },0x2b1a14)
}
export const along=([x,y],angle,d,off=0)=>[x+d*cos(angle)-off*sin(angle),y+d*sin(angle)+off*cos(angle)]
export const toward=([x,y],[u,v])=>atan2(v-y,u-x)

// ---- tools: the hand holds the haft, the angle runs from hand to head ----
export function hammer(s,hand,angle,{reach=8,butt=2,head=[2.6,1.8],ramp=ironware}={}){
  bar(s,along(hand,angle,-butt),angle,butt+reach,.6,timber)
  bar(s,along(hand,angle,reach,-head[0]),angle+PI/2,2*head[0],head[1],ramp)
}
export const mallet=(s,hand,angle,o={})=>hammer(s,hand,angle,{reach:7,head:[2.8,2],ramp:timber,...o})
export function hatchet(s,hand,angle,{reach=8,butt=2,flip=false}={}){
  bar(s,along(hand,angle,-butt),angle,butt+reach+1,.6,timber)
  // The edge is on the lower side when the haft points to the right, and with
  // `flip` when it points to the left.
  const k=flip?-1:1
  bar(s,along(hand,angle,reach,-1.2*k),angle+k*PI/2,5,u=>.9+max(0,u-1.6)*.42,ironware,{paint:(u)=>u>4.2?steelware[4]:null})
}
// Two reins, a rivet, two jaws that hold the end of a thing at `tip`.
export function tongs(s,hand,tip,open=.5){
  const a=toward(hand,tip),d=hypot(tip[0]-hand[0],tip[1]-hand[1]),pin=along(hand,a,max(2,d-3.2))
  for(const k of [1,-1]){
    const heel=along(hand,a,-1.5,k*(.45+.5*open)),jaw=along(tip,a,.8,k*(.35+.3*open))
    bar(s,heel,toward(heel,pin),hypot(pin[0]-heel[0],pin[1]-heel[1]),.3,ironware)
    bar(s,pin,toward(pin,jaw),hypot(jaw[0]-pin[0],jaw[1]-pin[1]),.4,ironware)
  }
  s.fine(()=>{s.dot(...pin.map(fine),ironware[4])})
}
// ---- matter ----
// Puts a colour over what is there. A plain dot would cut a hole into it.
export function veil(s,x,y,c,alpha){
  s.fine(()=>{
    const px=round(x)*s.flip+s.pivot[0],py=round(y)+s.pivot[1]
    if(px<1||py<1||px>=s.w-1||py>=s.h-1||alpha<=2)return
    const at=(s.y+py)*s.stride+1+(s.x+px)*4,under=s.data[at+3]
    const a=alpha/255,b=under/255*(1-a),sum=a+b
    for(const [k,n] of [[0,16],[1,8],[2,0]])s.data[at+k]=round(((c>>n&255)*a+s.data[at+k]*b)/sum)
    s.data[at+3]=round(255*sum)
  })
}
export function shadow(s,x,y,rx,ry,alpha=82){
  s.stand(x,y,rx)
  for(let j=-fine(ry);j<=fine(ry);j++){
    const w=round(fine(rx)*Math.sqrt(1-(j/(fine(ry)||1))**2))
    for(let i=-w;i<=w;i++)veil(s,fine(x)+i,fine(y)+j,0x251810,alpha)
  }
}

// Small points that fly off low from a blow, fall, hop once and die on the
// ground as glowing scale. `age` is in pictures since the blow.
export function sparks(s,age,[x,y],{count=12,ground=2,seed=0,power=1,life=9}={}){
  if(age<0||age>=life)return
  const t=age/9
  s.fine(()=>{
    for(let i=0;i<count;i++){
      const side=i%3?1:-1,v=(16+38*noise(i,seed))*side*power,up=(10+34*noise(i,seed+1))*power
      const land=2*ground+4*noise(i,seed+2),g=190
      // The time at which it reaches the ground.
      const h=land-2*y,fall=(up+Math.sqrt(up*up+2*g*h))/g
      const age01=age/(life*(.55+.45*noise(i,seed+3)))
      if(age01>1)continue
      const at=min(t+.03,fall),px=2*x+v*at,py=t<fall?2*y-up*at+.5*g*at*at:land
      const c=glowing(1-.62*age01)
      s.dot(px,py,c)
      if(!age&&i<9)s.dot(2*x+(noise(i,seed+4)-.5)*13,2*y-1-5*noise(i,seed+5),0xfff6c8)
      if(t<fall&&age<4)s.dot(px-Math.sign(v),py-(g*at>up?1:-1),glowing(.78-.5*age01))
    }
  })
}

const CURLS=[[[0,0],[1,-1],[2,-1],[3,0],[2,1]],[[0,-1],[0,0],[1,1],[2,0],[1,-1]],[[0,1],[1,0],[2,0],[3,1]],[[0,0],[0,1],[1,2],[2,1],[2,0]]]
export function curl(s,x,y,form,ramp=fresh,big=false){
  s.fine(()=>{
    const list=CURLS[((floor(form)%4)+4)%4]
    for(const [i,[a,b]] of list.entries()){
      s.dot(x+a,y+b,i<2?ramp[4]:i===2?ramp[3]:ramp[2])
      if(big)s.dot(x+a,y+b+1,ramp[i<2?3:1])
    }
  })
}
// Shavings and scraps on the ground, the same ones at every picture. More of
// them lie there as `share` grows.
export function litter(s,[x,y],[rx,ry],count,share,{seed=0,ramp=fresh,chips=false}={}){
  for(let i=0;i<count*share;i++){
    const a=2*PI*noise(i,seed),r=Math.sqrt(noise(i,seed+1))
    const px=round(2*(x+rx*r*cos(a))),py=round(2*(y+ry*r*sin(a)))
    if(chips||i%3===0)s.fine(()=>{s.line(px,py,px+1+i%3,py-i%2,ramp[2+i%3]);s.line(px,py+1,px+1+i%2,py+1,ramp[1])})
    else curl(s,px,py,i,ramp)
  }
}
// Something light that leaves the tool at `from` and drops, turning over.
export function falling(s,age,from,ground,{seed=0,drift=6,ramp=fresh,big=false,life=9}={}){
  if(age<0||age>=life)return
  const t=age/9,x=2*from[0]+(drift+8*noise(seed,3))*t*(noise(seed,4)<.2?-1:1)*min(1,1.4-t)
  const y=min(2*from[1]-14*t+95*t*t,2*ground+3*noise(seed,5))
  curl(s,round(x),round(y),seed+age*.7,ramp,big)
}
// The shaving that rolls up in front of the blade as it is drawn. `grown` runs
// from 0 to 1 along the pull; at its end it breaks off and falls.
export function ribbon(s,[x,y],grown,ramp=fresh){
  if(grown<=0)return
  const cx=2*x,cy=2*y-1-2.6*grown,r=.8+2.6*grown,turns=1.2+1.1*grown
  s.fine(()=>{
    for(let a=0;a<=turns*2*PI;a+=.3){
      const q=r*(1-.6*a/(turns*2*PI)),px=round(cx-q*sin(a)),py=round(cy+q*cos(a))
      s.dot(px,py,cos(a)<-.2?ramp[4]:sin(a)>.3?ramp[3]:ramp[2])
    }
    for(let i=0;i<3+4*grown;i++)s.dot(cx+i,2*y-(i<2?0:0),i%2?ramp[4]:ramp[3])
  })
}
// Chips hewn off by a blow.
export function chips(s,age,[x,y],ground,{count=6,seed=0,side=1,ramp=fresh,life=9}={}){
  if(age<0||age>=life)return
  const t=age/9
  s.fine(()=>{
    for(let i=0;i<count;i++){
      const v=side*(10+34*noise(i,seed))*(i%4===3?-.6:1),up=26+44*noise(i,seed+1),land=2*ground+5*noise(i,seed+2)
      const h=land-2*y,g=200,fall=(up+Math.sqrt(up*up+2*g*h))/g,at=min(t,fall)
      const px=round(2*x+v*at),py=round(2*y-up*at+.5*g*at*at)
      if((i+age)%2&&t<fall){s.dot(px,py,ramp[4]);s.dot(px,py+1,ramp[2])}
      else{s.dot(px,py,ramp[3]);s.dot(px+1,py,ramp[4])}
    }
  })
}

// Puffs that rise, widen and thin out. `k` runs through a cycle of `period`
// pictures, so that a stretch of that length can be played again.
export function steam(s,[x,y],k,period,{power=1,count=9,rise=34,seed=0}={}){
  for(let i=0;i<count;i++){
    const age=((k/period+i/count)%1+1)%1,own=noise(i,seed)
    const cx=2*x+(own-.5)*18+7*sin(age*4+i*2.1)*age,cy=2*y-rise*age**.8*(.75+.5*noise(i,seed+1))
    const r=(2.2+6.5*age)*(.75+.5*own),a=power*165*(1-age)**1.2*min(1,age*7)
    if(a<8)continue
    for(let j=-Math.ceil(r);j<=r;j++)for(let q=-Math.ceil(r);q<=r;q++){
      const d=(q*q+j*j)/(r*r)
      if(d>1)continue
      veil(s,round(cx)+q,round(cy)+j,q+j>r*.7?0xd3e0e2:0xf6faf6,a*(1-.9*d*d))
    }
  }
}
// A drawknife held across the work with both hands, seen from the side: the
// far handle lies higher in the picture.
export function drawknife(s,near,far){
  const a=toward(near,far),d=hypot(far[0]-near[0],far[1]-near[1])
  bar(s,along(near,a,.6),a,d-1.2,.8,steelware)
  bar(s,along(near,a,.4),PI*.72,1.6,.5,timber);bar(s,along(far,a,-.4),PI*.72,1.6,.5,timber)
}
export {tint,ease,mix,clamp,round,sin,cos}
