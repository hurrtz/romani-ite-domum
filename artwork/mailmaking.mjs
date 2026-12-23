import {sheet,cues} from './yard.mjs'
import {person,bar,shape,along,stump,tongs,hammer,shadow,noise,shade,swing,BLOW,
  timber,ironware,steelware,brass,fine,ease,mix,clamp,round,sin,cos,PI,abs,floor,min,max,hypot} from './handwork.mjs'

// A mail shirt and its helmet (owner, 2026-12-23). The shirt hangs from the
// arms of a stand, where a strip of rings has its real weight and grows from
// the top: he takes rings from the box and closes them with the tongs in short
// squeezes, first at his chest, then at the belt, then on bent knees. The
// helmet is beaten round over an iron stake and goes on the head of the stand,
// which is the rack of this trade.
const COUNT=208
const HANG=11,CLOSE=[22,56,90],WEIGHED=123,BEAT=[146,156,168,178],GO=187,SET=194
const WORK=[-10,6],BOX=[-25,3],STAND=[3,1],ARMS=-23.5,STAKE=[37,2],FACE=-7.5,SMITH=[25,7],CROWN=-30.4
const HEMS=[-17.6,-14,-10,-5.6]
// Three places along the hem, one for each squeeze.
const REACH=[-4.4,0,4]

// ---- the mail ----
// Every ring row is two fine pixels high and moved by half a ring.
const ring=(x,y,lit)=>{
  const k=((x+(y>>1)%2*2)%4+4)%4,row=((y%2)+2)%2
  const u=lit+(row?-.16:.1)+(k===0?-.34:k===1?.12:0)
  return shade([0x33363f,0x565b66,0x7a818b,0xa2a9af,0xd2d6d4],u)
}
// `hem(t)` gives the lower end for a place from 0 (left) to 1 (right).
function shirt(s,[x,y],hem,sway=0){
  const top=2*y-3,X=2*x
  shape(s,[X-28,top,X+28,2*max(hem(0),hem(.5),hem(1))+4],(a,b)=>{
    const deep=(b-top)/2,q=a-X-sway*deep*.12,u=q/2
    const sleeve=abs(u)>7.6
    const wide=sleeve?11.4-deep*.06:7.6+deep*.05
    if(abs(u)>wide)return null
    if(abs(u)<2.6&&deep<1.6-.25*u*u*.6)return null
    const low=2*hem(clamp((u+7.6)/15.2))+(noise(q>>1,7)<.3?-1:0)
    // The sleeves end above the elbow.
    if(b>(sleeve?min(low,2*y+13-(noise(q>>1,3)<.3?1:0)):low))return null
    const fold=.13*sin(u*1.15+.6)+.07*sin(u*2.4)
    const edgeOf=sleeve&&abs(u)<8.2?-.22:0
    return ring(round(q),b,.6-.028*u+fold*clamp(deep/9)+edgeOf-(b>low-2?.16:0))
  },0x1f2028)
}
// A strip of it over both hands, before it hangs.
function strip(s,a,b){
  const x0=2*a[0]-3,x1=2*b[0]+3
  shape(s,[x0,min(a[1],b[1])*2-3,x1,max(a[1],b[1])*2+18],(px,py)=>{
    const t=(px-x0)/(x1-x0);if(t<0||t>1)return null
    const y=2*mix(a[1],b[1],t)+7*t*(1-t)*4*.5,low=y+9+2*sin(t*7)
    return py>=y&&py<=low?ring(px,py,.6-.2*t+.12*sin(t*9)):null
  },0x1f2028)
}
// Rows closed so far: a third of the breadth with each squeeze of the second
// round, so that the first round can be played again.
function hemAt(f){
  let i=0;while(i<3&&f>=CLOSE[i]+24)i++
  if(i===3)return ()=>HEMS[3]
  const k=f-CLOSE[i]-12,done=k<0?0:floor(k/4)+1
  return t=>floor(min(.999,t)*3)<done?HEMS[i+1]:HEMS[i]
}

