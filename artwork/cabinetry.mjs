import {sheet,cues,tau,round,sin,cos,mix,clamp} from './yard.mjs'
import {tint} from './pixels.mjs'
import {bench} from './workyard.mjs'
import {woods} from './timber-frame.mjs'
import {wrap,noise,smooth,keys,walking,person,shade_,turned,rod,fall,spot} from './gestures.mjs'

// Two joiners make one chair at nine pictures a second (owner, 2026-12-23).
// The master saws, his mate holds the plank down. The mate planes, the master
// holds. Then the parts go together on the ground, each one placed by the
// mate and driven home with two blows of the mallet. The saw has its blade in
// a wooden frame, as in Roman pictures. The old one had a brass back.
const COUNT=208,SAW=3,PULL=14,PLANE=51,SHAVE=14,RISE=93,JOIN=105,PART=26,LIFT=JOIN+PART*3
const timber=[0x4a2a1b,0x86512c,0xb87a42,0xdca468,0xf6d79c]
const TOP=-14.5

// The plank on the bench, x in world units. Grain, lit edge, end grain.
function board(s,left,right,y,smoothed=0,cut=null){
  s.fine(()=>{
    const a=round(2*left),b=round(2*right),v=round(2*y)
    for(let i=a;i<=b;i++)for(let j=-4;j<=5;j++){
      const edge=i===a||i===b||j===-4||j===5,planed=i>b-(b-a)*smoothed&&j<0
      const slot=cut&&i>=cut[0]-1&&i<=cut[0]&&j<-4+cut[1]*9
      const grain=noise(Math.floor(i/6)+j*7,j)<.24?-20:0
      s.dot(i+(j<0?-j>>1:0),v+j,edge||slot?0x2b1a18:tint(j<0?planed?timber[4]:timber[3]:j===0?timber[4]:timber[2],planed?6:grain))
    }
  })
}
const FRAME=[0x3a2118,0x74472a,0x9c6439,0xc48a52,0xe2b377]
// The saw hangs below its frame. x,y is the grip at the left end.
function saw(s,[x,y]){
  s.fine(()=>{
    const X=round(2*x),Y=round(2*y)
    for(let i=0;i<=30;i++){s.dot(X+i,Y+6,0x2a2529);s.dot(X+i,Y+7,0xf1ecdc);s.dot(X+i,Y+8,0x9a949a);s.dot(X+i,Y+9,i%3?0x57525c:0xb9b4b0);if(i%3===1)s.dot(X+i,Y+10,0x57525c)}
    s.line(X+1,Y-7,X+30,Y-7,0xe8d3a8);s.line(X+1,Y-6,X+30,Y-6,0xb99a68);s.rect(X+14,Y-9,2,6,0x74472a)
  })
  rod(s,[x+.5,y],[x+15,y],2,FRAME);rod(s,[x,y-4.5],[x,y+5],3,FRAME);rod(s,[x+15.5,y-4],[x+15.5,y+4.5],3,FRAME)
}
function planer(s,[x,y]){
  s.fine(()=>{
    const X=round(2*x),Y=round(2*y)
    s.poly([[X-10,Y-1],[X-10,Y-7],[X+10,Y-7],[X+11,Y-1]],0x9c6439,0x2b1a18)
    s.line(X-8,Y-6,X+8,Y-6,0xe2b377);s.line(X-9,Y-2,X+9,Y-2,0x6b4a35)
    s.line(X-3,Y-12,X+1,Y-6,0x2b1a18);s.line(X-2,Y-12,X+2,Y-6,0xc9c5c0);s.rect(X+5,Y-11,3,4,0x2b1a18);s.dot(X+6,Y-10,0xc48a52)
  })
}
// Shavings roll off in curls and stay on the ground.
function curls(s,f){
  const much=!f?.35:.35+.65*clamp((f-PLANE)/(SHAVE*3))
  s.fine(()=>{
    for(let i=0;i<26*much;i++){
      const x=round(-22+noise(i,1)*56),y=round(3+noise(i,2)*6),c=[0xf6d79c,0xdca468,0xffeec4][i%3]
      s.line(x,y,x+2,y,c);s.dot(x+3,y-1,c);s.dot(x+2,y-2,c);s.dot(x+1,y-1,0x86512c)
    }
    for(let i=0;i<34*much;i++)s.dot(-34+noise(i,3)*22,2+noise(i,4)*8,[0xf6d79c,0xdca468][i&1])
  })
}
const mallet=(s,at_,angle)=>turned(s,at_,angle,[-3,-6,19,6],(u,v)=>u<12?(Math.abs(v)<=1.4?FRAME[v<0?4:2]:null):Math.abs(v)<=5.4?(u<13.5||u>17.5?FRAME[1]:v<-3?FRAME[4]:FRAME[3]):null)

