import {sheet,cues,ease,mix} from './yard.mjs'
import {wearer} from './identity.mjs'
import {track,noise,rod,limb,shadow,fall,walk,stroll,person,basket,pine,linen} from './homestead.mjs'

// A fruit tree of the yard's own with a ladder in its crown (2026-12-23). The
// picker climbs, takes one fruit after the other off the twigs into a bag at
// the hip, climbs down and rolls them into the basket.
const {round,floor,sin,cos,abs,max,min,hypot,sqrt,PI}=Math
const COUNT=272,LAST=COUNT-2,END=round(.99*LAST)+1,HEADROOM=28
const HOME=[24,3],TRUNK=[-25,-3],FOOT=[8,3],BASKET=[38,5],SIDE=[26,3]
const RUNG=6,SLANT=-.36,RAILS=[5,1.6],LADDER=50
const UP=9,STEP=6,DOWN=5,PLUCK=14
// Rungs climbed, then how many fruits are taken from there.
const HIGH=4,LOW=3,MORE=4,TOPMOST=3
const FIRST=UP+STEP*HIGH,HIGHER=FIRST+PLUCK*LOW,SECOND=HIGHER+STEP,LAST_CLIMB=SECOND+PLUCK*MORE,THIRD=LAST_CLIMB+STEP
const DESCENT=THIRD+PLUCK*TOPMOST,GROUND=DESCENT+DOWN*(HIGH+2),POUR=GROUND+8,TIDY=POUR+20
// The second fruit of the lower and the third of the middle stand come from
// between the leaves: nothing is missing outside, so they can be repeated.
const FRUITS=[
  [[-13,-52],[-12,-41,1],[-13,-46]],
  [[-17,-57],[-15,-46],[-16,-52,1],[-13,-62]],
  [[-20,-63],[-18,-52],[-17,-67]]
]
const PICKS=FRUITS.flatMap((list,i)=>list.map((p,k)=>({p,at:[FIRST,SECOND,THIRD][i]+PLUCK*k+5})))
const OTHERS=[[-44,-46],[-40,-56],[-35,-41],[-33,-50],[-30,-62],[-28,-36],[-24,-56],[-25,-45],[-38,-36],[-7,-36],[-20,-38],[-5,-55],[-31,-68],[-46,-39]]