// ---- the helmet ----
// Beaten iron first, bright with a brass brow band and cheek pieces later.
function helmet(s,[x,y],{turn=0,done=0,tilt=0,cheeks=false}={}){
  const X=2*x,Y=2*y,c=cos(tilt),d=sin(tilt)
  if(cheeks)for(const k of [-1,1])bar(s,[x+k*3.6,y+.4],PI/2-k*.12,4.4,u=>1.3-.12*u,brass)
  shape(s,[X-13,Y-14,X+13,Y+5],(a,b)=>{
    const u=((a-X)*c+(b-Y)*d)/10,v=((b-Y)*c-(a-X)*d)/11.5
    if(v>.02){
      // The neck guard turns with it.
      const w=1.02+.16*max(0,sin(turn+PI))
      return v<.2&&u<1.02+.16*max(0,sin(turn))&&u>-w?done>.6?brass[u<0?4:2]:shade(ironware,.55-.3*u):null
    }
    if(u*u+v*v>1)return null
    if(done>.6&&v>-.17)return shade(brass.slice(1),.72-.42*u)
    // A rib from brow to neck, and the marks of the hammer while it is rough.
    const rib=cos(turn)*.8,away=abs(u-rib*Math.sqrt(max(0,1-v*v)))
    const dent=(noise(floor((u+turn)*5),floor(v*6))-.5)*.34*(1-done)
    return shade(done>.3?steelware:ironware,.62-.34*u-.26*(v+.6)+dent+(away<.1?.24:away<.2?-.14:0))
  })
  if(cheeks||done>.9)bar(s,along([x,y],-PI/2+tilt,5.4),-PI/2+tilt,1.6,.6,brass)
}

// ---- furniture ----
function rings(s){
  const [x,y]=BOX
  shadow(s,x-3,y+1,13,2.4)
  // The spool of wire on its axle stands behind the stool.
  bar(s,[x-13,y],-PI/2,8,.8,timber)
  const X=2*(x-12),Y=2*(y-10)
  shape(s,[X-11,Y-11,X+11,Y+11],(a,b)=>{
    const r=hypot(a-X,b-Y)
    if(r>10.4)return null
    if(r<2.4)return timber[4]
    if(r<4)return timber[1]
    if(r>9)return timber[r>9.8?1:3]
    return shade(ironware,.45+.3*sin(r*3.1)+.25*(X-a+Y-b)/12)
  })
  bar(s,[x-16.6,y+1],-1.2,7,.7,timber);bar(s,[x-7.4,y+1],-PI+1.2,7,.7,timber)
  for(const d of [-5,5])bar(s,[x+d*.9,y+1],-PI/2,6,.9,timber)
  bar(s,[x-6.4,y-6],0,12.8,.9,timber)
  // The box, seen a little from above, full of rings.
  const L=2*(x-5),R=2*(x+5),T=2*(y-11.4),B=2*(y-7)
  shape(s,[L,T-3,R,B],(a,b)=>{
    if(a<L||a>R||b>B)return null
    if(b<T+3)return a<L+2||a>R-2||b<T-2?timber[3]:ring(a+(b*3),b,.5+.4*noise(a,b))
    return shade(timber.slice(1),b===T+3?.95:.45+.25*(noise(a>>3,b>>2)-.5))
  },timber[0])
}
function stand(s){
  const [x,y]=STAND
  shadow(s,x,y+1,9,2.4)
  for(const d of [-1,1])bar(s,[x,y-3],PI/2-d*1.05,7,.85,timber)
  bar(s,[x,y+1],-PI/2,y+1-CROWN,1.15,timber)
  bar(s,[x-12,ARMS],0,24,.95,timber)
  // A rounded head for the helmet.
  shape(s,[2*x-6,2*CROWN-5,2*x+6,2*CROWN+6],(a,b)=>{const u=(a-2*x)/5,v=(b-2*CROWN)/5.4;return u*u+v*v>1?null:shade(timber.slice(1),.62-.35*u-.25*v)},timber[0])
}
function stake(s,tool){
  stump(s,STAKE,FACE)
  const [x]=STAKE
  bar(s,[x,FACE],-PI/2,7,u=>u<1.2?1.6:1,ironware)
  shape(s,[2*x-7,2*FACE-20,2*x+7,2*FACE-10],(a,b)=>{const u=(a-2*x)/6.4,v=(b-2*FACE+12)/6;return u*u+v*v>1||v>.5?null:shade(ironware,.7-.4*u-.3*v)})
  if(tool)hammer(s,[x+3,FACE+1.4],-.05,{reach:6,butt:1})
}
const OVER=[STAKE[0],FACE-7.4],WEARS=[STAND[0],CROWN+1.6]

// ---- what happens when ----
const turnOf=f=>f<BEAT[1]+2?0:f<BEAT[2]-6?1.1*ease(BEAT[1]+2,BEAT[2]-6,f):1.1+.9*ease(BEAT[3]+2,BEAT[3]+6,f)
const BAND=BEAT[1]+8
const finish=f=>f<BEAT[1]?0:f<BAND?.45:f<BEAT[3]?.7:1

