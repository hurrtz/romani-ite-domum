import {actor,at,rivet,sheet,cues,shaft,beam,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,ease,point,mix} from './yard.mjs'
import {bench} from './workyard.mjs'
import {roll,cured} from './trade-props.mjs'
import {layouts} from './aprons.mjs'

const linen=0xfff9e9
const pick=layouts.curer.stitch[0]
const hook=layouts.curer.cloth[0]
const meat=i=>[pick-i*12,-14],end=i=>[hook-i*13,-14]
const strap=i=>[layouts.saddler.cloth[0]-21*i,-11]

// A short rail set back behind the bench. Fill the far end first
// so later work remains visible at normal zoom.
function rail(s,count,place){
  const first=place(0)[0],last=place(count-1)[0],centre=round((first+last)/2)
  s.ellipse(centre,1,12,3,ink,96)
  beam(s,centre-2,1,5,37)
  shaft(s,[centre,-12],[centre-8,1],wood,oak)
  shaft(s,[centre,-12],[centre+8,1],wood,oak)
  shaft(s,[centre-9,1],[centre+9,1],wood,oak)
  shaft(s,[centre,-22],[first+2,-32])
  shaft(s,[last-2,-32],[centre,-22])
  shaft(s,[last-4,-34],[first+4,-34])
  rivet(s,centre,-34)
  for(let i=0;i<count;i++){
    const [x]=place(i),y=count===2?-27:-23
    s.fine(()=>{
      const k=x*2
      shaft(s,[k,-68],[k,2*y-2],iron,silver)
      s.line(k,2*y,k-5,2*y,ink)
      s.line(k-1,2*y-1,k-4,2*y-1,silver)
      s.line(k-5,2*y-1,k-5,2*y-4,iron)
      s.dot(k-1,-65,shine)
    })
  }
}

function salt(s){
  at(s,-23,-13,()=>s.fine(()=>{
    s.ellipse(0,-2,10,5,ink)
    s.ellipse(0,-5,13,6,ink);s.ellipse(0,-5,12,5,0xb85a43)
    s.ellipse(0,-7,12,5,sun);s.ellipse(0,-7,10,4,wood)
    s.ellipse(0,-8,9,3,silver);s.ellipse(-2,-9,6,3,linen);s.dot(7,-9,linen)
    for(let i=0;i<17;i++)s.dot(i-8,-10+(i*7)%4,i%3===0?0xc0e2e9:shine)
  }))
}

// The salt bowl, the curer’s portions and his spoon. The butcher below
// makes the same movements with a cleaver, joints and a trimming knife.
function supper(s,[x,y],ties=0,loop=false){
  at(s,x,y,()=>s.fine(()=>{
    if(loop){
      s.line(-4,-10,0,-18,wood);s.line(0,-18,3,-9,linen)
      s.line(-5,-11,-1,-18,light);s.dot(-1,-18,shine)
    }
    cured(s,ties)
    if(ties>0)s.dot(-1,-9,linen)
  }))
}

function slab(s,cut,v){
  for(let j=0;j<3;j++){
    const [x,y]=meat(j)
    supper(s,[x,y])
    if(j&&cut<3-j)at(s,x,y,()=>s.fine(()=>{
      s.poly([[1,-10],[14,-10],[21,-8],[20,-3],[17,-1],[4,0]],0xa3332c)
      s.line(3,-9,16,-9,0xf07254)
      s.line(8,-5,18,-5,0xb73835)
      s.line(15,-7,19,-6,0xc05245)
      s.line(8,-7,10,-7,0xdd4d3e)
    }))
    if(v>0)for(let i=0;i<9*ease((2-j)*.255,(3-j)*.33,v);i++)s.dot(x+(i*7)%8-4,y-5+i%4,linen)
  }
}

function spoon(s,hand,t,scoop,dust){
  const spoon=[hand[0]+5,hand[1]-1]
  s.fine(()=>{
    const u=round(spoon[0]*2),v=round(spoon[1]*2)
    shaft(s,hand.map(x=>2*x),[u,v])
    s.ellipse(u,v,6,3,ink);s.ellipse(u,v,5,2,oak)
    if(scoop>.9&&dust<.96)s.ellipse(u,v-1,4,2,linen)
    if(dust<=0||dust>=.997)return
    for(let i=0;i<18;i++){
      const r=(t*28+i/18)%1
      s.dot(u+4+7*sin(43*i),v+1+(-34-v)*r,linen)
    }
  })
}

