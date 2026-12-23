import {bow,add,polar,mark,pix,crimson,linen} from './archery.mjs'
import {knuckles} from './folk.mjs'
import {complexion} from './identity.mjs'
import {keyed,person,overarm,bar,shape,along,toward,shadow,chips,shade,timber,ironware,hide,
  fine,ease,mix,clamp,round,sin,cos,PI,abs,floor,min,max,hypot} from './handwork.mjs'

// The shooting lesson of the barracks (drill.mjs has its clock). Six arrows
// fly into a straw butt with a painted cloth and stay there until the
// instructor pulls them out (owner, 2026-12-23: they used to hang in the air
// before the house, and he sat through the whole lesson). The first shots of
// the recruit are poor: he stands narrow, draws short and lets go low.
// All times are seconds of the lesson. An arrow leaves and lands on a picture
// of its own, three pictures apart.
export const count=528,seconds=22
const picture=seconds/(count-2)
export const release=[2.75,5.25,7.5,9.75,12,14.25].map(t=>round(t/picture)*picture),flight=3*picture
const HOLD=[.05,.55,.2,.12,.35,.3]
export const BUTT=[-47,-15]
export const rings=[[2,6.5],[-2.5,-5],[1.5,3],[2.5,-6.5],[-1,1.5],[0,0]]
const A=[6,3],CHEEK=[8,-20],QUIVER=[15,8],HOOK=[27,4],PEG=[24,-14],HOME=[39,3],BEHIND=[19,1],BESIDE=[27,1],FETCH=[-32,2]
export const RELEASE=CHEEK
const STRAW=[0x6b431c,0xa06c2b,0xcd9a44,0xe9c36d,0xf8e2a0]
const PAINT=[[0xbd3423,0xf2dda4],[0x353892,0xe9c06a],[0x21768a,0xf0e6cf],[0xd6312a,0xf4ecd8]]
const land=i=>add(BUTT,rings[i])

// ---- the range ----
function butt(s,n,t){
  const hit=release.findLast(r=>t>=r+flight),since=t-hit-flight,jolt=since>picture?max(0,1.4-since*12):0
  const [x,y]=add(BUTT,[-jolt,0]),X=2*x,Y=2*y,[paint,cloth]=PAINT[n]
  shadow(s,x-1,4.6,10,2.4)
  for(const [a,b] of [[[x+3,y-8],[x+7,4.5]],[[x-6,y-8],[x-13,3]],[[x-1,y-9],[x-2,5.5]]])bar(s,a,toward(a,b),hypot(b[0]-a[0],b[1]-a[1]),.9,timber)
  // A thick coil of straw rope, bound with cords.
  shape(s,[X-22,Y-23,X+14,Y+23],(a,b)=>{
    const v=(b-Y)/21,w=Math.sqrt(max(0,1-v*v))
    if(abs(v)>1||a<X-9-11*w||a>X-9+11*w&&a>X+11*w||a<X-11*w&&a<X-9-11*w)return null
    const ring=((hypot((a-X+9)/11,v)*4.5+.1*sin(a*1.7+b))%1+1)%1
    return shade(STRAW,.62-.2*v+(ring<.25?-.3:0)-.012*(X-a))
  })
  // The painted cloth faces the archer.
  shape(s,[X-12,Y-22,X+12,Y+22],(a,b)=>{
    const r=hypot((a-X)/11,(b-Y)/21)
    if(r>1)return null
    if(r>.9)return shade(STRAW,.75-.3*(b-Y)/21)
    const band=r<.2||r>.42&&r<.64
    return band?r<.2&&hypot(a-X+1,b-Y+2)<2?0xffe3a4:paint:b-Y>12?shade([cloth,cloth],0):cloth
  },0x4a2a18)
  for(const [i,r] of release.entries()){
    const since=t-r-flight
    if(since<0||t>=pulled(i))continue
    const quiver=since<.3?.13*(1-since/.3)*cos(since*75):0,p=land(i)
    const a=PI+slope(i)+quiver;arrow(s,along(add(p,[-jolt,0]),a,4.2),a,4.2)
    chips(s,round(since*24),p,4,{count:5,seed:i,side:1,ramp:STRAW,life:9})
    // The hole it made. drill_test.gd looks for it on every ring.
    s.fine(()=>s.dot(2*(p[0]-jolt),2*p[1],0x6a2f2c))
  }
}
const slope=i=>toward(CHEEK,land(i))-PI
// Point, shaft, feathers. `inside` is hidden in the straw.
function arrow(s,tip,angle,inside=0){
  s.fine(()=>{
    const p=(d,h=0)=>polar(polar(tip,-d,angle),h,angle+PI/2)
    for(const k of [.5,-.5,0])mark(s,p(inside,k),p(15,k),k?0x3a2418:0xf0cf8e)
    if(!inside)for(const [d,h] of [[0,0],[.7,.5],[.7,-.5],[1.4,.5],[1.4,-.5],[1.4,0],[.7,0]])s.dot(...pix(p(d,h)),h?0x46464e:0xb9bdbc)
    for(const k of [-1,1]){
      mark(s,p(11,.9*k),p(14.5,1.4*k),k>0?linen:crimson);mark(s,p(10.6,.6*k),p(14.2,.8*k),k>0?0xd8b98e:0x86232a)
    }
  })
}
// A leather quiver on a stake in the ground.
function quiver(s,count){
  const [x,y]=QUIVER
  shadow(s,x,y+.4,4.4,1.5)
  bar(s,[x,y-3],PI/2,3.6,.7,timber)
  for(let i=0;i<count;i++){
    const d=(i-2.5)*.9
    arrow(s,[x+d*.7,y-4+i%2],PI/2+.05*d,7)
  }
  shape(s,[2*x-8,2*y-29,2*x+8,2*y-4],(a,b)=>{
    const u=(a-2*x)/6.4,v=(b-2*y+27)/22
    if(abs(u)>1-.22*v||v<.07*(1-u*u)-.05||v>1-.1*u*u)return null
    if(v<.14||v>.86)return shade(hide,.9-.35*u)
    return shade(hide,.55-.38*u+(abs((a-2*x)+(b-2*y)*.55+8)<1?.35:0))
  })
}
function rack(s,hung){
  const [x,y]=HOOK
  shadow(s,x+.5,y+.6,5,1.5)
  bar(s,[x,y],-PI/2,25,1,timber)
  bar(s,[x+1,y-21.4],PI+.08,5.6,.7,timber)
  if(hung)bow(s,PEG,add(PEG,[4,0]),0)
}
function bench(s){
  const [x,y]=[HOME[0]+3,1]
  shadow(s,x,y+1,9,2)
  for(const d of [-6,6])bar(s,[x+d,y-7],PI/2,8.4,1,timber)
  shape(s,[2*x-17,2*y-18,2*x+17,2*y-12],(a,b)=>b<2*y-16?timber[4]:shade(timber,.6+(a%9===0?-.2:0)))
}

