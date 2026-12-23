import {at,sheet,ink,tau,round,sin,cos,mix,clamp} from './yard.mjs'
import {tint} from './pixels.mjs'
import {woods,post,plank} from './timber-frame.mjs'
import {wrap,noise,smooth,keys,walking,person,shade_,turned,vessel,jar,rod,stream,shade,straw,woody,fall,steam} from './gestures.mjs'

// Sand, olives and oil. Every scene is one job for two people, at nine
// pictures a second (owner, 2026-12-23). What is repeated comes round after
// a fixed number of pictures, so that batches.gd may play it again.
const olives=[0x2e3a26,0x4c5f2c,0x76893a,0xa9b34c],grit=[0xb98246,0xd9a85c,0xf0cc84,0xfbe6b0]
const granite=[0x3b3840,0x5f5b62,0x858085,0xaba59f,0xcfc8b9]

function shadow(s,x,y,rx,ry,a=105){s.fine(()=>s.ellipse(2*x,2*y,2*rx,2*ry,0x211c33,a))}

// ---------------------------------------------------------------------------
// The oil press: a long beam held by two posts on the left. Woven mats full of
// crushed olives are stacked under it and a windlass hauls its other end down,
// as Cato and Pliny describe it. One worker hauls, the other leans on the beam.
const PRESS={count:272,pulls:104,beat:14,strokes:8}
const HELD=PRESS.pulls+PRESS.beat*PRESS.strokes
const POST=-37,STACK=-12,TIP=39,BED=-8,DRUM=[39,-9]
// When each of the four mats comes to lie on the stack.
const LAID=[24,44,54,74]
const strokes=f=>clamp((f-PRESS.pulls)/PRESS.beat/PRESS.strokes)*PRESS.strokes
// Down in the first six pictures of a stroke, a little back in the rest.
function hauled(f){
  const k=strokes(f),n=Math.floor(k),u=(k-n)*PRESS.beat
  return n+keys(u,[0,0],[6,1.12,'slow'],[14,1])
}
const settle=f=>1-Math.exp(-.75*hauled(f))
const end=f=>f>=HELD?mix(-15,-33,smooth((f-HELD-6)/14)):f<PRESS.pulls?-33+10*keys(f,[92,0],[97,1.06,'fast'],[99,.96],[101,1]):-23+8*settle(f)
const beamAt=(f,x)=>mix(-23,end(f),(x-POST)/(TIP-POST))

function mat(s,x,y,h){
  s.fine(()=>{
    const u=round(2*x),v=round(2*y),t=Math.max(3,round(2*h))
    s.ellipse(u,v,19,5,ink)
    for(let j=0;j<t;j++)s.ellipse(u,v-j,19,5,j===0?ink:olives[j%2])
    for(let i=-19;i<=19;i++){
      const d=round(5*Math.sqrt(1-(i/19.5)**2))
      for(let j=1;j<t;j++)s.dot(u+i,v+d-j,tint(shade(straw,i/19),((i>>1)+j)%2?-38:-8))
      s.dot(u+i,v+d,ink)
    }
    s.ellipse(u,v-t,18,4,straw[2]);s.ellipse(u,v-t,14,3,straw[1]);s.ellipse(u,v-t,10,2,olives[1])
    for(let i=0;i<9;i++)s.dot(u-9+round(noise(i,2)*18),v-t-1+round(noise(i,3)*2),olives[3])
  })
}
const thick=f=>f<92?2.4:f>HELD?thick(HELD):Math.max(1.4,(-BED-4.6-beamAt(f,STACK)+2*BED)/4)

