import {sheet,cues,ease,mix,clamp} from './yard.mjs'
import {tint} from './pixels.mjs'
import {track,noise,drift,rod,along,turn,shadow,fall,walk,stroll,person,pine,oakwood,iron,wetclay} from './homestead.mjs'

// The clay pit: a digger works in the pit of the house picture, which lies at
// the same place of this drawing for every people (pivot in workplaces.gd).
// He throws the clay on a heap beside him, kneels down behind the board and
// beats it into a wooden frame. Two blocks make the batch.
const {round,floor,sin,PI}=Math
const COUNT=288,LAST=COUNT-2,END=round(.99*LAST)+1
const BEAT=18,SPADES=5,DIG=11,HEAPED=DIG+BEAT*SPADES
const PIT=[-24,-18],STAND=[-10,-10],HEAP=[4,-2],HOME=[15,-6]
// Three places on the board: the frame rests in the first, the blocks are
// beaten in the last and then in the middle.
const BOARD=[36,5],REST=23,SLOTS=[49,36]
const TAKE=HEAPED+13,FIRST=TAKE+30,SECOND=FIRST+75
// How much of the heap lies there after each spadeful. The fourth lands on the
// others and changes nothing, so that it can be dug again and again.
const GROWN=[0,.36,.66,.86,.86,1]

// One spadeful: tip of the blade, angle of the shaft, what lies on it. The
// blade goes in under the foot, the shaft is pulled down as a lever, the knees
// lift, and the body turns to the heap.
const spade=u=>({
  tip:track(u,[0,[-22,-20]],[2,[-23,-21]],[4,[-23.5,-15],'blow'],[6,[-23.5,-14]],[8,[-22,-16]],[10,[-21,-23]],[12,[-3,-20]],[13.5,[4,-16]],[15,[1,-18]],[18,[-22,-20]]),
  angle:track(u,[0,-1.25],[2,-1.3],[4,-1.28],[8,-.62],[10,-.38],[12,-2.6],[13.5,-3.0],[15,-2.75],[16.5,-1.7],[18,-1.25]),
  load:u>=6.5&&u<13,left:u<11||u>=16
})
function blade(s,tip,angle,load,wet){
  const p=(a,b)=>turn(tip,angle,[a,b])
  rod(s,p(6,0),p(23,0),1.3,pine)
  rod(s,p(23,-2),p(23,2),1.2,pine)
  s.fine(()=>{
    const q=(a,b)=>p(a,b).map(v=>2*v)
    s.poly([q(-1,0),q(1,-2.7),q(6,-2.9),q(7.5,-1),q(7.5,1),q(6,2.9),q(1,2.7)],iron[3],iron[0])
    s.poly([q(3.6,-2.2),q(6.2,-2.2),q(7,-.8),q(7,.8),q(6.2,2.2),q(3.6,2.2)],pine[3])
    s.line(...q(.6,-1.6),...q(5.6,-2),iron[5]);s.line(...q(0,.4),...q(3,.3),iron[4])
  })
  if(load)clod(s,...p(3.4,0).map((v,i)=>v-(i?1.6:0)),4.4,wet)
}
// A lump of clay as the spade cut it: smooth faces, wet light.
function clod(s,x,y,r,seed=1){
  s.fine(()=>{
    const u=round(2*x),v=round(2*y),w=round(r*1.7),h=round(r*1.15)
    for(let j=-h;j<=h;j++)for(let i=-w;i<=w;i++){
      const e=(i/w)**2+(j/h)**2+.22*noise(floor(i/3)+seed,floor(j/3))
      if(e>1.08)continue
      const lit=-.5*i/w-.8*j/h+.5*(noise(floor((i+j)/4),seed)-.4)
      s.dot(u+i,v+j,e>.92?wetclay[0]:wetclay[Math.max(1,Math.min(6,round(3.1+2.5*lit)))])
    }
  })
}
const lumps=[[0,1.5,4.4],[-7,2,3.8],[7,2.5,3.8],[-2,-2.5,4.2],[4,-2,4.2],[1,-6,4],[-10,3.5,2.6],[10,3.5,2.6]]
function heap(s,amount){
  if(amount<=.02)return
  shadow(s,HEAP[0]+1,HEAP[1]+4,32,9,.34*clamp(amount*3))
  s.fine(()=>{
    // The clay slumps together under the last lumps.
    const w=round(25*amount**.4),h=17*amount**.6
    for(let i=-w;i<=w;i++){
      const t=round(h*(1-(i/w)**2)**.8*(.8+.35*drift(i*.23+4,2))),base=round(2*HEAP[1]+8+2.5*(1-(i/w)**2))
      for(let j=0;j<=t;j++){
        const lit=(t-j)/h,n=drift(i*.3+j*.12,j*.42)
        s.dot(2*HEAP[0]+i,base-j,j===t||!j||Math.abs(i)===w?wetclay[0]:wetclay[Math.max(1,Math.min(6,round(4.9-2.6*lit-1.1*i/w+2.2*(n-.5))))])
      }
    }
  })
  const k=lumps.length*amount
  for(const [i,[x,y,r]] of lumps.entries())if(k>i)clod(s,HEAP[0]+x*.95,HEAP[1]+y,r*clamp(k-i+.35),i)
}
// Fresh clay where the spade worked, darker the deeper it is.
function cut(s,share){
  s.fine(()=>{
    s.stand(2*PIT[0],2*PIT[1]+5,19,true)
    for(let j=-9;j<=9;j++)for(let i=-19;i<=19;i++){
      const e=(i/(9+10*share))**2+(j/(4+5*share))**2+.5*(drift(i*.3+7,j*.4)-.5)
      if(e>1)continue
      const lit=-.6*j/8-.4*i/19+.9*(drift(i*.22,j*.55+3)-.5)
      s.dot(2*PIT[0]+i,2*PIT[1]+5+j,e>.82?wetclay[j<0?1:4]:wetclay[Math.max(1,Math.min(5,round(2.3+2*lit)))])
    }
  })
}