function scene(s,n,f,people){
  rings(s)
  stand(s)
  stake(s,!f||f<BEAT[0]-11||f>=BEAT[3]+5)
  // The brow band waits on the stump until it is wanted.
  if(!f||f<BAND-3)bar(s,[STAKE[0]-5,FACE+1.2],0,6.4,.7,brass)
  if(!f)return
  const sway=f>=HANG&&f<HANG+9?1.4*sin((f-HANG)*1.3)*(1-(f-HANG)/9):f>=CLOSE[2]+24&&f<WEIGHED+3?1.2*sin((f-CLOSE[2]-24)*1.05)*(1-(f-CLOSE[2]-24)/12):0
  if(f>=HANG)shirt(s,[STAND[0],ARMS],hemAt(f),sway)
  if(f<BEAT[3]+7)helmet(s,OVER,{turn:turnOf(f),done:finish(f),cheeks:f>=BEAT[3]+6})
  if(f>=SET)helmet(s,WEARS,{turn:2,done:1,cheeks:true})
  if(people)smith(s,n,f)
  else if(f>=BEAT[3]+7&&f<SET)helmet(s,OVER,{turn:2,done:1,cheeks:true})
}

function smith(s,n,f){
  if(f<WEIGHED)return mail(s,n,f)
  const a=WEIGHED
  if(f<BEAT[0]-9){
    // Over to the stake, the hammer comes from the block.
    const u=clamp((f-a)/(BEAT[0]-11-a)),at=[mix(WORK[0],SMITH[0],u),mix(WORK[1],SMITH[1],u)+1.5*sin(PI*u)]
    const p={at,lean:.5,near:[at[0]+5,at[1]-13],far:[at[0]+6,at[1]-15]}
    if(u>0&&u<1)p.walk=f-a;else if(u>=1){p.near=[STAKE[0]-1,FACE-1];p.lean=3;p.dip=1}
    person(s,n,10,f,p);return
  }
  if(f<BEAT[3]+4){
    // The far hand keeps the helmet on the stake and turns it for new blows.
    const next=BEAT.find(t=>t>f),k=f-(BEAT.filter(t=>t<=f).at(-1)??-99)
    const gap=next&&next-f>BLOW,beat=gap?min(k,3):k>=0&&k<2?k:next?BLOW-(next-f):min(k,3),v=swing(beat,.72)
    const hit=[OVER[0]-1.4,OVER[1]-6]
    const p={at:SMITH,boots:[[-5,.6,0],[4.6,-.4,0]],lean:1.5+v[3]*.7,dip:.5+v[4]*.7,nod:v[5]}
    p.near=[hit[0]-8+v[0],hit[1]-.6+v[1]];p.far=[OVER[0]-4.6+1.6*sin(turnOf(f)*3),OVER[1]+.4]
    if(f>BEAT[1]+1&&f<BAND+2){
      // Down for the band and up around the brow with it.
      const g=ease(BEAT[1]+1,BAND-3,f)-ease(BAND-3,BAND,f);p.far=[mix(p.far[0],STAKE[0]-2,g),mix(p.far[1],FACE+.4,g)];p.lean+=1.5*g;p.dip+=g
    }
    person(s,n,10,f,p,(near,far)=>{if(f>=BAND-3&&f<BAND)bar(s,[far[0]-3,far[1]],0,6.4,.7,brass);hammer(s,near,v[2])});return
  }
  // The hammer lies down, the helmet comes off the stake with both hands.
  const lift=ease(BEAT[3]+6,GO,f),u=clamp((f-GO)/4),to=[STAND[0]+12,STAND[1]+6]
  const at=[mix(SMITH[0],to[0],u),mix(SMITH[1],to[1],u)],up=ease(GO+2,SET-1,f),set=ease(SET-1,SET,f),left=f>=GO
  const p={at,left,boots:f<GO?[[-5,.6,0],[4.6,-.4,0]]:undefined,lean:mix(3,0,lift)+(left?2*up:0),dip:1-lift,nod:mix(1,-.6*up,lift)}
  if(u>0&&u<1)p.walk=f-GO
  const c=f<GO?[mix(OVER[0],SMITH[0]+7,lift),mix(OVER[1],SMITH[1]-17,lift)-2.5*sin(PI*lift)]
    :[mix(at[0]-6.5,WEARS[0],up),mix(at[1]-17,WEARS[1]-1.4*(1-set),up)]
  p.near=[c[0]+(left?4.2:-4),c[1]+.4];p.far=[c[0]+(left?-1:4),c[1]-.4]
  if(f<BEAT[3]+7){const v=ease(BEAT[3]+4,BEAT[3]+7,f);p.near=[mix(OVER[0]-8,c[0]-4,v),mix(FACE-1,c[1]+.4,v)]}
  if(f>SET){
    // One hand smooths the mail once more.
    const v=ease(SET,SET+3,f);p.near=[mix(c[0]+4.2,STAND[0]+6,v),mix(c[1]+.4,-14+1.5*sin((f-SET)*.8),v)];p.far=[mix(c[0]-1,STAND[0]+5,v),mix(c[1],-20,v)];p.lean=2;p.nod=0
  }
  person(s,n,10,f,p,()=>{if(f>=BEAT[3]+7&&f<SET)helmet(s,c,{turn:2,done:1,cheeks:true})})
}