function bed(s,f){
  shadow(s,STACK+1,4,15,4)
  s.fine(()=>{
    const x=2*STACK,y=2*BED
    for(let j=22;j>=0;j--)s.ellipse(x,y+j,27-(j>17?2:0),7,j===22?ink:granite[1])
    for(let i=-27;i<=27;i++){
      const d=round(7*Math.sqrt(1-(i/27.5)**2))
      for(let j=1;j<22;j++)s.dot(x+i,y+d+j,tint(shade(granite,i/27),noise(i>>1,j>>1)<.16?-20:noise(i,j)>.93?14:0))
      s.dot(x+i,y+d+22,ink)
    }
    s.ellipse(x,y,28,8,ink);s.ellipse(x,y,27,7,granite[4]);s.ellipse(x,y+1,23,5,granite[1]);s.ellipse(x,y+1,21,4,granite[3])
    // A lip lets the oil run out of the groove.
    s.poly([[x+22,y],[x+32,y+1],[x+31,y+5],[x+22,y+5]],granite[3],ink);s.line(x+23,y+2,x+31,y+3,granite[0])
  })
}
function frame(s,n){
  const p=woods(n)
  shadow(s,POST,2,9,3)
  s.fine(()=>{post(s,p,2*POST-11,1,72,8)})
}
function frontPost(s,n){
  const p=woods(n)
  s.fine(()=>{
    post(s,p,2*POST+1,6,74,9)
    plank(s,p,2*POST-14,-68,2*POST+13,-64,7,5)
  })
}
function beam(s,f){
  const a=[POST-6,beamAt(f,POST-6)],b=[TIP+4,beamAt(f,TIP+4)]
  // The wooden foot under the beam spreads its weight over the mats.
  rod(s,[STACK-7,beamAt(f,STACK-7)+2.9],[STACK+7,beamAt(f,STACK+7)+2.9],4,woody)
  rod(s,a,b,9,woody)
  s.fine(()=>{
    for(const x of [-28,6,26]){
      const u=2*x,v=round(2*beamAt(f,x))
      s.rect(u-2,v-6,5,12,ink);s.rect(u-1,v-5,3,10,0x8b7348);s.line(u-1,v-5,u-1,v+3,0xe8c676)
    }
  })
}
const angle=f=>-1.75+tau/4*hauled(f)
function windlass(s,n,f,part){
  const p=woods(n),[x,y]=DRUM
  if(part==='back'){
    shadow(s,x,4,10,3)
    s.fine(()=>{post(s,p,2*x-3,2*y+20,26,7)})
    // The rope from the beam winds round the drum.
    const slack=keys(f,[84,1],[100,0])+(f>=HELD?smooth((f-HELD)/8):0),top=beamAt(f,TIP)
    s.fine(()=>{
      for(let j=0;j<=1;j+=.01){
        const u=2*x-6-10*slack*sin(j*tau/2),v=mix(2*top+4,2*y,j)
        s.dot(u-1,v,ink);s.dot(u,v,(round(v)>>1)%2?0xd9bd84:0xa8824c);s.dot(u+1,v,0xe9d6a4);s.dot(u+2,v,ink)
      }
      s.rect(2*x-10,round(2*top)-6,8,12,ink);for(let j=0;j<3;j++)s.rect(2*x-9,round(2*top)-5+j*4,6,2,0xd9bd84)
    })
    return
  }
  s.stand(x,11,4)
  s.fine(()=>{
    const u=2*x,v=2*y
    s.ellipse(u,v,8,8,ink);s.ellipse(u,v,7,7,woody[2]);s.ellipse(u-1,v-1,5,5,woody[3])
    for(let i=-5;i<6;i+=3)s.line(u+i-1,v-6,u+i+1,v+6,0xd9bd84)
    post(s,p,u-4,24,32,8)
  })
  for(let i=0;i<4;i++){
    const a=angle(f)+i*tau/4
    rod(s,[x+3*cos(a),y+3*sin(a)],[x+10*cos(a),y+10*sin(a)],3,woody)
  }
  s.fine(()=>{s.ellipse(2*x,2*y,3,3,ink);s.ellipse(2*x,2*y,2,2,0x8a837a);s.dot(2*x-1,2*y-1,0xded8c4)})
}

const PILES={left:[-50,6],right:[27,6]}
function piles(s,f){
  // Two mats wait on each side until somebody takes them.
  const left=f>=HELD+99?2:f>=HELD+22?0:2-(f>=10)-(f>=40),right=2-(f>=30)-(f>=60)
  for(const [at,k] of [[PILES.left,left],[PILES.right,right]]){
    if(k)shadow(s,at[0],at[1]+1,11,3)
    for(let i=0;i<k;i++)mat(s,at[0],at[1]-2.4*i,2.4)
  }
}
// One mat: bend, lift with a straight back, two steps, lay it down, step back.
function bring(u,pile,home,lay,top){
  const side=Math.sign(lay-pile),x=keys(u,[0,home[0]],[9,home[0]],[14,home[1],'even'],[22,home[1]],[27,home[0],'even'])
  const hand=keys(u,[0,[x+side*-9,-12]],[5,[pile,PILES.left[1]-4]],[9,[x-side*8,-14]],[14,[x+side*9,-17]],[19,[lay,top]],[22,[lay-side*2,top]],[27,[x-side*7,-13]])
  return {x,hand,away:u<11||u>24.5,bend:keys(u,[0,.3],[5,1],[9,.1],[14,.1],[19,.5],[22,.4],[27,.2]),step:walking(u,[9,14],[22,27]),full:u>=5&&u<19}
}
function presser(s,n,f){
  const trips=[[5,0],[35,2]]
  const trip=trips.findLast(q=>f>=q[0]),u=trip?f-trip[0]:-1
  if(trip&&u<27||f<=5){
    const k=trip?trip[1]:0,m=bring(Math.max(0,u),PILES.left[0],[-39,-25],STACK,BED-2.4*k-1.5)
    const left=m.away
    person(s,n,9,f,[m.x,5],{near:[m.hand[0]+(left?-4:3),m.hand[1]],far:[m.hand[0]+(left?4:-4),m.hand[1]-1],left,step:m.step,lean:1+3*m.bend,dip:4*m.bend,nod:1+m.bend,grips:2},()=>{
      if(m.full)mat(s,m.hand[0],m.hand[1]+1,2.4)
    })
    return
  }
  // Straighten the stack, then lean on the beam with every pull of the winch.
  if(f>=HELD+22){
    // The pressed mats are light: all four go back to the pile at once.
    const v=f-HELD-22,x=keys(v,[7,-26],[13,-39,'even']),bend=keys(v,[0,.1],[3,.5],[7,.1],[13,.2],[18,1],[24,0])
    const foot=keys(v,[3,[STACK,BED+1]],[7,[-17,-14]],[13,[-48,-12],'even'],[18,[PILES.left[0],PILES.left[1]]])
    const reach=keys(v,[0,0],[3,1])*(1-keys(v,[18,0],[22,1])),y=foot[1]-3,side=x>foot[0]?-1:1
    person(s,n,9,f,[x,5],{near:[mix(x+side*5,foot[0]-side*6,reach),mix(-13,y,reach)],far:[mix(x+side*7,foot[0]+side*1,reach),mix(-13,y-1,reach)],left:v>7,step:walking(v,[7,13]),
      lean:1+3*bend,dip:4*bend,nod:1+bend,grips:2},()=>{for(let i=0;i<4;i++)mat(s,foot[0],foot[1]-1.4*i,1.4)})
    return
  }
  const come=keys(f,[62,-39],[68,-26,'even'])
  const x=come,top=BED-2.4*LAID.filter(k=>f>=k).length-1
  const pat=f>70&&f<90?Math.abs(sin((f-70)/10*tau)):0
  const c=wrap(f-PRESS.pulls,PRESS.beat),push=f>=PRESS.pulls&&f<HELD?keys(c,[0,.1],[5,1,'slow'],[8,.9],[14,.1]):0
  const on=keys(f,[90,0],[96,1])*(1-keys(f,[HELD+18,0],[HELD+22,1])),up=keys(f,[HELD+3,0],[HELD+6,1]),h=beamAt(f,-17)-3+6*up
  const rest=[mix(x+7,STACK-7,keys(f,[66,0],[70,1])),mix(-13,top+1,keys(f,[66,0],[70,1]))-1.5*pat]
  const near=[mix(rest[0],-15,on),mix(rest[1],h,on)],far=[mix(rest[0]+3,-19,on),mix(rest[1]-1,h-.5,on)]
  person(s,n,9,f,[x,5],{near,far,step:walking(f,[62,68]),lean:2+2*on+2.2*push,dip:.6*on+2*push,nod:1+push,grips:2},()=>{})
}