const greens=[
  [0x16221a,0x243924,0x325029,0x466a32,0x62853d,0x86a64e,0xaec66c],
  [0x1c2a18,0x2f4522,0x466029,0x5f7d33,0x7d9a40,0xa0b854,0xc9d77c],
  [0x17261f,0x25402d,0x355a35,0x4b733c,0x6b8e45,0x92aa56,0xbcc977],
  [0x14241e,0x1f3b2c,0x2d5539,0x417245,0x5e8e51,0x86ab62,0xb3cc82],
  [0x18251a,0x264026,0x37592e,0x4e7337,0x6c8d42,0x92aa55,0xbecb7b]
]
const barks=[[0x2a1b1a,0x4b3229,0x6a4a38,0x866249,0xa27f60,0xbd9d7c,0xd9be9c],[0x33211b,0x5b3b29,0x7e5538,0x9d7049,0xb98d60,0xd2ab7e,0xeccda4]]
// Lobes of the crown [x,y,rx,ry] and the way of the trunk for every people:
// clipped round, many-stemmed, low and wind-bent, in tiers, wide and crooked.
const habits=[
  {lobes:[[-23,-50,21,17],[-34,-44,12,11],[-13,-45,11,11],[-23,-61,14,9]],stems:[[[0,0],[1,-12],[0,-24],[2,-36]]]},
  {lobes:[[-32,-47,15,12],[-14,-49,13,12],[-23,-58,17,11],[-24,-42,15,9],[-39,-40,9,7]],stems:[[[-1,0],[-4,-14],[-8,-26],[-9,-38]],[[1,0],[3,-13],[7,-24],[10,-36]],[[0,0],[0,-16],[1,-34]]]},
  {lobes:[[-27,-49,20,13],[-13,-50,12,12],[-38,-42,11,9],[-20,-59,15,9]],stems:[[[0,0],[-3,-9],[2,-19],[-1,-28],[4,-38]]]},
  {lobes:[[-35,-39,13,7],[-13,-42,12,7],[-27,-51,17,8],[-12,-54,10,7],[-22,-64,14,8]],stems:[[[0,0],[3,-12],[-2,-24],[3,-38],[1,-52]]]},
  {lobes:[[-36,-45,13,12],[-24,-53,17,13],[-12,-48,12,12],[-30,-63,11,7],[-16,-62,9,7],[-20,-39,12,7]],stems:[[[0,0],[2,-10],[-3,-20],[-9,-32]],[[2,-9],[6,-20],[9,-34]]]}
]
const crowns={},hanging=[]
function crown(k,phase){
  const key=k+':'+phase
  if(crowns[key])return crowns[key]
  const {lobes}=habits[k],balls=[]
  for(const [a,[cx,cy,rx,ry]] of lobes.entries())for(let i=0;i<26;i++){
    const r=sqrt((i+.6)/26),t=i*2.39996+a
    const x=2*(cx+rx*r*cos(t)*.86),y=2*(cy+ry*r*sin(t)*.84),z=1-r*.7
    balls.push({x:x+round(.8*sin(phase*PI/4+x*.06)),y,r:7.5+3.5*noise(i,a+k*7),z:z+a*.02+noise(i,a)*.25})
  }
  balls.sort((p,q)=>p.z-q.z)
  const pixels=new Map(),mid=-100
  for(const b of balls)for(let j=-13;j<=13;j++)for(let i=-13;i<=13;i++){
    const u=i/b.r,v=j/(b.r*.86),d=u*u+v*v,x=round(b.x)+i,y=round(b.y)+j
    if(d>1||d>.72&&noise(floor(x/2),floor(y/2)+3)>.55)continue
    const lit=-.5*u-.72*v+.45*sqrt(1-d),leaf=noise(floor((x+floor(y/2)%2)/2),floor(y/2)+k)
    const depth=(x+46)*.012+(y-mid)*.022
    pixels.set(y*1000+x,round(2.5+2.1*lit+1.7*(leaf-.5)-depth))
  }
  const list=[]
  for(const [p,v] of pixels){
    const edge=!pixels.has(p-1)||!pixels.has(p+1)||!pixels.has(p-1000)||!pixels.has(p+1000)
    const y=round(p/1000),x=p-y*1000
    list.push([x,y,edge?0:max(1,min(6,v))])
  }
  const bears=([u,v])=>pixels.has(round(2*v)*1000+round(2*u))
  if(!FRUITS.flat().every(bears))throw Error('A fruit without a twig in the tree of '+k)
  hanging[k]=OTHERS.filter(bears)
  return crowns[key]=list
}
const reds=[[0x4c1518,0xa32222,0xd83a2c,0xf98a5c],[0x4c1518,0xb12a1f,0xe2512d,0xffab66]]
function apple(s,x,y,kind=0,r=2.4){
  s.fine(()=>{
    const [edge,dark,body,shine]=reds[kind],u=round(2*x),v=round(2*y),w=round(r)
    for(let j=-w-1;j<=w+1;j++)for(let i=-w-1;i<=w+1;i++){
      const d=hypot(i,j)
      if(d<=r+.9)s.dot(u+i,v+j,d>r?edge:i+j>1.6?dark:i+j<-1.9?shine:body)
    }
  })
}
const phase=f=>floor(f/4)%8
function tree(s,n,f){
  const k=wearer(n),bark=barks[k===1||k===3?1:0],[x,y]=TRUNK
  shadow(s,x+2,y+1,46,12,.4)
  const leaves=crown(k,phase(f))
  // Twigs first, then the leaves hang over them.
  for(const [a,b] of [[-6,1.2],[5.5,1.6],[-1.5,2.4]])rod(s,[x+a*.35,y-3.4],[x+a,y+b],2.6,bark,1)
  for(const stem of habits[k].stems)limb(s,stem.map(p=>[x+p[0],y+p[1]]),stem.map((_,i)=>max(1.6,(habits[k].stems.length>1?4:5.4)-i*1.05)),bark,2)
  s.fine(()=>{
    for(const [u,v,c] of leaves)s.dot(u,v,greens[k][c])
    // Branches show through the gaps.
    const px=2*x,py=2*y
    for(const stem of habits[k].stems){
      const [a,b]=stem.slice(-2)
      for(let i=0;i<=26;i++)if(noise(i>>2,k)>.62)for(let q=-1;q<=1;q++)s.dot(px+2*mix(a[0],b[0],i/26)+q,py+2*mix(a[1],b[1],i/26),bark[q<0?4:q?1:3])
    }
  })
}
const swayed=(x,f)=>.4*sin(phase(f)*PI/4+2*x*.06)
function fruits(s,n,f){
  for(const [x,y] of hanging[wearer(n)])apple(s,x+swayed(x,f),y)
  for(const {p,at} of PICKS)if(!p[2]&&f<at)apple(s,p[0]+swayed(p[0],f)+(f>=at-2?.5:0),p[1]+(f>=at-2?.6:0))
}
// Leaves in front of whoever stands in the crown.
function spray(s,n,f,x,y,count,seed){
  const g=greens[wearer(n)]
  s.fine(()=>{
    for(let i=0;i<count;i++){
      const a=noise(i,seed)*2*PI,r=noise(i,seed+1)*7,u=round(2*x+r*cos(a)*1.4+.8*sin(phase(f)*PI/4+i)),v=round(2*y+r*sin(a)),c=3+floor(noise(i,seed+2)*3.4)
      s.dot(u-1,v+1,g[0]);s.dot(u,v+1,g[1]);s.dot(u+1,v+1,g[0]);s.dot(u-1,v,g[c-1]);s.dot(u,v,g[c]);s.dot(u+1,v,g[c-1]);s.dot(u,v-1,g[min(6,c+1)])
    }
  })
}

