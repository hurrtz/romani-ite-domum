import {appendFileSync} from 'node:fs'
import {sheet,cues} from './yard.mjs'
import {clip,footing,gait} from './herd.mjs'
import {knuckles} from './folk.mjs'
import {complexion} from './identity.mjs'
import {keyed,person,overarm,pictures,bar,shape,along,toward,shadow,litter,falling,noise,shade,
  fine,ease,mix,clamp,round,sin,cos,PI,abs,floor,min,max,hypot} from './handwork.mjs'

// The shepherd fetches one sheep out of the flock, sets it on its rump
// against the knees and shears it from the belly round to the back (owner,
// 2026-12-23). The fleece stays in one piece, is rolled, tied and carried
// off; the loose wool of the belly goes into the basket, so that there are
// two loads. The shears are the ancient ones: one bent spring of iron.
const COUNT=288
const LEAD=29,STOP=47,SAT=60,FREE=172,TROT=191,HOME=208,FOLD=207,ROLL=219,PRESS=236,TIE=246,RISE=260,END=278
// Strokes that only follow the edge of the fleece, so that they can be
// played again, and the five that take it off.
const EVEN=[66,100,136],CUT=[78,112,124,148,160],TOSS=90,ROUND=12
const SHARE=[0,.24,.44,.62,.82,1.08]
const FLOCK=[-42,5],START=[20,5],SPOT=[2,5],SEAT=[-4,5],HOLDS=[-11,3],KNEELS=[-7,3],LEAVES=[11,5],BASKET=[31,4]

// ---- the sheep of the game, as small as the people need it (husbandry.gd) ----
const SIZE=.76
const WOOL=[0x6f5a48,0xa58d6e,0xc4b190,0xd9c8ae,0xe9dcc8],SHORN=[0x86705e,0xc3b19c,0xdacdbb,0xe8dfd2,0xf4eee6],DARK=[0x120d0f,0x2b2020,0x423230,0x5f4b42]
const LINE=0x4a3a30,IRON=[0x33363f,0x5d626b,0x858b92,0xb9bdbc]
const coats=['sheep','shorn'].map((name,k)=>{
  const walk=clip(name+'-walk'),graze=clip(name+'-graze')
  return {
    walk:gait(walk,k?[2,15]:[4,15],8).map(({picture})=>({p:picture,foot:footing(walk[0],2)})),
    graze:graze.map(p=>({p,foot:footing(graze[0],2)}))
  }
})
// Sampled nine times a pixel: the most typical colour of the nine is taken,
// so that the picture stays as crisp as the large one. It turns about the
// hind feet when the sheep is lifted.
function sheep(s,[X,Y],{p,foot},{left=false,rise=0,stretch=1,wide=1}={}){
  const c=cos(rise),d=sin(rise),k=1/SIZE,heel=17
  s.fine(()=>{
    for(let y=-64;y<14;y++)for(let x=-44;x<44;x++){
      const seen=[]
      for(const v of [-.33,0,.33])for(const u of [-.33,0,.33]){
        const a=(x+u)/wide+heel,b=y+v,q=p.at(round((a*c-b*d-heel)*k+foot[0]),round((a*d+b*c)*k/stretch+foot[1]))
        if(q>=0)seen.push(q)
      }
      if(seen.length<5)continue
      const mean=[16,8,0].map(n=>seen.reduce((sum,q)=>sum+(q>>n&255),0)/seen.length)
      let best=0,least=1e9
      for(const q of seen){const e=[16,8,0].reduce((sum,n,i)=>sum+abs((q>>n&255)-mean[i]),0);if(e<least){least=e;best=q}}
      s.dot(fine(X)+(left?-x:x),fine(Y)+y,best)
    }
  })
}
const under=(s,[x,y],rx=9)=>shadow(s,x,y,rx,1.8,60)

