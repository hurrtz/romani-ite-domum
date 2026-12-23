import {sheet,cues} from './yard.mjs'
import {trestle} from './timber-frame.mjs'
import {keyed,person,bar,shape,piece,along,toward,hammer,litter,shadow,shade,tap,
  timber,fresh,steelware,fine,ease,mix,clamp,sin,cos,PI,abs,floor,min,max} from './handwork.mjs'

// A pair of boots (owner, 2026-12-23). The shoemaker sits: she cuts the hide
// flat on the board with a half-moon knife, which already the Egyptians had,
// draws it over a wooden last on her knee, sews with awl and two threads that
// both arms pull tight, and hammers the sole. Eleven seconds, so every stroke
// is there once and nothing has to be played again.
const COUNT=112
const CUT=[7,14,21],OVER=[31,64],SEW=[40,50,70],NAIL=[84,92],UP=97,SET=107
const STOOL=[-10,3],TABLE=[10,2],TOP=-9.4,SHELF=[-31,0],RAIL=[34,0]
const LAP=[-3.2,-10.2]
const TAN=[0x3a1a17,0x75301f,0x9a452a,0xbb653c,0xdc9560]
const SOLE=[0x2b1614,0x4d241b,0x693424]
const FLAX=0xf7e8bd

// ---- goods and tools ----
const BOOT=[[0,0],[-.2,-3],[.1,-7.2],[3.8,-7.4],[3.9,-4.2],[6.4,-2.9],[7.6,-1.5],[7.6,0]]
const LAST=[[0,0],[.1,-3],[.6,-5.6],[3.2,-5.8],[3.6,-3.6],[6.2,-2.6],[7.2,-1.2],[7.2,0]]
// `sewn` counts the stitches up the side, `last` says that the wooden foot is
// still inside.
export function boot(s,p,{angle=0,side=1,sewn=1,wood=false,soled=true,drawn=1}={}){
  if(wood)piece(s,p,angle,[[.8,-6],[.9,-8.8],[3,-9],[3.1,-6]],(u,v)=>v<-8.2?fresh[4]:u<1.6?fresh[3]:fresh[2],{side})
  piece(s,p,angle,BOOT.map(([u,v])=>[u,drawn<1&&v<-3?v*mix(.55,1,drawn):v]),(u,v)=>{
    if(v>-1.1)return soled?(v>-.55?SOLE[1]:SOLE[2]):TAN[1]
    if(v<-6.5*mix(.6,1,drawn))return TAN[1]
    const seam=abs(u-(v>-3.6?3.9+(v+3.6)*-.4:2.6))
    if(seam<.3&&v<-1.4&&v>-6.4&&(v+6.4)/5<sewn&&floor(v*1.4+20)%2)return FLAX
    return shade(TAN.slice(1),.62-.09*u-.05*v*.2+(v<-5.6?.18:0)+(v>-2.9&&u>4?.2:0)-(v>-1.8?.15:0))
  },{side})
}
function lastOf(s,p,side=1){piece(s,p,0,LAST,(u,v)=>v<-5?fresh[4]:shade(fresh.slice(1),.62-.06*u+(v>-1?-.25:0)),{side})}
// Handle in the fist, the crescent below it.
function moon(s,hand,tilt){
  const foot=along(hand,PI/2+tilt,3.4)
  bar(s,along(hand,PI/2+tilt,-1.4),PI/2+tilt,4,.55,timber)
  const [x,y]=foot.map(v=>2*v),c=cos(tilt),d=sin(tilt)
  shape(s,[x-8,y-6,x+8,y+6],(a,b)=>{
    const u=(a-x)*c+(b-y)*d,v=(b-y)*c-(a-x)*d
    if(v<-2.4||u*u+(v+2.4)**2>40)return null
    if(u*u*.7+(v+4.8)**2*1.3<17)return null
    return u*u+(v+2.4)**2>27?steelware[4]:steelware[2]
  })
}
function awl(s,hand,tip){
  const a=toward(hand,tip)
  bar(s,along(hand,a,-1),a,2.6,.6,timber);bar(s,along(hand,a,1.6),a,2.4,.25,steelware)
}
function thread(s,a,b,sag){
  s.fine(()=>{
    let q=null
    for(let i=0;i<=12;i++){
      const t=i/12,p=[2*mix(a[0],b[0],t),2*mix(a[1],b[1],t)+sag*4*t*(1-t)]
      if(q)s.line(q[0],q[1]+1,p[0],p[1]+1,0x6b4a2c);q=p
    }
    q=null
    for(let i=0;i<=12;i++){
      const t=i/12,p=[2*mix(a[0],b[0],t),2*mix(a[1],b[1],t)+sag*4*t*(1-t)]
      if(q)s.line(...q,...p,FLAX);q=p
    }
  })
}