const JAR=[4,8]
function hauler(s,n,f,front){
  const lift=f-HELD
  if(f<19||lift>=6){
    // The jar goes under the lip of the bed, and at the end into both arms.
    const v=lift>=6?lift-6:0,x=lift>=6?keys(v,[0,51],[14,16,'even'],[24,16],[33,40,'even']):keys(f,[2,44],[11,16,'even'],[16,16],[19,16])
    const held=lift>=6?keys(v,[17,0],[23,1,'slow']):1-keys(f,[10,0],[16,1])
    const foot=[mix(JAR[0],x-8,held),mix(JAR[1],-7,held)],reach=lift>=6?keys(v,[10,0],[15,1]):1-keys(f,[16,0],[19,1])
    const grip=[mix(x-7,foot[0],reach),mix(-13,foot[1]-8,reach)],bend=lift>=6?keys(v,[10,0],[15,1],[18,1],[23,0]):keys(f,[10,0],[15,1],[19,.2])
    if(lift<17&&f>=19)vesselOfOil(s,f)
    person(s,n,15,f,[x,6],{near:[grip[0]+3,grip[1]+1],far:[grip[0]-2,grip[1]-1],left:lift<6||v<24,step:lift>=6?walking(v,[0,14],[24,33]):walking(f,[2,11]),
      lean:1+3*bend,dip:4*bend,nod:1+bend,grips:2},()=>{if(lift<6||v>=11)jar(s,foot,0,{nation:n,fill:lift>=6?1:0,what:0xc6b83a})})
    return
  }
  const trips=[[25,1],[55,3]],trip=trips.findLast(q=>f>=q[0]),u=trip?f-trip[0]:-1
  if(f<82){
    const m=bring(Math.max(0,u),PILES.right[0],[16,4],STACK+1,BED-2.4*(trip?trip[1]:1)-1.5),right=m.away
    const wait=u<0||u>=27
    person(s,n,15,f,[wait?16:m.x,5],{near:[m.hand[0]+(right?4:-3),m.hand[1]],far:[m.hand[0]+(right?-4:4),m.hand[1]-1],left:!right,step:m.step,lean:1+3*m.bend,dip:4*m.bend,nod:1+m.bend,grips:2},()=>{
      if(m.full&&!wait)mat(s,m.hand[0],m.hand[1]+1,2.4)
    })
    vesselOfOil(s,f)
    return
  }
  vesselOfOil(s,f)
  // Six pictures of hauling, a breath on the taut rope, a new grip above.
  const x=keys(f,[82,16],[94,53,'even']),c=wrap(f-PRESS.pulls,PRESS.beat),on=f>=PRESS.pulls&&f<HELD
  const spoke=on?-1.75+tau/4*keys(c,[0,0],[6,1.12,'slow'],[8,1.06]):-1.75
  const pull=on?keys(c,[0,0],[6,1],[8,.95],[13,0]):0,swap=on?keys(c,[8,0],[13,1]):0
  const at=r=>[DRUM[0]+r*cos(spoke),DRUM[1]+r*sin(spoke)],again=r=>[DRUM[0]+r*cos(-1.75),DRUM[1]+r*sin(-1.75)]
  const take=keys(f,[92,0],[100,1])*(1-keys(f,[HELD,0],[HELD+5,1])),lifted=2.5*sin(swap*tau/2)
  const hand=(r,idle)=>{const a=at(r),b=again(r);return [mix(idle[0],mix(a[0],b[0],swap),take),mix(idle[1],mix(a[1],b[1],swap)-lifted,take)]}
  person(s,n,15,f,[x,5],{near:hand(10.5,[x-(f<94?-6:6),-12]),far:hand(8,[x-(f<94?-7:7),-14]),left:f>=93,step:walking(f,[82,94]),
    lean:1+4*take*(1-pull)-1*pull,dip:.4+3.6*pull,nod:1-pull,grips:2},front)
}
function vesselOfOil(s,f){s.stand(...JAR,5);jar(s,JAR,0,{nation:s.joinery??0,fill:f>HELD-20?1:0,what:0xc6b83a})}

