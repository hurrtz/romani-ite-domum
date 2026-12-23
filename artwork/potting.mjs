import {sheet,cues,ease,mix} from './yard.mjs'
import {tint} from './pixels.mjs'
import {track,noise,rod,shadow,walk,stroll,person,lathe,mouth,pine,wetclay} from './homestead.mjs'

// The potter at a wheel with a heavy stone below that her foot keeps turning.
// Every picture has its own profile of the pot: the lump runs true, is opened,
// the wall rises between the hands in three pulls and swells to a jar.
const {round,floor,sin,cos,atan2,abs,max,min,hypot,PI}=Math
const COUNT=224,LAST=COUNT-2
const WHEEL=[-15,3],SEAT=[3,1],HOME=[14,0],BOARD=[39,3],BALL=[27,-2.6],PLACE=[29,-2.8]
const SIT=18,THROW=27,CONE=36,OPEN=72,PULL=88,BELLY=136,RIM=166,CUT=184,LIFT=198,GO=205,SET=211
// The stone turns once in nine pictures. Every stretch that is played again is
// a multiple of that.
const ROUND=9,HEAD=WHEEL[1]-13

const shapes={
  lump:[14,9,11.5,12.5,12.5,12,11,9.5,7.5,5,1.5],
  low:[11,11,12,12.4,12.4,12,11.4,10.4,9,6.6,3],
  cone:[21,11,11.4,10.8,9.8,8.6,7.4,6.2,5,3.8,2],
  ring:[12,10.5,11.4,11.8,11.8,11.6,11.4,11.4,11.4,11.4,11],
  tall:[27,9.2,9.4,9.2,8.8,8.6,8.4,8.3,8.3,8.4,8.7],
  belly:[29,7.2,10,12.4,13.4,13.2,11.8,9.6,7.8,7,7.8],
  jar:[31,6.4,9.4,12.2,13.8,13.8,12.2,9.4,6.8,6,8.2]
}
const between=(a,b,t)=>shapes[a].map((v,i)=>mix(v,shapes[b][i],t))
function form(f){
  if(f<CONE)return between('lump','low',ease(THROW,CONE,f))
  if(f<OPEN){const u=(f-CONE)%36;return between('low','cone',ease(2,16,u)-ease(20,34,u))}
  if(f<PULL)return between('low','ring',ease(OPEN,PULL-2,f))
  if(f<BELLY){const u=(f-PULL)/16,k=floor(u);return between('ring','tall',(k+ease(.2,.85,u-k))/3)}
  if(f<BELLY+16)return between('tall','belly',ease(BELLY,BELLY+15,f))
  return between('belly','jar',ease(BELLY+16,RIM,f))
}
function pot(s,x,y,shape,{phase=0,open=0,wet=1,ramp=wetclay}={}){
  const [h,...r]=shape,H=round(h)
  const radius=j=>{const k=min(8.999,max(0,j/max(1,H-1)*9)),i=floor(k),u=k-i,p=r[max(0,i-1)],a=r[i],b=r[i+1],q=r[min(9,i+2)]
    // A soft curve through the ten measured rings.
    return a+.5*u*(b-p+u*(2*p-5*a+4*b-q+u*(3*(a-b)+q-p)))}
  lathe(s,x,y,H,radius,ramp,{flat:.32,skin:(a,j)=>{
    const d=abs(((a-phase+3*PI)%(2*PI))-PI)
    return (wet?.75*sin(j*1.25)*.7:.35*sin(j*1.1))+(wet&&abs(a+.62)<.17?1.7:0)+(wet&&d<.5?-.7:0)
  }})
  if(open>.03)mouth(s,x,y-H/2,radius(H-1),ramp,3,(p,q)=>hypot(p,q*.9)<open?ramp[1]:ramp[3],{flat:.32,lip:max(1.6,radius(H-1)*(1-open)*.6)})
}

