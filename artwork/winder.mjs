import {actor,at,cues,sheet,ink,wood,oak,sun,light,iron,steel,shine,sin,cos,ease,mix} from './yard.mjs'
import {creel,ore,seams} from './ore.mjs'
import {woods} from './timber-frame.mjs'
import {tint} from './pixels.mjs'
import {haft,hammerhead,masonry,noise,sledging,slim,swing,track,wall,way,STANCE} from './emberwork.mjs'

// The miner's yard (2026-12-23; before, the bucket hung from nothing beside
// a wheel that moved nothing). A shaft with a collar of logs, a windlass over
// it, a rope that winds on the drum. Up comes the ore, it is broken on a
// stone and sorted into the basket. The same work for all four mines.
const {round,floor,PI,max,min,sqrt}=Math
const COUNT=256,LAST=COUNT-2,TURN=10,BEAT=12
const SHAFT=[-41,0],DRUM=[-33,-20],WINDING=[-19,5],ROPE=DRUM[0]-4
const STONE=[17,0],TOP=-11,BREAK=[-3,4],BASKET=[36,9],PAIL=[7,12]
const UP=50,OFF=60,TIP=74,DOWN=84,TAKE=92,HITS=[108,120,132,144,156],SORT=168,LAID=5,END=SORT+LAID*BEAT
const angle=f=>{const a=2*PI*((f-1)%TURN)/TURN;return a+.32*sin(a)}
const wound=f=>f<UP?floor((f-1)/TURN)*2*PI+angle(f):10*PI
// The bucket comes out of the dark only for the last turns.
const HIGH=-11.5,height=f=>mix(-3,HIGH,ease(27,UP,f))

function collar(s,front){
  at(s,...SHAFT,()=>s.fine(()=>{
    const p=woods(s.joinery??0),w=22
    const log=(y,a,b)=>{s.rect(a-1,y-1,b-a+3,8,ink);for(let j=0;j<6;j++)s.line(a,y+j,b,y+j,[p[4],p[3],p[3],p[2],p[2],p[1]][j]);for(let i=a+3;i<b-4;i+=9)s.line(i,y+2+(i&1),i+4,y+2+(i&1),p[1]);for(const u of [a,b]){s.ellipse(u,y+3,3,3,ink);s.ellipse(u,y+3,2,2,p[4]);s.dot(u,y+3,p[2])}}
    if(!front){
      s.ellipse(1,4,30,7,0x211810,100)
      log(-17,-w+3,w-3)
      s.poly([[-w,-6],[-w+5,-13],[w-5,-13],[w,-6]],0x0d090c,ink)
      // The side logs run to the back.
      for(const d of [-1,1])for(let j=0;j<4;j++)s.line(d*(w-j),-7,d*(w-5-j),-14,j===0||j===3?ink:p[3])
      for(let j=0;j<5;j++)s.line(-w+5+j,-12+j,w-5-j,-12+j,[0x3a2a22,0x2a1d1a,0x1d1415,0x140e11,0x0d090c][j])
      return
    }
    for(const y of [-7,0])log(y,-w,w)
  }))
}
function legs(s,back){
  const [x,y]=DRUM,d=back?[2,-8]:[0,0]
  for(const k of [-1,1])slim(s,[x+d[0]+k*8.5,3+d[1]],[x+d[0]-k*.8,y-1+d[1]*.6],...((p=>back?[p[1],p[2]]:[p[3],p[4]])(woods(s.joinery??0))),1)
  if(!back)slim(s,[x-6,-3],[x+6,-3],woods(s.joinery??0)[2],woods(s.joinery??0)[3])
}
function drum(s,turn){
  const [x,y]=DRUM
  s.fine(()=>{
    const a=2*x,b=2*y,p=woods(s.joinery??0)
    // The drum lies away from us: seven rounds of rope on a log.
    for(let k=7;k>=0;k--){
      const u=a+round(k*.6),v=b-k
      s.ellipse(u,v,k%7?7:9,k%7?7:9,ink);s.ellipse(u,v,k%7?6:8,k%7?6:8,k%7?(k%2?0xb99763:0xd9bb83):p[3])
    }
    s.ellipse(a,b,7,7,p[4]);s.ellipse(a,b,6,6,p[3])
    for(let i=0;i<3;i++){const q=turn+i*PI/3;s.line(a-6*cos(q),b-6*sin(q),a+6*cos(q),b+6*sin(q),p[1])}
  })
}
const grip=turn=>[DRUM[0]+5.5*cos(turn),DRUM[1]+5.5*sin(turn)]
function crank(s,turn){
  const h=grip(turn)
  slim(s,DRUM,h,0x6a6371,0xb5afb8)
  s.fine(()=>{s.ellipse(2*DRUM[0],2*DRUM[1],2,2,ink);s.dot(2*DRUM[0],2*DRUM[1],0xd9d4cf);s.ellipse(2*h[0],2*h[1],2,2,ink);s.ellipse(2*h[0],2*h[1],1,1,0xe0b06a)})
}
function rope(s,end,turn){
  s.fine(()=>{
    const x=2*ROPE,k=round(turn/(2*PI)*36)
    for(let y=2*DRUM[1];y<=2*end;y++){s.dot(x-1,y,ink);s.dot(x+1,y,ink);s.dot(x,y,((y+k)%6+6)%6<3?0xd9bb83:0x9a7748)}
  })
}

