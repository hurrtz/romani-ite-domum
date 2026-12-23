import {sheet,cues,ease,mix,clamp} from './yard.mjs'
import {tint} from './pixels.mjs'
import {track,noise,drift,rod,along,turn,shadow,fall,veil,person,lathe,basket,pine,salt} from './homestead.mjs'

// A shallow clay bed beside the basins, where the last brine dries. The raker
// draws the crust to the near end in long pulls, walking backwards, until it
// lies there as a ridge; two baskets of it go on the cone.
const {round,floor,sin,cos,abs,max,min,hypot,atan2,PI}=Math
const COUNT=304,LAST=COUNT-2
const TAKE=9,BEAT=16,PULLS=6,RAKED=TAKE+BEAT*PULLS,KNEELS=RAKED+9,SCOOP=11,SCOOPS=4,TRIP=48,ROUND=SCOOP*SCOOPS+TRIP
const HOME=[21,1],BED=[-50,-7,2,8],RIDGE=1,BASKET=[12,9],CONE=[46,3],WAIT=[15,-1]
const LANES=[-3.4,3.6,.2,-3.4,3.6,.2]
// The fourth pull and the second scoop move nothing: they can be repeated.
const SWEPT=[0,1,2,3,3,4,5],SCOOPED=[0,.36,.36,.7,1]

