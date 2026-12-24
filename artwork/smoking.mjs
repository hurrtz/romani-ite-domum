import {at,sheet,ink,iron,steel,silver,wood,shine,tau,round,sin,cos,mix,clamp} from './yard.mjs'
import {tint} from './pixels.mjs'
import {bench} from './workyard.mjs'
import {plank,woods} from './timber-frame.mjs'
import {wrap,bound,noise,smooth,keys,walking,person,shade_,rod,billet,flames,steam,fall,stream,jar} from './gestures.mjs'

// Food for the road, at nine pictures a second (owner, 2026-12-23): she feeds
// the fire, turns the joint on its crank, bastes it, cuts from the roast onto
// a board and wraps three parcels of bread and meat. The spit stays on its
// forks all the time, nobody carries it about by one end any more.
// Those who know stockfish do the same with a cod (fish).
let fish=false
const COUNT=256,FIRE=2,TURN=36,ROUND=28,BASTE=TURN+ROUND*2,AGAIN=BASTE+32,SLICE=AGAIN+ROUND+6,CUT=14
const LAY=SLICE+CUT*2,WRAP=LAY+24,FOLD=10,LIFT=WRAP+FOLD*3
const spit=-26,axis=-19,CRANK=[-6,axis],JUG=[9,-11]

const heat=f=>!f?0:keys(f,[FIRE+10,.25],[FIRE+18,.65],[FIRE+24,.65],[FIRE+32,1],[SLICE,1],[LAY,.5],[LIFT,.3])
function hearth(s,f,burning){
  shade_(s,spit,0,22,4)
  at(s,spit,0,()=>s.fine(()=>{
    for(const row of [0,1])for(let i=0;i<5;i++){
      const x=-35+14*i-(row?3:0),y=-8*row
      s.rect(x,y-7,15,8,ink);s.rect(x+1,y-6,13,6,noise(i,row)<.4?0x4b4650:iron)
      s.line(x+2,y-6,x+12,y-6,steel);s.line(x+2,y-5,x+2,y-3,silver)
      for(let j=0;j<4;j++)s.dot(x+3+round(noise(i,j)*9),y-1-j%3,0x37333c)
    }
    s.poly([[-37,-15],[-27,-20],[32,-20],[36,-15]],0x37333c,ink)
    for(let i=0;i<20;i++){const x=i*3-29,y=-15-i%4;s.ellipse(x,y,3,2,i%3?0x2b2228:0x57453f)}
  }))
  if(burning>0)flames(s,f,[2*spit,-17],27,11,burning,{period:14,seed:7,sparks:4})
  at(s,spit,0,()=>s.fine(()=>{
    for(const x of [-34,30]){
      s.rect(x-2,-36,5,24,ink);s.line(x-1,-34,x-1,-14,steel);s.line(x+1,-33,x+1,-14,iron)
      s.line(x-5,-42,x-1,-35,ink);s.line(x-4,-42,x,-35,iron);s.line(x+6,-42,x+1,-35,ink);s.line(x+5,-42,x+1,-36,silver)
    }
  }))
}