const stoneware=[0x26242a,0x4a474c,0x6b676a,0x8d8883,0xaca69c,0xc9c3b4,0xe6e0cf]
function wheel(s,phase){
  const [x,y]=WHEEL
  shadow(s,x+1,y+2,34,11,.4)
  // The beam that holds the axle stands behind the stone.
  for(const d of [-15,14])rod(s,[x+d,y-4],[x+d,y-14],2.4,pine)
  rod(s,[x-17,y-10.5],[x+16,y-10.5],2.2,pine)
  lathe(s,x,y+1,8,()=>25,stoneware,{flat:.36,skin:(a,j)=>j>5?1.2:noise(floor((a+phase)*5),j)>.72?-.9:0})
  s.fine(()=>{
    const u=2*x,v=2*y+2-8
    for(let j=-9;j<=9;j++)for(let i=-25;i<=25;i++){
      const d=hypot(i/25.4,j/9.4)
      if(d>1)continue
      const a=((atan2(j/9.4,i/25.4)-phase)%(2*PI)+4*PI)%(2*PI)
      // A wedge of red chalk and two worn spots show how fast it turns.
      const mark=d>.45&&d<.9&&a<.42,worn=d>.5&&d<.85&&(abs(a-2.2)<.2||abs(a-4.3)<.16)
      s.dot(u+i,v+j,d>.955?stoneware[j<0?3:6]:mark?0xa8492f:worn?stoneware[3]:stoneware[4+(noise(floor(a*6),floor(d*5))>.72?1:0)])
    }
  })
  rod(s,[x,y-3.4],[x,y-12],1.9,pine)
  lathe(s,x,y-11.6,4,()=>16,pine,{flat:.34})
  s.fine(()=>{
    const u=2*x,v=round(2*(y-11.6))-4
    for(let j=-5;j<=5;j++)for(let i=-16;i<=16;i++){
      const d=hypot(i/16.4,j/5.6)
      if(d<=1)s.dot(u+i,v+j,d>.93?pine[j<0?2:6]:floor(d*6)%2?pine[4]:pine[5])
    }
  })
}
function stool(s){
  const [x,y]=SEAT
  shadow(s,x+1,y+1,17,5)
  for(const [a,b] of [[-4,-1],[5,-1],[-2,2],[6,2]])rod(s,[x+a*.8,y-7],[x+a*1.1,y+b*.6],1.3,pine)
  lathe(s,x+.5,y-6.5,4,()=>13,pine,{flat:.34})
  s.fine(()=>{for(let j=-4;j<=4;j++)for(let i=-12;i<=12;i++)if(hypot(i/12.4,j/4.4)<=1)s.dot(2*x+1+i,2*y-17+j,pine[hypot(i/12.4,j/4.4)>.9?6:5])})
}
function board(s){
  const [x,y]=BOARD
  shadow(s,x+1,y+1,40,6)
  for(const [a,b] of [[-16,-1],[16,-1],[-18,2],[17,2]])rod(s,[x+a,y-3],[x+a,y+b],1.7,pine)
  s.fine(()=>{
    for(let j=0;j<16;j++)for(let i=-40;i<=40;i++){
      const seam=j===6,edge=!j||j===15||abs(i)===40
      s.dot(2*x+i+round((7-j)*.7),2*y-18+j,edge||seam?pine[seam?1:0]:tint(pine[j<2?6:j>11?2:5],-round(16*noise(floor((i+j*41)/14),j))))
    }
  })
}
function ball(s,x,y,r=6.5){
  lathe(s,x,y,round(1.7*r),j=>r*1.25*Math.sqrt(max(0,1-((j-.8*r)/(.95*r))**2)),wetclay,{flat:.3,skin:(a,j)=>1.6*(noise(floor(a*2.4),floor(j/3))-.5)})
}
const dry=wetclay.map((c,i)=>i?tint(c,26):c)
function store(s,f,{taken=false,done=false}={}){
  board(s)
  pot(s,BOARD[0]+16,-4,shapes.jar,{open:.6,wet:0,ramp:dry})
  pot(s,BOARD[0]+8,-2.2,shapes.jar,{open:.6,wet:0,ramp:dry})
  ball(s,BALL[0]+10,BALL[1]-1.6)
  if(!taken)ball(s,...BALL)
  if(done)pot(s,PLACE[0]-3,PLACE[1]+.8,shapes.jar,{open:.6})
}

