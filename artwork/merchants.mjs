import {appendFileSync} from 'node:fs'
import {at,sheet,shine,tau,round,sin,cos,mix,clamp} from './yard.mjs'
import {tint} from './pixels.mjs'
import {table} from './shopfloor.mjs'
import {joint,cask} from './trade-props.mjs'
import {woods,post,plank} from './timber-frame.mjs'
import {wrap,bound,noise,smooth,keys,walking,person,shade_,turned,rod,fall,jar,spot} from './gestures.mjs'

// The quartermaster and the trading house at nine pictures a second (owner,
// 2026-12-23). Whatever is moved is taken from somewhere, carried by a hand
// and laid down somewhere else.

// ---- Provisions ----------------------------------------------------------
// Two people fill one hamper: he brings meat and bread from the barrel, his
// mate ale jars and straw. Then the lid goes on and both pull the straps.
const PACK=224,FETCH=28,ITEMS=3,LID=94,STRAP=114,TUG=14,KNOT=170,LIFT=200
const CRATE=[0,-11],BARREL=[-34,4]
const wicker=[0x5a3a1e,0x8a5d2c,0xb98540,0xdcae62,0xf3d490],leather=[0x3f1d14,0x7a3622,0xa95532]

// x,y the middle of the foot. How full it is shows above the rim.
function hamper(s,[x,y],{fill=0,lid=0,straps=0,open=null}={}){
  s.fine(()=>{
    const X=round(2*x),Y=round(2*y),w=17,h=17
    if(fill>0&&lid<1){
      // Straw, the round of a loaf, the neck of a jar, a corner of meat.
      for(let i=-w+2;i<=w-2;i++){const up=round(2+fill*3.4+1.6*noise(i,3)-(i/w)**2*3);for(let j=0;j<=up;j++)s.dot(X+i,Y-h-j,j===up?0xfbe5a4:noise(i,j)<.35?0xcda152:0xe8c676)}
    }
    for(let i=-w;i<=w;i++)for(let j=0;j<=h;j++){
      const bow=1.4*Math.sin(Math.PI*j/h),e=w-1+bow
      if(Math.abs(i)>e)continue
      const edge=Math.abs(i)>e-1||j===0,rim=j>h-3
      const row=Math.floor(j/3),col=Math.floor((i+100+row%2*3)/3)
      s.dot(X+i,Y-j,edge?0x2f1c10:rim?wicker[j===h?4:2]:tint(wicker[i<-9?3:i<8?2:1],(col&1?-22:14)-(j%3===0?26:0)))
    }
    if(lid>=1){
      for(let i=-w-1;i<=w+1;i++)for(let j=0;j<=6;j++){
        const top=round(6-3.4*(i/w)**4)
        if(j>top)continue
        s.dot(X+i,Y-h-j,j===top||Math.abs(i)===w+1||j===0?0x2f1c10:tint(wicker[j>3?3:2],((i+100)>>1)+j&1?-16:12))
      }
    }
    for(const [k,u] of [[0,-9],[1,8]]){
      const long=straps
      if(long<=0)continue
      for(let j=0;j<round((h+5)*Math.min(1,long));j++){const v=Y-h-5+j;s.dot(X+u-1,v,leather[0]);s.dot(X+u,v,leather[2]);s.dot(X+u+1,v,leather[1]);s.dot(X+u+2,v,leather[0])}
      if(long>=1){s.rect(X+u-2,Y-11,6,5,0x2b2118);s.rect(X+u-1,Y-10,4,3,0xd9983a);s.rect(X+u,Y-9,2,1,0x7a3622);s.dot(X+u-1,Y-10,0xffefa4)}
    }
  })
}
function lidOnly(s,[x,y],angle){
  turned(s,[x,y],angle,[-18,-6,18,0],(u,v)=>-v>6-3.4*(u/17)**4?null:tint(wicker[v<-3?3:2],(Math.floor(u/2)+round(v))&1?-16:12),0x2f1c10)
}
function straw_(s,[x,y],much=1){
  s.fine(()=>{for(let i=0;i<26*much;i++){const a=noise(i,1)*tau,r=noise(i,2)*7,u=2*x+cos(a)*r,v=2*y+sin(a)*r*.6;s.line(u,v,u+4*(noise(i,3)-.5)*2,v+2*(noise(i,4)-.5)*2,[0xfbe5a4,0xe8c676,0xcda152][i%3])}})
}
function bread(s,[x,y]){
  s.fine(()=>{
    const X=round(2*x),Y=round(2*y)
    for(let j=-6;j<=5;j++)for(let i=-13;i<=13;i++){
      const d=(i/13)**2+(j/5.6)**2
      if(d>1)continue
      s.dot(X+i,Y+j,d>.82?0x4a2415:wrap(i+j,8)<2&&j<1?0xffe2a0:j<-2?0xf0a850:j<2?0xd9822f:0xa85a24)
    }
  })
}
// What each of them brings in his three rounds.
const things=[[p=>(s=>joint(s,p,4)),p=>(s=>bread(s,[p[0],p[1]-2.5])),p=>(s=>joint(s,p,4))],
  [p=>(s=>jar(s,p,0,{nation:s.nation,high:19,belly:7,neck:3,mouth:4,fill:0})),p=>(s=>straw_(s,[p[0],p[1]-3])),p=>(s=>jar(s,p,0,{nation:s.nation,high:19,belly:7,neck:3,mouth:4}))]]