const during=(t,a,b,soft=.1)=>ease(a,a+soft,t)-ease(b-soft,b,t)

// ---- the recruit ----
const TAKE=.5,BACK=.92,HANG=15.9
function recruit(s,n,f,t){
  const i=release.findIndex(r=>t<r+.72),j=i<0?5:i,k=t-release[j],hold=HOLD[j]
  const out=t<BACK?ease(.12,.38,t)-ease(.64,.9,t):ease(15.35,15.62,t),x=A[0]+(HOOK[0]-10-A[0])*out,at=[x,A[1]]
  const walking=out>0&&out<1,right=t>.12&&t<.64||t>15.35&&t<16.5,armed=t>=TAKE&&t<HANG
  // His stance: the instructor moves the foot forward at the second shot.
  const wide=t<BACK||i<0?0:ease(4.3,4.5,t),good=ease(4.75,5,t)
  const p={at,left:!right,lean:0,dip:0,nod:.4}
  if(walking)p.walk=f
  else p.boots=[[mix(-2.6,-6,wide),1,0],[mix(3,6,wide),-.8,0]]
  const low=[x-8,-10],aim=ease(-1,-.68,k)-ease(.4,.68,k),angle=slope(j)
  if(!armed||t<BACK||t>15.1){
    // To the peg for the bow and back with it.
    const side=right?1:-1
    p.near=[x+3*side,-11];p.far=[x+5*side,-12]
    if(t<BACK){p.far=keyed(t,[[.3,p.far],[.44,PEG],[TAKE,PEG],[.62,[HOOK[0]-15,-11]],[.66,[x-8,-11]],[BACK,low]])}
    else if(t<16.4)p.far=keyed(t,[[15.1,low],[15.35,[x-7,-11]],[15.4,[x+7,-11]],[15.62,[x+7,-12]],[15.84,PEG],[HANG,PEG],[16.1,[x+5,-12]]])
    else{
      // A salute to the instructor before he goes.
      const up=ease(18.2,18.4,t)-ease(18.7,18.85,t)
      // Until then he watches, and rubs the arm that drew the bow.
      const rub=during(t,16.75,17.75,.2)
      p.near=[mix(x-3,x-1,up),mix(-11,-24,up)];p.nod=mix(.3,-.4,up)+.6*rub;p.lean=-.6*up
      if(rub)p.far=[mix(x-5,x+2,rub),mix(-12,-18+1.6*sin(t*20),rub)]
    }
    person(s,n,18,f,p,(near,far)=>{if(armed)bow(s,far,add(far,[4,0]),0)})
    return
  }
  const short=1-good*(j===3?.8:1),cheek=[mix(CHEEK[0],3,short),mix(CHEEK[1],-17,short)]
  const grip=[mix(low[0],A[0]-12.4,aim),mix(low[1],CHEEK[1]+.6+1.5*short,aim)],tilt=-.62*(1-aim)
  const slack=along(grip,tilt,4),pull=ease(-.68,-hold,k)*(k<0?1:max(0,1-k*14)),near=[QUIVER[0]-1,-12]
  const loose=[slack[0]+(k>0&&k<.2?.7*cos(k*150)*(1-k/.2):0),slack[1]]
  p.near=keyed(k,[[-1.62,[x+3,-12]],[-1.4,near],[-1.32,near],[-1.08,slack],[-1,slack],[-.68,[A[0]-8.4,grip[1]]],[-hold,cheek],[0,cheek],[.05,add(cheek,[4,-1.4])],[.38,add(cheek,[3,-1])],[.68,[x+3,-12]]])
  p.far=grip
  p.lean=mix(0,mix(-1.2,2.4,short),aim);p.nod=mix(1.2,0,aim);p.dip=mix(.6,mix(.8,0,short),aim)
  // A tremble while he holds: the first shots cost him most.
  if(k>-hold&&k<0)p.near=add(p.near,[0,short&&f%4<2?.6:0])
  const drawn=k>=-1.08&&k<0,cord=drawn?p.near:loose
  person(s,n,18,f,p,(hand,far)=>{
    const string=drawn?hand:loose
    bow(s,far,string,pull*1.1,tilt)
    if(k>=-1.34&&k<0){
      const turn=k<-1.08?mix(PI/2+.1,PI+tilt,ease(-1.32,-1.08,k)):mix(PI+tilt,PI+angle,aim)
      arrow(s,along(hand,turn,14.6),turn)
    }
    s.fine(()=>knuckles(s,fine(hand[0]),fine(hand[1]),complexion(n,18),true))
  })
}
// The arrow on its way: two pictures in the air.
function flying(s,t){
  const i=release.findIndex(r=>t>=r&&t<r+flight)
  if(i<0)return
  const u=(t-release[i])/flight,from=add(CHEEK,[-15,0]),to=land(i),p=[mix(from[0],to[0],.2+.8*u),mix(from[1],to[1],.2+.8*u)-2.4*sin(PI*u)]
  const angle=PI+slope(i)-.12*cos(PI*u)
  s.fine(()=>s.line(...pix(along(p,angle,-17)),...pix(along(p,angle,-27)),0xfff3d6,80))
  arrow(s,p,angle)
}