const on=h=>[FOOT[0]+SLANT*h,FOOT[1]-h]
function ladder(s){
  const a=on(0),b=on(LADDER),o=RAILS
  shadow(s,a[0],a[1]+.5,12,3,.3)
  rod(s,[a[0]-o[0]/2,a[1]-o[1]/2],[b[0]-o[0]/2,b[1]-o[1]/2],1.4,pine)
  for(let h=RUNG;h<LADDER-1;h+=RUNG){const p=on(h);rod(s,[p[0]-o[0]/2,p[1]-o[1]/2],[p[0]+o[0]/2,p[1]+o[1]/2],1,pine)}
  rod(s,[a[0]+o[0]/2,a[1]+o[1]/2],[b[0]+o[0]/2,b[1]+o[1]/2],1.4,pine)
}
function store(s,f){
  const poured=f?ease(POUR+4,POUR+15,f):0
  shadow(s,BASKET[0]+2,BASKET[1]+1,46,8,.34)
  heaped(s,53,1,1,5);heaped(s,...BASKET,.25+.75*poured,1)
}
function heaped(s,x,y,full,seed){
  basket(s,x,y,17,17,{depth:7-5*min(1,full*1.4),paint:()=>0x3a1a1a})
  const n=round(5+13*full),list=[]
  for(let i=0;i<n;i++){const r=sqrt((i+.5)/n),a=i*2.4+seed;list.push([r*cos(a)*6.4,r*sin(a)*2.1-(1-r)*3.4*full])}
  list.sort((p,q)=>p[1]-q[1])
  for(const [i,[u,v]] of list.entries())apple(s,x+u,y-8.5+2.6*(1-min(1,full*1.4))+v,i%3?0:1,2.6)
}
// The bag hangs from the far shoulder and fills up.
function bag(s,x,y,full,d,tip=0,shoulder=null){
  s.fine(()=>{
    const u=2*x,v=2*y,w=round(6+2.4*full),h=round(7+2.4*full),c=cos(tip),z=sin(tip)
    if(shoulder)s.line(2*shoulder[0],2*shoulder[1],u-2*d,v-h+2,linen[1])
    for(let j=-h-3;j<=h+3;j++)for(let i=-w-4;i<=w+4;i++){
      const p=i*c+j*z,q=-i*z+j*c,e=(p/w)**2+(q>0?(q/h)**2:0)
      if(q<-h*.8||q>h||e>1)continue
      const edge=((abs(p)+1)/w)**2+(q>0?((q+1)/h)**2:0)>1||q<-h*.8+1
      s.dot(u+i,v+j,edge?linen[0]:linen[max(1,min(5,round(3.5-1.6*p/w-1.2*q/h+(floor(q)%3?0:-.5))))])
    }
  })
  if(full>.3&&!tip)for(const [i,a] of [[-1.6,0],[1.4,.2],[0,-.8]].entries())if(full>.3+i*.2)apple(s,x+a[0],y-4.4+a[1],i%2,2)
}