// ---- furniture ----
function shelf(s,pair){
  const [x,y]=SHELF
  shadow(s,x,y+1,9.5,2.2)
  for(const d of [-8,8])bar(s,[x+d,y+1],-PI/2,20,.95,timber)
  // Lasts of other sizes wait on the lower board.
  bar(s,[x-9,y-4.4],0,18,.95,timber)
  for(const d of [-7,.4])lastOf(s,[x+d,y-5.2])
  bar(s,[x-9,y-13.6],0,18,1.05,timber)
  if(pair){boot(s,[x-1.6,y-15]);boot(s,[x-.2,y-14.2])}
}
// Hides hang over a rail until they are wanted.
function rail(s){
  const [x,y]=RAIL
  shadow(s,x,y+1,10,2.4)
  for(const d of [-8.5,8.5])bar(s,[x+d,y+1],-PI/2,21,.95,timber)
  bar(s,[x-10,y-18.6],0,20,.9,timber)
  for(const [dx,w,h,k] of [[-6.6,7,12.4,0],[.6,6.6,10.4,1]]){
    const ramp=k?[0x3a1a17,0x85402a,0xa85a36,0xc87c4a,0xe2a46c]:TAN
    piece(s,[x+dx,y-19.6],0,[[0,0],[w,0],[w+.3,h*.6],[w-1,h-1.6],[w*.62,h-.6],[w*.5,h+1],[w*.3,h-.8],[.6,h-.4],[-.4,h*.5]],(u,v)=>
      v<1?ramp[4]:shade(ramp.slice(1),.5+.32*sin(u*1.7+k*2+v*.12)-(v/h)*.18))
  }
}
function stool(s){
  const [x,y]=STOOL
  shadow(s,x,y,5.5,1.8)
  for(const [d,k] of [[-3,-.12],[3,.12],[0,0]])bar(s,[x+d+k*10,y+(d?0:1)],-PI/2-k,8,.75,timber)
  bar(s,[x-4.6,y-8.2],0,9.2,1,timber)
}
// The hide on the board, seen flat: the two uppers come out of it cut by cut.
function lying(s,f){
  if(f>=OVER[1]+2)return
  const [x,y]=[TABLE[0]-7.4,TOP-.5],cuts=CUT.filter(t=>f>=t+5).length
  const whole=[[0,0],[1.4,-2.6],[5,-3.4],[9,-2.9],[13.4,-3.2],[14.6,-.8],[13,.9],[8.6,.5],[4,1.1]]
  if(f<CUT[2]+7){
    piece(s,[x,y],0,whole,(u,v)=>shade(TAN.slice(1),.66-.05*abs(u-6)+.12*sin(u*1.3)))
    const at=f<CUT[0]?0:clamp((f-CUT[0]-7*cuts)/5)
    s.fine(()=>{for(let i=0;i<CUT.length;i++){
      const t=i<cuts?1:i===cuts?at:0,[a,b,c,d]=[[2,-1.8,12.4,-2.2],[7.4,.2,6.6,-3],[2,.2,12.6,-.4]][i]
      if(t>0)s.line(2*(x+a),2*(y+b),2*(x+mix(a,c,t)),2*(y+mix(b,d,t)),0x3a1a17)
    }})
    return
  }
  // Cut apart: one upper for each boot, the waste is on the ground.
  for(const [i,d] of [[0,1.6],[1,8.2]])if(f<OVER[i]+2)
    piece(s,[x+d,y],0,[[0,0],[.4,-2.4],[5,-2.7],[5.4,.3]],(u,v)=>shade(TAN.slice(1),.68-.07*u))
}

// ---- what happens when ----
function scene(s,n,f,people){
  shelf(s,f>=SET)
  rail(s)
  stool(s)
  litter(s,[8,8],[13,3],16,f&&f<CUT[2]+7?.6:1,{seed:3,chips:true,ramp:TAN})
  s.fine(()=>trestle(s,2*TABLE[0],2*TOP+3,18,19))
  if(!f){lastOf(s,[TABLE[0]+3,TOP-1]);moon(s,[TABLE[0]-2,TOP-4],.1);return}
  // Lasts, knife, hammer and the first boot stand at the end of the table.
  if(f<OVER[1]-3)lastOf(s,[TABLE[0]+1,TOP-2.4])
  if(f<OVER[0]-3||!people&&f<OVER[0])lastOf(s,[TABLE[0]+2.4,TOP-.8])
  if(f>CUT[2]+9||!people)moon(s,[TABLE[0]-6.4,TOP-4],-.1)
  if(f<NAIL[0]-6||f>NAIL[1]+3)hammer(s,[TABLE[0]-5,TOP-.6],0,{reach:5,butt:1,head:[1.5,1.2]})
  if(f<UP+8||!people)lying(s,f)
  if(f>=OVER[1]-4&&f<UP-2)boot(s,[TABLE[0]+1.6,TOP-.6],{wood:false})
  if(!people){
    if(f>=OVER[0]&&f<OVER[1]-4||f>=OVER[1]&&f<UP)boot(s,[TABLE[0]-6,TOP-.6],{wood:true,sewn:sewn(f)})
    return
  }
  shoemaker(s,n,f)
}
const sewn=f=>f<OVER[1]-4?[0,.5,1][SEW.slice(0,2).filter(t=>f>=t+7).length]:f>=SEW[2]+7?1:0