function pressing(s,n,f){
  s.joinery=n
  frame(s,n);bed(s,f)
  const count=f>=HELD+22?0:LAID.filter(k=>f>=k).length,h=thick(f)
  for(let i=0;i<(f?count:0);i++)mat(s,STACK,BED+1-h*i,h)
  windlass(s,n,f,'back')
  beam(s,f)
  frontPost(s,n)
  piles(s,f)
  if(!f){windlass(s,n,f,'all');return}
  // Oil wells out with every pull and thins while the grip changes.
  const c=wrap(f-PRESS.pulls,PRESS.beat)
  const run=f>=PRESS.pulls&&f<HELD+6?mix(keys(c,[0,.35],[5,1],[14,.35]),0,clamp((f-HELD)/6))*Math.min(1,(f-PRESS.pulls)/8):0
  const flow=()=>stream(s,c,[2*STACK+32,2*BED+3],[2*JAR[0],2*JAR[1]-22],{tone:[0x8f8a24,0xc6b83a,0xf4ec94],wide:3,push:1,period:7,power:run})
  if(run>.05)s.fine(()=>{for(let i=0;i<16;i++)s.dot(2*STACK-20+i*3,2*BED+4+round(2*Math.sqrt(1-((i-7)/9)**2)),i%3?0xc6b83a:0xf4ec94)})
  windlass(s,n,f,'all')
  presser(s,n,f)
  hauler(s,n,f,()=>{})
  flow()
}
sheet('oilpress',PRESS.count,pressing)

// ---------------------------------------------------------------------------
// The olives: a small old tree in front of the house. One worker waters it
// and then beats the branches with a long pole, the other spreads a cloth and
// gathers what falls into a basket, as on Greek vases.
const GROVE={count:240,beats:84,beat:12,blows:10}
const DONE_BEATING=GROVE.beats+GROVE.beat*GROVE.blows
const CROWN=[4,-41],TRUNK=[6,-1]
const leaves=[0x223326,0x35502f,0x54703f,0x7e9455,0xa9b77a,0xcdd6a0]
// The branch springs back after a blow and comes to rest before the next.
const sinceBlow=f=>f<GROVE.beats+6?99:Math.min(99,f<DONE_BEATING?wrap(f-GROVE.beats-6,GROVE.beat):f-DONE_BEATING+6)
const shiver=f=>{const u=sinceBlow(f);return u<12?sin(u*1.9)*Math.exp(-u*.38):0}
function trunk(s){
  s.fine(()=>{
    const bark=[0x2b221d,0x4b3c30,0x6d5a46,0x92795a,0xb59b74],[x,y]=[2*TRUNK[0],2*TRUNK[1]]
    for(let i=-15;i<=15;i++)for(let j=-3;j<=3;j++)if((i/15)**2+(j/3.5)**2<1&&noise(i,j)<.8)veil_(s,x+i,y+j)
    const limb=(a,b,c,d,w0,w1)=>{
      const n=Math.max(Math.abs(c-a),Math.abs(d-b))*2
      for(let k=0;k<=n;k++){
        const q=k/n,u=mix(a,c,q)+2.2*sin(q*5+a),v=mix(b,d,q),w=mix(w0,w1,q)
        for(let i=-round(w)-1;i<=round(w)+1;i++){
          const o=Math.abs(i)>w
          s.dot(u+i,v,o?bark[0]:tint(shade(bark,i/(w+.5)),noise(round(i+q*9),Math.floor(v/4))<.25?-16:0))
        }
      }
    }
    limb(x+1,y-34,x+22,y-62,4,2);limb(x-1,y-34,x-20,y-60,4,2);limb(x,y-36,x+2,y-72,3,2);limb(x,y+1,x+1,y-38,7,5)
    for(const d of [-1,1])s.line(x+d*7,y,x+d*12,y+2,bark[1])
  })
}
function veil_(s,x,y){s.dot(x,y,0x6f4d33)}
const TUFTS=Array.from({length:34},(_,i)=>{
  const a=noise(i,1)*tau,r=Math.sqrt(noise(i,2))
  return [cos(a)*r*33,sin(a)*r*17-(i%3),6+noise(i,3)*4]
}).sort((a,b)=>a[1]-b[1])
function crown(s,f,bare){
  const k=shiver(f)
  s.fine(()=>{
    const [x,y]=[2*CROWN[0],2*CROWN[1]],seen=new Set(),dots=[]
    for(const [i,[u,v,r]] of TUFTS.entries()){
      // The side that is struck gives most.
      const near=clamp(1-(u+30)/56),dx=round(3.4*k*near),dy=round(2.6*k*near)
      for(let j=-9;j<=9;j++)for(let e=-13;e<=13;e++){
        const d=(e/(r*1.25))**2+(j/(r*.78))**2,rough=noise(e+i*31,j+i*17)
        if(d>1-.32*rough)continue
        const px=x+round(u)+dx+e,py=y+round(v)+dy+j
        const lit=clamp(.62-.5*j/r-.28*e/(r*1.25)-v/60-.1),c=leaves[Math.max(1,Math.min(5,round(lit*4+rough*1.6)))]
        dots.push([px,py,c]);seen.add(px*4096+py)
      }
    }
    for(const [u,v] of dots)for(const [a,b] of [[1,0],[-1,0],[0,1],[0,-1]])if(!seen.has((u+a)*4096+v+b))s.dot(u+a,v+b,leaves[0])
    for(const [u,v,c] of dots)s.dot(u,v,c)
    // Thin pale leaves over the round tufts, and the olives between them.
    for(let i=0;i<120;i++){
      const [u,v,r]=TUFTS[i%TUFTS.length],near=clamp(1-(u+30)/56),a=noise(i,5)*tau
      const px=round(x+u+3.4*k*near+cos(a)*r*.8),py=round(y+v+2.6*k*near+sin(a)*r*.5)
      if(!seen.has(px*4096+py))continue
      s.line(px,py,px+(i%2?2:-2),py-1,leaves[3+i%3])
      if(i%4===0&&noise(i,8)>bare){s.dot(px,py+2,olives[0]);s.dot(px+1,py+2,olives[1]);s.dot(px,py+3,olives[0]);s.dot(px+1,py+3,olives[0])}
    }
  })
}
// The cloth lies on the ground, wrinkled, with a stitched edge.
const CLOTH=[-24,22]
function cloth(s,f,open,much){
  if(open<=.02)return
  s.fine(()=>{
    const linen=[0x7d6a4c,0xb7a47d,0xd8c9a2,0xeee3c4],left=round(mix(2*CLOTH[1]-8,2*CLOTH[0],open)),right=2*CLOTH[1]
    for(let j=0;j<=14;j++){
      const a=left-round(j*.7)+round(noise(j>>1,4)*2),b=right-round(j*.35)+round(noise(j>>1,9)*2)
      for(let i=a;i<=b;i++){
        const fold=sin(i*.23+j*.5)+sin(i*.11-j*.3),edge=j===0||j===14||i===a||i===b
        s.dot(i,6+j,edge?linen[0]:(j===1||j===13)&&i%4<2?0xa5532f:linen[fold>.9?3:fold<-.8?1:2])
      }
    }
    if(open<1){const x=left-4;for(let j=0;j<=14;j++)s.line(x-round(j*.7)-2,5+j,x-round(j*.7)+4,5+j,linen[j%5===0?1:3]);}
    for(let i=0;i<round(70*much);i++){
      const u=noise(i,21),v=noise(i,22),px=round(mix(left+6,right-7,u)-v*5),py=round(8+v*10)
      s.dot(px,py,olives[2]);s.dot(px+1,py,olives[1]);s.dot(px,py+1,olives[0]);s.dot(px+1,py+1,olives[0])
    }
  })
}
const FILL=[0x2e3a26,0x4c5f2c,0x5f7432,0x76893a,0xa9b34c]
const BASKET=[25,9]
function bin(s,at,fill){if(at[1]>4)s.stand(...at,6);vessel(s,at,0,{mouth:12,foot:9,high:13,wood:straw,bands:[],woven:true,what:FILL,fill})}