// The joint is round: what is on it wanders over the top and down the front.
const meat=[[0x7d2430,0xb5352f,0xd9574a,0xff9c80],[0x4a1c14,0x8a3a1b,0xb9582a,0xe89a4e]]
const spin=f=>tau*((clamp((f-TURN)/(BASTE-TURN))*2)+clamp((f-AGAIN)/ROUND))
const done=f=>keys(f,[TURN,0],[TURN+ROUND-2,.45],[BASTE,.45],[AGAIN+ROUND,1])
function roast(s,f){
  if(fish)return cod(s,f)
  const turn=spin(f),brown=done(f),less=clamp((f-SLICE)/(CUT*2))
  const crank=[CRANK[0]+sin(turn),CRANK[1]+4*cos(turn)]
  rod(s,[spit-20,axis],[CRANK[0],axis],2,[0x3b3840,0x57525c,0x77717a,0xb9b4b0,0xe8e4da])
  s.fine(()=>{
    const X=2*spit+2,Y=2*axis
    for(let u=-19;u<=24;u++){
      const right=17-8*less
      const r=u>right+1?(u<22?2:u<25?3.4:0):Math.min(12*Math.sqrt(Math.max(0,1-((u+1)/18.6)**2)),u>right-1?10:99)
      if(r<.6)continue
      const h=round(r)
      for(let v=-h;v<=h;v++){
        const edge=Math.abs(v)===h,bone=u>right+1
        if(bone){if(right>12||u>18)s.dot(X+u,Y+v,edge?ink:v<0?shine:0xe2c9a0);continue}
        const a=Math.asin(bound(v/r,-1,1))+turn+u*.03,lit=v<-r*.55?3:v<r*.1?2:v<r*.6?1:0
        const seam=wrap(a,tau/3),fat=seam<.16||noise(Math.floor(u/4),Math.floor(wrap(a,tau)*3))<.05
        const c=k=>fat?[0xffe6c4,0xd98a3c][k]:meat[k][Math.max(0,Math.min(3,lit-(noise(u>>1,Math.floor(wrap(a,tau)*5))<.25?1:0)))]
        const patch=.5+.3*sin(u*.45+2*sin(a))+.2*sin(a*2-u*.21)
        let color=c(patch<brown*1.05?1:0)
        if(Math.abs(u+8)<1||Math.abs(u-7)<1)color=lit>1?0xfff4e4:0xb99a78
        s.dot(X+u,Y+v,edge||u===-19?0x3f1717:u>=right-1&&less>0?(v*v+3<r*r*.6?0xe98a72:0xd9574a):color)
      }
    }
  })
  rod(s,CRANK,crank,2,[0x3b3840,0x57525c,0x77717a,0xb9b4b0,0xe8e4da])
  rod(s,crank,[crank[0]+3.5,crank[1]],3)
  return crank
}
// A cod is deeper than it is wide. Turning, it shows its flank, its belly,
// the other flank and its back, and gets narrower in between.
const skin=[[0x4d5c55,0x82927c,0xb6bfa3,0xecefdd],[0x7c4418,0xc27c2a,0xe9b04e,0xffe6a6]]
const flesh=[0x7a4a2a,0xf0d2a0,0xfff4dc]
const deep=u=>keys(u,[-28,3],[-25,6],[-18,9.6],[-8,11],[3,9],[11,5],[15,3])
function cod(s,f){
  const turn=spin(f),brown=done(f),cut=f<SLICE+8?99:f<SLICE+CUT+8?12:7
  const crank=[CRANK[0]+sin(turn),CRANK[1]+4*cos(turn)]
  rod(s,[spit-20,axis],[CRANK[0],axis],2,[0x3b3840,0x57525c,0x77717a,0xb9b4b0,0xe8e4da])
  s.fine(()=>{
    const X=2*spit+2,Y=2*axis,up=cos(turn),near=-sin(turn)
    const tone=(u,k,lit)=>skin[.5+.3*sin(u*.45+2*k)+.2*sin(2*k-u*.21)<brown*1.05?1:0][Math.max(0,Math.min(3,lit))]
    // Fins stand off the back and the belly, whichever way that points now.
    const fin=(from,till,high,side)=>{
      for(let u=from;u<=till&&u<cut;u++){
        const q=(u-from)/(till-from),h=high*Math.sin(Math.PI*Math.min(1,.25+q*.75)),a=deep(u)-1,b=a+h
        for(let r=a;r<=b;r+=.5)s.dot(X+u,round(Y-side*r*up),r>b-1?0x3a2a22:tone(u,1,(u&1)+1))
      }
    }
    const fins=front=>{
      if(near>0===front){fin(-15,-7,6,1);fin(-4,4,5,1);fin(7,12,3.5,1)}
      if(near<0===front){fin(-3,4,4,-1);fin(6,12,3,-1)}
    }
    fins(false)
    if(cut>20)for(let u=13;u<=22;u++){
      const h=Math.max(1.4,(2.6+(u-13)*.75)*Math.abs(up)),notch=u>19?(u-19)*1.6*Math.abs(up):0
      for(let v=-round(h);v<=round(h);v++)if(Math.abs(v)>=notch)s.dot(X+u,Y+v,Math.abs(v)===round(h)||u===22||notch&&Math.abs(v)<notch+1?0x3a2a22:tone(u,v,(u+v&1)+(v<0?1:0)))
    }
    for(let u=-28;u<=15&&u<=cut;u++){
      const r=Math.hypot(deep(u)*up,deep(u)*.62*sin(turn)),h=round(r)
      for(let v=-h;v<=h;v++){
        // 0 is one flank, half a turn the other; a quarter less is the back.
        const a=wrap(Math.asin(bound(v/r,-1,1))+turn+tau/4,tau),k=a<tau/2?a:tau-a
        const edge=Math.abs(v)===h||u===-28,shade=v<-r*.5?1:v>r*.55?-1:0,spot=noise(u>>1,round(k*4)+(a>tau/2?9:0))
        let color=tone(u,a,shade+(k<.9?0:k<2.1?1:2)-(spot<.24&&k<2.1?1:0))
        if(Math.abs(k-1.42)<.13&&u>-18)color=tone(u,a,3)
        if(u===-18||u===-17&&k>1)color=tone(u,a,0)
        if(u<-24&&Math.abs(k-1.95)<.2)color=0x3a2a22
        if(Math.abs(u+22)<1.2&&Math.abs(k-1.12)<.34)color=u===-22&&k<1.15?0xfff6de:0x1d1618
        if(Math.abs(u+10)<1||Math.abs(u-5)<1)color=shade>0?0xfff4e4:0xb99a78
        s.dot(X+u,Y+v,edge?0x3a2a22:u>=cut-1?(v*v+2<r*r*.5?flesh[2]:flesh[1]):color)
      }
    }
    fins(true)
  })
  rod(s,CRANK,crank,2,[0x3b3840,0x57525c,0x77717a,0xb9b4b0,0xe8e4da])
  rod(s,crank,[crank[0]+3.5,crank[1]],3)
  return crank
}
// Outline, body and shine of a slice, and what shows of it on the bread.
const slice=()=>fish?[flesh[0],flesh[1],flesh[2]]:[0x3f1717,0xd9674a,0xffc766]
const filling=()=>fish?[0xf0d2a0,0xfff4dc,0xb9772c]:[0xc0562c,0xf0a060,0x8f3a22]
function sizzle(s,f){
  // Fat drips into the embers and flares up.
  const k=heat(f)*smooth((f-TURN)/20)
  if(k<=.3||f>SLICE)return
  fall(s,f,{count:9,period:14,from:(t,r)=>[2*spit-14+r(1)*30,2*axis+11],to:-17,spread:2,start:.2,gravity:.35,tone:[0xffc766,0xf0b75c]})
  steam(s,f,[2*spit+2,2*axis-10],{count:7,period:28,high:32,wide:13,size:5,power:.85*k,tone:0xe6ddcf,wind:7,seed:5})
}
const woodpile=[-3,8]
const logs=(s,n)=>{if(n)shade_(s,woodpile[0],9,9,2);for(let i=0;i<n;i++)billet(s,[woodpile[0]-6+(i&1),8-2.4*i],[woodpile[0]+6-(i&1),8-2.4*i])}