function board(s){
  shadow(s,BOARD[0]+2,BOARD[1]+3,44,8,.34)
  s.fine(()=>{
    const [x,y]=BOARD.map(v=>2*v),w=42
    for(const u of [-33,28]){s.rect(x+u,y-4,9,9,pine[0]);s.rect(x+u+1,y-3,7,7,pine[2])}
    for(let j=0;j<12;j++)for(let i=-w;i<=w;i++){
      const seam=j===5,edge=j===0||j===11||i===-w||i===w
      s.dot(x+i+round((5-j)*.8),y-16+j,edge||seam?pine[seam?1:0]:tint(pine[j<2?6:j>8?2:5],-round(16*noise(floor((i+j*37)/13),j))))
    }
  })
}
// A block of clay in the round: top, front and end in three tones.
function block(s,x,y,high=1,wet=1,ragged=0){
  s.fine(()=>{
    const u=round(2*x),v=round(2*y),w=11,d=5,h=round(8*high)
    for(let j=-d;j<=h;j++)for(let i=-w-2;i<=w+2;i++){
      const top=j<=0,shift=top?round(-j*.7):0,k=i-shift
      if(Math.abs(k)>w)continue
      const edge=Math.abs(k)===w||j===-d||j===h
      const bump=ragged?round(3*ragged*drift((i+40)*.35,3)):0
      const c=edge?wetclay[0]:top?wetclay[j===-d+1||noise(floor(k/5),j)>.85-.3*wet?6:5]:j===1?wetclay[4]:wetclay[k>w-4?2:3]
      s.dot(u+i,v+j-h-(top?bump:0),c)
    }
  })
}
function frame(s,x,y,part){
  s.fine(()=>{
    const u=round(2*x),v=round(2*y),w=14,d=7,h=9
    const face=(j,i)=>pine[j<2?6:j>h-2?2:noise(floor(i/7),j)>.7?3:4]
    if(part!=='front'){
      for(let j=0;j<h-2;j++)for(let i=-w;i<=w;i++)s.dot(u+i+5,v-h-d+j,j===0?pine[0]:i>w-2||i<-w+2?pine[0]:face(j,i))
      for(let k=0;k<=d;k++)for(let j=0;j<h;j++){s.dot(u-w+5-round(k*.7),v-h-d+k+j,j?pine[3]:pine[6])}
    }
    if(part!=='back'){
      for(let k=0;k<=d;k++)for(let j=0;j<h;j++){s.dot(u+w+5-round(k*.7),v-h-d+k+j,j?pine[2]:pine[5]);s.dot(u+w+6-round(k*.7),v-h-d+k+j,pine[0])}
      for(let j=0;j<h;j++)for(let i=-w-3;i<=w+3;i++)s.dot(u+i,v-h+j,j===0||j===h-1||Math.abs(i)===w+3?pine[0]:face(j,i))
      for(const i of [-w,w]){s.dot(u+i,v-4,pine[0]);s.dot(u+i,v-6,pine[0])}
    }
  })
}
function beater(s,hand,angle){
  const p=(a,b)=>turn(hand,angle,[a,b])
  rod(s,p(-3,0),p(5,0),1.1,oakwood)
  s.fine(()=>{
    const q=(a,b)=>p(a,b).map(v=>2*v)
    s.poly([q(4,-1.8),q(14,-1.8),q(14,1.8),q(4,1.8)],oakwood[4],oakwood[0]);s.line(...q(5,-1),...q(13,-1),oakwood[6])
  })
}

