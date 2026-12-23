import {sheet,cues,ease,mix,clamp} from './yard.mjs'
import {wearer} from './identity.mjs'
import {resting} from './livestock.mjs'
import {cow} from './cattle.mjs'
import {track,noise,rod,shadow,stream,tipped,walk,person,lathe,mouth,tub,staves,pine,oakwood,terracotta} from './homestead.mjs'

// The milkmaid on a low stool at the flank of the cow, her pail below the
// udder. One hand after the other draws a thin jet; the milk rises and froths.
// Then she carries the pail to the jar by the door and pours it in.
const {round,floor,sin,cos,min,hypot,PI}=Math
const COUNT=256,LAST=COUNT-2
const COW=[-40,-1],SEAT=[-33,4],UNDER=[-46,5],HOME=[31,2],JAR=[47,2],REST=[19,6]
const TAKE=7,SIT=33,PAT=38,MILK=48,STROKE=8,DONE=176,LIFT=182,GO=188,POUR=213,EMPTY=232,SETS=236
// Twice the cow hits at a fly. In between she only chews.
const FLIES=[96,192]
const milk=[0x9b8f86,0xcfc6b8,0xe9e2d3,0xf8f3e6,0xffffff,0xffffff,0xffffff]

// The udder hangs elsewhere on every breed; the maid and her pail stay.
const udders=[[-6,-14.5],[-6,-15],[-5.5,-10.5],[-8,-14.5],[-6.5,-14.5]]
const chewing=[0,1,2,3,4,3,2,1]
function herd(s,n,f){
  const k=wearer(n),fly=FLIES.find(a=>f>=a&&f<a+32)
  s.stand(UNDER[0]-udders[k][0]+6,COW[1],27)
  cow(s,n,UNDER[0]-udders[k][0],COW[1],fly===undefined?chewing[floor(f/2)%8]:floor((f-fly)/2))
}
const teats=n=>[UNDER[0],COW[1]+udders[wearer(n)][1]+1.5]

function stool(s){
  const [x,y]=SEAT
  shadow(s,x+1,y+.5,13,4)
  for(const [a,b] of [[-4,0],[4,0],[0,1.6]])rod(s,[x+a*.8,y-5],[x+a,y+b],1.3,pine)
  lathe(s,x,y-4.6,3,()=>11,pine,{flat:.34})
  s.fine(()=>{for(let j=-3;j<=3;j++)for(let i=-10;i<=10;i++)if(hypot(i/10.4,j/3.6)<=1)s.dot(2*x+i,2*y-12+j,pine[hypot(i/10.4,j/3.6)>.88?6:5])})
}
const froth=(f,level)=>(p,q,i,j)=>noise(floor(i/2)+floor(f/3)*3,j)>.8?milk[1]:noise(i,j+floor(f/4)*7)>.55||level<.35?milk[3]:milk[2]
const HIGH=15,WIDE=9.5
// Its handle stands up in the hand, or lies over the rim.
function pail(s,f,x,y,level,hand=null){
  tub(s,x,y,WIDE,HIGH,pine,{depth:8-7*level,paint:level>.03?froth(f,level):null,spread:.16,bands:[.2,.72],count:8})
  bail(s,[x,y-HIGH/2],0,hand)
}
function bail(s,[x,y],angle,hand){
  s.fine(()=>{
    const c=cos(angle),z=sin(angle),h=hand?11:-4
    let last=null
    for(let i=0;i<=16;i++){
      const a=PI*i/16,u=-WIDE*cos(a),v=-h*sin(a),p=[2*x+u*c-v*z,2*y+u*z+v*c]
      if(last)s.line(...last,...p,i<9?0xb9a58c:0x6b5a4c)
      last=p
    }
  })
}

const glazed=[0x1d1518,0x3c2622,0x5a372a,0x7a4a33,0x9c6641,0xc4925f,0xf0cd98]
const buff=[0x3f261c,0x7a4a2e,0xa56a3f,0xc88c56,0xe0ac74,0xf2cb98,0xfde8c3]
function jar(s,n,f,level){
  const [x,y]=JAR,k=wearer(n)
  shadow(s,x+2,y+1,22,7,.36)
  if(k===2||k===4){
    // The north keeps milk in coopered tubs that narrow to the top.
    lathe(s,x,y,36,j=>15.5-3.6*j/36,k===2?pine:oakwood,{flat:.34,skin:staves(36,10,[.12,.5,.9])})
    mouth(s,x,y-18,11.9,k===2?pine:oakwood,5-3*level,level>.05?froth(f,1):null)
    return
  }
  const ramp=[terracotta,buff,0,glazed][k],belly=k===3?16:15
  lathe(s,x,y,38,j=>j<30?8+(belly-8)*sin(PI*(.12+j/38*.86))**.8:track(j,[30,8.8],[33,7.6],[36,9.4],[38,10]),ramp,{flat:.32,skin:(a,j)=>k===1&&(j===22||j===24||j>16&&j<21&&(floor(a*6+j)%2===0))?-1.4:k===3&&j>18+2*sin(a*5)?.7:0})
  mouth(s,x,y-19,10,ramp,5-3*level,level>.05?froth(f,1):null)
}