// Bread on a square of linen, meat on top, corners over it, tied with cord.
function ration(s,x,y,filled,fold){
  at(s,0,0,()=>s.fine(()=>{
    const X=round(2*x),Y=round(2*y),c=[0xb9915e,0xe2c391,0xf6e2ba,0xfff6de],layer=filling()
    for(let j=0;j<4;j++)for(let i=-7-j;i<=7+(3-j);i++)s.dot(X+i,Y-3+j,j===3||i===-7-j||i===10-j?0x5a3a22:c[2])
    const w=6,high=8
    for(let i=-w;i<=w;i++)for(let j=0;j<=high;j++){
      const top=round(high-1.6*(i/w)**4)
      if(j>top)continue
      const cover=fold>=1||(i+w)/(2*w)<fold*.9||i>w-fold*3
      const edge=Math.abs(i)===w||j===top||j===0
      let color=edge?0x3f2217:j>5&&filled?(i%3?layer[0]:layer[1]):j>3&&filled?layer[2]:tint(0xe08a3c,i<-1?22:i>3?-26:0)
      if(!filled&&j>5)color=edge?0x3f2217:0xf6cf86
      if(cover&&fold>0)color=edge?0x5a3a22:c[i<-3?3:i<3?2:1]
      s.dot(X+i,Y-1-j,color)
    }
    if(fold>.8){
      for(let j=1;j<high;j++)s.dot(X,Y-1-j,0x9c3b26)
      for(let i=1-w;i<w;i++)s.dot(X+i,Y-5,0x9c3b26)
      s.ellipse(X,Y-high-1,2,1,0x9c3b26);s.dot(X-1,Y-high-2,0xe0644a);s.dot(X+1,Y-high-2,0xe0644a)
    }
  }))
}
const PLACE=22,GAP=7
const folds=(f,i)=>f<LIFT?keys(f,[WRAP+FOLD*i,0],[WRAP+FOLD*i+8,1]):1
function tray(s,f,[x,y]){
  s.fine(()=>plank(s,woods(s.joinery??0),2*x-22,2*y,2*x+23,2*y,3,4))
  for(let i=0;i<3;i++)ration(s,x-.5+(i-1)*GAP,y-1,f>=LAY+8+i*4,folds(f,i))
}
function kitchen(s,f,held){
  hearth(s,f,held?0:heat(f))
  logs(s,!f?2:f<FIRE+7?2:f<FIRE+21?1:0)
  bench(s,26,-10,21,11)
  jar(s,JUG,0,{nation:2,high:17,belly:6.5,neck:3.4,mouth:4.4})
  if(f<LIFT+3||held)tray(s,f,[PLACE,-12])
}