// Locks of wool: every place belongs to the nearest one, light on its top
// left and with a line of shade under it.
function curls(x,y,size=6.4){
  const i=floor(x/size),j=floor(y/size)
  let one=99,two=99,dx=0,dy=0
  for(let b=j-1;b<=j+1;b++)for(let a=i-1;a<=i+1;a++){
    const u=(a+.2+.6*noise(a,b))*size-x,v=(b+.2+.6*noise(b,a+9))*size-y,e=hypot(u,v)
    if(e<one){two=one;one=e;dx=u;dy=v}else if(e<two)two=e
  }
  return (two-one<1.1&&dx+dy*1.4<0?-.22:0)+.03*(dx+dy)
}
// It sits on its rump, the belly to the right. u runs from the rump to the
// neck, v from the back to the belly. `edge(u)` is where the fleece still
// begins; right of it the skin is bare.
function sitting(s,[X,Y],{tilt=-.16,edge=()=>99,kick=0,nod=0}={}){
  const a=-PI/2+tilt,c=cos(a),d=sin(a),to=(u,v)=>[X+u*c-v*d,Y+u*d+v*c]
  const leg=(p,b,l,e,m)=>{bar(s,p,b,l,u=>1.15-.05*u,DARK);bar(s,along(p,b,l),e,m,u=>u>m-1.4?.95:.65,DARK)}
  leg(to(2.4,3.4),-.12+kick,6,.16+kick,4.6)
  leg(to(14,4),.5-kick*.6,3.6,1.5-kick,3.6)
  const [x,y]=to(9,0)
  shape(s,[2*x-24,2*y-26,2*x+24,2*y+24],(px,py)=>{
    const dx=px/2-X,dy=py/2-Y,u=dx*c+dy*d,v=dy*c-dx*d
    const from=edge(u),bare=v>from,ruff=.32*sin(u*2.7+v)+.25*sin(u*5.1)
    const q=(u-8.2)/9.4,neck=u>14?mix(5.2,2.6,(u-14)/7):0
    const wide=max(abs(q)<1?6.7*Math.sqrt(1-q*q):0,u<21.5?neck:0)*(bare?.86:1)+(bare?0:ruff)
    if(wide<=.4||abs(v-(u>14?(u-14)*.32:0))>wide)return null
    // The edge of the fleece is folded back and shows its clean side.
    if(!bare&&from<8&&v>from-2.4)return v>from-.5?0xa58d6e:v>from-1.6?0xfdf7ea:0xefe3cf
    const lit=.62-.045*v+.02*(u-8)-.5*max(0,abs(v)/wide-.72)
    return bare?shade(SHORN,lit+.1-(abs(hypot(u-4.4,v+1.4)-4.6)<.35&&v>-2?.24:0)+(v<from+1.1&&from>-7?-.22:0)+(noise(floor(u*1.1),floor(v*.8))<.12?-.09:0)):shade(WOOL,lit+.14+curls(px-fine(X),py-fine(Y)))
  },LINE)
  leg(to(3,5.2),.02-kick,5.6,.22-kick,4.8)
  leg(to(13.4,5),.8+kick*.5,3.8,1.9+kick,3.6)
  // The head hangs forward over the arm that holds it.
  const h=to(20.6,1.6+nod*.4),b=.3+nod*.12
  bar(s,along(h,b,-.6,-1),b+2.5,3.2,u=>.9-.12*abs(u-1.6),DARK)
  bar(s,along(h,b,-1.4),b,6.6,u=>u<2.4?2:u<5?2-.28*(u-2.4):1.25,DARK)
  bar(s,along(h,b,-1.9,-1.1),b-.1,2.6,1.35,edge(20)<0?SHORN:WOOL,{line:null})
  bar(s,along(h,b,.2,-.9),b+1.9,2.8,u=>.85-.1*u,DARK)
  s.fine(()=>s.dot(...along(h,b,2,-.6).map(fine),0xd9c8ae))
}