// Where the frame is, with what height over the board.
const top=BOARD[1]-6
const work=i=>[FIRST,SECOND][i]+10+[11,6][i]
const slot=(f)=>{
  const moves=[[TAKE,REST,SLOTS[0],14],[work(0)+37,SLOTS[0],SLOTS[1],9],[work(1)+37,SLOTS[1],REST,9]]
  let x=REST,up=0
  for(const [b,from,to,l] of moves)if(f>=b){
    const u=f-b
    x=mix(from,to,ease(3,l,u));up=ease(0,4,u)-ease(l-2,l+1,u)
  }
  return [x,top-12*up,up]
}
const clay=(f,i)=>track(f-work(i),[0,0],[1,.95,'blow'],[6,.95],[8,1.25,'blow'],[12,1.12],[28,1.04],[34,1])

// Left alone, the frame lies where it was being taken to.
function bench(s,f,resting=false){
  board(s)
  const goal=f<TAKE?REST:f<work(0)+37?SLOTS[0]:f<work(1)+37?SLOTS[1]:REST,[x,y]=resting?[goal,top]:slot(f)
  // Blocks that have left the frame, the one in it, and the frame itself.
  for(const i of [0,1])if(f>=work(i)+37)block(s,SLOTS[i],top)
  frame(s,x,y,'back')
  for(const i of [0,1])if(f>=work(i)&&f<work(i)+37)block(s,SLOTS[i],top,clay(f,i),1,clamp((work(i)+30-f)/18))
  frame(s,x,y,'front')
}