// x,y is the middle of the rim; `lean` turns it over.
function pail(s,[x,y],vein,full,lean=0,handle=true){
  s.fine(()=>{
    const c=cos(lean),d=sin(lean),p=(a,b)=>[2*x+a*c-b*d,2*y+a*d+b*c]
    if(handle){for(const k of [-1,1])s.line(...p(k*9,1),...p(k*2,-9),iron);s.line(...p(-2,-9),...p(2,-9),iron);s.line(...p(-9,0),...p(-2,-10),steel)}
    s.poly([p(-10,0),p(10,0),p(7,15),p(-7,15)],oak,ink)
    for(let i=-8;i<=8;i++)s.line(...p(i,1),...p(i*.78,13),i%4===0?wood:i<-2?sun:i<4?0xc97a3c:oak)
    for(const j of [3,10]){s.line(...p(-9+j*.2,j),...p(9-j*.2,j),0x4c4557);s.line(...p(-8+j*.2,j-1),...p(2,j-1),steel)}
    s.poly([p(-10,0),p(-6,-3),p(6,-3),p(10,0),p(6,3),p(-6,3)],0x2a1a1c,ink)
  })
  if(full)at(s,0,0,()=>{
    const c=cos(lean),d=sin(lean),q=(a,b)=>[x+a*c-b*d,y+a*d+b*c]
    ore(s,q(0,1.2),1.25,vein)
  })
}
function anvilstone(s,n){
  at(s,...STONE,()=>s.fine(()=>{
    const [d,c,l]=[[0x5d5a60,0x77747a,0x9a969b],[0x8a6a45,0xa58358,0xc4a377],[0x55565a,0x6e7074,0x92959a],[0x5f666b,0x7b8388,0xa1a8ab],[0x5e574f,0x7a7167,0x9c9285]][s.joinery===undefined?0:n===0&&s.kin?4:min(4,n)]
    s.ellipse(1,2,27,6,0x211810,100)
    s.poly([[-23,-17],[-17,-23],[17,-24],[24,-17],[23,1],[12,5],[-15,5],[-24,0]],c,ink)
    s.poly([[-22,-17],[-16,-22],[17,-23],[23,-17],[14,-13],[-12,-13]],l)
    s.poly([[13,-12],[22,-16],[22,0],[12,4]],d)
    for(let i=0;i<34;i++)s.dot(-21+round(42*noise(i,1)),-20+round(23*noise(i,2)),i%2?tint(d,-10):tint(c,14))
    s.line(-9,-12,-6,-5,d);s.line(-6,-5,-9,0,d)
  }))
}
const HEAP=[[-4.5,0],[1,.8],[5.5,-.2],[-1.8,-3],[3,-3],[.5,-6]]
function broken(s,f,vein){
  const hit=HITS.filter(h=>f>=h).length,left=f<SORT?6:f<SORT+3*BEAT+5?6:f<SORT+4*BEAT+5?3:0
  if(f<TIP+6)return
  const at0=(a,b)=>[STONE[0]+a,TOP+b]
  if(hit<4)ore(s,at0(0,0),1.5,vein)
  else if(hit<5){ore(s,at0(-4,0),1.05,vein);ore(s,at0(4.5,.4),1.1,vein)}
  else for(const [a,b] of HEAP.slice(0,left))ore(s,at0(a,b),.72,vein)
  if(hit&&hit<4)s.fine(()=>{const [x,y]=at0(0,0);s.line(2*x-1,2*y-16,2*x+1,2*y-10,ink);s.line(2*x+1,2*y-10,2*x-2,2*y-4,ink)})
}
function chips(s,g,vein,k){
  if(g<0||g>6)return
  s.fine(()=>{
    for(let i=0;i<13;i++){
      const side=noise(i,k)<.5?-1:1,vx=side*(1.6+4*noise(i,k+1)),vy=-(2+5*noise(i,k+2)),t=g+.5
      const x=2*STONE[0]+vx*t,y=2*TOP-9+vy*t+.95*t*t;if(y>6)continue
      s.rect(x,y,i%3?1:2,i%3?1:2,seams[vein][i%3])
    }
    // Dust hangs a moment and thins out.
    for(let i=0;i<12;i++){const r=4+3.4*g;s.dot(2*STONE[0]-r+2*r*noise(i,k+5),2*TOP-6-g*1.2-6*noise(i,k+6),0xb7aa98,max(0,150-24*g))}
  })
}
const fill=f=>f<SORT+BEAT?0:f<SORT+4*BEAT?2:f<END?4:6
function basket(s,p,count,vein){
  creel(s,p)
  for(const [a,b] of [[-3,0],[2.6,.2],[-.2,-.6],[-2,-2.6],[2,-2.6],[0,-4]].slice(0,count))ore(s,[p[0]+a,p[1]+b],.55,vein)
}