// ---- the fleece ----
// A heap or a spread of it on the ground, higher in the middle.
function heap(s,[x,y],rx,ry,rise,seed=0){
  if(rx<1)return
  const X=2*x,Y=2*y
  shape(s,[X-2*rx-2,Y-2*(ry+rise)-3,X+2*rx+2,Y+2*ry+2],(a,b)=>{
    const u=(a-X)/(2*rx)
    if(abs(u)>1)return null
    const arc=Math.sqrt(1-u*u),bump=.7*sin(a*.62+seed)+.5*sin(a*.31+2+seed),top=Y-2*(ry*arc+rise*arc)-bump,low=Y+2*ry*arc+.6*sin(a*.8+seed)
    if(b<top||b>low)return null
    return shade(WOOL,.86-.42*(b-top)/(low-top+1)+curls(a-X+seed*7,(b-Y)*1.3,6))
  },LINE)
}
// Rolled up from its right end: the turns show on the side to the viewer.
function roll(s,[x,y],r,turn){
  const X=2*x,Y=2*(y-r),R=2*r
  shape(s,[X-R-1,Y-R-1,X+R+1,Y+R+1],(a,b)=>{
    const e=hypot(a-X,b-Y)
    if(e>R+.4*sin(a+b))return null
    const w=((e/3.1-Math.atan2(b-Y,a-X)/(2*PI)+turn)%1+1)%1
    return w<.24?0xa58d6e:shade(WOOL,.95-.3*(e/R)-.02*(b-Y)*1.6)
  },LINE)
}
// Tied up, as it lies in the arms.
function bundle(s,[x,y],tied=1,flat=0){
  const X=2*x,Y=2*y,rx=13+2*flat,ry=9-2*flat
  shape(s,[X-rx-1,Y-ry-1,X+rx+1,Y+ry+1],(a,b)=>{
    const u=(a-X)/rx,v=(b-Y)/ry
    // The cord cuts into it at two places.
    const cut=tied?min(abs(u-.38),abs(u+.38)):1,r=u*u+v*v*(cut<.1?1.35:1)
    if(r>1)return null
    if(cut<.07)return v<-.1?0xb07a42:0x7a4a2a
    return shade(WOOL,.78-.26*v-.1*u+curls(a-X,b-Y,6)-(cut<.16?.16:0))
  },LINE)
}
function tuft(s,[x,y],size=1){
  shape(s,[2*x-4*size,2*y-3*size,2*x+4*size,2*y+3*size],(a,b)=>{
    const u=(a-2*x)/(3.4*size),v=(b-2*y)/(2.4*size)
    return u*u+v*v>1+.3*sin(a*2+b)?null:shade(WOOL,.72-.3*v)
  },LINE)
}

// One bent piece of iron: the bow springs the two blades open.
function shears(s,hand,angle,open){
  const back=along(hand,angle,-1.8)
  s.fine(()=>{
    for(let i=0;i<=12;i++){
      const a=angle+PI/2+i/12*PI,q=[2*back[0]+2*cos(a),2*back[1]+2*sin(a)]
      s.dot(q[0]-.6*cos(angle),q[1]-.6*sin(angle),0x24262c);s.dot(...q,0x858b92)
    }
  })
  for(const k of [-1,1]){
    const a=angle+k*(.04+.17*open)
    bar(s,along(back,angle,0,k*.8),a,2.6,.25,IRON,{line:0x24262c})
    bar(s,along(along(back,angle,0,k*.8),a,2.4),a,4,u=>.75-.17*u,IRON,{line:0x24262c})
  }
}
function basket(s,full,tool){
  const [x,y]=BASKET,X=2*x,Y=2*y
  shadow(s,x,y+.4,7,2)
  if(full)heap(s,[x,y-7.4],5.2*mix(.8,1,full),1.2,1+2.6*full,3)
  if(tool)shears(s,[x-1,y-9],PI*.42,.4)
  shape(s,[X-12,Y-17,X+12,Y+3],(a,b)=>{
    const t=(b-Y+15)/17,w=mix(11.5,8.6,clamp(t)),u=(a-X)/w
    if(abs(u)>1||b<Y-15+1.4*(1-u*u)-(full?0:1)||b>Y+2*Math.sqrt(1-u*u))return null
    if(b<Y-13+1.4*(1-u*u))return (a+b)%4<2?0xd39a55:0xa56a35
    const woven=(floor((a-X+40)/3)+floor((b-Y+40)/2))%2
    return shade([0x4a2a1b,0x74451f,0x9c6432,0xc58a4b],.66-.4*u+(woven?.16:-.12))
  },0x2b1a14)
}

// ---- what happens when ----
// How far the fleece is off at a height of the body, with the shears on the
// way from the neck to the rump.
const REACH=[17,1.5]
function cutting(f){
  const done=CUT.filter(t=>f>=t+9).length,i=CUT.findIndex(t=>f>=t&&f<t+9),line=j=>u=>7.6-15.4*SHARE[j]+.5*sin(u*.9+j)
  if(i<0)return line(done)
  const at=mix(...REACH,(f-CUT[i])/8)
  return u=>u>at?line(i+1)(u):line(i)(u)
}
const off=f=>SHARE[CUT.filter(t=>f>=t+9).length]