// One block: the arms full from the heap, thrown into the frame, pressed,
// beaten flat, smoothed, and the frame lifted off to the next place.
function moulding(s,n,f,i){
  const g=SLOTS[i],start=[FIRST,SECOND][i],b=work(i),v=f-b,stand=g-9
  if(f<b){
    const u=f-start,at=walk(f,[[start,...HOME],[start+10,...HOME],[b-1,stand,-6]])
    const [x,y]=track(u,[0,[9,-17]],[4,[HEAP[0]+4,-7]],[7,[HEAP[0]+4,-6]],[10,[HOME[0]+3,-19]])
    if(u<9)person(s,n,6,f,HOME,{near:[x,y],far:[x-4,y-1],left:true,lean:2.5,dip:1+5*ease(0,4,u)-4*ease(7,10,u),nod:1,grips:u>4?2:0},()=>{if(u>5)clod(s,x-2.5,y+1,5.2,5+i)})
    else{
      const p=[at.x+7,at.y-14.5+Math.abs(sin(at.beat*PI/4))]
      person(s,n,6,at.beat,[at.x,at.y],{near:[p[0]-2,p[1]+1],far:[p[0]+3,p[1]],step:at.moving,lean:-.5,dip:1,grips:1},()=>clod(s,p[0],p[1]-2,5.6,5+i))
    }
    return
  }
  const kneel=ease(1,4,v)-ease(33,36,v)
  const boots=[[mix(-3,-7,kneel),0,2*kneel],[4.5,0,0]]
  if(v<37){
    let near,far,held=null,lean=2
    const beat=v>=11&&v<29?(v-11)%6:-1
    if(v<11){
      const p=track(v,[0,-9],[1,0,'blow'],[3,-2],[5,-6],[7,0,'blow'],[9,-4],[11,-5])
      near=[g-3,top-6+p*.7];far=[g+3,top-7+p*.7];lean=2+1.6*ease(-9,0,p)
      if(v<1)held=()=>clod(s,g,top-6,5.6,5+i)
    }else if(v<29){
      const up=track(beat,[0,.6],[1.6,1],[3.4,0,'blow'],[4.4,.06],[6,.6])
      near=[g-10,top-6-8*up];far=[g-4,top-7-4*up];lean=2.2+1.4*(1-up)
      held=()=>beater(s,near,mix(.02,-1.05,up))
    }else{
      // The edge of the hand draws it smooth, twice.
      const z=track(v,[29,-6],[31.5,5],[33,-5],[36,-7])
      near=[g+z-1,top-6];far=[g+Math.max(-1,z)+4,top-9]
    }
    person(s,n,6,f,[stand,-6],{near,far,lean,dip:mix(2,10,kneel),nod:1,boots,grips:beat>=0?2:1},held)
    return
  }
  // Up with the frame, a few steps to the left, and down again.
  const [x,y,up]=slot(f),next=[SLOTS[1],REST][i],back=[SECOND,END][i]
  const at=walk(f,[[b+39,stand,-6],[b+45,next-9,-6],[b+49,next-9,-6],[Math.max(b+50,back),...HOME]])
  if(v<49){
    // The frame is down one picture before he straightens.
    const lets=v===48,a=lets?.55:0,hang=[at.x+1.5,at.y-15]
    person(s,n,6,(16-at.beat)%8,[at.x,at.y],{near:along([x-6,y-4],hang,a),far:along([x+1,y-6.5],hang,a),step:at.moving,lean:lets?1:2,dip:lets?2:1+4*(1-up),nod:1,grips:lets?0:2})
  }
  else stroll(s,n,6,at)
}

