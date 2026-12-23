import {sheet,cues} from './yard.mjs'
import {keyed,person,bar,shape,knob,stump,along,toward,mallet,hatchet,drawknife,ribbon,falling,chips,litter,shadow,noise,shade,swing,tap,
  timber,fresh,ironware,steelware,ease,mix,clamp,round,sin,cos,PI,abs,floor,min,max} from './handwork.mjs'

// The tool joiner makes everything of wood (owner, 2026-12-23): here a beetle.
// He splits a billet on the block and hews one half with the hatchet, shaves
// the haft astride a low bench with a notched stop (the bench of the Roman
// joiners; a shaving horse would be a thousand years too young), cuts the hole
// of the head with chisel and mallet, and rams the haft home on the block.
const COUNT=256
const SPLIT=[22,32],HEW=[48,58],PULL=[76,107],CUT=[144,152,160],RAM=[189,199,209],GO=226,SET=248
const BLOCK=[-24,1],TOP=-8,PILE=[-25,11],BENCH=[11,3],SEAT=-7.6,STOP=[24,-11.6],RACK=[43,0]
const HEWER=[-12,5],SITS=[5,4]
const SPARE=[31,SEAT-.2]

// ---- furniture ----
function block(s,axe){
  stump(s,BLOCK,TOP)
  if(axe)hatchet(s,[BLOCK[0]+7.4,TOP-6.2],PI*.82,{flip:true})
}
function pile(s,left){
  const [x,y]=PILE
  shadow(s,x,y,9,1.8)
  for(const [i,[a,b]] of [[0,0],[7.2,.3],[-7,.4],[3.4,-3.2],[-3.6,-3]].entries())if(i<left)log(s,[x+a,y-1.4+b])
}
// The end of a billet that lies towards the viewer.
function log(s,[x,y]){
  const a=2*x,b=2*y
  shape(s,[a-7,b-7,a+7,b+5],(u,v)=>{
    const d=Math.hypot(u-a,v-b)/4.6
    if(d<=1)return d>.82?0x6a4527:floor(d*4)%2?0xe0b270:0xc8925a
    const e=Math.hypot(u-a+2,v-b+2)/4.6
    return e<=1?shade([0x4a2d1e,0x74492c,0x96653f],.5-(v-b)*.08):null
  },0x2b1a14)
}
export function lowBench(s,[x,y],half,seat,stop){
  shadow(s,x,y+1,half+1,2.6)
  for(const [dx,dy,k] of [[-half+4,-1,-.14],[half-4,-1,.14]])bar(s,[x+dx+k*8,y+dy],-PI/2+k*-1,-seat+y-2,.9,timber)
  for(const [dx,dy,k] of [[-half+2,2.4,-.16],[half-6,2.4,.12]])bar(s,[x+dx+k*8,y+dy],-PI/2-k,-seat+y+1,1.1,timber)
  const x0=2*(x-half),x1=2*(x+half),t=round(2*seat)
  shape(s,[x0-5,t-5,x1,t+5],(a,b)=>{
    const d=t-b
    if(d>0)return a>=x0-d&&a<=x1-d&&d<=5?(d===5?timber[4]:d===3&&noise(a>>4,2)<.6?timber[2]:noise(a>>3,d)<.2?timber[2]:timber[3]):null
    return a>=x0&&a<=x1&&d>-5?(d===0?timber[4]:shade(timber.slice(1),.42+.3*(noise((a>>3)+d,1)-.5)+d*.03)):null
  },timber[0])
  if(stop){
    // A notched stop, wedged into the bench, holds the far end of the work.
    bar(s,[stop[0]+1,seat+.4],-PI/2,seat-stop[1]+2.4,1.5,timber)
    bar(s,[stop[0]-1.2,stop[1]+1.4],0,3.6,.7,timber)
  }
}
function rack(s,placed){
  const [x,y]=RACK
  shadow(s,x,y+1,9,2.2)
  for(const d of [-7.5,7.5])bar(s,[x+d,y+1],-PI/2,21,.95,timber)
  bar(s,[x-9,y-18.5],0,18,1.1,timber)
  bar(s,[x-8,y-4],0,16,.8,timber)
  if(placed)beetle(s,[x,y-6.8],-PI/2,1)
  for(const d of [-6.4,-2.2,2.2,6.4])knob(s,[x+d,y-18.4])
}