function scene(s,n,f,people){
  const full=f>=TOSS+8?1:0
  if(!f){basket(s,0,true);return}
  litter(s,[2,9],[12,2.6],16,[0,.2,.4,.6,.8,1][CUT.filter(t=>f>=t+9).length],{seed:8,ramp:WOOL,chips:true})
  basket(s,full,f<5||f>=TIE||!people)
  if(people)shepherd(s,n,f);else alone(s,f)
}

// The sheep where it goes by itself or by the hand at its neck. The grazing
// before and after belongs to the game (husbandry.gd), so that it goes on.
// The head by its height, 1 up. On the grass it plucks.
const nibble=(f,up)=>up>0?round(5*(1-up)):6+[0,1,2,3,4,5,6,7,6,5,4,3,2,1][(f>>1)%14]
const passing=f=>SPOT[1]-7*sin(PI*clamp((f-TROT)/(HOME-TROT)))
function ewe(s,f){
  const [woolly,bare]=coats
  if(f<LEAD-1){
    under(s,FLOCK);sheep(s,FLOCK,woolly.graze[nibble(f,ease(LEAD-9,LEAD-2,f))])
  }else if(f<STOP+4){
    const u=clamp((f-LEAD)/(STOP-LEAD)),x=mix(FLOCK[0],SPOT[0],u)
    under(s,[x,5]);sheep(s,[x,5],u>0&&u<1?woolly.walk[floor((f-LEAD)*.9)%8]:woolly.graze[0])
  }else if(f>=FREE+8){
    if(f<TROT){
      // It shakes itself from head to tail, and tufts fly.
      const k=f-FREE-10,wild=k>=0&&k<8?1-k/9:0
      under(s,SPOT);sheep(s,[SPOT[0]+wild*(k%2?.5:-.5),SPOT[1]],bare.graze[wild&&k%2?1:0],{stretch:1+.05*wild*(k%2?1:-1)})
      if(k>=0)for(let i=0;i<5;i++)falling(s,k-i*.6,[SPOT[0]-6+i*3.4,-9],7,{seed:i+20,drift:12*(noise(i,4)-.5)*2,ramp:WOOL,life:9})
    }else{
      // It turns round and trots off behind her back.
      const u=clamp((f-TROT-3)/(HOME-TROT-3)),x=mix(SPOT[0],FLOCK[0],u),y=passing(f)
      const turn=f<TROT+3?f-TROT:f>=HOME&&f<HOME+3?f-HOME:-1
      if(turn>=0){under(s,[x,y]);sheep(s,[x,y],bare.graze[0],{left:f<HOME?turn>1:turn<1,wide:[.75,.5,.75][turn]});return}
      under(s,[x,y])
      // It looks up while the fleece is pressed: that may take any time.
      const up=1-ease(HOME+3,HOME+10,f)+ease(PRESS-7,PRESS,f)-ease(TIE+2,TIE+9,f)
      sheep(s,[x,y-(u<1&&f%4<2?.5:0)],u<1?bare.walk[floor((f-TROT)*1.25)%8]:bare.graze[nibble(f,up)],{left:u<1})
    }
  }
}
// Without the shepherd the sheep stands and waits where it is.
function alone(s,f){
  if(f>=STOP+4&&f<FREE+8){
    heap(s,[SEAT[0]-3.4,SEAT[1]+2.4],9*off(f)+1,1.2+off(f),1.6*off(f))
    under(s,SPOT);sheep(s,SPOT,coats[+(off(f)>.5)].graze[0]);return
  }
  rest(s,f)
  if(f>=PRESS&&f<END){shadow(s,PACKED[0],LIES[1]+.6,7,1.6);bundle(s,PACKED,f>=TIE+4)}
  if(f<LEAD||f>=HOME)return
  const back=f>=TROT,at=back?[mix(SPOT[0],FLOCK[0],clamp((f-TROT-3)/(HOME-TROT-3))),passing(f)]:[mix(FLOCK[0],SPOT[0],clamp((f-LEAD)/(STOP-LEAD))),5]
  under(s,at);sheep(s,at,coats[+(f>=FREE)].graze[0],{left:back})
}
// The fleece on the ground, and what becomes of it.
const LIES=[-1,8.4]
function rest(s,f){
  if(f<FREE||f>=RISE&&f<END+99&&f>=END)return
  if(f<ROLL){
    const wide=ease(TROT+8,TROT+15,f),fold=ease(FOLD,FOLD+4,f)+ease(FOLD+5,FOLD+9,f)
    heap(s,[mix(SEAT[0]-3.4,LIES[0],wide),LIES[1]-.6],mix(10,14.5,wide)-1.6*fold,mix(2.2,2.6,wide)-.35*fold,mix(1.6,.6,wide)+.7*fold,2)
  }else if(f<PRESS){
    const u=(f-ROLL)/(PRESS-ROLL),x=mix(LIES[0]+10,LIES[0]-1,u),r=mix(1.6,4.7,Math.sqrt(u)),from=LIES[0]-11.5
    if(x-from>3)heap(s,[(from+x)/2,LIES[1]-.6],(x-from)/2,1.9,1.4,2)
    roll(s,[x,LIES[1]+1.4],r,u*2.4)
  }
}
const PACKED=[LIES[0]-1,LIES[1]-3.4]