function scene(s,n,f,people){
  const u=f-DIG,k=floor(u/BEAT),v=u-k*BEAT,digging=u>=0&&f<HEAPED
  const dug=f<DIG?0:digging?k+ease(6,9,v):SPADES
  cut(s,.2+.8*GROWN[floor(dug)]+.8*(dug%1)*((GROWN[floor(dug)+1]??1)-GROWN[floor(dug)]))
  const thrown=!f||f<DIG?0:digging?GROWN[k]+(GROWN[k+1]-GROWN[k])*ease(14,16,v):1
  const amount=thrown-(f<FIRST?0:.42*ease(FIRST+4,FIRST+7,f)+.42*ease(SECOND+4,SECOND+7,f))
  const stuck=[HEAP[0]-9,HEAP[1]+1]
  const spadeStands=()=>blade(s,stuck,-1.32,false)
  if(!f||!people){
    spadeStands()
    heap(s,amount);bench(s,f,true)
    return
  }
  if(f<DIG){
    // He takes the spade in passing.
    const at=walk(f,[[1,...HOME],[10,...STAND]]),held=f>=8
    if(!held)spadeStands()
    if(held){const p=track(f,[7,[-6,-24]],[DIG,turn(spade(0).tip,spade(0).angle,[22,0])]),tip=track(f,[7,stuck],[DIG,spade(0).tip]),a=Math.atan2(p[1]-tip[1],p[0]-tip[0])
      person(s,n,6,at.beat,[at.x,at.y],{near:turn(tip,a,[22,0]),far:turn(tip,a,[12,0]),left:true,step:at.moving,lean:1,grips:2},()=>blade(s,tip,a,false))}
    else stroll(s,n,6,at)
    bench(s,f);return
  }
  if(digging){
    const now=spade(v),press=ease(2,4,v)-ease(5.5,7.5,v)
    const p=a=>turn(now.tip,now.angle,[a,0])
    const near=p(now.left?22:20),far=p(12),low=ease(4,8,v)-ease(9,12,v)
    const side=now.left?-1:1
    const boots=press>0?[[9*press+4*(1-press),-7*press+2*press*ease(2,4,v),.3*press],[-3,0,0]]:[[side<0?5:4,0,0],[-5,0,0]]
    person(s,n,6,f,STAND,{near,far,left:now.left,lean:1.5+1.6*low+press,dip:1+3.4*low+press,nod:1,boots,grips:2},()=>blade(s,now.tip,now.angle,now.load,k))
    heap(s,amount)
    // The clay slides off the blade in one lump and a few crumbs.
    if(v>=13&&v<15){const z=v-13;clod(s,mix(6,HEAP[0]+1,z/2),mix(-14,HEAP[1]-6,(z/2)**2),4.4,k)}
    fall(s,v,{from:12.8,to:14,count:9,origin:()=>[5,-14],push:[1,0],spread:[3,1],floor:HEAP[1]+4,colors:[wetclay[2],wetclay[3],wetclay[5]],rest:4,seed:k})
    fall(s,v,{from:8,to:10.5,count:7,origin:()=>along([-22,-15],[-20,-21],ease(8,10.5,v)),spread:[1.5,1],floor:-13,colors:[wetclay[2],wetclay[4]],rest:3,seed:k+9})
    bench(s,f);return
  }
  const [x,y,up]=slot(f)
  if(f<FIRST){
    // The spade stays in the heap. The frame goes to the far end of the board.
    const at=walk(f,[[HEAPED+2,...STAND],[TAKE-1,REST-9,-6],[TAKE+3,REST-9,-6],[TAKE+14,SLOTS[0]-9,-6],[TAKE+18,SLOTS[0]-9,-6],[FIRST,...HOME]])
    if(f<TAKE-1||f>TAKE+17)stroll(s,n,6,at)
    if(f<HEAPED+3)blade(s,stuck,-1.32,false);else spadeStands()
    heap(s,amount);bench(s,f)
    if(f>=TAKE-1&&f<=TAKE+17)person(s,n,6,at.beat,[at.x,at.y],{near:[x-6,y-4],far:[x+1,y-6.5],step:at.moving,lean:2,dip:1+4*(1-up),nod:1,grips:2})
    return
  }
  // With empty hands he stands behind the board.
  const i=f<SECOND?0:1,free=f>=work(i)+49,things=()=>{heap(s,amount);bench(s,f)}
  spadeStands()
  if(!free)things()
  if(f<END)moulding(s,n,f,i)
  else stroll(s,n,6,{x:HOME[0],y:HOME[1],beat:0,moving:false,left:false})
  if(free)things()
}

sheet('delving',COUNT,(s,n,f)=>scene(s,n,f,true),(s,f)=>scene(s,0,f,false),false,0)
const at=f=>(f-1)/LAST
cues('delving',COUNT,[
  ...Array.from({length:SPADES},(_,i)=>['dig',at(DIG+BEAT*i+4)]),
  ...[0,1].flatMap(i=>[...[14,20,26].map(v=>['mallet',at(work(i)+v)]),['planks',at(work(i)+48)]])
])