const SHELF=[30,-6]
function side_(s,n){
  // The mate's stock: jars in a rack of straw on a low box.
  const p=woods(s.joinery??0)
  shade_(s,38,4,12,3)
  s.fine(()=>{for(const x of [58,88])post(s,p,x,9,13,5);plank(s,p,56,-4,94,-4,5,5)})
}
function store(s,n,f){
  at(s,...BARREL,()=>cask(s,2,false))
  side_(s,n)
  const gone=f<20?0:f<FETCH*2+20?1:2
  for(let i=0;i<3-gone;i++)jar(s,[33+i*6,-1.5],0,{nation:n,high:19,belly:7,neck:3,mouth:4})
  straw_(s,[43,4],1.4)
}
// One of them reaches down for a thing, brings it over and lets it sink in.
function fetching(s,n,f,right){
  const u=f-(right?14:0),k=bound(Math.floor(u/FETCH),0,2),c=u<0?0:Math.min(u-k*FETCH,FETCH)
  const d=right?1:-1,home=right?[27,2]:[-22,5],from=right?k===1?[43,2]:[33+(k?6:0),-2]:[BARREL[0]+1,-9]
  const x=home[0]+keys(c,[0,0],[5,right?3:-2],[8,right?3:-2],[14,0],[20,right?-4:3],[28,0])
  const goal=[CRATE[0]+d*(k===1?1:4),CRATE[1]-8.5],low=keys(c,[0,0],[6,1],[8,1],[13,0]),hold=c>=7&&c<20
  const carried=keys(c,[7,from],[13,[x-d*7,-14]],[17,[goal[0]+d*1.5,-24]],[20,goal,'fast'])
  const grip=c<7?[mix(x-d*6,from[0],smooth(c/6)),mix(-15,from[1]-5,smooth(c/6))]:c<20?[carried[0],carried[1]-5]:keys(c,[20,[goal[0],goal[1]-5]],[23,[goal[0],goal[1]-6]],[28,[x-d*6,-15]])
  const away=c<12,left=right?!away:away,draw=()=>{if(hold)things[right?1:0][k](carried)(s)}
  person(s,n,right?14:10,f,[x,home[1]],{near:[grip[0]+(left?1.6:-1.6),grip[1]],far:[grip[0]-(left?2.2:-2.2),grip[1]-1.4],left,
    lean:1.5+2.4*low+keys(c,[14,0],[18,1.4],[22,1],[28,0]),dip:1+3.6*low,nod:2,grips:hold?2:1,step:walking(c,[1,5],[9,14],[23,28])||c>=16&&c<20},draw)
}
const full=f=>f<20?0:Math.min(1,(1+Math.floor((f-20)/14))/6)
function packing(s,n,f){
  s.nation=n
  store(s,n,f)
  table(s,0,-10,17,13)
  const strapped=f<STRAP?0:f<KNOT?.62+.3*clamp((f-STRAP)/(KNOT-STRAP)):1
  if(!f)return hamper(s,CRATE)
  const lidOn=f>=LID+14
  if(f<LIFT+4)hamper(s,CRATE,{fill:full(f),lid:lidOn?1:0,straps:strapped})
  if(!lidOn&&f<LID+4)lidOnly(s,[-10,7],-.12)
  if(f<LID){
    fetching(s,n,f,true)
    fetching(s,n,f,false)
    return
  }
  if(f<STRAP){
    // The lid is lifted from the ground, over the straw, and pressed down.
    const u=f-LID,p=keys(u,[0,[-10,7]],[4,[-10,7]],[11,[-1,-26]],[14,[0,-19.4],'fast']),press=keys(u,[13,0],[15,1],[18,.2]),low=keys(u,[0,0],[4,1],[10,0])
    const x=keys(u,[0,-22],[14,-19])
    person(s,n,14,f,[24,2],{near:keys(u,[0,[18,-14]],[8,[17,-15]],[14,[7,-22]],[20,[8,-20]]),far:keys(u,[0,[19,-15]],[8,[16,-16]],[14,[3,-23]],[20,[4,-21]]),left:true,lean:2+1.4*press,dip:1+1.2*press,nod:2,grips:2,boots:[[4,0,0],[-4.5,0,0]]},()=>{})
    person(s,n,10,f,[x,5],{near:[p[0]-6,p[1]-1.5+(u<14?0:press)],far:[p[0]+1,p[1]-3+(u<14?0:press)],lean:2+2*low+press,dip:1+4.4*low+press,nod:2,grips:2},()=>{if(u>=4&&u<14)lidOnly(s,p,-.12*(1-u/14))})
    return
  }
  if(f<LIFT-6)return strapping(s,n,f)
  // The mate takes the hamper off the table with a straight back.
  const u=f-LIFT,grab=keys(u,[-6,0],[2,1]),up=keys(u,[4,0],[13,1,'slow']),x=keys(u,[4,22],[13,26]),at_=[mix(CRATE[0],x-12.5,up),mix(CRATE[1],-12,up)]
  const back=keys(u,[-6,0],[4,1])
  person(s,n,10,f,[-20-4*back,5],{near:[mix(-8,-19,back),mix(-19,-13,back)],far:[mix(-5,-17,back),mix(-20,-13,back)],lean:2-back,dip:1-back,nod:1,step:walking(u,[-6,4]),grips:back<1?2:0},()=>{})
  person(s,n,14,f,[x,mix(2,4,up)],{near:[mix(x-7,at_[0]+8.2,grab),mix(-17,at_[1]-3,grab)],far:[mix(x-9,at_[0]-5,grab),mix(-18,at_[1]-1.4,grab)],left:true,lean:2+1.4*grab-3.6*up,dip:1+2.6*grab*(1-up),nod:2-up,grips:2,step:up>0&&up<1},()=>{
    if(u>=4)hamper(s,at_,{fill:1,lid:1,straps:1})
  })
}
function strapping(s,n,f){
  // Left and right in turn: one holds against it, the other hauls.
  const c=wrap(f-STRAP,TUG*2),haul=k=>keys(wrap(c-k*TUG,TUG*2),[0,0],[3,.1],[9,1,'slow'],[11,1],[14,0]),tie=smooth((f-KNOT)/5)
  const mine=haul(0)*(1-tie),his=haul(1)*(1-tie),wrist=f>=KNOT?Math.floor(wrap(f-KNOT,9)):0,twist=tie*sin(tau*wrist/9)*1.8
  const grip=[[-9-6*mine+twist,mix(-24+4*mine,-17,tie)],[8+6*his-twist,mix(-24+4*his,-17,tie)]]
  s.fine(()=>{if(tie<.9){
    for(const [k,u] of [[0,-9],[1,8]]){const [x,y]=grip[k];s.line(u,2*CRATE[1]-22,2*x,2*y,leather[0]);s.line(u,2*CRATE[1]-21,2*x,2*y+1,leather[2])}
  }})
  person(s,n,14,f,[24+3*his,2],{near:[grip[1][0]+1,grip[1][1]],far:[grip[1][0]-1.6*(1+tie),grip[1][1]-1+tie],left:true,lean:2.4-5*his,dip:1+1.6*his+1.4*tie,nod:2-his,grips:2,boots:[[4+3*his,0,0],[-5+3*his,0,0]]},()=>{})
  person(s,n,10,f,[-22-3*mine,5],{near:[grip[0][0]-1,grip[0][1]],far:[grip[0][0]+1.6*(1+tie),grip[0][1]-1+tie],lean:2.4-5*mine,dip:1+1.6*mine+1.4*tie,nod:2-mine,grips:2,boots:[[4+3*mine,0,0],[-5+3*mine,0,0]]},()=>{})
}