// ---- the instructor ----
const PULL=16.35,EACH=.24,pulled=i=>PULL+.14+EACH*i,STORE=19.02
// Sits, rises, walks: [time, place]. In between he stands where he is.
const WAY=[[0,HOME],[3.45,HOME],[3.85,BEHIND],[5.5,BEHIND],[5.7,BESIDE],[8.2,BESIDE],[8.45,HOME],[10.35,HOME],[10.75,BEHIND],[12.25,BEHIND],[12.42,BESIDE],
  [15.1,BESIDE],[15.3,[22,-2]],[16.05,[-24,-2]],[16.25,FETCH],[18.05,FETCH],[18.2,[-26,-1]],[18.72,[6,-1]],[19.4,[6,-1]],[19.55,[14,-3]],[20.05,[37,-2]],[20.2,HOME],[23,HOME]]
const SITS=[[0,3.2],[8.75,10.1],[20.5,23]]
function instructor(s,n,f,t){
  const e=WAY.findIndex(([b])=>t<b),[a,from]=WAY[e-1],[b,to]=WAY[e],u=clamp((t-a)/(b-a)),moving=from!==to
  const at=[mix(from[0],to[0],u),mix(from[1],to[1],u)]
  const right=moving&&to[0]>from[0]||t>18.05&&t<20.24,side=right?1:-1
  const p={at,left:!right,lean:.4,dip:0,nod:0,near:[at[0]+3*side,at[1]-14],far:[at[0]+5*side,at[1]-14]}
  const sit=SITS.find(([c,d])=>t>=c-.14&&t<d+.14)
  if(moving){
    p.walk=(t-a)*24
    const swing=3*sin(p.walk*PI/4);p.near=[at[0]+swing,at[1]-13];p.far=[at[0]-swing,at[1]-13]
  }else if(sit){
    const down=min(ease(sit[0]-.14,sit[0],t),1-ease(sit[1],sit[1]+.14,t))
    if(down===1||t<.2){p.sit=true;p.dip=1;p.lean=1}else{p.dip=4*down;p.lean=.4+4*down;p.boots=[[-2,1,0],[3,-1,0]]}
    p.near=[at[0]-5,at[1]-11];p.far=[at[0]-7,at[1]-12]
    // Leans forward to see where the arrow goes, then shakes the head.
    const look=during(t,1.9,2.85,.3)+during(t,9.1,9.9,.3)
    p.lean+=1.6*look;p.nod=.3*look+(during(t,2.95,3.3)+during(t,9.95,10.2))*1.4*sin(t*22)
    // At ease after the lesson he stretches his back.
    const back=during(t,21,21.7,.25);p.lean-=2*back;p.nod-=back
    // First he tells him how it is done.
    const talk=during(t,.7,1.8,.15)
    p.far=[p.far[0]-3*talk,mix(p.far[1],-18+1.6*sin(t*16),talk)];p.nod+=.5*talk*sin(t*11)
  }else p.boots=[[-3,1,0],[3,-.8,0]]
  const touch=during(t,4.35,5.1,.2)+during(t,11.2,11.85,.2),point=during(t,5.95,6.75,.18)+during(t,12.65,13.3,.18),cheer=during(t,14.5,14.95,.14)
  if(touch){
    // One hand under the elbow, the other on the shoulder.
    p.near=[mix(p.near[0],A[0]+8,touch),mix(p.near[1],-18-1.6*ease(4.6,4.85,t),touch)];p.far=[mix(p.far[0],A[0]+5,touch),mix(p.far[1],-22,touch)];p.lean+=1.6*touch;p.nod+=.8*touch
  }
  if(point){p.far=[mix(p.far[0],at[0]-12.5,point),mix(p.far[1],-21+.8*sin(t*18),point)];p.lean+=point}
  if(cheer){p.near=[at[0]-6,mix(p.near[1],-31,cheer)];p.far=[at[0]-7,mix(p.far[1],-29,cheer)];p.nod-=.6*cheer}
  // Good shots get a nod.
  p.nod+=1.6*(during(t,7.75,8.15,.1)+during(t,12.45,12.6,.06)+during(t,15,15.1,.05)+during(t,18.45,18.7,.1))*max(0,sin(t*30))
  const took=release.filter((_,i)=>t>=pulled(i)).length,stored=t>=STORE
  const bunch=took&&!stored
  if(t>=16.25&&t<18.05){
    const i=clamp((t-PULL)/EACH)===0?0:min(5,floor((t-PULL)/EACH)),c=(t-PULL)/EACH-i
    const nock=along(land(i),slope(i),8),out=c<0||c>1?0:c<.58?ease(0,.4,c):1-ease(.7,1,c)
    p.near=c<0||t>PULL+6*EACH?[at[0]-4,-12]:[mix(at[0]-5,nock[0]+(c>.5?3:0),out),mix(-13,nock[1],out)]
    p.far=[at[0]-3,-11];p.lean=1.4*out;p.boots=[[-3,1,0],[3,-.8,0]]
  }
  if(bunch&&t>=18.05){
    const down=ease(18.8,19,t);p.near=[mix(at[0]+4,QUIVER[0]-1,down),mix(-13,-13,down)];p.far=[at[0]+5,-12]
  }
  person(s,n,11,f,p,(near,far)=>{
    if(!bunch)return
    const hand=t<18.05?far:near,down=ease(18.75,18.98,t)
    for(let i=0;i<took;i++){const angle=t<18.05?PI/2+.5+(i-2.5)*.09:mix(PI/2-.6,PI/2,down)+(i-2.5)*.07;arrow(s,along(hand,angle,8),angle)}
    s.fine(()=>knuckles(s,fine(hand[0]),fine(hand[1]),complexion(n,11),true))
  })
  return touch>.3?()=>overarm(s,n,11,f,p,near=>s.fine(()=>knuckles(s,fine(near[0]),fine(near[1]),complexion(n,11),true))):null
}

export function shooting(s,n,f,time,leaving){
  const t=time+1e-6
  const shot=release.filter(r=>t>=r-1.34).length,full=!f||t>=STORE
  const hung=!f||t<TAKE||t>=HANG,passing=t>15.1&&t<16.25||t>18.05&&t<20.2
  butt(s,n,f?t:0)
  bench(s)
  if(passing&&f)instructor(s,n,f,t)
  rack(s,hung)
  if(f){
    const hand=passing?null:instructor(s,n,f,t)
    if(f<leaving)recruit(s,n,f,t)
    hand?.()
    flying(s,t)
  }
  quiver(s,full?6:6-shot)
}