const turning=f=>f<SIT+4?0:f<THROW?(f-SIT-4)**2*.045:f<CUT?.52+(f-THROW)*2*PI/ROUND:.52+(CUT-THROW)*2*PI/ROUND+(1-Math.exp(-(f-CUT)*.22))*2*PI/ROUND/.22
const opened=f=>track(f,[OPEN+1,0],[PULL-3,.62],[BELLY,.8],[RIM,.7])

// Where the hands are on the clay, measured from the middle of the wheel.
function palms(f){
  const [h,...r]=form(f),wide=k=>r[min(9,max(0,round(k*9)))]/2
  const hold=(k,inside)=>{const y=HEAD-h/2*k;return inside?[[WHEEL[0]+wide(k)+1,y],[WHEEL[0]+1,HEAD-h/2-1]]:[[WHEEL[0]+wide(k)*.75+1.5,y+1],[WHEEL[0]-wide(k)*.4,y-1.5]]}
  if(f<THROW+3)return hold(.8)
  if(f<OPEN){const u=(f-CONE)%36;return f<CONE?hold(track(f,[THROW+3,.8],[CONE-1,.35])):hold(mix(.35,.85,ease(2,16,u)-ease(20,34,u)))}
  if(f<PULL){const [a,b]=hold(1);return [[a[0]-2,a[1]-1.5+2*ease(OPEN,PULL,f)],[b[0]+1,b[1]-.5+2*ease(OPEN,PULL,f)]]}
  if(f<BELLY){const u=((f-PULL)/16)%1;return hold(track(u,[0,.95],[.18,.06],[.85,1],[1,.95]),true)}
  if(f<RIM){const u=((f-BELLY)/15)%1;return hold(track(u,[0,.95],[.2,.1],[.85,.95],[1,.95]),true)}
  const u=(f-RIM)%ROUND/ROUND,[a,b]=hold(1,true)
  return [[a[0]-.6+.7*sin(u*2*PI),a[1]+.3],[b[0]-1+.7*sin(u*2*PI),b[1]+.8]]
}
// One foot stands, the other pushes the stone round and swings back.
function kick(f){
  const u=((f-SIT-4)%ROUND+ROUND)%ROUND
  return track(u,[0,[6,-5.4,.4]],[1,[6,-4.6,.2]],[5,[12.5,-3.6,.1],'blow'],[7,[10,-6.4,.7]],[9,[6,-5.4,.4]])
}