// ---- the work ----
// The haft from its butt, and the head somewhere on it (1 is home).
const HAFT=13.5
function haft(s,p,angle,{half=.8,length=HAFT}={}){
  bar(s,p,angle,length,u=>half*(1+.12*cos(u*.55)),fresh,{line:0x4a2a1b})
}
function beetle(s,p,angle,home,half=.8){
  haft(s,p,angle,{half})
  const c=along(p,angle,mix(7,HAFT-1.6,home))
  head(s,c,angle)
  if(home<1)return
  // The end of the haft shows above the head.
  bar(s,along(c,angle,2),angle,.8,.8,fresh,{line:0x4a2a1b})
}
const DARK=[0x34201a,0x633d25,0x855733,0xa87444,0xcf9d63]
function head(s,c,angle){
  bar(s,along(c,angle,0,-3.7),angle+PI/2,7.4,2.1,DARK,{line:0x2b1a14,paint:u=>abs(u-1)<.45||abs(u-6.4)<.45?ironware[3]:null})
}

// ---- what happens when ----
const last=(f,list)=>list.filter(t=>t<=f).at(-1)
const since=(f,list)=>{const t=last(f,list);return t===undefined?-99:f-t}
// Counts a stroke from contact to contact; before the first one it winds up.
function beat(f,list,period){
  const next=list.find(t=>t>f),k=since(f,list)
  return k>=0&&k<2||next===undefined?Math.min(k,2):period-(next-f)
}
const thin=f=>f<PULL[0]+23?1.55:f<PULL[1]+23?1.15:.8

function scene(s,n,f,people){
  rack(s,f>=SET)
  const axeRests=!f||f<13||f>=62
  litter(s,[-22,7],[13,4],30,f&&f<HEW[1]?max(1-.7*ease(1,30,f),f>=HEW[0]?.7:0):1,{seed:11,chips:true})
  litter(s,[8,9],[12,3.5],34,f&&f<PULL[1]+22?max(1-.75*ease(1,60,f),f>=PULL[0]+12?.55:0):1,{seed:6})
  lowBench(s,BENCH,20,SEAT,STOP)
  if(!f||f<RAM[0]-20)if(!people||f<CUT[0]-9||f>=CUT[2]+4)head(s,f>=CUT[0]?[21,SEAT-1.6]:SPARE,-PI/2)
  if(f<PULL[0]-5||f>=PULL[1]+26)bar(s,[14,SEAT-1],-.05,5,.7,steelware)
  block(s,axeRests)
  if(f>=SPLIT[1]+5)other(s,HALF,-PI/2-1.45)
  const front=()=>pile(s,f&&f<6?5:f&&f<GO?4:5)
  if(!f){front();return}
  if(!people){
    if(f<SPLIT[0]-9)void 0
    else if(f<63)billet(s,f)
    else if(f<RAM[0]-20)haft(s,[9.5,SEAT-4.2],0,{half:thin(f)})
    else if(f<SET)beetle(s,[BLOCK[0],TOP-.4],-PI/2,seated(f))
    front();return
  }
  if(f<65)splitting(s,n,f,front)
  else if(f<CUT[2]+7){front();shaving(s,n,f)}
  else ramming(s,n,f,front)
}
const seated=f=>[0,.35,.7,1][RAM.filter(t=>t<=f).length]

// The billet stands on the block: whole, cracked, and then one half of it.
function billet(s,f,lean=0){
  const p=[BLOCK[0],TOP-.2]
  const hewn=f>=HEW[1]?1.55:f>=HEW[0]?1.75:2
  if(f<SPLIT[1]){
    bar(s,p,-PI/2+lean,12,2.5,timber,{line:0x2b1a14,paint:(u,v)=>u>11.2?0xdaac6b:f>=SPLIT[0]&&abs(v)<.14&&u>6?0x2b1a14:null})
    return
  }
  const k=f-SPLIT[1],away=clamp(k/5)
  // One half stays with his hand, the other tips over and lies by the block.
  bar(s,[p[0]+1,p[1]],-PI/2+lean,12,hewn*.8,fresh,{line:0x2b1a14,paint:(u,v)=>v<-.55?0x7d5235:null})
  if(k<5)other(s,[mix(p[0]-1.5,HALF[0],away),mix(p[1],HALF[1],away*away)],-PI/2-1.45*ease(0,5,k))
}
const HALF=[-31,4.6]
const other=(s,p,angle)=>bar(s,p,angle,12,1.5,fresh,{line:0x2b1a14,paint:(u,v)=>v>.4?0x7d5235:null})