// The three rounds at the shirt, each with a grip into the box before it.
function mail(s,n,f){
  if(f<HANG+2){
    // The first strip comes out of the box and over the arms of the stand.
    const left=f<6,down=ease(1,3,f)-ease(3,6,f),over=ease(6,HANG,f)
    const p={at:WORK,left,lean:left?3+3*down:3*over,dip:left?1.5*down:0,nod:left?1.4:mix(.5,-.3,over)}
    const c=left?[BOX[0]+3+4*ease(3,6,f),mix(BOX[1]-12,-17,ease(3,6,f))]:[mix(-4,STAND[0]-1,over),mix(-16,ARMS-.8,over)]
    p.near=[c[0]-(left?-3:4),c[1]+(left?.6:.8)];p.far=[c[0]+(left?-3:4),c[1]-.4]
    if(f===1){p.near=[-16,-10];p.far=[-18,-11]}
    person(s,n,10,f,p,(near,far)=>{if(f>=3&&f<HANG)left?strip(s,far,near):strip(s,near,far)});return
  }
  const i=f<CLOSE[1]-10?0:f<CLOSE[2]-10?1:2,start=CLOSE[i],k=f-start
  if(k>=24&&i===2){
    // Weighed with the flat hand: the whole shirt swings and rattles.
    const g=k-24,p={at:WORK,lean:3-2*ease(0,4,g),dip:mix(5,0,ease(0,5,g)),nod:1-ease(0,5,g),near:[STAND[0]-6+1.6*sin(g*1.05)*(1-g/12),-15],far:[STAND[0]-3,-20]}
    p.near[1]=mix(HEMS[3]+1,-15,ease(0,4,g));p.far[1]=mix(HEMS[3]-3,-20,ease(0,4,g))
    person(s,n,10,f,p);return
  }
  // The body follows the hem: upright, bent, then with bent knees.
  const [lean,dip]=[[1.5,0],[4,1.5],[4.5,5]][i],y=HEMS[i]
  if(k<0||k>=24){
    // Rings from the box: he turns, dips into them and comes back.
    const g=k<0?k+(i?10:9):0,left=g>=1&&g<6,dig=ease(1,3,g)-ease(4,6,g),back=ease(6,9,g)
    const p={at:WORK,left,lean:left?2+4*dig:lean*back,dip:left?1.5*dig:dip*back,nod:1}
    p.near=left?[mix(-15,BOX[0]+4,dig),mix(-14,BOX[1]-11,dig)]:[mix(-4,STAND[0]+REACH[0]-5,back),mix(-15,y+1.4,back)]
    p.far=left?[mix(-16,BOX[0]+1,dig),mix(-14,BOX[1]-12,dig)]:[mix(-3,STAND[0]+REACH[0]+2,back),mix(-16,y+.6,back)]
    person(s,n,10,f,p,near=>tongs(s,near,left?[near[0]-5,near[1]+3]:[near[0]+5,near[1]-1],.3));return
  }
  // A squeeze in four pictures: set on, close, hold, off to the next ring.
  const g=k%12,j=floor(g/4),q=g%4,next=REACH[(j+1)%3]
  const x=STAND[0]+(q<3?REACH[j]:mix(REACH[j],next,.55)),press=[0,1,1,.2][q]
  const tip=[x,y+(q===3?1.6:.6)]
  const p={at:WORK,boots:[[-4.6,.6,0],[4.6,-.4,0]],lean:lean+.35*(x-STAND[0]+4)+.4*press,dip:dip+.4*press,nod:1.4-.4*i}
  p.near=[x-5.4,y+2-.5*press];p.far=[x+2.4,y+1-.6*press]
  person(s,n,10,f,p,near=>{
    tongs(s,near,tip,[1,.1,0,.8][q])
    // The ring shines for a moment when it closes.
    if(q===1)s.fine(()=>{s.dot(2*tip[0],2*tip[1]-1,0xfff6d8);s.dot(2*tip[0]+1,2*tip[1]-1,0xf2f0e2);s.dot(2*tip[0],2*tip[1]-2,0xf2f0e2)})
  })
}

sheet('ringmail',COUNT,(s,n,f)=>scene(s,n,f,true),(s,f)=>scene(s,0,f,false))
const heard=p=>(p-1)/(COUNT-2)
cues('ringmail',COUNT,[...CLOSE.flatMap(p=>[['coins',heard(p+1)],['coins',heard(p+13)]]),['anvil',heard(BEAT[0])],['anvil',heard(BEAT[1])],['hammer',heard(BEAT[2])],['hammer',heard(BEAT[3])]])