// The chair in fine pixels around the middle of its feet. Every part has its
// own way in: the right post from the side, seat and crest from above.
const HOLD=[[7,0],[4,-9],[0,-8]]
function part(k,f){
  const c=f-JOIN-k*PART
  if(c<0)return null
  const in_=keys(c,[0,0],[6,1]),drive=1-(c<11?.5+.5*0:c<21?.5:1)-(c<11?-.5+0:0)
  const gap=c<11?1:c<21?.5:0,far=k===0?[16,-6]:k===1?[14,-22]:[14,-10]
  return [mix(far[0],0,in_)+HOLD[k][0]*(k?0:1)*gap*.6*in_,mix(far[1],0,in_)+HOLD[k][1]*gap*.5*in_]
}
function chair(s,[x,y],f,angle=0){
  const p=[x,y],W=k=>{const q=spot(p,angle,k);return [q[0]/2,q[1]/2]}
  // Lying, the half stretches to the left of its foot and a little lower.
  if(y>4)s.stand(...(angle<-.7?[x-10,16,11]:[x,y+2,9]))
  const bar=(a,b,w=4)=>rod(s,W(a),W(b),w,timber)
  const at_=k=>f>=LIFT?[0,0]:part(k,f)
  const right=at_(0),seat=at_(1),crest=at_(2)
  // Rails first, their tenons vanish in the posts.
  bar([-13,-31],[8,-31],4);bar([-13,-24],[8,-24],4)
  if(right)bar([10+right[0],1+right[1]],[8+right[0],-37+right[1]],5)
  bar([-13,1],[-15,-37],5)
  if(crest)s.fine(()=>{
    const [X,Y]=[2*x+crest[0],2*y+crest[1]]
    for(let i=-19;i<=14;i++){const h=3+round(2*(1-((i+2)/17)**2));for(let j=-h;j<=3;j++)s.dot(X+i,Y-39+j,i===-19||i===14||j===-h||j===3?0x2b1a18:timber[j<0?4:3])}
    for(let i=-14;i<=9;i+=4)s.dot(X+i,Y-39,0x2f8f8c)
  })
  if(seat)s.fine(()=>{
    const [X,Y]=[2*x+seat[0],2*y+seat[1]]
    for(const u of [-9,15])for(let j=-13;j<=5;j++)for(let i=0;i<5;i++)s.dot(X+u+i,Y+j,i===0||i===4||j===5?0x2b1a18:timber[i===1?4:i===2?3:2])
    for(let j=0;j<8;j++)for(let i=-15;i<=12;i++)s.dot(X+i+j,Y-19+j,j===0||i===-15||i===12?0x2b1a18:tint(j<7?timber[4]:timber[2],(i+j)%5===0?-26:0))
    for(let i=-7;i<=20;i++){s.dot(X+i,Y-11,timber[2]);s.dot(X+i,Y-10,0x2b1a18)}
  })
}
const PLACE=[1,10]

function room(s,f){
  curls(s,f)
  bench(s,0,-10,17,12)
}
const offcut=(s,x,y,a)=>turned(s,[x,y],a,[-5,-4,5,5],(u,v)=>v<0?timber[3]:timber[2])