function splitting(s,n,f,front){
  const p={at:HEWER,left:true,boots:[[-4.5,.5,0],[5,-.5,0]],lean:2,dip:1,nod:1}
  const contact=[BLOCK[0]+(f>=HEW[0]-8?3:0),f<HEW[0]-9?TOP-12.4:TOP-5.5]
  let tool=()=>{},work=()=>billet(s,f)
  if(f<14){
    // Down for a billet from the pile and up with it on the block.
    const down=ease(1,4,f)-ease(5,9,f),b=f<5?[PILE[0]+4,PILE[1]-5]:keyed(f,[[5,[PILE[0]+4,PILE[1]-5]],[10,[BLOCK[0],TOP-6]]])
    p.lean=1+7*down;p.dip=5*down;p.near=f<5?keyed(f,[[1,[-18,-12]],[4,[b[0],b[1]]]]):[b[0]+2,b[1]+1]
    p.far=f<5?keyed(f,[[1,[-17,-13]],[4,[b[0]+3,b[1]-2]]]):[b[0]+2,b[1]-3]
    if(f<3)p.boots=undefined
    work=()=>{}
    const lying=1-ease(5,9,f)
    if(f>=5&&f<10)tool=()=>bar(s,along(b,-PI/2+1.3*lying,-6),-PI/2+1.3*lying,12,2.5,timber,{line:0x2b1a14,paint:u=>u>11.2?0xdaac6b:null})
    if(f>=10){work=()=>billet(s,f);p.near=keyed(f,[[10,[b[0]+2,b[1]+1]],[13,[BLOCK[0]+8,TOP-6]]]);p.far=[BLOCK[0]+2.5,TOP-9]}
  }else if(f<HEW[0]-9){
    const k=beat(f,SPLIT,10),v=swing(k,.85)
    const settle=since(f,SPLIT)>1&&f>SPLIT[1]?ease(SPLIT[1]+2,HEW[0]-9,f):0
    p.near=[contact[0]+8-v[0],contact[1]-1+v[1]];p.lean=1+v[3]*.7;p.dip=.5+v[4]*.8;p.nod=v[5]
    p.far=f<SPLIT[0]-3?[BLOCK[0]+2.5,TOP-9]:keyed(f,[[SPLIT[0]-3,[BLOCK[0]+2.5,TOP-9]],[SPLIT[0],[-15,-13]],[SPLIT[1]+3,[-15,-13]],[HEW[0]-10,[BLOCK[0]+2,TOP-11.5]]])
    if(settle){p.near=[mix(p.near[0],-15,settle),mix(p.near[1],-24,settle)]}
    tool=near=>hatchet(s,near,PI-(settle?mix(.06,-1,settle):v[2]),{flip:true})
    if(f>=SPLIT[0]){const at=since(f,SPLIT);front=((g)=>()=>{chips(s,at,[BLOCK[0],TOP-11],7,{seed:last(f,SPLIT),count:4,side:-1});g()})(front)}
  }else{
    // Short strokes down the side, the far hand holds the top.
    const done=f>=HEW[1]+3,k=beat(f,HEW,10),v=swing(k,.6)
    p.far=[BLOCK[0]+2,TOP-11.5];p.near=[contact[0]+8-v[0],contact[1]-1+v[1]];p.lean=2.5+v[3]*.6;p.dip=1.5+v[4]*.6
    if(done){
      p.near=keyed(f,[[HEW[1]+3,p.near],[HEW[1]+5,[BLOCK[0]+7.4,TOP-6]],[65,[-16,-14]]])
      p.far=keyed(f,[[HEW[1]+3,p.far],[65,[-16,-17]]]);p.lean=2;p.dip=1
      if(f>=62)work=()=>haft(s,[p.far[0]-5,p.far[1]+3],-.6,{half:1.55})
    }
    if(!done||f<62)tool=near=>hatchet(s,near,PI-(done?-.5:v[2]),{flip:true})
    if(f>=HEW[0]){const at=since(f,HEW);front=((g)=>()=>{chips(s,at,[BLOCK[0]+3,TOP-3],7,{seed:last(f,HEW),count:7});g()})(front)}
  }
  work()
  person(s,n,8,f,p,near=>tool(near))
  front()
}