function shoemaker(s,n,f){
  const p={at:STOOL,sit:true,lean:1,dip:2,nod:1}
  let draw=()=>{},over=()=>{}
  const lap=(extra={},angle=0)=>{
    // Turned over about its own middle, so that it stays on the knee.
    const c=[LAP[0]+3.6,LAP[1]-3.6],q=[-3.6*cos(angle)-3.6*sin(angle),-3.6*sin(angle)+3.6*cos(angle)]
    boot(s,angle?[c[0]+q[0],c[1]+q[1]]:LAP,{wood:true,angle,...extra})
  }
  if(f<CUT[0]){
    // Down on the stool, and the knife is in the hand.
    const u=ease(1,4,f)
    if(f<4){p.sit=false;p.dip=4*u;p.at=[STOOL[0]+2*(1-u),STOOL[1]+1]}else p.dip=mix(0,2,ease(4,6,f))
    p.near=keyed(f,[[1,[-2,-13]],[4,[2,-14]],[CUT[0],[4.4,TOP-5.4]]]);p.far=keyed(f,[[1,[0,-14]],[4,[4,-14]],[CUT[0],[11,TOP-2]]])
    p.lean=mix(0,4,ease(3,7,f))
    if(f<5)moon(s,[TABLE[0]-6.4,TOP-4],-.1);else draw=near=>moon(s,near,.1)
  }else if(f<CUT[2]+7){
    // Pressed down and pushed away from the body in a rolling cut.
    const i=min(2,floor((f-CUT[0])/7)),k=(f-CUT[0])%7
    const go=[[4,13.6],[5.6,12.4],[4,13.8]][i],lift=[-1.2,-.3,0,-2.2][i]
    const u=k<5?1-(1-k/4)**1.6:1-(k-4)/3
    p.near=[mix(...go,clamp(u)),TOP-3.6+lift*.4-(k>=5?1.8:0)]
    p.far=[mix(...go,clamp(u))+(i===1?4:-5.5),TOP-1.8];p.far[0]=min(14,max(1,p.far[0]))
    p.lean=3+4*u;p.dip=2+(k<5?1.2:0);p.nod=2
    draw=near=>moon(s,near,k<5?mix(.38,-.32,u):.1)
  }else if(f<OVER[0]+8||f>=OVER[1]-5&&f<OVER[1]+6){
    // A last from the table to the knee, the leather over it, two tugs.
    const first=f<OVER[0]+8,a=first?CUT[2]+7:OVER[1]-5,b=first?OVER[0]:OVER[1],spot=[TABLE[0]+(first?2.4:1),TOP-(first?.8:2.4)]
    const u=ease(b-2,b+1,f),tug=max(0,sin(clamp((f-b-2)/2.6)*PI))+max(0,sin(clamp((f-b-(first?5:3.6))/2.6)*PI))
    p.near=keyed(f,[[a,[8,-14]],[b-2,[spot[0]-1,TOP-4.6]],[b+1,[LAP[0]+.6,LAP[1]-6]]]);p.far=keyed(f,[[a,[12,-14]],[b-2,[spot[0]+4,TOP-4]],[b+1,[LAP[0]+5.6,LAP[1]-5.4]]])
    if(f>=b+1){p.near[1]+=2.4*tug;p.far[1]+=2.4*tug;p.near[0]-=.4*tug;p.far[0]+=.6*tug}
    p.lean=mix(6,1.5,u)+1*tug;p.dip=2+.8*tug;p.nod=2
    if(!first&&f<b-2){
      // The first boot goes to the table before.
      const v=ease(a,b-3,f),spot1=[mix(LAP[0],TABLE[0]+1.6,v),mix(LAP[1],TOP-.6,v)-2*sin(PI*v)]
      if(f<OVER[1]-4)draw=()=>boot(s,spot1,{})
    }
    if(f>=b-2){
      const c=[mix(spot[0],LAP[0],u),mix(spot[1],LAP[1],u)-2*sin(PI*u)]
      draw=()=>f<b+2?lastOf(s,c):boot(s,c,{wood:true,sewn:0,soled:false,drawn:ease(b+1,b+5,f)})
    }
  }else if(f<SEW[2]+10){
    // Pierce, take both ends, arms wide apart until the thread bites.
    const start=SEW.filter(t=>t<=f).at(-1)??SEW[0],k=f-start,wide=f<SEW[0]?0:keyed(k,[[0,0],[2,0],[6,1,'out'],[7.4,1],[10,0]])
    const seam=[LAP[0]+2.7,LAP[1]-mix(2.2,5.2,[0,.6,.4][max(0,SEW.indexOf(start))])]
    p.near=[mix(seam[0]-2,-17,wide),mix(seam[1]-1.4,-18.6,wide)];p.far=[mix(seam[0]+2.6,7.6,wide),mix(seam[1]-1.6,-20,wide)]
    p.lean=mix(2,-.5,wide);p.dip=mix(2.6,1.4,wide);p.nod=mix(2,.5,wide)
    if(k<2&&f>=SEW[0])p.near=[seam[0]-3+k*.8,seam[1]-1.2]
    draw=()=>lap({sewn:max(sewn(f),0),soled:true})
    over=(near,far)=>{
      if(k<2)awl(s,near,seam)
      if(k>=2){const sag=4*(1-ease(5,7,k)+ease(7.5,10,k));thread(s,seam,near,sag);thread(s,seam,far,sag)}
    }
  }else if(f<NAIL[1]+3){
    // Sole up on the knee, small taps along the edge.
    const flip=ease(SEW[2]+10,NAIL[0]-4,f),next=NAIL.find(t=>t>f),k=f-(NAIL.filter(t=>t<=f).at(-1)??-99),beat=k>=0&&k<2?k:next?8-(next-f):min(3,k),v=tap(beat,1.15)
    const at=[LAP[0]+(f>=NAIL[1]-3?2.6:4.6),LAP[1]-7.2]
    p.far=[LAP[0]+7.4,LAP[1]-4.6];p.lean=1+v[3];p.dip=2+v[4]
    p.near=f<NAIL[0]-6?keyed(f,[[SEW[2]+10,[LAP[0]+1,-15]],[NAIL[0]-6,[TABLE[0]-6,TOP-1]]]):[at[0]-5+v[0],at[1]-1.5+v[1]]
    if(f<NAIL[0]-5)p.lean=4
    draw=near=>{lap({},mix(0,PI,flip)||.001);if(f>=NAIL[0]-6)hammer(s,near,v[2],{reach:5,butt:1.4,head:[1.5,1.2]})}
  }else{
    // Off the last. She takes both boots and gets up, turns and sets them side by side.
    const rise=ease(UP,UP+3,f),u=clamp((f-UP-3)/5),down=ease(SET-3,SET,f)
    const at=f<UP+1?STOOL:[mix(STOOL[0]+1,SHELF[0]+13,u),STOOL[1]+1+sin(PI*u)*2]
    p.at=at
    if(f>=UP+1){p.sit=false;p.dip=3*(1-rise);p.left=u>0;if(u>0&&u<1)p.walk=f-UP-2}
    const side=p.left?-1:1
    const place=f<UP?[mix(LAP[0],3,ease(NAIL[1]+3,UP,f)),LAP[1]-1]:[mix(at[0]+(side>0?5:-9.4),SHELF[0]-1,down),mix(at[1]-14,SHELF[1]-14.6,down)-2*sin(PI*down)]
    const second=f<UP-2?null:[place[0]+1.6,place[1]+.8]
    p.near=[place[0]+(side>0?1.4:5),place[1]-5.6];p.far=[place[0]+(side>0?4.4:2),place[1]-6.6]
    if(f<UP-1){p.far=keyed(f,[[NAIL[1]+3,[4,-14]],[UP-3,[TABLE[0]+2,TOP-6]],[UP,[place[0]+4.4,place[1]-6.6]]]);p.lean=4*sin(PI*ease(NAIL[1]+3,UP,f))}
    if(f>=SET){p.near=[at[0]-7+2*ease(SET,SET+3,f),at[1]-17+3*ease(SET,SET+3,f)];p.far=[at[0]-8,at[1]-18]}
    draw=()=>{if(f<SET){boot(s,place);if(second)boot(s,second)}}
  }
  person(s,n,16,f,p,(near,far)=>{draw(near,far);over(near,far)})
}

sheet('lasts',COUNT,(s,n,f)=>scene(s,n,f,true),(s,f)=>scene(s,0,f,false))
const heard=p=>(p-1)/(COUNT-2)
cues('lasts',COUNT,[...CUT.map(p=>['slice',heard(p+1)]),...SEW.map(p=>['stitch',heard(p+4)]),...NAIL.map(p=>['mallet',heard(p)])].sort((a,b)=>a[1]-b[1]))