function miner(s,n,f,vein){
  if(f<OFF+2){
    // Two hands on the crank; the whole back goes round with it.
    const a=wound(f),h=grip(a),loose=ease(UP,UP+5,f),pull=ease(UP+5,OFF,f)
    const p=[mix(SHAFT[0]+4,WINDING[0]-10,pull),mix(HIGH,-12,pull)-2*sin(PI*pull)]
    actor(s,n,10,f,WINDING,{near:[mix(h[0]+.6,p[0]+4.5,loose),mix(h[1],p[1]+1,loose)],far:[mix(h[0]+2,p[0]+3,loose),mix(h[1]-1,p[1]-1.5,loose)],left:true,
      lean:mix(2.4-1.7*cos(a),3.5-2*pull,loose),dip:mix(1.6+1.7*sin(a),2-pull,loose),nod:1,boots:STANCE,grips:2},()=>{if(f>=UP+5)pail(s,p,vein,true)})
    return
  }
  if(f<TAKE){
    // Off the hook, over to the stone, out with it.
    const [x,y,w]=way([[OFF+2,...WINDING],[TIP-4,...BREAK]],f),side=f<OFF+3?-1:1,swap=ease(OFF,OFF+5,f)
    const raise=ease(TIP-3,TIP+1,f),over_=ease(TIP+1,TIP+5,f)-ease(TIP+8,TIP+11,f),lay=ease(DOWN,DOWN+5,f),back=ease(DOWN+5,TAKE,f)
    const p=[mix(mix(x+side*10,STONE[0]-6,raise),PAIL[0],lay),mix(mix(y-17,TOP-8.5,raise),PAIL[1]-7.5,lay)],q=1.95*over_,c=cos(q),d=sin(q)
    const hold=(a,b)=>[p[0]+a*c-b*d,p[1]+a*d+b*c],free=f>DOWN+5
    const near=free?[mix(p[0]-4,3,back),mix(p[1],-9,back)]:hold(-4.6*side,1.5),far=free?[mix(p[0]-2,4,back),mix(p[1]-2,-13,back)]:hold(-3.6*side,5.5)
    actor(s,n,10,f,[x,y],{near,far,left:side<0,step:w,lean:1.4+1.6*raise*(1-lay)+3*lay*(1-back),dip:1+5.5*lay*(1-back),nod:1,boots:w?null:STANCE,grips:free?0:2},()=>{
      if(!free)pail(s,p,vein,f<TIP+3,q)
      if(f>=TIP+3&&f<TIP+6)ore(s,[mix(p[0]+6,STONE[0],(f-TIP-2)/4),mix(p[1]+2,TOP,((f-TIP-2)/4)**2)],1.35,vein)
    })
    return
  }
  if(f<SORT-6){
    // The hammer: slow up, fast down, a short rest on the stone.
    const first=f<HITS[0],last=f>HITS.at(-1),u=f-HITS[0]
    const lift=first?ease(TAKE,HITS[0]-4,f)*(f>HITS[0]-3?1-((f-HITS[0]+3)/3)**2:1)*.98+.02:last?.06+.2*ease(1,6,f-HITS.at(-1)):swing(u,BEAT)
    // Mirrored: the striker of the forges stands on the other side.
    at(s,0,0,()=>sledging(s,n,10,f,BREAK[1],[-STONE[0]+.5,TOP-(f<HITS[3]?7:f<HITS[4]?5.4:4)],lift),true)
    return
  }
  if(f<END){
    const g=f-SORT,k=max(0,floor(g/BEAT)),u=g<0?g:g%BEAT
    // Both hands pick a lump, a swing from the hips, and it flies.
    const [hx,hy]=u<0?[mix(7,STONE[0]-3,ease(-6,0,u)),-14]:track([[0,STONE[0]-3,-14],[3,STONE[0]-2.5,TOP-2.5],[6,8,-16],[8,15,-19],[9,16.5,-18],[12,STONE[0]-3,-14]],u)
    const bend=u<0?0:ease(0,3,u)-ease(4,7,u),throwing=u<0?0:ease(6,8,u)-ease(9,12,u)
    actor(s,n,10,f,[1,4],{near:[hx-1,hy+1],far:[hx+1.5,hy-1],lean:1.8+2.2*bend+1.4*throwing,dip:1+2.4*bend,nod:1,boots:STANCE,grips:2},()=>{if(u>=3&&u<8)ore(s,[hx+1.5,hy+.5],.72,vein)})
    if(u>=8&&u<BEAT){const t=(u-7.4)/4.6;ore(s,[mix(17,BASKET[0],t),mix(-18,BASKET[1]-2,t)-14*t*(1-t)],.72,vein)}
    return
  }
  // He goes round the stone and takes the basket home.
  const [x,y,w]=way([[END,1,4],[END+10,24,10]],f),down=ease(END+9,END+13,f),up=ease(END+14,END+22,f)
  const b=[mix(BASKET[0],x+10,up),mix(BASKET[1],y-15,up)-1.5*sin(PI*up)]
  actor(s,n,10,f,[x,y],{near:[mix(x+4,b[0]-6,down),mix(y-13,b[1]+.5,down)],far:[mix(x+5,b[0]+4,down),mix(y-14,b[1]-.5,down)],step:w,lean:1+3.5*down*(1-up),dip:.6+5*down*(1-up),nod:1,boots:w?null:STANCE,grips:down>.8?2:0},()=>{if(up>0)basket(s,b,6,vein)})
}