function beater(s,n,f){
  const jug0=keys(f,[1,1],[60,1]),walk=[[6,-44,'even'],[13,-25,'even'],[56,-25],[64,-41,'even']]
  if(f<72){
    const x=keys(f,...walk),pour=keys(f,[14,0],[22,1,'slow'],[46,1],[52,0]),down=keys(f,[63,0],[70,1])
    const back=f>56,side=back?-1:1
    const foot=[mix(x+side*8-2*pour,-51,down),mix(-6-7*pour,8,down)],lean=1.15*pour
    const g=[foot[0]+8*sin(lean)*.7,foot[1]-8*cos(lean)]
    if(f<64)pole(s,LYING[0],LYING[1])
    person(s,n,7,f,[x,5],{near:[g[0]-side*3,g[1]],far:[g[0]+side*2,g[1]-3+4*pour],left:back,step:walking(f,[6,13],[56,64]),
      lean:1+2*pour+3*down,dip:pour+4.5*down,nod:1+pour+down,grips:2},()=>{
      jar(s,foot,lean,{nation:n})
      if(pour>.85)stream(s,f,[2*foot[0]+21,2*foot[1]-6],[2,1],{push:1,period:8,wide:3})
    })
    return
  }
  if(f>=DONE_BEATING+4)return carryOff(s,n,f,f-DONE_BEATING-4)
  // Wind up slowly over the shoulder, strike, let the pole rest in the twigs.
  const x=keys(f,[72,-41],[82,-33,'even']),up=keys(f,[74,0],[83,1])
  const c=wrap(f-GROVE.beats,GROVE.beat),on=f>=GROVE.beats&&f<DONE_BEATING
  const swing=on?keys(c,[0,.18],[3,0,'slow'],[6,1,'fast'],[8,.86],[12,.18]):.18
  const grip=[[mix(-46,x+8,up),mix(4,-21+3*swing,up)],[mix(-42,x+12,up),mix(3,-26+4*swing,up)]]
  const turn=mix(-1.25,-.62,swing),tip=[grip[1][0]+24*cos(turn),grip[1][1]+24*sin(turn)],butt=[grip[0][0]-5*cos(turn),grip[0][1]-5*sin(turn)]
  const a=[mix(LYING[0][0],butt[0],up),mix(LYING[0][1],butt[1],up)],b=[mix(LYING[1][0],tip[0],up),mix(LYING[1][1],tip[1],up)]
  const boots=on?[[4.5,0,0],[-4,0,0]]:undefined
  person(s,n,7,f,[x,5],{near:grip[0],far:grip[1],lean:1+2.6*swing*up,dip:4*(1-up)+1.6*swing*up,nod:mix(1,-1.5,up),step:walking(f,[74,82]),boots,grips:2},()=>pole(s,a,b))
}
const LYING=[[-56,10],[-26,8]]
const pole=(s,a,b)=>rod(s,a,b,2.6,[0x3f2a1b,0x6b4a2c,0x94693c,0xbb8c52,0xddb67a])

