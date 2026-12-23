import {sheet,cues,ease,mix,clamp} from './yard.mjs'
import {track,noise,drift,veil,rod,along,shadow,fall,stream,walk,person,lathe,mouth,tub,trestle,hands,pine,oakwood,curd,linen,salt,willow} from './homestead.mjs'

// Cheese from the vat to the board: the milk is stirred until it thickens,
// the curd cut small with a frame of cords, lifted in a cloth, pressed into a
// round mould and salted.
const {round,floor,sin,cos,abs,max,min,hypot,PI}=Math
const COUNT=272,LAST=COUNT-2
const VAT=[-33,4],WIDE=27,TALL=27,SIDE=[-13,-1],BEHIND=[18,-5]
const TABLE=[36.5,5],TOP=TABLE[1]-13,MOULD=[29,TOP+1],ASIDE=[42.5,TOP+1],BOWL=[19.5,TOP+1.6],DRIP=[27,10]
const STIR=7,TURN=14,CUT=57,PASS=12,CLOTH=111,LIFT=127,HANG=137,CARRY=150,SET=164,PRESS=178,PUSH=12,OFF=214,SALT=226,RUB=10,READY=256
const level=[VAT[0],VAT[1]-TALL/2+2.6]
const whey=[0x8f8a4e,0xb6b06a,0xcfca88,0xe2deaa],milk=[0xcfc6b8,0xe9e2d3,0xf8f3e6,0xffffff]

function vat(s,f){
  shadow(s,VAT[0]+2,VAT[1]+1,36,11,.38)
  const thick=ease(STIR+10,CUT-6,f),out=ease(LIFT,HANG,f)
  const a=f<CUT-6?-f*2*PI/TURN:0,passes=f<CUT?0:min(4,(f-CUT)/PASS)
  tub(s,...VAT,WIDE,TALL,pine,{depth:5,spread:.08,bands:[.18,.8],count:13,paint:(p,q,i,j)=>{
    // The swirl drags the surface round, quicker in the middle.
    const r=hypot(p,q),w=Math.atan2(q,p)+(f<CUT-6?a*.5+2.2*(1-r):0)
    const n=drift(4+2.6*r*cos(w)+3,4+2.6*r*sin(w)+(f?0:1))
    if(out>.5){const c=drift(20+2.2*p+f*.02,8+3*q);return whey[c>.66?3:c>.3?2:1]}
    const white=n>.66?milk[3]:n>.3?milk[2]:milk[1]
    if(!f||thick<=0)return white
    const clot=drift(9+7*r*cos(w),2+7*r*sin(w))
    if(f<CUT)return clot<thick*1.15?curd[clot<thick*.55?5:4]:white
    // The cords leave straight cuts; the whey stands in them.
    const from=1-2*(passes%1)
    const long=[.62,.12,-.38,-.86].findIndex((v,k)=>abs(q-v)<.13&&(passes>=floor(k/2)+1||passes>=floor(k/2)&&p>from*1.02))
    const cross=(i+60)%9===0&&(passes>=3||passes>2&&p>from)
    if(long>=0||cross)return whey[noise(i,j)>.5?2:1]
    const loose=passes>3||f>=CLOTH?1:0
    if(loose&&noise(floor((i+60)/3)+(f<CLOTH?floor(f/3):0),floor(j/2))<.17)return whey[2]
    const c=noise(floor((i+60)/9),floor(q*4+9))
    return curd[c>.6?6:c>.25?5:4]
  }})
}
// The cloth waits over the rim of the vat.
function rag(s){
  s.fine(()=>{
    const x=2*(VAT[0]+9),y=2*(VAT[1]-TALL/2+3)
    for(let i=-6;i<=6;i++)for(let j=0;j<15+round(1.5*sin(i));j++){
      const fold=sin(i*1.3)
      s.dot(x+i,y+j-round(i*.35),abs(i)===6||j>=14+round(1.5*sin(i))?linen[0]:linen[max(2,min(6,round(4.6+1.2*fold-(j>9?.8:0))))])
    }
  })
}
const table=s=>trestle(s,TABLE,23.5)
const ring=(s,x,y)=>{
  lathe(s,x,y,13,()=>12.5,willow,{flat:.32,skin:(a,j)=>(j===3||j===9?-2:0)+(abs(((a*3+9)%1)-.5)<.08&&j===6?-3:0)})
  mouth(s,x,y-6.5,12.5,willow,6,null,{flat:.32})
}
const wheel=(s,x,y,h=10,white=0)=>{
  lathe(s,x,y,h,j=>j===0||j===h-1?11:11.6,curd,{flat:.32,skin:(a,j)=>j%4===1?-.7:0})
  s.fine(()=>{
    for(let j=-4;j<=4;j++)for(let i=-11;i<=11;i++){
      const d=hypot(i/11.3,j/4)
      if(d<=1)s.dot(2*x+i,2*y-h+j,d>.9?curd[j<0?3:6]:noise(i+7,j+3)<white*.75?salt[6]:noise(i,j)>.8?curd[3]:curd[5])
    }
  })
}
function bowl(s,x,y,ramp,r,h,colors){
  lathe(s,x,y,h,j=>r*(.55+.45*sin(min(1,(j+1)/h)*PI/2)),ramp,{flat:.34})
  mouth(s,x,y-h/2,r,ramp,1,(p,q,i,j)=>colors[noise(i,j)>.6?1:0])
}
// A round bag with a knot, `hidden` pixels of it still below the surface.
const bagged=(j,h)=>j<h*.72?13*Math.sqrt(max(0,1-((j-h*.36)/(h*.4))**2))+1.2:mix(6.5,2.6,min(1,(j-h*.72)/(h*.12)))+(j>h*.88?1.6*(j-h*.88)/(h*.12)*2:0)
function bag(s,x,y,{h=34,hidden=0,wet=1}={}){
  if(h-hidden<2)return
  lathe(s,x,y,round(h-hidden),j=>bagged(j+hidden,h),linen,{flat:hidden>0?.2:.3,skin:(a,j)=>.9*sin(a*7+1)*clamp((j+hidden)/h*1.6-.3)-(wet?.5*(1-(j+hidden)/h):0)})
}