function slicer(s,tilt){
  s.poly([[0,-2],[18,-3-tilt],[19,4-tilt],[14,6-tilt],[0,2]],steel,ink)
  s.line(2,1,16,5-tilt,shine);s.line(2,-1,18,-2-tilt,silver)
  shaft(s,[-7,-1],[1,0],wood,oak)
}

// A joint of beef with a rim of fat, its bone and up to four strings.
function joint(s,[x,y],ties=0,loop=false){
  at(s,x,y,()=>s.fine(()=>{
    if(loop){
      s.line(-3,-12,0,-18,wood);s.line(0,-18,3,-11,linen)
      s.dot(0,-18,shine)
    }
    s.ellipse(9,-4,3,2,ink);s.ellipse(9,-4,2,1,linen);s.dot(10,-5,shine)
    s.poly([[-10,-6],[-6,-12],[2,-13],[8,-9],[8,-3],[4,0],[-6,0]],0xa92f2c,ink)
    s.line(-6,-11,2,-12,0xffe6c4);s.line(3,-12,7,-9,0xffe6c4);s.line(-9,-6,-6,-11,0xf3c7a0)
    s.ellipse(-3,-6,4,3,0xd6493c);s.line(-5,-7,-1,-8,0xff9c80)
    s.line(1,-4,5,-6,0xe9705a);s.line(-4,-2,3,-2,0x7d2430)
    for(let i=0;i<ties;i++){
      s.line(-7+4*i,-11-i%2,-6+4*i,-1,wood)
      s.dot(-7+4*i,-10,linen);s.dot(-6+4*i,-6,shine);s.dot(-6+4*i,-3,linen)
    }
  }))
}

function side(s,cut){
  for(let j=0;j<3;j++){
    const [x,y]=meat(j)
    joint(s,[x,y])
    if(j&&cut<3-j)at(s,x,y,()=>s.fine(()=>{
      s.poly([[2,-13],[15,-12],[20,-9],[20,-3],[16,0],[3,0]],0xa92f2c,ink)
      s.line(2,-12,16,-11,0xffe6c4);s.line(6,-7,16,-6,0xe9705a);s.line(8,-3,17,-3,0x7d2430)
    }))
  }
}

// The folded hide waits at the end of the bench for the tannery.
function folded(s){
  at(s,-23,-13,()=>s.fine(()=>{
    s.ellipse(1,-2,13,5,ink)
    s.poly([[-12,-4],[-8,-11],[7,-12],[13,-6],[9,0],[-8,0]],0xa9653a,ink)
    s.poly([[-6,-9],[2,-10],[4,-6],[-4,-5]],0xfff1d8)
    s.line(-10,-4,11,-5,0x7c4229);s.line(-8,-2,9,-2,0xd9965c);s.line(-7,-10,6,-11,light)
  }))
}

function trimmer(s,hand){
  s.fine(()=>{
    const u=round(hand[0]*2),v=round(hand[1]*2)
    s.poly([[u+1,v-2],[u+12,v+3],[u+13,v+5],[u,v+2]],steel,ink)
    s.line(u+2,v,u+11,v+4,shine)
    shaft(s,[u-5,v-2],[u+1,v],wood,oak)
  })
}

// A broad blade with a hole at its upper corner.
function cleaver(s,tilt){
  s.poly([[1,-4],[18,-7-tilt],[20,5-tilt],[2,5]],steel,ink)
  s.line(3,4,18,4-tilt,shine);s.line(3,-3,17,-6-tilt,silver);s.dot(16,-4-tilt,ink)
  shaft(s,[-7,-1],[1,0],wood,oak)
}