function carryOff(s,n,f,u){
  // The pole goes to the ground, then the full basket up into both arms.
  const x=keys(u,[5,-33],[21,12,'even']),lay=keys(u,[0,0],[5,1]),bend=keys(u,[0,.3],[4,1],[6,.2],[21,.2],[25,1],[28,.9],[33,0])
  const lift=keys(u,[27,0],[33,1,'slow']),reach=keys(u,[20,0],[25,1]),foot=[mix(BASKET[0],x+9,lift),mix(BASKET[1],-9,lift)]
  const a=[mix(-31,LYING[0][0]+8,lay),mix(-14,10,lay)],b=[mix(-6,-22,lay),mix(-34,8,lay)]
  if(u>4)pole(s,a,b)
  person(s,n,7,f,[x,9],{near:[mix(x+6,foot[0]-4,reach),mix(-11,foot[1]-6,reach)],far:[mix(x+8,foot[0]+4,reach),mix(-12,foot[1]-6,reach)],step:walking(u,[5,21]),
    lean:1+3*bend,dip:4.5*bend,nod:1+bend,grips:2},()=>{if(u<=4)pole(s,a,b);if(u>=24)bin(s,foot,.95)})
}

function gatherer(s,n,f){
  // She unrolls the cloth walking backwards round its end, then kneels.
  const x=keys(f,[8,32],[20,14,'even'],[44,34,'even']),open=keys(f,[20,0],[44,1])
  if(f<20)roll(s,f,x)
  const kneel=keys(f,[50,0],[58,1]),away=keys(f,[DONE_BEATING+10,0],[DONE_BEATING+18,1])
  const c=wrap(f-GROVE.beats,24),on=f>=GROVE.beats+6&&f<DONE_BEATING+8
  const hand=on?keys(c,[0,[17,2]],[4,[14,5]],[7,[17,4]],[12,[25,-6]],[15,[25,-4]],[19,[21,-3]],[24,[17,2]]):[mix(x-9,22,kneel),mix(-12,-3,kneel)]
  const pull=f<50?[mix(x-9,x-8,1),mix(-11,-6,keys(f,[16,0],[22,1],[42,1],[48,0]))]:hand
  const near=f<50?pull:hand,far=f<50?[near[0]-3,near[1]-1]:on?[29,-3]:[mix(near[0]-3,29,kneel),mix(near[1]-1,-3,kneel)]
  const post=mix(x,37,kneel),k=kneel*(1-away),grab=on&&c>=5&&c<15
  person(s,n,4,f,[post+4*away,4],{near:mixed(near,[post-4,-12],away),far:mixed(far,[post-1,-13],away),left:true,step:walking(f,[8,20],[20,44]),
    lean:1+4*k+(on?1.2*sin(c/24*tau):0),dip:5*k+(f>18&&f<44?2:0),nod:1+k,grips:2},()=>{
    if(grab)s.fine(()=>{for(let i=0;i<5;i++)s.ellipse(2*near[0]-3+i*2,2*near[1]+2+i%2,1,1,olives[i%3])})
  })
  return open
}
const mixed=(a,b,u)=>[mix(a[0],b[0],u),mix(a[1],b[1],u)]
function roll(s,f,x){rod(s,[x-15,-8],[x-4,-9],8,[0x7d6a4c,0xb7a47d,0xd8c9a2,0xeee3c4,0xfbf5e0])}

function gathering(s,n,f){
  s.joinery=n
  const open=keys(f,[20,0],[44,1]),blows=clamp((f-GROVE.beats)/(DONE_BEATING-GROVE.beats))
  const much=f<GROVE.beats?0:Math.min(1,(f-GROVE.beats)/30)*(1-.9*smooth((f-DONE_BEATING)/14))
  // The earth round the trunk is dark where the water went.
  shade_(s,2,1,20,4,60)
  const wet=keys(f,[20,0],[44,1],[120,.5])
  if(wet>.05)shade_(s,-1,1,round(12*wet),3,90)
  trunk(s)
  crown(s,f,clamp(blows*.8))
  cloth(s,f,f?open:0,much)
  if(!f){{s.stand(-51,8,5);jar(s,[-51,8],0,{nation:n})};bin(s,BASKET,0);pole(s,...LYING);return}
  if(f>=70){s.stand(-51,8,5);jar(s,[-51,8],0,{nation:n})}
  if(f<DONE_BEATING+28)bin(s,BASKET,f<GROVE.beats?0:.25+.7*blows)
  gatherer(s,n,f)
  beater(s,n,f)
  // Every blow shakes olives and a few leaves loose.
  if(f>=GROVE.beats&&f<DONE_BEATING+12){
    const u=f-GROVE.beats,loose=b=>b>=5&&b<DONE_BEATING-GROVE.beats&&wrap(b-6,12)<3
    const from=(b,r)=>[-42+r(1)*56,-66+r(2)*22]
    for(const tone of [olives.slice(0,2),olives.slice(1,3)])
      fall(s,u,{count:34,period:12,from,to:(x,r)=>9+r(9)*9,spread:3,start:.4,gravity:.72,tone,when:loose,seed:tone[0]%7,tail:0,big:true})
    s.fine(()=>{for(let i=0;i<7;i++){
      const a=wrap(u-6-i*1.7,24),x=-34+noise(i,31)*52+4*sin(a*.7+i),y=-60+a*3.1
      if(u>6&&y<10)s.line(x,y,x+2,y+(sin(a+i)>0?1:-1),leaves[2+i%3])
    }})
  }
}
sheet('gathering',GROVE.count,gathering,null,false,14)