const taken=f=>PICKS.filter(q=>f>=q.at+5).length/PICKS.length
// Standing on the ladder with `h` below the feet; one boot is on its way.
function climber(s,n,f,h,from,to,u,hand,fruit){
  const mid=on(h),at=[round(mid[0]+3),round(mid[1])]
  const lift=u>0&&u<1?sin(PI*u):0,rung=q=>{const p=on(q);return [(at[0]-p[0]),p[1]-at[1],0]}
  const moving=on(mix(from,to,ease(0,1,u))),other=rung((from+to)/2)
  const move=[at[0]-moving[0]-2.4*lift+1,moving[1]-at[1]-1.6*lift,1.6*lift]
  const odd=round((from+to)/2/RUNG)%2
  const grab=q=>{const p=on(q);return [p[0]+RAILS[0]/2,p[1]+RAILS[1]/2]}
  const back=q=>{const p=on(q);return [p[0]-RAILS[0]/2,p[1]-RAILS[1]/2]}
  const hold=RUNG*round((h+22)/RUNG)
  const near=hand??grab(odd?hold:hold+RUNG*.7*sin(PI*u)),far=back(hand?hold+3:odd?hold+RUNG*.7*sin(PI*u):hold+2)
  person(s,n,7,0,at,{near,far,left:true,lean:hand?2:1,dip:.4+.6*lift,nod:hand&&hand[1]<at[1]-24?-1:0,aloft:true,
    boots:odd?[move,other]:[other,move],grips:2},()=>{
    bag(s,at[0]+1.4,at[1]-11,taken(f),-1,0,[at[0]-1,at[1]-25])
    if(fruit)apple(s,near[0]-1.2,near[1]-1.2)
  })
  return at
}
function picking(s,n,f,h,start,list){
  const k=min(list.length-1,floor((f-start)/PLUCK)),u=f-start-k*PLUCK,[x,y,deep]=list[k],mid=on(h)
  const at=[round(mid[0]+3),round(mid[1])],hip=[at[0]+.5,at[1]-15]
  const hand=track(u,[0,hip],[3.4,[x+1.2,y+1.4]],[5,[x+1.6,y+2]],[7,[x+4,y+4.5],'blow'],[10,[hip[0]-1.5,hip[1]-1]],[11.5,[hip[0]+.5,hip[1]+2]],[14,hip])
  climber(s,n,f,h,h-RUNG,h,1,hand,u>=5&&u<11)
  // The twig springs back, and a leaf or two come down.
  if(deep&&u>=2&&u<7)spray(s,n,f,x-.5,y+1,12,k+9)
  if(u>=4&&u<8)spray(s,n,f,x-3+(u<6?.5:-.5),y-1.5,5,k)
  fall(s,u,{from:5,to:7,count:3,origin:()=>[x,y+2],spread:[1.6,.4],floor:-1,colors:[greens[wearer(n)][4],greens[wearer(n)][5]],size:1,rest:0,g:.42,seed:k+floor(h)})
}