const paddle=(s,a,b)=>rod(s,a,b,1.5,pine,1.3)
const REST={paddle:[[-13,10],[-25,-10.5]],harp:[[-8.5,8],[-16,-12]]}
function blade(s,[a,b]){
  paddle(s,a,b)
  s.fine(()=>{
    const [x,y]=[2*a[0],2*a[1]]
    for(let j=-15;j<=1;j++)for(let i=-4;i<=4;i++){
      const u=x+i+round(j*.36),edge=abs(i)===4||j===-15||j===1
      if(abs(i)===4&&(j<-13||j>0))continue
      s.dot(u,y+j,pine[edge?0:i<0?5:4])
    }
  })
}
// A frame with cords between its sides; `down` of it stands in the curd.
function harp(s,[x,y],[u,v],down=0){
  const h=22-down,a=Math.atan2(v-y,u-x),c=cos(a),z=sin(a),p=(t,w)=>[2*x+t*c-w*z,2*y+t*z+w*c]
  s.fine(()=>{
    if(h>1){
      for(const w of [-4,-1.4,1.4,4])s.line(...p(0,w),...p(h,w),0xe9dcc0)
      for(const w of [-7,7])for(const d of [-1,0,1])s.line(...p(0,w+d),...p(h,w+d),d?pine[0]:pine[5])
      for(const d of [-1,0,1])s.line(...p(h+d,-7),...p(h+d,7),d?pine[0]:pine[5])
      if(!down)for(const d of [-1,0,1])s.line(...p(d,-7),...p(d,7),d?pine[0]:pine[4])
    }
  })
  rod(s,p(max(h,0),0).map(n=>n/2),[u,v],1.4,pine)
}
const ripple=(s,x,y,f)=>s.fine(()=>{
  for(let k=0;k<2;k++){
    const r=5+3*k+(f%3),e=r*.36
    for(let i=0;i<40;i++){const a=PI*i/20;veil(s,2*x+r*cos(a),2*y+e*sin(a),0xffffff,.5-.2*k)}
  }
})