const brine=[0x3f6f80,0x5b93a2,0x79b1ba,0xa3d0d0,0xd2ecea]
const lane=y=>y<-.8?0:y>2.2?1:2
const slant=y=>.3*(y-BED[1])
function bed(s,f,swept,sweeping,head){
  const [x0,y0,x1,y1]=BED
  shadow(s,(x0+x1)/2+2,y1+1,60,5,.3,true)
  s.fine(()=>{
    for(let j=2*y0-3;j<=2*y1+7;j++)for(let i=2*x0-4;i<=2*x1+4;i++){
      const y=j/2,u=i+round(2*slant(y)),x=i/2
      const deep=j>=2*y0&&j<=2*y1&&i>=2*x0&&i<=2*x1
      if(!deep){
        // The boards that hold the clay, their front side in the shade.
        const front=j>2*y1+3,rim=j===2*y0-3||i===2*x0-4||i===2*x1+4||j===2*y1+7||j===2*y1+4
        s.dot(u,j,rim?pine[0]:tint(pine[front?2:i>2*x1?3:j<2*y0?4:5],-round(18*noise(floor((i+j*13)/17),j))));continue
      }
      const k=lane(y),n=drift(i*.16,j*.33),m=drift(i*.45+9,j*.8),w=drift(i*.055+3,j*.42+5)
      // How often this lane has been raked, here already or not yet.
      let times=(swept>k?1:0)+(swept>k+3?1:0)
      // Behind the board the brine lies open.
      if(sweeping===k&&swept!==3&&x+slant(y)<head)times++
      // What the repeated pull left behind melts during the next one.
      if(!k&&swept>3)times=1+ease(TAKE+BEAT*4,TAKE+BEAT*4+12,f)
      const crust=n*.75+m*.4+mix(.42,-.12,min(1,times))-.18*max(0,times-1)
      const c=crust>.78?salt[m>.62?5:m>.35?4:3]:crust>.66?salt[2]:brine[w>.7?3:w>.36?2:1]
      s.dot(u,j,j===2*y0?tint(c,-46):c)
    }
    // A breath of wind over the open water.
    for(let i=0;i<5;i++){
      const x=2*x0+12+((i*37+f*1.5)%96),y=2*y0+5+(i*11)%26,l=3+i%3
      for(let k=0;k<l;k++)veil(s,x+k+2*slant(y/2),y,0xf3fbf6,.55*sin(PI*(k+1)/(l+1)))
    }
  })
}
// Salt lies as loose as dry sand: a rounded back, bright on the left.
function mound(s,x,y,w,h,ragged=1,seed=0){
  if(h<1)return
  s.fine(()=>{
    for(let i=-w;i<=w;i++){
      const q=1-(i/w)**2,t=round(h*q**.75*(1-.16*ragged*drift(i*.3+seed,7))),base=round(2*y+w*.16*q)
      for(let j=0;j<=t;j++){
        const lit=1-j/h,n=noise(floor((i+seed*7)/2),floor(j/2))
        const v=5.9-1.5*i/w-2.1*lit+1.3*(n-.5)
        s.dot(round(2*x)+i,base-j,j===t||abs(i)===w?salt[i>w*.4||!j?1:2]:!j?salt[1]:salt[max(1,min(6,round(v)))])
      }
    }
  })
}
function glints(s,f,x,y,w,h,count,seed){
  s.fine(()=>{
    for(let i=0;i<count;i++){
      const u=((f*.09+noise(i,seed))%1)*6
      if(u>1)continue
      const a=noise(i,seed+1)*2-1,b=noise(i,seed+2),px=round(2*x+a*w*(1-b)),py=round(2*y-b*h*.9)
      veil(s,px,py,0xffffff,1)
      const l=u>.3&&u<.7?2:1
      for(let k=1;k<=l;k++)for(const [c,d] of [[k,0],[-k,0],[0,k],[0,-k]])veil(s,px+c,py+d,0xffffff,.75/k)
    }
  })
}
function ridge(s,f,share){
  // Every lane fills its own part of the ridge, the parts run together.
  const got=k=>clamp((share*PULLS-LANES.indexOf(LANES[[0,1,2][k]]))/1.2)*.6+clamp((share*PULLS-3-k)/1.2)*.4
  const parts=[got(0),got(2),got(1)],high=y=>{const k=clamp((y+4.4)/8.2)*2,i=min(1,floor(k));return mix(parts[i],parts[i+1],ease(0,1,k-i))*min(1,(y+6.6)/2.6)*min(1,(7.6-y)/2)}
  s.fine(()=>{
    for(let j=-13;j<=14;j++){
      const y=j/2,h=high(y);if(h<.04)continue
      const w=round(4+6*h),x=round(2*(RIDGE+slant(y))),t=11*h*(.86+.28*drift(j*.3,5))
      for(let i=-w;i<=w;i++){
        const q=1-(i/w)**2,top=round(t*q**.7),n=noise(floor((i+j*3)/2),j)
        for(let k=0;k<=top;k++){
          const edge=k===top&&(abs(i)>=w-1||j===-13)||j===14
          s.dot(x+i,2*y+2-k,edge?salt[i>0?1:2]:salt[max(2,min(6,round(5.7-1.7*i/w-(j>8?1.4*(1-k/(top+1)):0)+1.1*(n-.5))))])
        }
      }
    }
  })
  if(share>.3)glints(s,f,RIDGE+1,4,14,16*share,7,3)
}
function cone(s,f,size){
  const [x,y]=CONE,h=round(29+11*size),w=20+3*size
  shadow(s,x+1.5,y+1,28,8,.34)
  lathe(s,x,y,h,j=>w*(1-j/h)**.92+.8,salt,{flat:.3,skin:(a,j)=>.7*(noise(floor(a*7),floor(j/2))-.5)})
  glints(s,f,x,y,2*w-4,h,9,11)
}
const paint=level=>(p,q,i,j)=>salt[noise(floor(i/2),floor(j/2)+3)>.6?6:p<.1?5:4]
function creel(s,x,y,level){
  basket(s,x,y,14,15,{depth:7-5*level,paint:level>.05?paint(level):null})
  if(level>.5)mound(s,x-.4,y-7.3,9,round(9*(level-.35)),1,3)
}

// The board of the rake stands across the pull, its shaft runs through both
// hands. It leaves the ground on the way out.
function rake(s,head,hand,length=43,pushing=0){
  const a=atan2(hand[1]-head[1],hand[0]-head[0]),end=[head[0]+length*cos(a),head[1]+length*sin(a)]
  rod(s,[head[0],head[1]-1.6],end,1.25,pine,1.4)
  s.fine(()=>{
    const [x,y]=head.map(v=>round(2*v))
    for(let k=-9;k<=9;k++){
      const u=x+round(k*.42),v=y+k-3
      for(let j=0;j<6;j++)s.dot(u+(j<2?0:-1),v+j-round(k*.45),abs(k)===9||j===5?pine[0]:pine[j===0?6:j<3?4:3])
    }
  })
  if(pushing>0)mound(s,head[0]+3.4,head[1]+2.2,round(6+4*pushing),round(3+7*pushing),1.3,2)
}
const pull=(u,k)=>{
  const y=LANES[k%6]+1.6
  return {
    head:track(u,[0,[-4,y-3]],[5,[-43,y-2.5]],[6,[-43,y]],[13,[RIDGE-3+slant(y),y],'even'],[14.5,[RIDGE-4+slant(y),y-3.4]],[16,[-4,LANES[(k+1)%6]-1.4]]),
    x:track(u,[0,20],[5,8],[6.5,8],[13,21],[16,20]),
    hand:track(u,[0,[9,-15]],[5,[-3,-15.5]],[7,[-2,-13.5]],[13,[14,-14.5],'even'],[16,[11,-15]]),
    lean:track(u,[0,1.5],[5,3.5],[7,2],[10,-2.4],[13,-1.6],[16,1.5]),
    pushing:u>6?clamp((u-6)/6)*(1-ease(12.6,14,u)):0
  }
}
const REST=[[-34,12.5],[8,10.4]]
function scoop(s,hand,angle,full){
  const p=(a,b)=>turn(hand,angle,[a,b])
  rod(s,p(-2.5,0),p(4,0),1.1,pine)
  s.fine(()=>{
    const q=(a,b)=>p(a,b).map(v=>2*v)
    s.poly([q(3.5,-1.6),q(10,-2.6),q(11,0),q(10,2.2),q(3.5,1.4)],pine[4],pine[0]);s.line(...q(4.5,-1),...q(9.5,-1.8),pine[6])
  })
  if(full)mound(s,...p(7.2,-1.3),6,6,1,1)
}