function scene(s,n,f,people){
  const taken=f>=8,done=f>=SET+3
  const onWheel=f>=THROW&&f<LIFT+1
  if(!f){store(s,f);stool(s);wheel(s,.52);return}
  store(s,f,{taken:taken,done})
  stool(s)
  const phase=turning(f)
  const wobble=f<OPEN?1.5*(1-ease(THROW+1,CONE+1,f)):0
  const work=()=>{
    wheel(s,phase)
    if(onWheel)pot(s,WHEEL[0]+wobble*cos(phase),HEAD+.3,form(f),{phase,open:opened(f)})
  }
  if(!people){work();return}
  const free=at=>stroll(s,n,9,at)
  if(f<SIT){
    // A ball of clay from the board, and over to the wheel with it.
    if(f<11){
      const [x,y]=track(f,[1,[21,-13]],[5,[BALL[0]-2,-7]],[8,[BALL[0]-2,-7]],[11,[HOME[0]+4,-17]])
      const at=walk(f,[[1,...HOME],[3,HOME[0]+1,HOME[1]],[9,HOME[0]+1,HOME[1]]])
      person(s,n,9,0,[at.x,at.y],{near:[x,y],far:[x+3,y-1],lean:1.5+1.5*ease(1,5,f)*(1-ease(8,11,f)),dip:1+2*ease(1,5,f)*(1-ease(8,11,f)),nod:1,grips:1},()=>{if(taken)ball(s,x+2,y+1)})
    }else{
      const at=walk(f,[[11,HOME[0]+1,HOME[1]],[SIT-1,...SEAT]])
      person(s,n,9,at.beat,[at.x,at.y],{near:[at.x-6,at.y-14],far:[at.x-9,at.y-15],left:true,step:at.moving,lean:0,dip:.5,grips:1},()=>ball(s,at.x-7.5,at.y-12))
    }
    work();return
  }
  if(f<LIFT){
    const seated=ease(SIT,SIT+4,f)
    let near,far,held=null,lean=2.5,nod=1
    const beating=f<CUT&&f>=SIT+4
    const boots=beating?[kick(f).map((v,i)=>i===0?v:v),[5,0,0]]:[[8,0,0],[5,0,0]]
    if(f<THROW){
      const p=track(f,[SIT,[SEAT[0]-7,-14]],[SIT+5,[SEAT[0]-6,-21]],[THROW-1,[WHEEL[0]+2,HEAD-5],'blow'],[THROW,[WHEEL[0]+2,HEAD-5]])
      near=p;far=[p[0]-3,p[1]-1];lean=mix(1,3.4,ease(SIT+5,THROW-1,f))
      held=()=>ball(s,p[0]-1.5,p[1]+3)
    }else if(f<CUT){[near,far]=palms(f);lean=3+.4*sin(phase);nod=1}
    else{
      // The string goes round the foot of the pot and is drawn through.
      const u=ease(CUT+4,CUT+11,f),[a,b]=palms(CUT-1)
      near=track(f,[CUT-1,a],[CUT+3,[WHEEL[0]-1,HEAD+3]],[CUT+11,[WHEEL[0]+11,HEAD+1]])
      far=track(f,[CUT-1,b],[CUT+3,[WHEEL[0]-3,HEAD-3]],[CUT+11,[WHEEL[0]+10,HEAD-2]])
      if(f>=CUT+3)held=()=>s.fine(()=>{
        const c=2*mix(WHEEL[0]-7,WHEEL[0]+8,u)
        if(u<1)s.line(c,2*HEAD+2,2*near[0],2*near[1],0xf0e2bd)
        else s.line(2*near[0],2*near[1],2*far[0],2*far[1],0xf0e2bd)
      })
    }
    person(s,n,9,0,SEAT,{near,far,left:true,lean,dip:2*seated,sit:seated>.5,nod,boots,aloft:true,grips:2},()=>{work();held?.()})
    return
  }
  work()
  if(f<SET+6){
    // On both palms to the board: nothing may touch the soft wall.
    const at=walk(f,[[LIFT,...SEAT],[GO,...SEAT],[SET-1,...HOME],[SET+6,...HOME]])
    const lifted=track(f,[LIFT,[WHEEL[0],HEAD]],[LIFT+3,[WHEEL[0]+3,HEAD-3]],[GO,[SEAT[0]-8,-12]])
    const down=ease(SET-1,SET+3,f)
    const left=f<GO,p=left?lifted:track(f,[GO,[SEAT[0]+8,-12]],[GO+1,[at.x+9,at.y-13]],[SET-1,[at.x+9,at.y-13]],[SET+3,[PLACE[0]-3,PLACE[1]+.8]])
    if(!left&&f<SET-1){p[0]=at.x+9;p[1]=at.y-13+.8*abs(sin(at.beat*PI/4))}
    const d=left?-1:1,away=ease(SET+3,SET+6,f)
    person(s,n,9,at.beat,[at.x,at.y],{near:[p[0]-d*4-4*away,p[1]-1.5-8*away],far:[p[0]+d*3-5*away,p[1]-4-6*away],left,step:at.moving,lean:left?2:.5+2.5*down*(1-away),dip:left?2*(1-ease(LIFT,LIFT+4,f)):.5+2*down*(1-away),nod:1,grips:f<SET+4?2:0},
      ()=>{if(!done&&f>LIFT)pot(s,p[0],p[1],shapes.jar,{open:.7})})
    return
  }
  free({x:HOME[0],y:HOME[1],moving:false,left:false,beat:0})
}

sheet('throwing',COUNT,(s,n,f)=>scene(s,n,f,true),(s,f)=>scene(s,0,f,false))
const at=f=>(f-1)/LAST
cues('throwing',COUNT,[['mallet',at(THROW)],...Array.from({length:17},(_,i)=>['wheel',at(CONE+ROUND*i)]),['ceramic',at(SET+3)]].filter(([,t])=>t))