function yard(s,n,f,active,vein){
  const run=active&&f,turn=f?wound(f):0
  collar(s,false);legs(s,true)
  const hangs=!f||f<UP+5,y=f?height(f):-3
  if(hangs){rope(s,y-4.5,turn);if(y<=-4)pail(s,[ROPE,y],vein,f>0)}
  else{rope(s,-6,turn);s.fine(()=>{const x=2*ROPE;s.line(x,-11,x,-8,steel);s.line(x+1,-8,x+3,-9,steel);s.dot(x+3,-10,steel)})}
  collar(s,true);drum(s,turn);legs(s,false);crank(s,turn)
  anvilstone(s,n)
  if(f)broken(s,f,vein)
  // The hammer leans at the stone while the hands are busy with the ore.
  if(!run||f<TAKE+2||f>=SORT-6){haft(s,[1.8,3],-PI/2+.24,15,0);hammerhead(s,[2.1,1.6],-PI/2+.24,5,3.4)}
  const taken=run&&f>=END+14
  if(!taken)basket(s,BASKET,f?fill(f):0,vein)
  if(run)miner(s,n,f,vein)
  if(f>DOWN+5)pail(s,[PAIL[0],PAIL[1]-7.5],vein,false)
  if(run)for(const [i,h] of HITS.entries())chips(s,f-h,vein,3)
}

for(const vein of ['iron','coal','gold','granite']){
  sheet(vein+'mine',COUNT,(s,n,f)=>yard(s,n,f,true,vein),(s,f,t,n)=>yard(s,n,f,false,vein),true)
  const cue=h=>(h-1)/LAST
  cues(vein+'mine',COUNT,[['winch',cue(6)],['winch',cue(26)],['pail',cue(UP+3)],['granite',cue(TIP+6)],...HITS.map(h=>['granite',cue(h)]),...Array.from({length:LAID},(_,i)=>['sift',cue(SORT+(i+1)*BEAT)])])
}