function shepherd(s,n,f){
  if(f<LEAD){
    // The shears go from the basket into the belt, then over to the flock.
    const goal=[FLOCK[0]+4,1.6],u=clamp((f-6)/20),at=[mix(START[0],goal[0],u),mix(START[1],goal[1],u)],turned=f>5&&f<27
    const p={at,left:turned,lean:f<5?2.4:.6,dip:0,nod:f<5?1:.4,near:[at[0]+(turned?-3.5:4),at[1]-12],far:[at[0]+(turned?-4.5:3),at[1]-13]}
    if(f<5)p.near=keyed(f,[[1,[26,-7]],[2,[28.4,-6]],[5,[24,-9]]])
    if(u>0&&u<1){p.walk=f-6;p.near=[at[0]-3-2.4*sin(f*.8),at[1]-12];p.far=[at[0]-3+2.4*sin(f*.8),at[1]-13]}
    if(f>=27)p.near=[FLOCK[0]+9,-13]
    person(s,n,4,f,p,near=>{if(f>1&&f<5)shears(s,near,1.2,.1)})
    ewe(s,f);return
  }
  if(f<STOP+4){
    const x=mix(FLOCK[0],SPOT[0],clamp((f-LEAD)/(STOP-LEAD))),at=[x+4,1.6],on=f<STOP
    const p={at,lean:1.5,dip:0,nod:1,near:[x+9.4,-12.6],far:[x+9,-15]}
    if(on)p.walk=f-LEAD
    person(s,n,4,f,p);ewe(s,f)
    overarm(s,n,4,f,p,near=>grasp(s,n,near));return
  }
  if(f<SAT+4||f>=FREE&&f<FREE+8)return turning(s,n,f)
  if(f<FREE)return shearing(s,n,f)
  packing(s,n,f)
}
const grasp=(s,n,hand)=>s.fine(()=>knuckles(s,fine(hand[0]),fine(hand[1]),complexion(n,4),true))

// Both arms round the chest: she steps back and the sheep comes up against
// her knees. In the other direction she lets it down on its feet.
function turning(s,n,f){
  const back=f>=FREE,u=back?1-(f-FREE)/8:clamp((f-STOP-4)/(SAT-STOP-4)),up=ease(0,1,u)
  const at=[mix(SPOT[0]+4,HOLDS[0],up),mix(1.6,HOLDS[1],up)]
  const p={at,lean:mix(5,7,up)-(back?3*(1-up):0),dip:mix(3,2,up),nod:1.6}
  if(!back&&u>0&&u<1)p.walk=f-STOP
  const heel=[SPOT[0]-8.5,SPOT[1]],rise=1.25*up
  const chest=u<.55?along(along(heel,-rise,12),-rise-PI/2,8):along(SEAT,-PI/2+mix(.5,-.16,(u-.55)/.45),14)
  p.near=[chest[0]+1.4,chest[1]+1.4];p.far=[chest[0]+1,chest[1]-2]
  if(back){p.at=HOLDS;p.lean=7*up+1;p.near=[mix(HOLDS[0]+6,p.near[0],up),mix(-13,p.near[1],up)];p.far=[mix(HOLDS[0]+6,p.far[0],up),mix(-15,p.far[1],up)]}
  if(back)rest(s,f)
  person(s,n,4,f,p)
  under(s,[mix(SPOT[0],SEAT[0],up),5],mix(9,7,up))
  const bare=back
  if(u<.55)sheep(s,SPOT,coats[+bare].graze[0],{rise});else sitting(s,SEAT,{tilt:mix(.5,-.16,(u-.55)/.45),edge:bare?()=>-9:()=>99,kick:.5*sin(f*1.7)*(1-up)})
  if(u<.98||!back)overarm(s,n,4,f,p,near=>grasp(s,n,near))
}