const level=f=>f<MILK?0:track(f,[MILK,0],[64,.16,'even'],[80,.16],[144,.72,'even'],[160,.72],[DONE,.86,'even'],[POUR+6,.86],[EMPTY-3,0,'even'])

function scene(s,n,f){
  const w=f>=MILK&&f<DONE,[tx,ty]=teats(n)
  const poured=ease(POUR+8,EMPTY-2,f)
  herd(s,n,f)
  if(f<5||f>=SETS+6)s.stand(...REST,5)
  if(!f){jar(s,n,f,.3);stool(s);pail(s,f,...REST,0);return}
  jar(s,n,f,.3+.6*poured)
  if(f<SIT){
    stool(s)
    if(f<TAKE){
      const p=track(f,[1,[HOME[0]-4,-12]],[4,[REST[0]+1,REST[1]-12.5]],[TAKE,[REST[0]+3,REST[1]-14]]),b=ease(1,4,f)*(1-ease(4.5,TAKE,f))
      const up=f>4?p[1]+13:REST[1]
      person(s,n,4,0,HOME,{near:p,far:[HOME[0]-3+b,-13+2*b],left:true,lean:1+2.6*b,dip:1+4*b,nod:b>.4?1:0,grips:f>3?1:0},()=>{pail(s,f,f>4?p[0]:REST[0],up,0,f>3)})
      return
    }
    const at=walk(f,[[TAKE,...HOME],[SIT-1,...SEAT]])
    carry(s,n,f,at,0);return
  }
  if(f<GO){
    stool(s)
    const seated=ease(SIT,SIT+4,f)-ease(LIFT,GO-1,f)
    let near,far,lean=mix(1,3,seated),jets=[]
    const at=UNDER,holds=f<SIT+4||f>=LIFT-2
    const p=f<SIT+4?track(f,[SIT,[SEAT[0]-7,-7]],[SIT+3,at]):f>=LIFT?track(f,[LIFT,at],[GO,[SEAT[0]-7,-7]]):at
    const handle=[p[0]+1,p[1]-HIGH/2-5.5]
    if(f<PAT){near=holds?handle:track(f,[SIT+4,handle],[PAT,[tx+5,-21]]);far=track(f,[SIT,[SEAT[0]-5,-14]],[PAT,[tx+1,ty+1]])}
    else if(f<MILK-1){
      // A calm hand on her side first.
      const u=(f-PAT)%5/5
      near=[tx+5+1.5*sin(u*PI),-21+5*u];far=[tx+1,ty+1]
    }else if(f<DONE){
      const u=((f-MILK)%STROKE+STROKE)%STROKE
      const draw=v=>track(v,[0,0],[1,.2],[3,1],[4,.9],[7,0],[8,0]),a=draw(u),b=draw((u+4)%8)
      near=[tx+1.4,ty+.6+2.4*a];far=[tx-1.8,ty-.4+2.4*b]
      if(w){if(u>=1&&u<4)jets.push([near[0]-.4,near[1]+1,u]);const v=(u+4)%8;if(v>=1&&v<4)jets.push([far[0],far[1]+1.4,v])}
      lean=3+.4*(a-b)
    }else{near=f<LIFT-2?track(f,[DONE,[tx+1.4,ty+.6]],[LIFT-2,handle]):handle;far=track(f,[DONE,[tx-1.8,ty]],[LIFT-2,[tx+5,-17]],[GO,[SEAT[0]-5,-14]])}
    const boots=seated>.2?[[8,.5,0],[5,-1,0]]:null
    person(s,n,4,0,SEAT,{near,far,left:true,lean,dip:1+4*seated,sit:seated>.45,nod:1,boots,aloft:true,grips:2},()=>{
      pail(s,f,...p,level(f),holds)
      const high=UNDER[1]-HIGH/2+.6*(1-level(f))
      s.fine(()=>{for(const [x,y,u] of jets){
        // The jet leaves with the squeeze and is gone with it.
        const a=u<1.5?0:u>3?.35:0,b=u<1.5?.7:1
        for(let j=round(2*mix(y,high,a));j<=2*mix(y,high,b);j++){const k=(j/2-y)/(high-y);s.dot(2*x+2*(tx-x)*k,j,k<.5?milk[4]:milk[3])}
        if(b===1)for(let i=0;i<3;i++)s.dot(2*tx+round((noise(i,f)-.5)*9),2*high-1-round(3*noise(i,f+7)),milk[4])
      }})
    })
    return
  }
  stool(s)
  if(f<POUR){carry(s,n,f,walk(f,[[GO,...SEAT],[POUR-1,JAR[0]-14,HOME[1]]]),level(f));return}
  const stand=[JAR[0]-14,HOME[1]]
  if(f<EMPTY+3){
    // One hand on the handle side of the rim, the other lifts the foot.
    const up=ease(POUR,POUR+5,f)-ease(EMPTY-1,EMPTY+3,f),tip=1.5*ease(POUR+5,POUR+10,f)*(1-ease(EMPTY-4,EMPTY,f))+.18*ease(POUR+10,EMPTY-4,f)
    const p=[mix(stand[0]+7,stand[0]+5.4,up),mix(-9,-20.5,up)]
    const foot=[p[0]-sin(tip)*4.4-cos(tip)*2,p[1]+cos(tip)*4-sin(tip)*2]
    const rim=[p[0]+sin(tip)*2-cos(tip)*3,p[1]-cos(tip)*3-sin(tip)*2.4]
    person(s,n,4,0,stand,{near:up>.15?foot:[p[0],p[1]-9],far:up>.15?[rim[0]+2,rim[1]]:[p[0]-3,p[1]-4],lean:1+1.6*tip,dip:.6*up,nod:1,grips:2},()=>{
      if(tip<.08){pail(s,f,p[0],p[1]+HIGH/4,level(f),up<.3);return}
      const lip=tipped(s,p,tip,{r:WIDE,height:HIGH,ramp:pine,spread:.16,skin:staves(HIGH,8,[.2,.72]),fill:level(f),colors:[milk[3],milk[2]]})
      if(f>=POUR+8&&f<EMPTY-2)stream(s,f,lip,[JAR[0]-1,JAR[1]-18],1.9*min(1,level(f)*3+.35),milk,{end:clamp((f-POUR-7)/2)})
    })
    return
  }
  const p=track(f,[EMPTY+3,[HOME[0]-6,-4]],[SETS+3,REST]),b=ease(EMPTY+3,SETS+3,f)-ease(SETS+4,SETS+8,f),down=f>=SETS+4
  const at=[mix(stand[0],HOME[0],ease(EMPTY+3,SETS+3,f)),HOME[1]]
  person(s,n,4,0,at,{near:down?track(f,[SETS+4,[REST[0]+1,REST[1]-12.5]],[SETS+8,[HOME[0]-2,-12.5]]):[p[0]+1,p[1]-12.5],far:[at[0]-3+b,-13+2*b],left:true,lean:1+2.6*b-ease(SETS+4,SETS+8,f),dip:1+4*b-ease(SETS+4,SETS+8,f),nod:b>.4?1:0,grips:down?0:1},()=>{pail(s,f,...p,0,!down)})
}
// The full pail pulls the arm straight and the body to the other side.
function carry(s,n,f,at,full){
  const d=at.left?-1:1,swing=.7*sin(at.beat*PI/4),hand=[at.x+d*(4.5+swing),at.y-11.5+(full?1:0)]
  person(s,n,4,at.beat,[at.x,at.y],{near:hand,far:[at.x+d*(2-2.4*cos(at.beat*PI/4)),at.y-13],left:at.left,step:at.moving,lean:full?-1:.6,dip:.4,grips:1},()=>pail(s,f,hand[0],hand[1]+HIGH/2+5.5,full,true))
}

sheet('milking',COUNT,(s,n,f)=>scene(s,n,f))
const at=f=>(f-1)/LAST
cues('milking',COUNT,[['cow',at(PAT)],...Array.from({length:15},(_,i)=>['pail',at(MILK+STROKE*i+2)]),['pour',at(POUR+9)]])
// While nobody milks her she stands there, chews and drives off the flies.
resting('milkers',64,true,(s,n,f)=>{herd(s,n,f<32?f:f-32+FLIES[0]);jar(s,n,f,.3);stool(s);pail(s,f,...REST,0)})