function scene(s,n,f,people){
  tree(s,n,f);fruits(s,n,f);ladder(s);store(s,f)
  if(!f||!people)return
  const inFront=()=>{spray(s,n,f,-12,-36,16,3);spray(s,n,f,-6,-41,9,31)}
  if(f<UP){const at=walk(f,[[1,...HOME],[UP-1,FOOT[0]+3,FOOT[1]]]);stroll(s,n,7,at);bag(s,at.x+1.4,at.y-11,0,-1,0,[at.x-1,at.y-25]);return}
  const go=(start,steps,from,down)=>{
    // Every step brings one boot past the other to the next rung.
    const l=down?DOWN:STEP,k=min(steps-1,floor((f-start)/l)),u=(f-start-k*l+.5)/l,base=from+(down?-k:k)
    const a=RUNG*(base+(down?1:-1)),b=RUNG*(base+(down?-1:1)),h=RUNG*(base+(down?-u:u))
    climber(s,n,f,max(0,h),max(0,a),max(0,b),u)
  }
  if(f<FIRST)go(UP,HIGH,0)
  else if(f<HIGHER)picking(s,n,f,RUNG*HIGH,FIRST,FRUITS[0])
  else if(f<SECOND)go(HIGHER,1,HIGH)
  else if(f<LAST_CLIMB)picking(s,n,f,RUNG*(HIGH+1),SECOND,FRUITS[1])
  else if(f<THIRD)go(LAST_CLIMB,1,HIGH+1)
  else if(f<DESCENT)picking(s,n,f,RUNG*(HIGH+2),THIRD,FRUITS[2])
  else if(f<GROUND)go(DESCENT,HIGH+2,HIGH+2,true)
  if(f<GROUND){if(f>=FIRST-8&&f<DESCENT+10)inFront();return}
  if(f<POUR){const at=walk(f,[[GROUND,FOOT[0]+3,FOOT[1]],[POUR-1,...SIDE]]);stroll(s,n,7,at);bag(s,at.x+1.4,at.y-11,1,1,0,[at.x-1,at.y-25]);return}
  if(f<TIDY){
    // Both hands on the bag: over the rim with it, and the fruit rolls out.
    const u=f-POUR,tip=1.75*ease(3,8,u)*(1-ease(15,20,u)),left=1-ease(5,15,u),shake=u>11&&u<16?.8*sin(u*PI):0
    const p=track(u,[0,[SIDE[0]+1.4,SIDE[1]-11]],[5,[SIDE[0]+8,SIDE[1]-15]],[15,[SIDE[0]+8.6,SIDE[1]-15.4]],[20,[SIDE[0]+1.4,SIDE[1]-11]])
    const grabbed=ease(0,3,u)-ease(17,20,u),q=[p[0],p[1]+shake]
    person(s,n,7,0,SIDE,{near:[q[0]-1.5-2*(1-grabbed),q[1]+3*cos(tip)-1.5*(1-grabbed)],far:[q[0]+3*sin(tip)+1,q[1]-3],lean:1.6*ease(0,6,u)-1.6*ease(15,20,u),dip:1,nod:1,grips:grabbed>.5?2:0},()=>bag(s,q[0],q[1],left,1,tip,[SIDE[0]-1,SIDE[1]-24]))
    for(let i=0;i<12;i++){
      const born=6+i*.75,age=u-born,over=[q[0]+4.5,q[1]+.6],land=[BASKET[0]+(noise(i,3)-.5)*9,BASKET[1]-9+(noise(i,4)-.5)*2]
      if(age<0||age>3.2)continue
      const t=min(1,age/2.2);apple(s,mix(over[0],land[0],t),mix(over[1],land[1],t*t)-1.6*sin(PI*t)*.6,i%3?0:1,2.4)
    }
    return
  }
  // A last look: the fruit is laid level with the flat hand.
  const u=f-TIDY,b=ease(1,5,u)-ease(END-TIDY-9,END-TIDY-2,f-TIDY),z=2.6*sin(u*2*PI/9)
  person(s,n,7,0,SIDE,{near:[mix(SIDE[0]+2,BASKET[0]-3+z,b),mix(SIDE[1]-12.5,BASKET[1]-11.6,b)],far:[SIDE[0]+3+4*b,SIDE[1]-13+2.5*b],lean:3*b,dip:1.8*b,nod:b>.3?1:0,grips:b>.6?1:0},()=>bag(s,SIDE[0]-1+b,SIDE[1]-11,0,1,0,[SIDE[0]-1,SIDE[1]-24]))
}

sheet('picking',COUNT,(s,n,f)=>scene(s,n,f,true),(s,f,t,n)=>scene(s,n,f,false),true,HEADROOM)
const at=f=>(f-1)/LAST
cues('picking',COUNT,[...PICKS.map(q=>['pick',at(q.at)]),['fall',at(POUR+8)]])