function scene(s,n,f,people){
  const u=f-TAKE,k=max(0,min(PULLS-1,floor(u/BEAT))),v=u-k*BEAT,raking=f>=TAKE&&f<RAKED
  const now=raking?pull(v,k):null,moving=raking&&v>6&&v<13
  const swept=f<TAKE?0:raking?(k+(v>=13?1:0)):PULLS
  const heaped=!f||f<TAKE?0:raking?mix(SWEPT[k],SWEPT[k+1],ease(12,14.5,v))/5:1
  const w=f-KNEELS,i=w<0?0:min(1,floor(w/ROUND)),t=w-i*ROUND
  const c=w<0?0:min(SCOOPS,floor(t/SCOOP)),d=t-c*SCOOP
  const got=w<0?0:c<SCOOPS?mix(SCOOPED[c],SCOOPED[c+1],ease(3,5,d)):1
  const inBasket=w<0?0:t>=SCOOP*SCOOPS?1:mix(SCOOPED[c],SCOOPED[c+1],ease(8,10,d))
  const left=!f?0:raking||w<0?heaped:max(0,1-.5*(i+got))
  const g=t-SCOOP*SCOOPS          // pictures since the basket was full
  const tipped=w<0?0:ease(17,24,g),size=w<0?0:(i+tipped)/2
  bed(s,f,swept,moving?lane(LANES[k]):-1,now?now.head[0]:0)
  if(w<0||g<3||g>=41)s.stand(...BASKET,7)
  if(f)ridge(s,f,left)
  const lies=!raking||!people
  const cone_=()=>cone(s,f,f?size:0)
  cone_()
  if(!f||!people){
    if(lies)rake(s,[REST[0][0],REST[0][1]-1],REST[1])
    creel(s,...BASKET,w<0||g>=24?0:inBasket);return
  }
  if(f<TAKE){
    const p=track(f,[1,[19,-12]],[4,[REST[1][0]+5,REST[1][1]-3]],[5,[REST[1][0]+5,REST[1][1]-3]],[TAKE,pull(0,0).hand])
    const h=track(f,[1,REST[0]],[5,REST[0]],[TAKE,pull(0,0).head]),b=ease(1,4,f)-ease(5,TAKE,f)
    if(f<5)rake(s,[REST[0][0],REST[0][1]-1],REST[1])
    person(s,n,7,0,[mix(HOME[0],20,ease(5,TAKE,f)),HOME[1]],{near:p,far:along(p,h,f<5?.12:.17),left:true,lean:1+2*b,dip:1+4*b,nod:1,grips:f<4?0:2},()=>{if(f>=5)rake(s,h,p)})
    creel(s,...BASKET,0);return
  }
  if(raking){
    const {head,x,hand,lean,pushing}=now,a=atan2(hand[1]-head[1],hand[0]-head[0])
    const far=[hand[0]-7.5*cos(a),hand[1]-7.5*sin(a)]
    const beat=((round((21-x)/2.2)%8)+8)%8,walks=v>0&&v<5||v>6.5&&v<13
    person(s,n,7,beat,[x,HOME[1]],{near:hand,far,left:true,lean,dip:1+1.4*ease(5,8,v)*(1-ease(12,15,v)),nod:v>6?0:1,step:walks,boots:walks?null:[[5,0,0],[-4,0,0]],grips:2},()=>rake(s,head,hand,43,pushing))
    if(moving)fall(s,f,{from:f-3,to:f,count:7,origin:()=>[head[0]+5,head[1]],push:[2,-3],spread:[3,2],floor:head[1]+2,colors:[salt[4],salt[6]],rest:1,seed:f%5})
    creel(s,...BASKET,0);return
  }
  if(w<0){
    // The rake goes back over the edge of the bed, and down on her knees.
    const b=ease(0,4,f-RAKED)-ease(4,8,f-RAKED),q=pull(0,0)
    const p=track(f,[RAKED,q.hand],[RAKED+4,[REST[1][0]+5,REST[1][1]-3]],[KNEELS,[12,-10]]),h=track(f,[RAKED,q.head],[RAKED+4,REST[0]])
    const x=mix(20,WAIT[0]+2,ease(RAKED+4,KNEELS,f)),y=mix(HOME[1],WAIT[1],ease(RAKED+4,KNEELS,f)),laid=f>=RAKED+4
    if(laid)rake(s,[REST[0][0],REST[0][1]-1],REST[1])
    person(s,n,7,0,[x,y],{near:p,far:laid?[p[0]-3,p[1]-1]:along(p,h,.17),left:true,lean:1+2*b,dip:1+4*b+6*ease(RAKED+5,KNEELS,f),nod:1,boots:laid?[[mix(5,-6,ease(RAKED+5,KNEELS,f)),0,1.5],[5,0,0]]:null,grips:laid?0:2},()=>{if(!laid)rake(s,h,p)})
    creel(s,...BASKET,0);return
  }
  rake(s,[REST[0][0],REST[0][1]-1],REST[1])
  if(g<3){
    // Into the ridge, a scoop full, and over the basket with it.
    const p=track(d,[0,[13,-9]],[3,[RIDGE+13,-2]],[4.5,[RIDGE+9.5,-1.5],'blow'],[6.5,[13,-9]],[8,[17,-5]],[9.6,[18,-6]],[11,[13,-9]])
    const a=track(d,[0,-2.9],[3,-3.35],[4.5,-3.3],[6.5,-2.95],[7.6,-2.9],[8.6,-3.95],[9.8,-3.9],[11,-2.9])
    const full=d>=4.2&&d<8.4,busy=g<0
    const q=busy?p:track(g,[0,[13,-9]],[3,[BASKET[0]+6,BASKET[1]-6]])
    person(s,n,7,0,WAIT,{near:q,far:busy?[BASKET[0]-4,mix(BASKET[1]-8,BASKET[1]-11,.5)]:[BASKET[0]-6,BASKET[1]-7],left:true,lean:2.4,dip:9,nod:1,boots:[[-6,0,1.5],[5,0,0]],grips:1},()=>{if(busy)scoop(s,p,a,full)})
    creel(s,...BASKET,inBasket)
    if(busy)fall(s,d,{from:7.9,to:9.4,count:26,origin:()=>[BASKET[0]+1.5,-1.5],push:[-1,-1],spread:[3.4,2],floor:BASKET[1]-6,colors:[salt[3],salt[5],salt[6]],rest:1,seed:c})
    return
  }
  // The full basket leaves the ground with straight arms, the knees do it.
  const at=g<8?{x:WAIT[0]+2,y:WAIT[1],moving:false,beat:0}:g<27?route(g,[[8,WAIT[0]+2,WAIT[1]],[17,CONE[0]-15,1],[26,CONE[0]-15,1]]):route(g,[[26,CONE[0]-15,1],[36,WAIT[0]+3,WAIT[1]]])
  if(g<27){
    const rise=ease(3,8,g),tip=ease(16,20,g)-ease(24,27,g)
    const facing=g<6
    const p=g<8?track(g,[3,BASKET],[8,[at.x+(facing?-6:8),-6]]):[at.x+9+3*tip,at.y-7.5-7*ease(14,18,g)+3*ease(24,27,g)+.6*sin(at.beat*PI/2)]
    const side=facing?-1:1
    const near=[p[0]-side*5,p[1]-3-2*tip],far=[p[0]+side*5,p[1]-5+3*tip]
    person(s,n,7,at.beat,[at.x,at.y],{near,far,left:facing,lean:mix(2.5,-.6,rise)+3*tip,dip:mix(8,1,rise),nod:1,step:at.moving,boots:g<6?[[-5+4*rise,0,1.5-1.5*rise],[5,0,0]]:null,grips:2},()=>{
      if(tip<.12)creel(s,...p,1);else pouring(s,p,tip,1-ease(18,24,g))
    })
    fall(s,g,{from:17.6,to:23,count:70,origin:()=>[p[0]+6.5,p[1]-6],push:[2.4,-1],spread:[2.4,1.4],floor:z=>2*CONE[1]-round(30-22*noise(z,5)),colors:[salt[3],salt[5],salt[6],salt[6]],rest:2,seed:i})
    return
  }
  const p=g<36?[at.x+6*(at.left?-1:1),at.y-7]:track(g,[36,[at.x-6,at.y-7]],[41,BASKET])
  // The second time she gets up again and leaves; the first time she kneels on.
  const stays=g>=41,up=i?ease(42,TRIP,g):0,down=ease(36,41,g)-ease(42,TRIP,g),x=at.x+(HOME[0]-at.x)*up
  const to=i?[[x-1.5,at.y-15],[x-2.5,at.y-15.5]]:[[13,-9],[BASKET[0]-4,BASKET[1]-9.5]]
  const boots=at.moving||up>.95?null:[[mix(5,-6,ease(36,41,g))*(1-up)-1*up,0,stays&&!i?1.5:0],[mix(5,2,up),0,0]]
  person(s,n,7,at.beat,[x,at.y],{near:stays?track(g,[41,[BASKET[0]+5,BASKET[1]-6]],[TRIP,to[0]]):[p[0]+3,p[1]-6],far:stays?track(g,[41,[BASKET[0]-3,BASKET[1]-8]],[TRIP,to[1]]):[p[0]-3,p[1]-7],
    left:true,step:at.moving,lean:1+1.8*down-up,dip:1+6*down+(i?-up:8*ease(43,TRIP,g)),nod:1-round(up),boots,grips:stays?0:2},()=>{if(!stays)creel(s,...p,0)})
  if(stays)creel(s,...BASKET,0)
}
function route(f,marks){
  let i=marks.findIndex(m=>m[0]>f);if(i<0)i=marks.length-1
  i=max(1,i)
  const [a,b]=[marks[i-1],marks[i]],u=clamp((f-a[0])/(b[0]-a[0])),x=mix(a[1],b[1],u),y=mix(a[2],b[2],u)
  return {x,y,moving:u<1&&abs(a[1]-b[1])>1,left:b[1]<a[1],beat:round(hypot(x-a[1],y-a[2])/2.5)%8}
}
// The basket on its way over: its mouth turns towards the cone.
function pouring(s,[x,y],tip,level){
  s.fine(()=>{
    const a=1.15*tip,c=cos(a),z=sin(a)
    for(let j=-26;j<=26;j++)for(let i=-26;i<=26;i++){
      // Back into the upright basket, whose foot is at (0,8) and mouth at -8.
      const u=i*c+j*z,v=-i*z+j*c
      const h=(8-v)/15,r=14*(.74+.26*sin(min(1,max(0,h)*1.15)*PI/2))
      const lip=hypot(u/14.3,(v+7)/(5.2+3*tip))
      let k=-1
      if(lip<=1)k=lip>.84?(lip>.95?0:6):u<14-24*(1-level)&&level>.05?-2:1
      else if(h>=-.05&&h<=1&&abs(u)<=r)k=abs(u)>r-1||h<0?0:(floor(v/2)+floor((u+30)/3))%2?(u<-3?5:4):(u>5?2:3)
      if(k===-1)continue
      const px=2*x+i,py=2*y-8+j
      s.dot(px,py,k===-2?salt[noise(floor(i/2),floor(j/2))>.6?6:4]:WILLOW[k])
    }
  })
}
const WILLOW=[0x33201a,0x5d3b22,0x86582f,0xac7a42,0xcc9c5a,0xe6c07c,0xf9e2a8]

sheet('salting',COUNT,(s,n,f)=>scene(s,n,f,true),(s,f)=>scene(s,0,f,false))
const at=f=>(f-1)/LAST
cues('salting',COUNT,[
  ...Array.from({length:PULLS},(_,i)=>['rake',at(TAKE+BEAT*i+7)]),
  ...[0,1].flatMap(i=>[...[0,1,2,3].map(c=>['sift',at(KNEELS+ROUND*i+SCOOP*c+4)]),['sift',at(KNEELS+ROUND*i+SCOOP*SCOOPS+19)]])
])