function sawing(s,n,f){
  const c=wrap(f-SAW,PULL),k=f<SAW?0:Math.floor((f-SAW)/PULL),deep=clamp((k+keys(c,[0,0],[8,1]))/3)
  // The long push cuts, the way back is light.
  const go=f<SAW?0:keys(c,[0,0],[8,1],[14,0]),grip=[-21+5.5*go,-21.5+3.2*deep]
  board(s,-14,17,TOP,0,[-15,deep])
  person(s,n,10,f,[21,1],{near:[13,-17],far:[8,-17.5],left:true,lean:2.6+.4*go,dip:2,nod:1.6,grips:2,boots:[[4,0,0],[-4.5,0,0]]},()=>{})
  person(s,n,8,f,[-25+2.4*go,3],{near:grip,far:[grip[0]+.5,grip[1]-4],lean:2+2*go,dip:.6+1.6*deep+.6*go,nod:1.6,grips:2,boots:[[4.6-2.4*go,0,0],[-4.2-2.4*go,0,0]]},()=>saw(s,grip))
  if(f>SAW)fall(s,f-SAW,{count:26,period:PULL,from:[-15,-25],to:(u,r)=>4+r(9)*5,spread:4,push:-.35,drift:.6,start:.2,gravity:.3,tone:[0xf6d79c,0xdca468,0xffeec4],when:t=>{const w=wrap(t,PULL);return t>=0&&w>1&&w<8},seed:4})
}
function planing(s,n,f){
  const u=f-SAW-PULL*3,change=keys(u,[0,0],[6,1]),c=wrap(f-PLANE,SHAVE),k=Math.max(0,Math.floor((f-PLANE)/SHAVE))
  const go=f<PLANE?0:keys(c,[0,0],[8,1],[10,1],[14,0]),lift=f<PLANE?1-change:keys(c,[8,0],[10,1],[12,1],[14,0]),part_=clamp((k+go)/3)
  const at_=[11-13*go,TOP-2-1.4*lift]
  if(u<9){const q=clamp(u/7);offcut(s,-10-3*q,mix(TOP+.5,4,q*q),-.9*q-.4*q)}else offcut(s,-13,5,-1.4)
  board(s,-7.5,17,TOP,f<PLANE?0:part_)
  planer(s,at_)
  // The plane travels away from the mate, his whole body follows.
  person(s,n,10,f,[22-3.4*go,1],{near:[at_[0]+3.5,at_[1]-4],far:[at_[0]-2.5,at_[1]-3.6],left:true,lean:2+3*go,dip:1.4+1.6*go*(1-lift),nod:2,grips:2,boots:[[4+3.4*go,0,0],[-4.5+3.4*go,0,0]]},()=>{})
  person(s,n,8,f,[keys(u,[0,-25],[5,-20,'even']),mix(3,5,change)],{near:keys(u,[0,[-20.5,-18.5]],[5,[-14,-2]],[9,[-9,-17]]),far:keys(u,[0,[-20,-22]],[3,[-12,-18]],[9,[-5,-18]]),lean:2.6,dip:2.2+3*keys(u,[0,0],[5,1],[9,0]),nod:1.6,grips:2,step:u<5,boots:u<5?undefined:[[4,0,0],[-4.5,0,0]]},()=>{if(u<5)saw(s,keys(u,[0,[-20.5,-18.5]],[5,[-13,-2]]))})
  if(f>=PLANE)s.fine(()=>{
    // One long shaving curls up out of the mouth of the plane.
    const l=c<10?round(16*go):0,x=2*at_[0]-3,y=2*at_[1]-9
    for(let i=0;i<l;i++){const r=1.5+i*.16,a=i*.55;s.dot(x-3+cos(a)*r,y-2-i*.25+sin(a)*r,i%4?0xffeec4:0xdca468)}
    if(c>=9&&c<14){const q=(c-9)/5,X=x-4,Y=mix(y,3,q*q);for(let i=0;i<9;i++)s.dot(X+cos(i*.8)*2.4,Y+sin(i*.8)*2,i%4?0xffeec4:0xdca468)}
  })
}
const HIT=[[-8.5,-14],[-5.5,-9.5],[-3.5,-21.5]]
function joining(s,n,f){
  if(f<JOIN){
    // The half with the rails is set upright between them.
    const up=keys(f,[RISE+3,0],[JOIN-1,1,'slow']),angle=-1.45*(1-up),at_=[mix(-11,PLACE[0],up),mix(9,PLACE[1],up)]
    const q=spot(at_,angle,[-14,-26]),mate=keys(f,[RISE,0],[RISE+7,1])
    board(s,-7.5,17,TOP,1)
    person(s,n,10,f,[mix(22,21,mate),mix(1,6,mate)],{near:[mix(14,17,mate),mix(-19,-11,mate)],far:[mix(8,15,mate),mix(-18,-12,mate)],left:true,step:walking(f,[RISE,RISE+7]),lean:2,dip:1,nod:2,grips:mate<1?1:0},()=>{})
    person(s,n,8,f,[mix(-20,-18,up),mix(5,8,mate)],{near:[mix(q[0]/2,-15,1-keys(f,[RISE,0],[RISE+4,1])),q[1]/2+2],far:[q[0]/2+1,q[1]/2-2],lean:3,dip:4.5*(1-up)+1,nod:2,grips:2},()=>{})
    chair(s,at_,f,angle)
    return
  }
  const c=wrap(f-JOIN,PART),k=Math.floor((f-JOIN)/PART),t=HIT[k],off=part(k,f)
  const place=keys(c,[0,0],[6,1]),b=c<6?0:wrap(c-6,10),up=c<6?.35+.25*place:keys(b,[0,.6],[2,1,'slow'],[3,1],[5,0,'fast'],[6,.2],[10,.6])
  // Post: a blow from the side. Seat and crest: from above.
  const side_=k===0,hand=side_?[t[0]-9.5-3*up,t[1]-1-5*up]:[t[0]-8.5-1.5*up,t[1]+.5-8*up],angle=side_?mix(.05,-1.2,up):mix(.12,-1.1,up)
  const low=clamp((hand[1]+18)/10),hold=k===0?[11+off[0]/2,-8+off[1]/2]:k===1?[11+off[0]/2,1.5+off[1]/2]:[8+off[0]/2,-10+off[1]/2]
  board(s,-7.5,17,TOP,1)
  // He reaches back for the next part, puts it in and keeps it steady.
  const reach=k?[hold[0]+4*(1-place),hold[1]]:hold,squat=clamp((reach[1]+12)/12)
  person(s,n,10,f,[21,8],{near:[reach[0]+2,reach[1]],far:[reach[0]-1,reach[1]-2.5],left:true,lean:2.4+.8*(b>4&&b<7&&c>=6?1:0),dip:1+4.4*squat,nod:2,grips:2,boots:[[4,0,0],[-4.5,0,0]]},()=>{})
  chair(s,PLACE,f)
  person(s,n,8,f,[-18,8],{near:hand,far:[-9,k===2?-9:-4],lean:2.6-1.2*up,dip:(1-up)*(1.4+3*low)+.6*low,nod:2,grips:1,boots:[[4,0,0],[-4.5,0,0]]},()=>mallet(s,hand,angle))
  if(c>=6&&b>=5&&b<7)s.fine(()=>{for(let i=0;i<5;i++){const a=(side_?Math.PI:-Math.PI/2)+(i-2)*.5,r=4+(b-5)*3;s.dot(2*t[0]+cos(a)*r,2*t[1]+sin(a)*r,0xffeec4)}})
}
function lifting(s,n,f){
  const u=f-LIFT,down=keys(u,[0,0],[4,1]),up=keys(u,[5,0],[14,1,'slow']),x=keys(u,[5,-18],[14,-14])
  const at_=[mix(PLACE[0],x+16,up),mix(PLACE[1],2.5,up)]
  board(s,-7.5,17,TOP,1)
  mallet(s,[-27,8],0)
  person(s,n,10,f,[mix(21,25,keys(u,[5,0],[12,1])),8],{near:[keys(u,[0,13],[5,at_[0]+9],[8,at_[0]+9],[13,19]),keys(u,[0,-10],[8,at_[1]-9],[13,-10])],far:[keys(u,[0,10],[8,at_[0]+7],[13,20]),keys(u,[0,-12],[8,at_[1]-11],[13,-11])],left:true,step:walking(u,[5,12]),lean:2-up,dip:1.5*(1-up),nod:2-up,grips:u<9?2:0},()=>{})
  person(s,n,8,f,[x,8],{near:[mix(-10,at_[0]-6.5,down),mix(-9,at_[1]-7,down)],far:[mix(-9,at_[0]-1.5,down),mix(-8,at_[1]-11,down)],lean:3-3*up,dip:3.4*down*(1-up)+.6,nod:2-up,grips:2,step:up>0&&up<1},()=>chair(s,at_,f))
}
function work(s,n,f){
  room(s,f)
  if(!f){board(s,-14,17,TOP);half(s);saw(s,[-7,-1]);return}
  if(f<RISE)half(s)
  if(f>=SAW+PULL*3+5)saw(s,[-7,-1])
  if(f>=SAW+PULL*3+9)offcut(s,-33,5,.2)
  if(f<SAW+PULL*3)sawing(s,n,f)
  else if(f<RISE)planing(s,n,f)
  else if(f<LIFT)joining(s,n,f)
  else lifting(s,n,f)
}
// One side of the back with its two rails lies ready since yesterday.
const half=s=>chair(s,[-11,9],-1,-1.45)
function left_(s,f){
  room(s,f)
  if(f<RISE)half(s)
  if(f<SAW+PULL*3)board(s,-14,17,TOP,0,[-15,clamp((f-SAW)/(PULL*3))])
  else board(s,-7.5,17,TOP,clamp((f-PLANE)/(SHAVE*3)))
  if(f>=SAW)saw(s,[-7,-1])
  if(f>=PLANE&&f<RISE)planer(s,[11,TOP-2])
  if(f>=RISE)chair(s,PLACE,Math.max(f,JOIN-1))
}
sheet('chairs',COUNT,work,left_)
const every=(id,first,step,times)=>Array.from({length:times},(_,k)=>[id,(first+k*step-1)/(COUNT-2)])
cues('chairs',COUNT,[...every('saw',SAW+2,PULL,3),...every('scrape',PLANE+2,SHAVE,3),...[0,1,2].flatMap(k=>every('hammer',JOIN+k*PART+11,10,2))])