const curing={dish:salt,piece:supper,board:slab,blade:slicer,second:spoon}
const carving={dish:folded,piece:joint,board:side,blade:cleaver,second:trimmer}
const slicing=[.065,.149], tying=.41
function salting(s,n,f,t,active=true,trade=curing){
  const {piece}=trade
  rail(s,3,end)
  bench(s,-6,-11,24,13)
  trade.dish(s)
  if(!f)return
  if(t<.185){
    const shift=ease(.083,.135,t)
    const cut=slicing.filter(q=>q<=t).length
    const down=slicing.reduce((a,q)=>a+ease(q-.038,q,t)-ease(q+.008,q+.041,t),0)
    const x=-6+12*shift
    const knuckles=[x-6,-24+down*7]
    const blade=()=>{
      trade.board(s,cut,0)
      if(!active)return
      at(s,...knuckles,()=>s.fine(()=>trade.blade(s,round(11*(1-down)))))
    }
    if(!active){blade();return}
    actor(s,n,21,f,[-19+12*shift,5],{near:knuckles,far:[x-5,-17],lean:3,dip:2+3*down,nod:1,step:shift>0&&shift<1},blade)
    return
  }
  if(t<tying){
    const scoop=ease(.185,.273,t)
    const dust=ease(.273,.405,t)
    const foot=-7-24*scoop+29*dust
    const hand=[foot+8,-17-9*sin(Math.PI*dust)+cos(t*tau*17)]
    const spread=()=>{
      trade.board(s,2,dust)
      if(active)trade.second(s,hand,t,scoop,dust)
    }
    if(!active){spread();return}
    actor(s,n,21,f,[foot,4],{near:hand,far:[foot+12,-14],lean:2,dip:2,nod:1,step:true},spread)
    return
  }
  const task=(t-tying)/(1-tying)*3,k=Math.min(2,Math.floor(task)),u=task-k
  for(let j=0;j<3;j++){
    if(j<k)piece(s,end(j),4,true)
    else if(j>k)piece(s,meat(j))
  }
  const ties=Math.min(4,Math.floor(u/.086)+1)
  const lift=ease(.34,.664,u),back=k<2?ease(.676,1,u):0
  const p=point(meat(k),end(k),lift)
  p[1]-=5*sin(lift*Math.PI)
  const x=mix(p[0]-12,meat(k+1)[0]-12,back)
  const y=4-3*lift*(1-back)
  const q=(u/.086)*tau
  const wrapped=()=>{
    if(!active){
      piece(s,lift<.7?meat(k):end(k),ties,lift>=.7)
      return
    }
    piece(s,p,ties,ties>=4)
    if(u<.335){
      s.line(p[0]-3+ties,p[1]-3,p[0]-6+ties-2*sin(q),-22-3*cos(q),linen)
    }
  }
  if(!active){wrapped();return}
  const hand=u<.335?[p[0]-6+ties-2*sin(q),-22-3*cos(q)]:[x+8,p[1]-3]
  actor(s,n,21,f,[x,y],{near:point(hand,[x+7,-13],back),far:[x+11,p[1]-6],
    lean:3,dip:2+sin(q)*Number(u<.335),nod:1,step:u>.34,grips:2},wrapped)
}

function collar(s,progress){
  for(const d of [-1,1]){
    const a=[0,-16],b=[d*7,-13],c=[d*8,-7],e=[d*4,-1]
    shaft(s,a,b,oak,sun)
    shaft(s,b,c,wood,sun)
    shaft(s,c,e,wood,0xd26439)
    shaft(s,e,[0,0],wood,oak)
    if(progress>.69){
      s.rect(d*7-2,-11,5,4,ink)
      s.rect(d*7-1,-10,3,2,light)
      s.dot(d*7,-10,oak)
    }
  }
  s.fine(()=>{
    for(let i=0;i<19*progress;i++){
      const a=i/18*Math.PI
      s.dot(round(-14*cos(a)),round(-22-7*sin(a)),linen)
    }
    if(progress>.6)for(const d of [-1,1]){
      s.line(8*d,-2,13*d,-11,0xdf6256)
      rivet(s,12*d,-7)
    }
    if(progress>.835){
      s.rect(-6,-7,14,10,ink)
      s.rect(-4,-6,10,8,light);s.rect(-2,-5,6,5,wood)
      s.line(0,-3,6,-3,sun);s.line(-4,-6,4,-6,shine)
    }
  })
}