// ---- The trading house ---------------------------------------------------
// Goods lie on the left pan of a beam balance, weights are set on the right
// one until both hang level. The game draws the goods of the real order: they
// stand on the ground beside her (SPOTS), she lifts one after the other onto
// the pan and puts it back, LOAD says where it is in each picture. Then the
// letter is written, sealed and rolled.
const DEAL=384,ROUND=136,WRITE=273,DIP=14,SEAL=329,ROLL=353
const POST=1,ARM=11.5,BEAM=-41,LEVEL=-17.5
const bronze=[0x4a2c16,0x8a5a22,0xc98d36,0xf0c25a,0xfff0ae]
const weigh=f=>f>=1&&f<WRITE?wrap(f-1,ROUND):-1
// How far the pan with the goods has risen, 0 to 3. The beam swings a little
// each time a weight is added or taken.
function rise(f){
  const c=weigh(f)
  if(c<0)return f<1?1.5:keys(f,[WRITE-1,0],[WRITE+8,1.5])
  // Empty pans hang level until the goods come to lie on one of them.
  let r=1.5*(1-keys(c,[LAID-1,0],[LAID+2,1])+keys(c,[TAKEN,0],[TAKEN+4,1]))
  for(let k=0;k<4;k++)r+=.75*keys(c,[14+k*14,0],[17+k*14,1])-.75*keys(c,[96+k*8,0],[99+k*8,1])
  const last=[LAID,14,28,42,56,96,104,112,120,TAKEN].filter(q=>q<=c).at(-1)
  return bound(r+(last?.55*sin((c-last)*.8)*Math.exp(-(c-last)/7):0),0,3.4)
}
const weights=f=>{const c=weigh(f);return c<0?0:[14,28,42,56].filter(q=>c>=q).length-[96,104,112,120].filter(q=>c>=q).length}
// Picked up, laid on the pan, taken off again and put down, in pictures of a round.
const PICKED=3,LAID=12,TAKEN=123,DOWN=132,HALF=8.5
const SPOTS=[[-46,9],[-49,-4],[-61,4]],loads=[]
// The middle of the good that is being weighed.
function load(f){
  const c=weigh(f),k=f<1+ROUND?0:1,ground=[SPOTS[k][0],SPOTS[k][1]-HALF],pan=[POST-ARM,LEVEL+1.5-rise(f)-HALF]
  if(c<0)return [SPOTS[1][0],SPOTS[1][1]-HALF]
  const held=[-37,-17],up=keys(c,[0,ground],[PICKED,ground],[PICKED+4,held],[LAID,pan,'slow']),off=keys(c,[TAKEN,pan],[TAKEN+5,held],[DOWN,ground,'slow'])
  return c<LAID?up:c<TAKEN?pan:off
}
function ingot(s,[x,y],w=3,h=4){
  s.fine(()=>{const X=round(2*x),Y=round(2*y);for(let j=0;j<=h;j++)for(let i=-w-(j<h/2?1:0);i<=w+(j<h/2?1:0);i++)s.dot(X+i,Y-j,j===0||j===h||Math.abs(i)===w+(j<h/2?1:0)?0x2b1a12:bronze[j>h-2?4:i<0?3:2])})
}
function balance(s,f){
  const lift=rise(f),left=LEVEL+1.5-lift,right=LEVEL-1.5+lift,tilt=(1.5-lift)*.9
  loads[f]=load(f)
  s.fine(()=>{
    for(let j=0;j<=58;j++)for(let i=-2;i<=2;i++)s.dot(2*POST+i,-24-j,Math.abs(i)===2?0x2b1a12:bronze[i===-1?4:i===0?3:1])
    for(let i=-11;i<=11;i++)for(let j=0;j<4;j++)if(Math.abs(i)<=11-(3-j))s.dot(2*POST+i,-21-3+j,j===0||j===3||Math.abs(i)>=10-(3-j)?0x2b1a12:bronze[i<0?3:2])
    s.ellipse(2*POST,2*BEAM-3,4,4,0x2b1a12);s.ellipse(2*POST,2*BEAM-3,3,3,bronze[3]);s.dot(2*POST-1,2*BEAM-4,bronze[4])
  })
  const a=[POST-ARM,BEAM+tilt],b=[POST+ARM,BEAM-tilt]
  s.fine(()=>{
    for(const [end,y] of [[a,left],[b,right]])for(const d of [-13,0,13]){const x=2*end[0],v=2*end[1]+2;s.line(x,v,x+d,2*y-1,d?0xb58a48:0x7d5a2c)}
  })
  rod(s,a,b,3,bronze)
  s.fine(()=>{for(const e of [a,b]){s.ellipse(2*e[0],2*e[1]+1,2,2,0x2b1a12);s.dot(2*e[0],2*e[1]+1,bronze[4])}
    for(const [x,y] of [[a[0],left],[b[0],right]])for(let i=-15;i<=15;i++){const h=round(4*Math.sqrt(Math.max(0,1-(i/15.5)**2)));for(let j=-1;j<=h;j++)s.dot(2*x+i,2*y+j,j===h||Math.abs(i)===15?0x2b1a12:j<=0?bronze[4]:bronze[i<-4?3:i<6?2:1])}
  })
  for(let i=0;i<weights(f);i++)ingot(s,[b[0]-4+i%3*4,right-.5-(i>2?2.4:0)])
}
const BOX=[17.5,-13]
function letter_(s,f){
  // Reed paper on the table. Lines appear as the pen passes.
  if(f>=ROLL+4)return
  s.fine(()=>{
    const X=-3,Y=-22
    for(let j=0;j<11;j++)for(let i=0;i<24;i++)s.dot(X+i-j*.4,Y+j,j===0||j===10||i===0||i===23?0x6b4a24:(i+j)%9===0?0xe2cb96:0xf6e6bd)
    const done=f<WRITE?0:clamp((f-WRITE)/(SEAL-WRITE))*4
    for(let k=0;k<4;k++)for(let i=0;i<17*clamp(done-k);i++)if(noise(i>>1,k)>.2)s.dot(X+3+i-k*.8,Y+2+k*2,0x3a2a3a)
    if(f>=SEAL+7){s.ellipse(X+17,Y+8,3,2,0x7d1a1a);s.ellipse(X+17,Y+7,2,1,0xe03c2c);s.dot(X+16,Y+6,0xffb09a)}
  })
}
function chest_(s,f){
  // An open box for the weights beside the balance.
  s.fine(()=>{
    const [X,Y]=[2*BOX[0],2*BOX[1]]
    for(let i=-9;i<=9;i++)for(let j=-3;j<=5;j++)s.dot(X+i,Y+j,j===-3||j===5||Math.abs(i)===9?0x2b1a12:j<1?0x4a2a1b:i<0?0xa86f3a:0x86552c)
  })
  for(let i=0;i<4-weights(f);i++)ingot(s,[BOX[0]-3+i%3*3,BOX[1]-(i>2?1.4:.2)],2,3)
}
function deal(s,n,f){
  table(s,-1,-9,21,12)
  balance(s,f)
  letter_(s,f)
  chest_(s,f)
  if(!f)return
  clerk(s,n,f)
  merchant(s,n,f)
}
// The merchant steadies the goods, then leans back and reads the beam.
function merchant(s,n,f){
  const c=weigh(f),pan=[POST-ARM,LEVEL+1.5-rise(f)]
  if(c>=0){
    const good=load(f),has=c<LAID+4?keys(c,[0,.4],[PICKED,1],[LAID,1],[LAID+4,0]):keys(c,[TAKEN-6,0],[TAKEN,1],[DOWN,1],[136,.4])
    if(c<LAID+4||c>TAKEN-6){
      // Down to the ground and round to the table with both hands under it.
      const side=c<LAID+4?keys(c,[PICKED,0],[LAID-1,1]):keys(c,[TAKEN,1],[DOWN-1,0]),low=clamp((good[1]+15)/14)*(1-side)*has,left=side<.45
      const x=mix(-30,-28.5,side),rest=left?[x-7,-14]:[x+7,-14]
      person(s,n,1,f,[x,3],{near:[mix(rest[0],good[0]+6,has),mix(rest[1],good[1]+HALF-2,has)],far:[mix(rest[0]+1,good[0]-5,has),mix(rest[1]-1,good[1]+HALF-3,has)],left,
        lean:1+2*low+1.6*side*has,dip:.6+4*low,nod:1.4+low,grips:has>.5?2:0,boots:[[-25-x,0,0],[-34-x,0,0]]},()=>{})
      return
    }
    const look=keys(c,[14,0],[20,1])*(1-keys(c,[112,0],[117,1]))
    // While the beam settles he counts along with a finger.
    const count=look*sin(tau*c/14),x=-29
    person(s,n,1,f,[x,3],{near:[x+7.5,-16+1.2*count],far:[x+6,-14.5],lean:1,dip:.6+.3*count*look,nod:mix(1.4,-1.2,look),grips:0,boots:[[-25-x,0,0],[-33-x,0,0]]},()=>{})
    return
  }
  // He dictates, then takes the sealed letter and rolls it up.
  const u=f-WRITE,talk=1-keys(f,[SEAL,0],[SEAL+6,1]),take=keys(f,[ROLL-6,0],[ROLL+3,1]),rolling=keys(f,[ROLL+8,0],[ROLL+20,1])
  const x=keys(f,[WRITE,-29],[ROLL-8,-29],[ROLL,-20,'even'],[ROLL+5,-20],[ROLL+14,-27,'even'])
  const wave=talk*(.5+.5*sin(tau*u/28)),hold=keys(f,[ROLL,[x+9,-14]],[ROLL+4,[1,-12]],[ROLL+13,[x+8,-17]])
  const near=f<ROLL-6?[x+7+4*wave,-15-6*wave]:[mix(x+7,hold[0]-2,take),mix(-15,hold[1],take)]
  person(s,n,1,f,[x,3],{near,far:f<ROLL-6?[x+6,-14]:[mix(x+6,hold[0]+2+2*(1-rolling),take),mix(-14,hold[1]-1,take)],lean:1+1.6*keys(f,[ROLL,0],[ROLL+4,1],[ROLL+12,0]),dip:.6,nod:1,grips:f>ROLL?2:0,step:walking(f,[ROLL-8,ROLL],[ROLL+5,ROLL+14])},()=>{
    if(f>=ROLL+4)scroll(s,hold,1-rolling)
  })
}
function scroll(s,[x,y],open){
  s.fine(()=>{
    const X=round(2*x),Y=round(2*y),h=round(mix(3,12,open))
    for(let j=0;j<=h;j++)for(let i=-8;i<=8;i++)s.dot(X+i,Y-4+j,j===0||j===h||Math.abs(i)===8?0x6b4a24:open>.3&&j%2===0&&Math.abs(i)<6&&noise(i>>1,j)>.2?0x3a2a3a:0xf6e6bd)
    for(let i=-9;i<=9;i++)for(let j=-6;j<=-3;j++)s.dot(X+i,Y+j,j===-6||j===-3||Math.abs(i)===9?0x6b4a24:0xffffe0)
    if(open<.05){s.rect(X-1,Y-6,3,6,0x7d1a1a);s.dot(X,Y-4,0xe03c2c)}
  })
}
// The clerk sets the weights, later he writes and seals.
function clerk(s,n,f){
  const c=weigh(f)
  if(c>=0){
    const pan=[POST+ARM,LEVEL-1.5+rise(f)],x=28
    // Fourteen pictures for every weight on, eight for every one off.
    const put=c<70,k=put?Math.floor(c/14):Math.floor((c-90)/8),b=put?wrap(c,14):c>=90&&c<122?wrap(c-90,8):-1
    const slot=[pan[0]-4+(put?k:3-k)%3*4,pan[1]-3-((put?k:3-k)>2?2.4:0)],home=[BOX[0]+2,BOX[1]-4]
    const hand=b<0||put&&k>3?keys(c,[56,slot],[62,[x-7,-14]],[86,[x-7,-14]],[90,home]):put?keys(b,[0,slot],[2,slot],[6,home],[8,home],[14,[POST+ARM-4+((k)%3)*4,slot[1]-1]]):keys(b,[0,home],[4,[slot[0],slot[1]]],[6,[slot[0],slot[1]-1.5]],[8,home])
    const first=c<14?keys(c,[0,[x-7,-14]],[6,home],[8,home],[14,[pan[0]-4,pan[1]-3]]):hand,carry=put?b>=7&&k<4||c>=7&&c<14:b>=5
    const h=c>=122?keys(c,[122,home],[129,[x-7,-14]]):first
    person(s,n,15,f,[x,1],{near:h,far:[x-8,-12.5],left:true,lean:2+.8*(h[0]<14?1:0),dip:1,nod:2,grips:1,boots:[[4,0,0],[-4.5,0,0]]},()=>{if(carry&&c<122)ingot(s,[h[0]-1,h[1]+3],2,3)})
    return
  }
  const u=f-WRITE,to=keys(f,[WRITE,0],[WRITE+8,1])*(1-keys(f,[ROLL-6,0],[ROLL+4,1])),x=mix(28,22,to)
  if(f<SEAL){
    // Two lines to a dip of ink.
    const c=wrap(u,DIP*2),row=clamp(u/(SEAL-WRITE))*4,line=wrap(row,1),nib=[mix(0,8.5,line)-.2*Math.floor(row),-10.2+Math.floor(row)]
    const ink=keys(c,[0,1],[4,0],[24,0],[28,1]),p=[mix(nib[0],15,ink)+(ink<.1?.5*sin(u*2.4):0),mix(nib[1],-14.5,ink)-2.4*Math.sin(Math.PI*ink)]
    const h=u<8?[mix(21,p[0]+4,smooth(u/8)),mix(-14,p[1]-3.4,smooth(u/8))]:[p[0]+4,p[1]-3.4]
    person(s,n,15,f,[x,2],{near:h,far:[x-9,-11.5],left:true,lean:2+1.6*to,dip:1+1.4*to,nod:2,grips:1,step:u<8},()=>rod(s,[h[0]+1.5,h[1]-3.6],[h[0]-4,h[1]+3.4],2,[0x6b4a24,0xa67a38,0xcda152,0xe8c676,0xfbe5a4]))
    return
  }
  const v=f-SEAL,press=keys(v,[0,0],[4,.2,'slow'],[7,1,'fast'],[14,1],[18,0]),off=keys(v,[16,0],[24,1])
  const t=[7,-10.5],h=[mix(mix(13,t[0]+2.5,press),x-7,off),mix(mix(-21,t[1]-5,press),-14,off)]
  person(s,n,15,f,[x,2],{near:h,far:[mix(x-9,h[0]+1.5,(1-off)*press),mix(-11.5,h[1]-1.5,(1-off)*press)],left:true,lean:2+1.8*press,dip:1+1.8*press,nod:2,grips:2,step:walking(f,[ROLL-6,ROLL+4])},()=>{
    if(v<20){rod(s,[h[0]-2,h[1]-2],[h[0]-2,h[1]+3],3);s.fine(()=>{s.rect(2*h[0]-7,2*h[1]+6,7,4,0x2b1a12);s.line(2*h[0]-6,2*h[1]+7,2*h[0]-2,2*h[1]+7,bronze[3])})}
  })
}

sheet('expeditions',PACK,packing,undefined,undefined,0)
sheet('weighing',DEAL,deal,undefined,undefined,0)
const at_=v=>'Vector2('+(round(v[0]*10)/10)+','+(round(v[1]*10)/10)+')'
appendFileSync('game/art/weighing_atlas.gd','\n# The goods of an order: where they stand and where the one being weighed is.\nconst ROUND := '+ROUND+'\nconst SPOTS := ['+SPOTS.map(v=>at_([v[0],v[1]-HALF])).join(',')+']\nconst LOAD := ['+loads.map(at_).join(',')+']\n')