function shearing(s,n,f){
  const all=[...EVEN,...CUT].sort((a,b)=>a-b),start=all.filter(t=>t<=f).at(-1)??EVEN[0],k=f-start,edge=cutting(f)
  const a=-PI/2-.16,place=(u,v)=>[SEAT[0]+u*cos(a)-v*sin(a),SEAT[1]+u*sin(a)+v*cos(a)]
  const p={at:HOLDS,boots:[[-3.6,1,0],[3.6,-.6,0]],nod:2}
  // Down with three bites of the blades in eight pictures, back up in four.
  const low=k<=8?k/8:1-ease(8,12,k),stroke=CUT.includes(start)?CUT.indexOf(start)+1:CUT.filter(t=>t<start).length
  const line=7.6-15.4*SHARE[stroke],tossing=f>=TOSS&&f<TOSS+10
  const tip=place(mix(...REACH,low),clamp((line+6.4)/12.8)*11.4-5.7+(k>8?1.6*sin(PI*(k-8)/4):0))
  const angle=PI*.5+.1-.02*line
  let hand=along(tip,angle,-5)
  p.lean=6+1.6*low;p.dip=2+2.6*low
  p.far=place(19.4,1.4)
  const bite=k>=0&&k<8?[1,.55,.05,.7][floor(k*1.5)%4]:.8
  if(f<EVEN[0]){const u=ease(SAT+4,EVEN[0],f);hand=[mix(-8,hand[0],u),mix(-12,hand[1],u)]}
  if(tossing){
    // The wool of the belly is of little use in the fleece: into the basket.
    const g=f-TOSS,q=keyed(g,[[0,place(5,5)],[2,place(7,2)],[4,[4,-17],'in'],[6,[2,-15]],[10,along(place(REACH[0],line),angle,-5)]])
    hand=q;p.lean=mix(8,5,clamp(g/4));p.dip=mix(4,1,clamp(g/4))
  }
  p.near=hand
  heap(s,[SEAT[0]-3.4,SEAT[1]+2.4],9*off(f)+1,1.2+off(f),1.6*off(f))
  person(s,n,4,f,p)
  under(s,SEAT,7)
  sitting(s,SEAT,{edge,kick:.05*sin(f*PI/6),nod:.6*sin(f*PI/6)})
  // What is off slides down over the rump on the heap.
  if(off(f)>.3)heap(s,[SEAT[0]-3.2,SEAT[1]+2.8],6*off(f)+1,1,1.2+.8*off(f),5)
  overarm(s,n,4,f,p,near=>{
    if(tossing&&f<TOSS+4)tuft(s,[near[0]+1.5,near[1]+1],1.5)
    else if(!tossing)shears(s,near,angle,bite)
    grasp(s,n,near)
  })
  if(tossing&&f>=TOSS+4){
    const g=(f-TOSS-4)/5;if(g<1)tuft(s,[mix(5,BASKET[0],g),mix(-18,-6,g)-13*sin(PI*g)*.8],1.5)
  }
  if(!tossing&&k>=2)for(const [i,t] of [[0,2],[1,5]])falling(s,k-t+1,[tip[0]+1,mix(-12,0,t/8)],8,{seed:i+start%3,drift:5,ramp:WOOL,life:11-t})
}