function stage(s,f,{paddleDown=true,harpDown=true}={}){
  vat(s,f)
  if(f<CLOTH+4)rag(s)
  if(paddleDown||harpDown)s.stand(-13,10,5)
  if(paddleDown)blade(s,REST.paddle)
  if(harpDown)harp(s,...REST.harp)
}
// Mould, cheese, salt and the finished ones on the table.
function goods(s,f){
  bowl(s,...BOWL,oakwood,7,8,[salt[5],salt[6]])
  wheel(s,54,TOP+1.5);wheel(s,54,TOP-3.6)
  if(f<OFF)ring(s,...MOULD)
  else if(f>=OFF+7)ring(s,...ASIDE)
  if(f>=SET+6&&f<OFF){
    // The cloth lies folded over what is in the mould and sinks with it.
    const h=track(f,[SET+6,16],[PRESS-1,9],[PRESS+4,6,'blow'],[PRESS+PUSH+4,4],[PRESS+2*PUSH+4,3])
    lathe(s,MOULD[0],MOULD[1]-4.5,round(h)+3,j=>10.4-1.6*(j/(h+3))**2,linen,{flat:.3,skin:(a,j)=>.8*sin(a*6+j)})
    s.fine(()=>{const y=2*MOULD[1]-9-round(h)-2;for(let j=-3;j<=3;j++)for(let i=-9;i<=9;i++)if(hypot(i/9,j/3)<=1)s.dot(2*MOULD[0]+i,y+j,linen[sin(i*.9+j*2)>.3?5:6])})
  }
  if(f>=OFF)wheel(s,MOULD[0],MOULD[1],10,f<SALT?0:min(1,(f-SALT)/(3*RUB)))
}
function front(s,f){
  // What is pressed out runs over the edge into a bowl on the grass.
  s.stand(...DRIP,5)
  bowl(s,...DRIP,oakwood,10,8,f>=PRESS?[whey[2],whey[3]]:[oakwood[2],oakwood[1]])
  const u=(f-PRESS)%PUSH,runs=f>=PRESS&&f<OFF+2
  if(runs){
    const flow=u>=3&&u<8?1.5:.6
    s.fine(()=>{for(let j=0;j<7;j++)for(const i of [-1,0,1])s.dot(2*DRIP[0]+i,2*TOP+3+j,i<0?whey[3]:whey[2])})
    stream(s,f,[DRIP[0],TOP+4],[DRIP[0],DRIP[1]-4],flow,[whey[1],whey[2],whey[2],whey[3],whey[3]])
  }
}
const held=(x,y)=>({near:[x-1.6,y],far:[x+1.8,y-.6]})