function shaving(s,n,f){
  const piece=[9.5,SEAT-4.2],half=thin(f)
  const seat={at:SITS,sit:true,lean:1,dip:3,nod:1}
  if(f<PULL[0]-5){
    // Round to the bench with the split piece, and down astride.
    const u=clamp((f-65)/5),down=ease(69,71,f)
    const at=[mix(HEWER[0],SITS[0],u),mix(HEWER[1]+2,SITS[1],u)]
    const p=f<70?{at,walk:u<1?f-64:undefined,lean:1,dip:0,nod:1}:{...seat,dip:3*down}
    p.near=[at[0]+7,at[1]-16+3*down];p.far=[at[0]+9,at[1]-18+3*down]
    const hold=[mix(at[0]+2,piece[0],down),mix(at[1]-15,piece[1],down)]
    person(s,n,8,f,p,()=>haft(s,hold,mix(-.35,0,down),{half}));return
  }
  const pull=f<PULL[1]-7?0:1,start=PULL[pull],k=f-start
  if(f<PULL[1]+24&&!(f>=PULL[0]+24&&f<PULL[1])){
    const g=((k%12)+12)%12,ready=k<0
    const x=ready?keyed(k,[[-5,[14,SEAT-1.5,2,3]],[0,[21,piece[1]-1.4,8,4]]]):keyed(g,[[0,[21,piece[1]-1.4,8,4]],[1,[21,piece[1]-1,8,4.2]],[7,[10,piece[1]-1,1,2.5],'even'],[8,[9.4,piece[1]-3,0,2]],[12,[21,piece[1]-1.4,8,4]]])
    const p={...seat,near:[x[0]-1.4,x[1]+1.7],far:[x[0]+1.4,x[1]-3],lean:x[2],dip:x[3]}
    if(!ready&&g>7){p.near[1]-=1;p.far[1]-=1}
    haft(s,piece,0,{half})
    person(s,n,8,f,p,(near,far)=>drawknife(s,near,far))
    if(ready)return
    if(g>=1&&g<8)ribbon(s,[x[0]-1,x[1]+.4],(g-1)/6)
    if(g>=8)falling(s,g-7,[8.4,piece[1]-1.5],9,{seed:21,drift:-4,big:true,life:5})
    for(const [i,from,d] of [[0,2,17],[1,4,13],[2,6,10]])if(g>=from)falling(s,g-from+1,[d,piece[1]+1.4],9,{seed:i+13,drift:-4,big:i===1,life:12-from})
    return
  }
  if(f<PULL[1]){
    // The piece is turned end for end.
    const u=ease(PULL[0]+24,PULL[1]-1,f),c=[16,piece[1]-4*sin(PI*u)]
    const a=PI*u,w=max(.35,abs(cos(a)))
    const p={...seat,lean:4,dip:3,near:[c[0]-3.5*cos(a),c[1]+1.6],far:[c[0]+3.5*cos(a),c[1]-1.5]}
    person(s,n,8,f,p,()=>haft(s,[c[0]-HAFT/2*w,c[1]+1.5*sin(a)],-.2*sin(2*a),{half,length:HAFT*w}));return
  }
  // The head lies against the stop; its hole is cut with chisel and mallet.
  const c=[STOP[0]-5.4,SEAT-1.8],work=()=>{haft(s,[9.5,SEAT+4.2],.04,{half});head(s,c,0)}
  const g=beat(f,CUT,8),v=tap(g,1.3)
  const at=[c[0]+.4,c[1]-1.6-(f>=CUT[2]?0:.6)],top=[at[0]-1.4,at[1]-6]
  const p={...seat,lean:5+v[3]*.7,dip:3+v[4],near:[top[0]-6.6+v[0],top[1]-1+v[1]],far:[at[0]-.8,at[1]-3]}
  if(f<CUT[0]-7){
    const u=ease(PULL[1]+24,CUT[0]-8,f)
    p.near=keyed(f,[[PULL[1]+24,[9,-14]],[PULL[1]+28,[13,SEAT-1]],[CUT[0]-7,p.near]]);p.far=keyed(f,[[PULL[1]+24,[12,-15]],[PULL[1]+29,[22,SEAT-3]],[CUT[0]-7,p.far]]);p.lean=mix(1,5,u)
  }
  if(f>=CUT[2]+4){const u=ease(CUT[2]+4,CUT[2]+7,f);p.near=[mix(p.near[0],13,u),mix(p.near[1],SEAT-3,u)];p.far=[mix(p.far[0],19,u),mix(p.far[1],SEAT-4,u)]}
  const ready=f>=CUT[0]-8&&f<CUT[2]+4
  if(f<CUT[0]-9)haft(s,[9.5,SEAT+4.2],.04,{half});else work()
  person(s,n,8,f,p,(near)=>{
    if(!ready)return
    bar(s,along(at,toward(at,top),-.2),toward(at,top),6,u=>u<3?.4:.75,ironware,{paint:u=>u>3?timber[3]:null})
    mallet(s,near,v[2])
  })
  const age=since(f,CUT)
  if(age>=0&&age<8)chips(s,age,at,9,{seed:last(f,CUT),count:4,life:8})
}