// Flat on the ground, folded in, rolled, pressed, tied and up in the arms.
function packing(s,n,f){
  const kneel=ease(TROT+2,TROT+8,f)-ease(RISE,RISE+7,f)
  const p={at:[mix(HOLDS[0],KNEELS[0],ease(TROT+1,TROT+7,f)),3],lean:1+3.4*kneel,dip:8*kneel,nod:.6+1.2*kneel}
  // Down on the near knee, the other foot in front.
  if(f<RISE+7)p.boots=[[mix(-3.6,-7,kneel),1,0],[mix(3.6,5,kneel),mix(-.6,0,kneel),0]]
  const [x,y]=p.at
  if(f<FOLD){
    // Pulled out to both sides first.
    const u=ease(TROT+8,TROT+15,f)
    p.near=[mix(x+5,LIES[0]+6*u,kneel),mix(-13,4,kneel)];p.far=[mix(x+6,LIES[0]-2+4*u,kneel),mix(-15,1,kneel)]
  }else if(f<ROLL){
    const k=f-FOLD,g=k<5?k/4:(k-5)/4,lift=3*sin(PI*clamp(g)),side=k<5?-1:1
    p.near=[LIES[0]+side*mix(10,3,clamp(g)),3.6-lift];p.far=[LIES[0]+side*mix(8,2,clamp(g)),1-lift]
  }else if(f<PRESS){
    // Hand over hand towards the knees.
    const u=(f-ROLL)/(PRESS-ROLL),c=mix(LIES[0]+10,LIES[0]-1,u),r=mix(1.6,4.7,Math.sqrt(u)),k=(f-ROLL)%4
    p.near=[c+1.4-[0,.8,1.6,.4][k],LIES[1]+1-2*r-[0,0,0,1.6][k]];p.far=[c+2-[1.4,.2,0,.8][k],LIES[1]-.6-2*r-[0,1.6,0,0][k]]
  }else if(f<TIE){
    const k=f-PRESS,down=[1,1,.7,.2,0,0,.3,.7,1,1][k%10]
    p.near=[PACKED[0]+2.4,PACKED[1]-5+1.4*down];p.far=[PACKED[0]-1.4,PACKED[1]-6+1.4*down];p.dip=7+1.4*down;p.lean=3.4+1.4*down
  }else if(f<RISE){
    const k=(f-TIE)%10,wide=[0,0,.2,.7,1,1,1,.6,.2,0][k]
    p.near=[PACKED[0]+1+7*wide,PACKED[1]-3-2.4*wide];p.far=[PACKED[0]-1-5*wide,PACKED[1]-4-2.4*wide];p.lean=4.6-1.4*wide
  }else{
    const u=ease(RISE,RISE+7,f),go=clamp((f-RISE-7)/(END-RISE-7)),at=[mix(KNEELS[0],LEAVES[0],go),mix(3,LEAVES[1],go)]
    p.at=at;if(go>0&&go<1)p.walk=f-RISE-7
    const c=[mix(PACKED[0],at[0]+6,u),mix(PACKED[1],at[1]-14.5,u)]
    p.near=[c[0]+1,c[1]+2.6];p.far=[c[0]+3,c[1]+1.4];p.lean=mix(4.4,-.4,u);p.nod=mix(1.8,0,u)
    ewe(s,f);person(s,n,4,f,p,()=>bundle(s,c));return
  }
  const front=passing(f)>3
  if(!front)ewe(s,f)
  person(s,n,4,f,p)
  if(front)ewe(s,f)
  rest(s,f)
  if(f>=PRESS){
    const k=(f-PRESS)%10,down=f<TIE?[1,1,.7,.2,0,0,.3,.7,1,1][k]:0
    shadow(s,PACKED[0],LIES[1]+.6,7,1.6);bundle(s,[PACKED[0],PACKED[1]+.8*down],f>=TIE+4,.5*down)
    if(f>=TIE&&f<RISE){
      s.fine(()=>{for(const [q,e] of [[p.near,.38],[p.far,-.38]])s.line(...q.map(fine),fine(PACKED[0]+e*6.5),fine(PACKED[1]-3.6),0xb07a42)})
    }
  }
  overarm(s,n,4,f,p,near=>grasp(s,n,near))
}

sheet('shearing',COUNT,(s,n,f)=>scene(s,n,f,true),(s,f)=>scene(s,0,f,false))
const heard=p=>(p-1)/(COUNT-2)
cues('shearing',COUNT,[['fleece',heard(LEAD)],...[...EVEN,...CUT].sort((a,b)=>a-b).map(p=>['scrape',heard(p+2)]),['fleece',heard(TROT)],['cloth',heard(ROLL+2)],['cloth',heard(TIE+4)]])
// Where the game lets it graze, and the pictures in which it is elsewhere.
appendFileSync('game/art/shearing_atlas.gd','\nconst FLOCK := Vector2('+FLOCK+')\nconst LED := '+LEAD+'\nconst BACK := '+HOME+'\n')