function scene(s,n,f,people){
  if(!f||!people){stage(s,f);table(s);goods(s,f);front(s,f);if(people===false&&f>=LIFT&&f<SET+6)bag(s,MOULD[0],MOULD[1]-4,{h:30});return}
  if(f<SET)table(s)
  if(f<SET){goods(s,f);front(s,f)}
  const turns=(u)=>{
    const a=PI/2-2*PI*u/TURN
    return {dip:[level[0]+7.5*cos(a),level[1]+2.4*sin(a)],near:[-21.5+3*cos(a),-19+1.3*sin(a)]}
  }
  if(f<CUT-8){
    // Round and round with both hands, the shoulders go with it.
    const start=turns(0),u=f-STIR,now=f<STIR?null:turns(u)
    const near=f<STIR?track(f,[1,[-16,-12]],[4,[-22,-9]],[STIR,start.near]):now.near,dip=f<STIR?track(f,[4,REST.paddle[0]],[STIR,start.dip]):now.dip
    const taken=f>=4,far=taken?along(near,dip,.36):[near[0]-2,near[1]+2]
    stage(s,f,{paddleDown:!taken})
    if(f>=STIR-1)ripple(s,...dip,f)
    person(s,n,5,0,SIDE,{near,far,left:true,lean:2+(now?1.3*sin(2*PI*u/TURN):0),dip:1.4+(now?.7*cos(2*PI*u/TURN):0),nod:1,grips:taken?2:1},()=>{if(taken)paddle(s,dip,along(near,dip,-.45))})
    return
  }
  if(f<CLOTH){
    // Paddle down, frame up; three passes cut, the fourth breaks it small.
    const swap=f<CUT,u=f-CUT,k=floor(u/PASS),v=u-k*PASS
    const start=turns(0)
    let near,far,body=()=>{},lean=2,dip=1.5
    const sweep=k===3?track(v,[0,[9,0]],[3,[0,2.4]],[6,[-8,0]],[9,[0,-2.4]],[12,[9,0]]):track(v,[0,[9,-1]],[2,[9,1]],[8,[-9,1],'even'],[9.5,[-9,-5]],[12,[9,-1]])
    const paddleDown=f>=CUT-4,harpDown=f<CUT-3||f>=CLOTH-3
    stage(s,f,{paddleDown,harpDown})
    if(swap){
      if(!paddleDown){near=track(f,[CUT-8,start.near],[CUT-4,[-22,-9]]);const foot=track(f,[CUT-8,start.dip],[CUT-6,[-20,-14]],[CUT-4,REST.paddle[0]]);far=along(near,foot,.3);body=()=>blade(s,[foot,along(near,foot,-.15)])}
      else if(harpDown){near=[-17,-10];far=[-20,-12]}
      else{near=track(f,[CUT-3,[-16,-11]],[CUT,[level[0]+15,-22]]);const foot=track(f,[CUT-3,REST.harp[0]],[CUT-1,[-19,-15]],[CUT,[level[0]+9,-12]]);far=along(near,foot,.35);body=()=>harp(s,foot,near)}
    }else if(harpDown){near=[-16,-11];far=[-20,-12]}
    else if(f<CLOTH-6){
      const foot=[level[0]+sweep[0]*.8,level[1]+min(1,sweep[1])*(k===3?.8:1)],lifted=max(0,-sweep[1])
      near=[-22+sweep[0]*.42,-21-lifted*.6];far=along(near,foot,.3)
      lean=2.4-sweep[0]*.12
      const top=[foot[0]+4,foot[1]-(k===3?0:lifted)]
      body=()=>{if(sweep[1]>-1||k===3)ripple(s,...foot,f);harp(s,top,near,k===3?14:max(0,14-3*lifted))}
    }else{near=track(f,[CLOTH-6,[-19,-21]],[CLOTH-3,[-16,-11]]);const foot=track(f,[CLOTH-6,[level[0]+10,-12]],[CLOTH-5,[-19,-15]],[CLOTH-3,REST.harp[0]]);far=along(near,foot,.35);body=()=>harp(s,foot,near)}
    person(s,n,5,0,SIDE,{near,far,left:true,lean,dip,nod:1,grips:2},body);return
  }
  if(f<CARRY){
    // Both arms go under with the cloth, and up comes all the curd at once.
    stage(s,f)
    const deep=ease(CLOTH+6,CLOTH+10,f)-ease(LIFT+1,HANG,f)
    const shake=f>HANG?.9*max(0,sin((f-HANG)*2*PI/6)):0
    const at=[mix(level[0]+4,-25,ease(LIFT,HANG,f)),level[1]]
    const height=track(f,[LIFT-1,1],[LIFT+4,8],[HANG,20])-shake           // of the knot over the surface
    let near,far
    if(f<LIFT){
      const p=track(f,[CLOTH,[-19,-12]],[CLOTH+4,[VAT[0]+10,-9]],[CLOTH+8,[level[0]+9,level[1]-1]],[CLOTH+12,[level[0]-1,level[1]]],[LIFT,[at[0],level[1]-1]])
      near=[p[0]+1.8,p[1]+1];far=[p[0]-3-1.5*deep,p[1]-1]
    }else ({near,far}=held(at[0],at[1]-height+1))
    person(s,n,5,0,SIDE,{near,far,left:true,lean:2.4+1.5*deep-1.4*ease(LIFT+4,HANG,f),dip:1.5+2.2*deep,nod:1,grips:2},()=>{
      if(f>CLOTH+4&&f<LIFT)s.fine(()=>{for(let i=-7;i<=7;i++)for(let j=0;j<4;j++)s.dot(2*near[0]-4+i,2*near[1]+j,linen[j===3||abs(i)===7?1:i%3?5:3])})
      if(f<LIFT)return
      const total=34,under=max(0,total-2*height)
      bag(s,at[0],at[1]-max(0,height-total/2),{h:total,hidden:under})
      ripple(s,at[0],at[1],f)
      if(f>=HANG-3)stream(s,f,[at[0],at[1]-max(0,height-total/2)],[at[0],at[1]+.5],f<HANG+4?1.6:.7,whey)
    })
    return
  }
  if(f<SET){
    stage(s,f)
    const at=walk(f,[[CARRY,...SIDE],[SET-1,...BEHIND]]),p=[at.x+8.5,at.y-23+.8*abs(sin(at.beat*PI/4))]
    // He walks behind the table: the board covers his legs.
    person(s,n,5,at.beat,[at.x,at.y],{...held(...p),step:at.moving,lean:-.6,dip:1,nod:1,grips:2},()=>bag(s,p[0],p[1]+16.5))
    fall(s,f,{from:CARRY,to:SET,count:16,origin:z=>{const a=walk(z,[[CARRY,...SIDE],[SET-1,...BEHIND]]);return [a.x+8.5,a.y-6]},floor:4,colors:[whey[2],whey[3]],rest:1})
    if(f>=SET-9){table(s);goods(s,f);front(s,f);if(f>=SET-6){const q=held(...p);bag(s,p[0],p[1]+16.5)}}
    return
  }
  stage(s,f)
  let near,far,body=()=>{},lean=2,dip=1
  const [mx,my]=MOULD
  if(f<PRESS){
    const p=track(f,[SET,[BEHIND[0]+8.5,BEHIND[1]-23]],[SET+6,[mx,my-13]]),fold=f>=SET+6
    if(!fold){({near,far}=held(...p));body=()=>{};lean=1+2*ease(SET,SET+6,f);dip=1}
    else{const u=(f-SET-6)/(PRESS-SET-6);near=[mx-3+3*sin(u*2*PI),my-12.5+2*u];far=[mx+3-3*sin(u*2*PI),my-13+2*u];lean=3}
  }else if(f<OFF){
    const u=(f-PRESS)%PUSH,down=track(u,[0,0],[3,1],[7,.92],[9,0],[12,0]),sink=track(f,[PRESS+4,0],[PRESS+PUSH+4,.8],[PRESS+2*PUSH+4,1.4])
    near=[mx-1.6,my-11.4+1.6*down+sink];far=[mx+2.4,my-11.8+1.6*down+sink];lean=2.4+1.8*down;dip=.6+2.6*down
  }else if(f<SALT-3){
    // The ring goes up with the cloth in it and is set aside.
    const p=track(f,[OFF,[mx,my-6]],[OFF+3,[mx,my-13]],[OFF+7,[ASIDE[0]-1,ASIDE[1]-7]],[SALT-3,[mx,my-11]]),has=f<OFF+7
    near=[p[0]-5.6,p[1]+.5];far=[p[0]+5.2,p[1]-.5];lean=2+2.4*ease(OFF+3,OFF+7,f)-2*ease(OFF+7,SALT-3,f)
    if(has)body=()=>ring(s,p[0],p[1]+6)
  }else if(f<READY){
    const u=f<SALT?f-SALT:(f-SALT)%RUB
    const p=track(u,[-3,[mx,my-11]],[0,[BOWL[0]+1.5,BOWL[1]-5]],[1,[BOWL[0]+1.5,BOWL[1]-4]],[4,[mx-2,my-13]],[5,[mx+2,my-13]],[6,[mx-1,my-13]],[8.5,[mx+2,my-11.6]],[10,[BOWL[0]+1.5,BOWL[1]-5]])
    near=p;far=[mx+5,my-7.5];lean=2.6-1.2*ease(6,10,u);dip=1.4
  }else{near=track(f,[READY,[BOWL[0]+1.5,BOWL[1]-5]],[READY+6,[BEHIND[0]+4,BEHIND[1]-12.5]]);far=track(f,[READY,[mx+5,my-7.5]],[READY+6,[BEHIND[0]+5,BEHIND[1]-13]]);lean=2-2*ease(READY,READY+7,f);dip=1-ease(READY,READY+7,f)}
  // First the body, then the table before it, then what the hands do.
  person(s,n,5,0,BEHIND,{near,far,lean,dip,nod:f<READY+4?1:0,grips:0})
  table(s);goods(s,f);front(s,f);body()
  if(f<SET+6){const p=track(f,[SET,[BEHIND[0]+8.5,BEHIND[1]-23]],[SET+6,[mx,my-13]]);bag(s,p[0],p[1]+16.5-3*ease(SET+3,SET+6,f),{hidden:7*ease(SET+3,SET+6,f)})}
  if(f<READY+3)hands(s,n,5,near,far)
  if(f>=SALT&&f<READY){const u=(f-SALT)%RUB;fall(s,u,{from:3.6,to:6,count:14,origin:()=>[near[0],near[1]+1.5],spread:[2.4,.4],floor:my-5.5,colors:[salt[5],salt[6]],rest:1,seed:f>>4})}
}
sheet('curdling',COUNT,(s,n,f)=>scene(s,n,f,true),(s,f)=>scene(s,0,f,false))
const at=f=>(f-1)/LAST
cues('curdling',COUNT,[
  ...[0,1,2].map(i=>['curds',at(STIR+TURN*i+2)]),...[0,1,2,3].map(i=>['curds',at(CUT+PASS*i+3)]),
  ['water',at(LIFT+6)],...[0,1,2].map(i=>['press',at(PRESS+PUSH*i+2)]),...[0,1,2].map(i=>['sift',at(SALT+RUB*i+4)])
])