function ramming(s,n,f,front){
  // Up from the bench, the haft in one hand and the head in the other, and
  // back to the block. Rammed down, the heavy head drives itself on.
  const a=CUT[2]+7,b=a+5,c=RAM[0]-9
  if(f<c){
    const up=ease(a,b,f),u=clamp((f-b)/(c-b)),at=[mix(SITS[0],HEWER[0],u),mix(SITS[1]+up,HEWER[1],u)]
    const p=f<b-1?{at:SITS,sit:true,lean:2-up,dip:3-3*up,nod:1}:{at,walk:u>0&&u<1?f-b:undefined,left:u>0,lean:1,dip:0,nod:1}
    const side=p.left?-1:1
    const butt=[at[0]+side*mix(6,8,up),at[1]-mix(9,12,up)]
    p.near=[butt[0],butt[1]-3];p.far=along(butt,-PI/2,8)
    person(s,n,8,f,p,()=>beetle(s,butt,-PI/2+side*.12,0));front();return
  }
  if(f<GO){
    const p={at:HEWER,left:true,boots:[[-4.5,.5,0],[5,-.5,0]]}
    const k=beat(f,RAM,10),looking=ease(RAM[2]+4,RAM[2]+9,f)
    // Lift, a breath at the top, and down in two pictures.
    const RISE=[0,0,.8,2.6,4.6,6,6.6,6.6,5,1.8]
    const h=f>=RAM[2]?RISE[Math.min(1,k)]:f<RAM[0]-6?mix(7,4.6,ease(c,RAM[0]-6,f)):RISE[((k%10)+10)%10]
    const down=1-h/6.6
    let butt=[BLOCK[0]+1,TOP-.3-h],angle=-PI/2
    if(looking>0){
      // He looks along the haft whether it is true, and turns it over.
      const swayed=.05*sin((f-RAM[2])*.6)
      butt=[mix(butt[0],HEWER[0]-5.5,looking),mix(butt[1],HEWER[1]-26.5,looking)]
      angle=mix(-PI/2,-PI+.06+swayed,looking)
    }
    p.lean=looking?mix(3,-.5,looking):1.5+2*down;p.dip=looking?mix(2,0,looking):.5+2*down;p.nod=looking?1-looking:1
    p.near=along(butt,angle,mix(6.5,4.5,looking));p.far=along(butt,angle,mix(3.5,9,looking))
    if(looking)p.far[1]+=1.4*looking
    person(s,n,8,f,p,()=>beetle(s,butt,angle,seated(f)));front()
    return
  }
  front()
  const from=[HEWER[0],HEWER[1]+3],to=[RACK[0]-10,RACK[1]+5],u=clamp((f-GO-1)/(SET-6-GO)),hang=ease(SET-5,SET,f)
  const at=[mix(from[0],to[0],u),mix(from[1],to[1],u)]
  const p={at,walk:u>0&&u<1?f-GO:undefined,lean:1+hang,dip:0,nod:0}
  const butt=[mix(at[0]+5,RACK[0],hang),mix(at[1]-12,RACK[1]-6.8,hang)-2.5*sin(PI*hang)],angle=mix(-1.15,-PI/2,hang)
  p.near=along(butt,angle,4.5);p.far=along(butt,angle,8.5)
  if(f>=SET){p.near=[RACK[0]-2,RACK[1]-9];p.far=[at[0]+5,at[1]-14];p.lean=1.5}
  person(s,n,8,f,p,()=>{if(f<SET)beetle(s,butt,angle,1)})
}

sheet('handles',COUNT,(s,n,f)=>scene(s,n,f,true),(s,f)=>scene(s,0,f,false))
const heard=p=>(p-1)/(COUNT-2)
cues('handles',COUNT,[...SPLIT.map(p=>['chop',heard(p)]),...HEW.map(p=>['chop',heard(p)]),...PULL.flatMap(p=>[['scrape',heard(p+1)],['scrape',heard(p+13)]]),
  ...CUT.map(p=>['mallet',heard(p)]),...RAM.map(p=>['planks',heard(p)])])