function smoke(s,n,f){
  kitchen(s,f)
  if(!f)return
  const crank=roast(s,f)
  sizzle(s,f)
  if(f<TURN){
    // Two logs, one after the other, pushed in under the joint.
    const c=wrap(f-FIRE,14),k=f<FIRE?0:Math.floor((f-FIRE)/14),up=keys(f,[FIRE+28,0],[TURN,1]),low=f>FIRE+28?1-up:1
    const pick=[woodpile[0]+3,k?8:5.5],push=[-14,-8]
    const h=f>FIRE+28?[mix(-9,crank[0]+3.5,up),mix(-9,crank[1],up)]:keys(c,[0,k?[-9,-9]:[4,-11]],[4,[pick[0],pick[1]]],[6,pick],[10,push],[11.5,push],[14,[-9,-9]])
    const bend=low*(f<FIRE?.1:keys(c,[0,k?.6:.1],[4,1],[6,1],[10,.7],[14,.6])),carry=c>=5&&c<11&&f<FIRE+28
    person(s,n,21,f,[5,7],{near:h,far:[h[0]-(carry?5:-1),h[1]-(carry?.5:3)],left:true,lean:2+2*bend,dip:1+4.6*bend,nod:2,grips:2,boots:[[4.5,0,0],[-4,0,0]]},()=>{
      if(carry)billet(s,[h[0]-9,h[1]],[h[0]+2,h[1]+.8])
    })
    return
  }
  if(f<BASTE||f>=AGAIN&&f<SLICE-6){
    const q=spin(f)
    person(s,n,21,f,[6,6],{near:[crank[0]+3.4,crank[1]],far:[4,-12+.6*sin(q)],left:true,lean:2.2-.8*sin(q),dip:1.4+1.2*cos(q),nod:1.5,grips:1,boots:[[4,0,0],[-4,0,0]]},()=>{})
    return
  }
  if(f<AGAIN)return baste(s,n,f)
  if(f<LAY)return carve(s,n,f)
  serve(s,n,f)
}
// The ladle goes into the jug and over the roast.
function baste(s,n,f){
  const u=f-BASTE,left=u<4||u>13,reach=keys(u,[0,0],[7,1],[11,1],[17,0])
  const x=keys(u,[0,6],[6,1,'even'],[12,1],[17,0,'even'],[26,0],[32,6,'even'])
  const bowl=keys(u,[4,[-3,-20]],[7,[JUG[0],-26]],[9,[JUG[0],-19]],[11,[JUG[0],-26]],[18,[-15,-29]],[27,[-23,-29]],[32,[-3,-20]])
  const wrist=[bowl[0]+(left?8:-4),bowl[1]+(u>=7&&u<=12?-4:left?4:1)],full=u>9?1-keys(u,[18,0],[27,1]):0
  person(s,n,21,f,[x,6],{near:wrist,far:left?[x-1,-13]:[x+1,-12],left,step:walking(u,[1,6],[12,17],[27,32]),lean:1.5+1.5*(1-Math.abs(reach-.5)),dip:1,nod:1,grips:1},()=>{
    rod(s,wrist,bowl,2)
    s.fine(()=>{
      const [a,b]=[round(2*bowl[0]),round(2*bowl[1])]
      if(u<8||u>=10){s.ellipse(a,b+1,5,4,0x3a2118);s.ellipse(a,b+1,4,3,0x9c6439);s.ellipse(a,b-1,4,1,full>.1?0xe6a23c:0x5a3420)}
    })
  })
  if(u>18&&u<27)stream(s,f,[2*bowl[0]-5,2*bowl[1]+2],[2*bowl[0]-6,2*axis-7],{tone:[0xb9702a,0xe6a23c,0xffe08a],period:7,wide:2})
  if(u>18)fall(s,u,{count:10,period:9,from:(t,r)=>[2*bowl[0]-14+r(1)*18,2*axis+9],to:-16,start:.4,gravity:.4,tone:[0xe6a23c,0xffe08a],when:t=>t>17&&t<30})
}
// Slices fall on the board that she holds below the joint.
function slices(s,[x,y],count){
  s.fine(()=>{
    plank(s,woods(s.joinery??0),2*x-9,2*y,2*x+9,2*y,3,3)
    for(let i=0;i<count;i++){const u=round(2*x-4+i*6),v=round(2*y-2-i);const c=slice();s.ellipse(u,v,5,2,c[0]);s.ellipse(u,v,4,1,c[1]);s.line(u-3,v-1,u+2,v-1,c[2])}
  })
}
function blade(s,[x,y],angle){
  const at_=k=>[x+k*cos(angle),y+k*sin(angle)]
  rod(s,at_(-1),at_(2),3);rod(s,at_(2.4),at_(10),3,[0x3b3840,0x77717a,0xb9b4b0,0xe8e4da,0xfffaf0])
}
function carve(s,n,f){
  if(f<SLICE)return person(s,n,21,f,[keys(f,[SLICE-6,6],[SLICE,-2,'even']),7],{near:[keys(f,[SLICE-6,-2],[SLICE,-8]),-20],far:[-10,-12],left:true,step:true,lean:1.5,nod:1},()=>{slices(s,[-12+keys(f,[SLICE-6,8],[SLICE,0]),-11],0)})
  const c=wrap(f-SLICE,CUT),k=Math.floor((f-SLICE)/CUT),down=keys(c,[0,0],[2,0],[8,1],[10,1],[14,0]),face=spit+9.5-3*clamp((f-SLICE)/(CUT*2))
  const saw=c>1&&c<9?1.2*sin(c*1.6):0,hand=[face+7+saw+2.5*keys(c,[8,0],[11,1],[14,0]),mix(-27,-13,down)]
  const count=k+(c>8?1:0)
  person(s,n,21,f,[-2,7],{near:hand,far:[-9,-9.5],left:true,lean:2.6+down,dip:1+2*down,nod:2,grips:2,boots:[[4.5,0,0],[-4,0,0]]},()=>{
    slices(s,[-14,-9],count)
    blade(s,hand,Math.PI-.12)
  })
  if(c>=6&&c<9)s.fine(()=>{const y=mix(-28,-20,(c-6)/3);s.ellipse(2*face-2,y,2,5,slice()[0]);s.ellipse(2*face-2,y,1,4,fish?flesh[1]:0xe98a72)})
}
function serve(s,n,f){
  if(f<WRAP){
    // Over to the bench, the slices slide onto the bread.
    const u=f-LAY,x=keys(u,[0,-2],[9,9,'even'],[12,9],[19,13,'even'],[24,PLACE-GAP-11,'even']),turn=u>2,at_=keys(u,[0,[-14,-9]],[4,[6,-16]],[9,[17,-19]],[19,[25,-19]],[24,[14.5,-16]]),left=keys(u,[10,2],[18,0])
    person(s,n,21,f,[x,mix(7,5,clamp(u/9))],{near:[at_[0]+(turn?-3.5:5),at_[1]+1],far:[at_[0]+(turn?1:1),at_[1]+.6],left:!turn,step:walking(u,[0,9],[13,24]),lean:1.5+keys(u,[8,0],[12,1.5]),nod:1.5,grips:2},()=>slices(s,at_,Math.ceil(left)))
    if(u>8&&u<20)s.fine(()=>{const q=wrap(u-8,4)/4,i=Math.floor((u-8)/4),y=mix(-36,-31,q*q);s.ellipse(2*(PLACE+(i-1)*GAP),y,5,2,slice()[0]);s.ellipse(2*(PLACE+(i-1)*GAP),y,4,1,slice()[1])})
    return
  }
  if(f<LIFT){
    // Corner over corner, a pull at the cord, on to the next.
    const c=wrap(f-WRAP,FOLD),k=Math.floor((f-WRAP)/FOLD),p=PLACE-.5+(k-1-(k?1-keys(c,[0,0],[3,1]):0))*GAP,x=p-10.5
    const over=keys(c,[0,0],[2,0],[6,1]),tie=keys(c,[6,0],[8,1],[10,0])
    person(s,n,21,f,[x,5],{near:[p-4+4*over-3*tie,-15-3*sin(Math.PI*over)-2*tie],far:[p+4-3*over+4*tie,-15-1.6*tie],lean:2.4,dip:1.8-.8*tie,nod:2,grips:2,step:k>0&&c<3},()=>{
      if(tie>.1)s.fine(()=>s.line(2*(p-3*tie),2*(-17-2*tie),2*(p+1+4*tie),2*(-15-1.6*tie),0x9c3b26))
    })
    return
  }
  const u=f-LIFT,x=keys(u,[0,18.5-7+7],[3,12]),up=keys(u,[3,0],[10,1,'slow']),grab=keys(u,[0,0],[3,1]),at_=[mix(PLACE,x+12,up),mix(-12,-16,up)]
  person(s,n,21,f,[x,5],{near:[mix(x+8,at_[0]-7,grab),at_[1]+1],far:[mix(x+12,at_[0]+1,grab),at_[1]+1.4],lean:2.4-1.8*up,dip:1.8*(1-up),nod:2-up,grips:2,step:u<3},()=>{if(u>=3)tray(s,f,at_)})
}
// Without the cook the joint waits over the ashes.
function still(s,f){
  kitchen(s,f,true)
  roast(s,f)
}
sheet('kippering',COUNT,smoke,still)
fish=true
sheet('stockfish',COUNT,smoke,still)