function saddler(s,n,f,t,active=true){
  rail(s,2,strap)
  bench(s,0,-10,16,13)
  at(s,-31,-2,()=>s.fine(()=>{
    s.ellipse(-4,4,22,6,ink,98)
    roll(s,-7,-3,0xce7140,true)
    roll(s,-3,-11,0xab3240)
    roll(s,-9,-18,0x378684)
    shaft(s,[-22,-4],[-20,4],wood,oak)
    shaft(s,[-20,4],[12,4],wood,oak)
  }))
  s.ellipse(0,-22,5,5,ink);s.rect(-5,-22,11,11,ink)
  s.rect(-4,-22,9,10,wood);s.ellipse(0,-22,4,4,oak)
  s.line(-3,-24,-3,-14,sun)
  s.ellipse(12,-14,3,3,ink);s.ellipse(12,-14,2,2,shine);s.dot(12,-15,wood)
  if(!f)return
  const k=t>=.5?1:0,u=t*2-k
  if(k)at(s,...strap(0),()=>collar(s,1))
  const place=ease(.648,.82,u)
  const back=ease(.829,1,u)
  const target=point([0,-11],strap(k),place)
  target[1]-=6*sin(Math.PI*place)
  const progress=ease(.142,.655,u)
  if(!active){
    at(s,...(place>.82?strap(k):[0,-11]),()=>collar(s,progress))
    return
  }
  if(u<.146){
    const v=ease(0,.146,u)
    const edge=round(-20+v*13)
    const h=round(-18-9*v)
    actor(s,n,8,f,[edge-10,4],{near:[edge-3,h+1],far:[edge+3,h-2],lean:2,dip:1+sin(v*Math.PI),step:true,grips:2},()=>{
      for(let d of [1,-1])shaft(s,[edge+d*4,h+1],[edge+d*6,h+13],wood,sun)
      shaft(s,[edge-4,h],[edge+4,h],oak,light)
      s.line(edge+3,h+1,edge+9,h+11,0xfe8159)
    })
    return
  }
  const q=(u-.146)*tau*12
  const v=ease(.146,.49,u)
  const edge=[round(-7+v*9),round(-24-3*sin(v*Math.PI))]
  const x=mix(-17+v*6+place*(strap(k)[0]-2),-30,back)
  const pull=.5+.5*sin(q)
  const sewing=u<.498
  const grip=sewing?[edge[0]-round(pull*9),edge[1]+round(pull*10)]:[x+8,target[1]-4]
  const hold=sewing?[edge[0]+1,edge[1]+3]:[x+11,target[1]-9]
  actor(s,n,8,f,[x,4],{near:grip,far:hold,lean:2+cos(q),dip:2+sin(q),nod:1,step:place>0||v>0&&v<1&&f%12>9,grips:2},()=>{
    at(s,...target,()=>collar(s,progress))
    if(sewing){
      const a=point(grip,edge,.24)
      s.line(...grip,...a,silver)
      s.line(...a,...edge,linen)
      s.dot(...edge,shine)
      s.line(10,-14,4,-15,light)
    }
  })
}

sheet('salting',304,salting,(s,f,t)=>salting(s,0,f,t,false))
sheet('butchery',304,(s,n,f,t)=>salting(s,n,f,t,true,carving),(s,f,t)=>salting(s,0,f,t,false,carving))
sheet('saddles',288,saddler,(s,f,t)=>saddler(s,0,f,t,false))
const moves=[...slicing.map(t=>['slice',t]),['sift',.286]]
for(let i=0;i<3;i++)for(const [id,u] of [['stitch',.146],['cloth',.664]])
  moves.push([id,tying+(1-tying)*(i+u)/3])
cues('salting',304,moves)
const cuts={slice:'chop',sift:'scrape'}
cues('butchery',304,moves.map(([id,t])=>[cuts[id]??id,t]))
cues('saddles',288,[['scrape',.079],['stitch',.163],['stitch',.246],['stitch',.329],['stitch',.413],['coins',.532],['cloth',.82]],2)