// ---------------------------------------------------------------------------
// Sand: one worker digs, the other rocks a round sieve that hangs from three
// poles. The sand runs into a basket, the stones stay behind.
const PIT={count:192,digs:6,beat:28,spades:5}
const DUG=PIT.digs+PIT.beat*PIT.spades
const APEX=[8,-51],PILE=[-22,5],TUB=[8,9]
const rock=f=>f<2||f>=DUG+12?0:sin((f-PIT.digs)*tau/14)*Math.min(1,f/8,(DUG+12-f)/10)
const hang=f=>[APEX[0]+5*rock(f),-19-1.1*(1-rock(f)**2)]
function tripod(s,front){
  if(!front){rod(s,[APEX[0]-1,APEX[1]-1],[22,-3],3);shade_(s,8,4,17,5,80);return}
  rod(s,[APEX[0]+1,APEX[1]-1],[-9,5],3);rod(s,[APEX[0]-1,APEX[1]-1],[27,6],3)
  s.fine(()=>{for(let i=0;i<4;i++)s.line(2*APEX[0]-4,2*APEX[1]+i*2,2*APEX[0]+4,2*APEX[1]+1+i*2,i%2?0x8b7348:0xe8c676)})
}
function sieve(s,f,part,load){
  const [x,y]=hang(f),q=rock(f)*.09
  const at=(a,b)=>[2*x+a*cos(q)-b*sin(q),2*y+b*cos(q)+a*sin(q)]
  s.fine(()=>{
    const cord=(a,b)=>{const [u,v]=at(a,b);s.line(2*APEX[0],2*APEX[1]+7,u,v,0x4b3a22);s.line(2*APEX[0]+1,2*APEX[1]+7,u+1,v,0xc9ab6e)}
    if(part==='back'){
      cord(4,-6)
      for(let j=-6;j<=6;j++)for(let i=-23;i<=23;i++){
        const d=(i/23)**2+(j/6)**2;if(d>1)continue
        const [u,v]=at(i,j)
        const heaped=load>.05&&(i/19)**2+((j-1)/4)**2<load
        s.dot(u,v,d>.8?woody[j<0?1:3]:heaped?grit[Math.floor(noise(i+Math.floor(4*rock(f)),j)*4)]:(i+j)%2?0x4a3c30:0x9c8a68)
      }
      return
    }
    for(let i=-23;i<=23;i++){
      const d=6*Math.sqrt(1-(i/23.5)**2)
      for(let j=0;j<7;j++){const [u,v]=at(i,d+j-1);s.dot(u,v,j===6||Math.abs(i)===23?ink:j===0?woody[4]:shade(woody,i/23))}
    }
    cord(-22,0);cord(22,0)
  })
}
function mound(s,left){
  s.fine(()=>{
    const [x,y]=[2*PILE[0],2*PILE[1]],w=30,h=round(13+9*left)
    for(let i=-w-4;i<=w+4;i++){
      const base=round(5*Math.sqrt(Math.max(0,1-(i/(w+4.5))**2))),k=Math.max(0,1-Math.abs(i+4)/w)
      const top=round(h*(k*k*(3-2*k)))+round(1.6*noise(i>>2,5))
      for(let j=-top;j<=base;j++)s.dot(x+i,y+j,tint(grit[Math.max(0,Math.min(3,round(2.4-i/14-(j+top)/11+noise(i,j)*1.2-.6)))],j===base?-40:0))
    }
  })
}
const SPADE=[0x3b3a42,0x6d6c76,0x9c9ba4,0xcfcdd0]
function spade(s,a,b,load){
  // a is the end of the handle, b the socket of the blade.
  const d=Math.hypot(b[0]-a[0],b[1]-a[1]),u=(b[0]-a[0])/d,v=(b[1]-a[1])/d
  rod(s,a,b,2.6);rod(s,[a[0]-v*2,a[1]+u*2],[a[0]+v*2,a[1]-u*2],2.4)
  turned(s,b,Math.atan2(v,u),[-2,-6,15,6],(x,y)=>x<0?Math.abs(y)<2?SPADE[1]:null:Math.abs(y)>5.5-Math.max(0,x-9)*.8?null:
    load>.05&&(((x-7)/8)**2+(y/5)**2)<load?grit[Math.floor(noise(round(x),round(y))*4)]:Math.abs(y)<1?SPADE[3]:SPADE[y<0?2:1],0x29262d)
  if(load>.3)s.fine(()=>{
    for(let i=0;i<14;i++){
      const [x,y]=[2*b[0]+u*7+(noise(i,1)-.5)*11,2*b[1]+v*7-3-noise(i,2)*5*load]
      s.dot(x,y,grit[1+i%3]);s.dot(x+1,y,grit[i%3])
    }
  })
}
function digger(s,n,f){
  if(f>=DUG)return haul(s,n,f,f-DUG)
  const k=f-PIT.digs,c=k<0?0:wrap(k,PIT.beat)
  // Thrust with the whole body, lift out of the knees, one step, turn it over
  // the sieve, step back.
  const hold=k<0?[[-41,-17],[-34,-7]]:[keys(c,[0,[-41,-17]],[3,[-40,-19]],[6,[-36,-10],'fast'],[9,[-37,-8]],[15,[-29,-19],'slow'],[18,[-23,-23]],[20,[-22,-25]],[24,[-32,-20]],[28,[-41,-17]]),
    keys(c,[0,[-34,-7]],[3,[-33,-9]],[6,[-29,-1],'fast'],[9,[-29,-3]],[15,[-20,-20],'slow'],[18,[-12,-25]],[20,[-12,-24]],[24,[-23,-14]],[28,[-34,-7]])]
  const x=k<0?-43:keys(c,[0,-43],[9,-41],[15,-34,'even'],[18,-27,'even'],[21,-27],[28,-43,'even'])
  const bend=k<0?.2:keys(c,[0,.2],[3,.1],[6,1,'fast'],[9,.9],[15,.15],[20,.1],[28,.2])
  const load=k<0?0:keys(c,[6,0],[9,.9],[18,.9],[20.5,0])
  const [a,b]=hold,near=[mix(a[0],b[0],.86),mix(a[1],b[1],.86)]
  const boots=k>=0&&c<=10?[[c>=3&&c<=9?6:3,c>=3&&c<=9?-1:0,0],[-3.5,0,0]]:undefined
  person(s,n,6,f,[x,5],{near:a,far:near,step:k>=0&&walking(c,[11,18],[21,28]),boots,lean:1+3.5*bend+(c>14&&c<22&&k>=0?1.5:0),dip:4*bend,nod:1+bend,grips:2},()=>spade(s,a,b,load))
  if(k>=0&&c>=17&&c<26)fall(s,c,{count:46,period:11,from:(t,r)=>[2*b[0]+12+r(1)*12,2*b[1]-3],to:2*hang(f)[1]-1,spread:3,push:.5,start:.1,gravity:.7,tone:grit,when:t=>t>=17.2&&t<20.5})
  if(k>=0&&c>=6&&c<13)fall(s,c,{count:10,period:8,from:[2*b[0]+8,2*b[1]],to:2*PILE[1],spread:12,start:.1,gravity:.6,tone:grit,when:t=>t>=6&&t<10})
}
function haul(s,n,f,u){
  // The spade stays in the heap. He takes the basket from the front.
  const x=keys(u,[4,-43],[17,-5,'even'],[27,-5],[33,-13,'even']),stick=keys(u,[0,0],[4,1,'fast'])
  const a=[mix(-41,-31,stick),mix(-17,-20,stick)],b=[mix(-34,-27,stick),mix(-7,-5,stick)]
  const reach=keys(u,[16,0],[20,1]),lift=keys(u,[21,0],[27,1,'slow']),bend=keys(u,[0,.2],[4,.5],[7,0],[16,.1],[20,1],[22,.9],[27,0])
  const foot=[mix(TUB[0],x+9,lift),mix(TUB[1],-8,lift)]
  spade(s,a,b,0)
  const free=[x+(u<4?mix(2,12,stick):7),-12]
  person(s,n,6,f,[x,keys(u,[4,5],[12,10,'even'])],{near:mixed(u<4?a:free,[foot[0]-4,foot[1]-5],reach),far:mixed(u<4?[a[0]+3,a[1]+4]:[free[0]+2,free[1]-1],[foot[0]+3,foot[1]-6],reach),
    step:walking(u,[4,17],[27,33]),lean:1+3*bend,dip:4.5*bend,nod:1+bend,grips:2},()=>{if(u>=17)tubOf(s,foot,1)})
}
const GRAIN=[0xb98246,0xd9a85c,0xe5bb6c,0xf0cc84,0xfbe6b0]
function tubOf(s,at,fill){vessel(s,at,0,{mouth:14,foot:10,high:14,wood:straw,bands:[],woven:true,what:GRAIN,fill})}
function shaker(s,n,f){
  // Both hands on the rim. The body goes with the swing of the sieve.
  const [x,y]=hang(f),r=rock(f),side=x+11.5
  person(s,n,10,f,[32,4],{near:[side+1,y+1.5+r],far:[side-3,y-1.5],left:true,lean:2.5-2.2*r,dip:1+.8*Math.abs(r),nod:1-.5*r,grips:2,
    boots:[[3.5,0,0],[-4,0,0]]},()=>{})
}
function digging(s,n,f){
  s.joinery=n
  const k=f-PIT.digs,c=k<0?0:wrap(k,PIT.beat),spades=Math.max(0,Math.floor(k/PIT.beat))
  // Each spadeful runs through within the round it was thrown in.
  const load=f>=DUG+6||!f?0:k<0?0:Math.max(keys(c,[18,0],[21,1],[28,.72]),spades?keys(c,[0,.72],[17,.05]):0)
  const last=f>=DUG?keys(f-DUG,[0,.72],[10,0]):0,heap=Math.max(f<DUG?load:0,last)
  const full=clamp((k-20)/(PIT.beat*PIT.spades-14))
  mound(s,1-.5*full)
  tripod(s,false)
  sieve(s,f,'back',heap)
  if(f<DUG+17)tubOf(s,TUB,f?full:0)
  sieve(s,f,'front',heap)
  if(heap>.05)fall(s,c+(f>=DUG?28:0),{count:190,period:14,from:(t,r)=>[2*hang(PIT.digs+t)[0]+(r(1)-.5)*30,2*hang(PIT.digs+t)[1]+8],to:2*TUB[1]-29,spread:2,start:.5,gravity:.6,tone:grit,when:(t)=>noise(Math.floor(wrap(t,14)),3)<.25+heap})
  if(heap>.3)steam(s,f,[2*TUB[0],2*TUB[1]-28],{count:4,period:14,high:12,wide:12,size:3,power:.3,tone:grit[3],wind:2})
  if(f)shaker(s,n,f)
  tripod(s,true)
  if(!f){spade(s,[-31,-20],[-27,-5],0);return}
  digger(s,n,f)
}
sheet('sifting',PIT.count,digging,null,false,8)
