import {sheet,cues,ease,mix} from './yard.mjs'
import {tint} from './pixels.mjs'
import {track,noise,drift,rod,shadow,fall,stream,fire,embers,vapour,walk,person,lathe,mouth,trestle,hands,pine,oakwood,terracotta,iron} from './homestead.mjs'

// Two cooks and one kettle: one stirs over the fire and fills the bowls at
// the end, the other cuts leeks and turnips at the table and brings them over
// on the board. A round of stirring takes as long as three strokes of the
// knife, so that both can be repeated together.
const {round,floor,sin,cos,abs,max,min,hypot,PI}=Math
const COUNT=304,LAST=COUNT-2
const KETTLE=[-26,5],STOVE=[-46,1],TABLE=[36,5],TOP=TABLE[1]-13,BOARD=[27,TOP+1.5],BEHIND=[37,-5],BRING=[-8,1],STOOL=[-45,13]
const STIR=8,TURN=15,SERVE=STIR+17*TURN,CUT=5
// Twice the same way: cut the one long thing, chop herbs with it, carry over.
const rounds=[
  {take:5,slice:14,scrape:54,chop:60,lift:90,go:97,tip:114,back:127,down:144},
  {take:151,slice:159,scrape:194,chop:200,lift:230,go:236,tip:253,back:265,down:282}
]
const brim=KETTLE[1]-19,broth=[0x54301b,0x84491f,0xab682b,0xcb8f3f,0xe8bd68]
const sooty=[0x1f1513,0x40271b,0x623c24,0x87562e,0xab753c,0xd19e55,0xf5d28c],leek=[0x3e4a24,0x6f8f3a,0xa7bf5c,0xdfe3ae,0xf8f6e2],turnip=[0x5a2f45,0x9a5a7c,0xd9b9c4,0xf0e6e0,0xfffaf2],herb=[0x1f3a1f,0x3f6f2c,0x67993a,0x97bf52]

const soup=f=>f<rounds[0].tip+6?0:f<rounds[1].tip+6?1:2
function kettle(s,f,burning){
  const [x,y]=KETTLE
  shadow(s,x+1,y+3,40,13,.42)
  // Hearth stones, charred logs, and a trivet of iron.
  const stone=(u,v,r,i)=>lathe(s,x+u,y+v,round(r*1.1),j=>r*Math.sqrt(max(0,1-(j/(r*1.25))**2)),[0x24222a,0x45434a,0x65636a,0x858189,0xa5a09f,0xc4bdb2,0xe3dbcc],{flat:.4,skin:(a,j)=>1.4*(noise(floor(a*3)+i,floor(j/3))-.5)})
  for(const [i,[u,v,r]] of [[-6,-3.4,6],[6,-3.4,6],[13.5,-1.2,7],[-13.5,-1.2,7]].entries())stone(u,v,r,i)
  embers(s,f,x,y+.5,20,6)
  for(const [a,b] of [[[-11,2.4],[4,-2]],[[11,2],[-3,-2.4]],[[-2,4.6],[2,-2]]])rod(s,[x+a[0],y+a[1]],[x+b[0],y+b[1]],2.3,[0x1d1414,0x3a221c,0x553024,0x70422e,0x8a583a,0xa87148,0xc98f5e],1.8)
  if(burning)fire(s,f,x,y+1.4,16,25)
  for(const u of [-8,8])rod(s,[x+u,y+1.5],[x+u*.8,y-8],1.3,iron)
  const body=j=>j<5?7+2.6*j:j<20?mix(20,18.2,((j-9)/11)**2):j<22?17:18.6
  lathe(s,x,y-7,24,j=>min(20,body(j)),sooty,{flat:.33,skin:(a,j)=>(j<7?-1.6*(1-j/7)-.6*noise(floor(a*6),j>>1):0)+(j===20?-1.4:0)+(noise(floor(a*8),floor(j/3))>.8?-.6:0)})
  const n=soup(f),cold=!f
  mouth(s,x,brim,18.6,sooty,3,(p,q,i,j)=>{
    const r=hypot(p,q),w=Math.atan2(q,p)-(burning?(f-STIR)*2*PI/TURN*(.3+.5*(1-r)):0)
    // Bubbles rise and burst: a dark ring with a bright cap.
    const a=floor((i+40)/4),b=floor((j+20)/3),born=noise(a,b)*TURN,age=burning?((f-born)%TURN+TURN)%TURN:9,cx=a*4-38,cy=b*3-19
    if(age<4&&noise(a+3,b)>.5){const d=hypot(i-cx,(j-cy)*1.3);if(d<.7+age*.45)return d<.8?broth[4]:broth[age>3?1:3]}
    // What has been tipped in goes round with the ladle.
    const k=noise(floor(5*r*cos(w)+9),floor(4*r*sin(w)+9)+.5)
    if(n&&k<.1+.09*n)return k<.05?leek[2]:k<.13?leek[3]:turnip[3]
    const c=drift(5+3*r*cos(w),5+3*r*sin(w))
    return broth[cold?1:c>.68?3:c>.34?2:1]
  })
  for(const u of [-1,1])s.fine(()=>{for(let k=0;k<=12;k++){const a=PI*k/12;s.dot(2*x+u*(18.5+4*sin(a)),2*brim+2+4*cos(a),sooty[k>6?5:2]);s.dot(2*x+u*(19.5+4*sin(a)),2*brim+2+4*cos(a),sooty[0])}})
  if(burning){fire(s,f+40,x-5.5,y+3,5,10);fire(s,f+73,x+6.5,y+2.8,5,9)}
  for(const [i,[u,v,r]] of [[11.5,3.6,7],[-10,4.4,6]].entries())stone(u,v,r,i+5)
}
function fumes(s,f){
  const [x]=KETTLE
  vapour(s,f,x-9,brim+9,{height:54,life:30,count:10,width:5,swell:10,wind:-10,color:[0x6f6a68,0x8f8a86],strength:.42,seed:4})
  vapour(s,f,x,brim,{height:50,life:30,count:15,width:13,swell:9,wind:9,strength:.6})
}

// A plank with what lies on it. It keeps its load until it leans over.
function slab(s,[x,y],angle,load,slide=0){
  s.fine(()=>{
    const c=cos(angle),z=sin(angle)
    for(let j=0;j<11;j++)for(let i=-15;i<=15;i++){
      const u=i+(j<8?round((4-j)*.5):-2),edge=!j||j===10||abs(i)===15
      s.dot(2*x+u*c,2*y+u*z+j-7,edge?oakwood[0]:j>7?oakwood[2]:tint(oakwood[j<2?6:5],-round(20*noise(i>>3,j))))
      if(z)s.dot(2*x+u*c+(c<.9?1:0),2*y+u*z+j-7,edge?oakwood[0]:j>7?oakwood[2]:oakwood[5])
    }
  })
  load?.((u,v)=>{const w=u-slide;return w<-15?null:[x+(w*cos(angle))/2,y+(w*sin(angle)+v)/2]})
}
const slice=(s,p,kind,i)=>p&&s.fine(()=>{
  const u=round(2*p[0]),v=round(2*p[1]),c=kind?turnip:leek,r=kind?2:1.6
  for(let b=-2;b<=2;b++)for(let a=-3;a<=3;a++){const d=hypot(a/1.35,b);if(d<=r+.7)s.dot(u+a,v+b,d>r?tint(c[kind?1:0],10):d<.8?c[kind?4:2]:c[i%3?3:4])}
})
// `cut` slices and `green` of herbs, heaped where they fell.
const heap=(s,kind,cut,green,spread=1)=>at=>{
  const list=[]
  for(let i=0;i<cut;i++){const a=noise(i,kind+3),b=noise(i,kind+5);list.push([-9+spread*(a*12-3),-1-2.6*b-(i>5?1.8*(1-abs(a-.5)*2):0),i])}
  list.sort((p,q)=>p[1]-q[1]).forEach(([u,v,i])=>slice(s,at(u,v),kind,i))
  s.fine(()=>{for(let i=0;i<46*green;i++){
    const p=at(-6+(noise(i,8)-.5)*17*spread,-1.5-5*noise(i,9)*(1-abs(noise(i,8)-.5)*1.4));if(!p)continue
    s.dot(2*p[0],2*p[1],herb[1+floor(noise(i,2)*3)]);s.dot(2*p[0]+1,2*p[1],herb[floor(noise(i,3)*3)])
  }})
}
function whole(s,x,y,kind,left=1){
  s.fine(()=>{
    const u=round(2*x),v=round(2*y)
    if(!kind){
      // White at the root on the right, then green, and three loose leaves.
      const l=round(26*left)
      for(let i=0;i<l;i++)for(let j=-4;j<=4;j++){
        const k=i/26,w=k<.1?2.6-(2-i)*.4:k<.6?2:2+4*(k-.6),a=abs(j)
        if(a>w+.7||k>.78&&(j+9)%3===0&&i%2)continue
        s.dot(u-i+13,v+j,a>w-.3||i===l-1||!i?leek[0]:k<.4?leek[j<0?4:3]:k<.56?leek[j<0?3:2]:leek[(j+9)%3===0?0:j<0?2:1])
      }
    }else{
      const r=7
      for(let j=-6;j<=6;j++)for(let i=-7;i<=7;i++){
        const d=hypot(i/r,j/6);if(d>1||i<-7+14*(1-left))continue
        s.dot(u+i,v+j,d>.86||i<-6+14*(1-left)&&left<1?turnip[0]:j<-1?turnip[i<0?2:1]:turnip[i<2?4:3])
      }
      if(left>.95)for(let k=0;k<5;k++)s.line(u,v-6,u-4+2*k,v-11-(k%2)*2,herb[k%2?2:1])
    }
  })
}
function knife(s,[x,y],angle){
  s.fine(()=>{
    const c=cos(angle),z=sin(angle)
    for(let i=-3;i<15;i++)for(let j=-1;j<=3;j++){
      if(i<3&&(j<0||j>1)||i>=3&&j>3-max(0,i-11))continue
      const u=2*x-i*c-j*z,v=2*y+i*z*-1+j*c
      s.dot(u,v,i<3?pine[j?1:3]:j===-1?iron[1]:j===3||i===14?iron[6]:iron[j<1?3:5])
    }
  })
}
function bowls(s,f,hot=true){
  const [x,y]=STOOL,served=f<SERVE?0:min(2,(f-SERVE)/TURN)
  shadow(s,x+1,y+.5,24,6,.34)
  for(const [a,b] of [[-7,-1.4],[7,-1.4],[-8,1],[8,1]])rod(s,[x+a*.92,y-7],[x+a,y+b],1.4,pine)
  lathe(s,x,y-6.4,3,()=>21,pine,{flat:.26})
  s.fine(()=>{for(let j=-5;j<=6;j++)for(let i=-20;i<=20;i++)if(hypot(i/20.6,j/6)<=1)s.dot(2*x+i,2*y-15+j,pine[hypot(i/20.6,j/6)>.92?6:floor((i+30)/9)%2?5:4])})
  for(const i of [1,0]){
    const u=x+[4.6,-5][i],v=y-7.2+[.3,-.6][i],full=served>=i+.62
    lathe(s,u,v,7,j=>3.6+4.6*sin(min(1,j/6)*PI/2),terracotta,{flat:.34});mouth(s,u,v-3.5,8.2,terracotta,full?.6:2,full?(p,q)=>broth[noise(floor(p*4),floor(q*3)+i)>.72?4:3]:null)
    if(full&&hot)vapour(s,f+i*9,u,v-4,{height:18,life:15,count:4,width:2,swell:3,wind:2,strength:.35,seed:i})
  }
}
const larder=(s,f)=>{
  // What waits on the table: leeks, turnips and herbs in a basket.
  whole(s,53.5,TOP-1.8,0)
  if(!f||f<rounds[0].take+4)whole(s,18.6,TOP+1,0)
  if(!f||f<rounds[1].take+4)whole(s,44,TOP+3,1)
  whole(s,51.5,TOP+3,1)
}

const stirred=u=>{const a=-PI/2+2*PI*u/TURN;return {dip:[KETTLE[0]+4.6*cos(a),brim+1.6+1.5*sin(a)],hand:[KETTLE[0]-8+1.8*cos(a),brim-12+.9*sin(a)]}}
function ladle(s,hand,bowl,full,under){
  const l=hypot(hand[0]-bowl[0],hand[1]-bowl[1]),k=3.5/l
  rod(s,bowl,[hand[0]+(hand[0]-bowl[0])*k,hand[1]+(hand[1]-bowl[1])*k],1.1,oakwood)
  if(under)return
  lathe(s,bowl[0],bowl[1]+1.8,7,j=>2.6+2.2*min(1,j/3),oakwood,{flat:.34})
  mouth(s,bowl[0],bowl[1]-1.7,4.8,oakwood,1,full?()=>broth[3]:null,{lip:1})
}
function stirrer(s,n,f){
  if(f<SERVE){
    const u=max(0,f-STIR),now=stirred(u),lift=f<STIR?1-ease(2,STIR,f):0
    const hand=[now.hand[0]-3*lift,now.hand[1]+6*lift],dip=[now.dip[0]-1.5*lift,now.dip[1]]
    const far=[mix(hand[0],dip[0],.28),mix(hand[1],dip[1],.28)]
    person(s,n,21,0,STOVE,{near:hand,far,lean:1.6+1.1*sin(2*PI*u/TURN),dip:.8+.5*cos(2*PI*u/TURN),nod:1,grips:2},()=>ladle(s,hand,dip,false,true))
    return
  }
  // A ladle full for every bowl.
  const k=min(2,floor((f-SERVE)/TURN)),u=k<2?(f-SERVE)-k*TURN:0,x=STOOL[0]+[4.6,-5][min(1,k)]
  const start=stirred(0)
  const bowl=track(u,[0,start.dip],[2.6,[KETTLE[0]-2,brim+2]],[5,[KETTLE[0]-3,brim-8]],[8,[x+1,STOOL[1]-16]],[11,[x,STOOL[1]-15.4]],[12.6,[x+6,STOOL[1]-19]],[15,start.dip])
  const hand=track(u,[0,start.hand],[2.6,[KETTLE[0]-8,brim-9]],[5,[KETTLE[0]-10,brim-15]],[8,[x+7,STOOL[1]-25.5]],[11,[x+7,STOOL[1]-24]],[12.6,[x+10,STOOL[1]-28]],[15,start.hand])
  const full=u>=3&&u<9.6,down=ease(6,8.5,u)-ease(11,13.4,u)
  person(s,n,21,0,STOVE,{near:hand,far:[STOVE[0]+5+2*down,STOVE[1]-13+3*down],lean:1.4+1.6*down,dip:.8+1.6*down,nod:1,grips:1},()=>ladle(s,hand,bowl,full,u<2.8||k>1))
  if(u>=8.2&&u<11.4)stream(s,f,[bowl[0]-1.6,bowl[1]],[x,STOOL[1]-10.5],1.1,[broth[1],broth[2],broth[3],broth[4],broth[4]],{start:u>10.4?.5:0})
  fall(s,u,{from:4,to:7,count:3,origin:()=>[KETTLE[0]-4,brim-4],floor:brim+2,colors:[broth[2],broth[3]],rest:0,seed:k})
}

function cutter(s,n,f){
  const i=f<rounds[1].take-2?0:1,r=rounds[i],kind=i,cuts=i?7:8,[bx,by]=BOARD
  const table=()=>{trestle(s,TABLE,24);larder(s,f)}
  if(f>=r.lift&&f<r.down+4){
    // Over to the kettle with the board in both hands.
    const at=f<r.tip?walk(f,[[r.go,...BEHIND],[r.tip-1,...BRING]]):f<r.back?{x:BRING[0],y:BRING[1],moving:false,beat:0,left:true}:walk(f,[[r.back,...BRING],[r.down-1,...BEHIND]])
    const u=f-r.tip,tip=f>=r.tip&&f<r.back?1.05*ease(1,5,u)*(1-ease(9.5,13,u)):0,slide=f<r.tip?0:24*ease(3,9,u),d=f<r.back?-1:1
    const put=f<r.go?1-ease(r.lift,r.go,f):f>=r.down-2?ease(r.down-2,r.down+3,f):0
    const held=[at.x+d*(9.5+2*ease(0,4,u)*(f<r.back?1:0)),at.y-17.5-3.5*(tip?ease(0,4,u)*(1-ease(10,13,u)):0)+.6*abs(sin(at.beat*PI/4))]
    const p=[mix(held[0],bx,put),mix(held[1],by,put)],tapped=u>5&&u<9?(f%2?.7:0):0
    const near=[p[0]+(d<0?3.4:-3.4),p[1]+1.2+(d<0?3.4*sin(-tip):0)+tapped],far=[p[0]+(d<0?6.6:-6.6),p[1]-1.6+(d<0?6.6*sin(-tip):0)]
    const behind=at.x>TABLE[0]-32,loaded=f<r.back
    const joints={near,far,left:d<0||f>=r.down-1,step:at.moving,lean:1+2.4*put,dip:.8+.8*put,nod:1}
    const load=loaded?heap(s,kind,cuts,1):null
    if(behind){person(s,n,9,at.beat,[at.x,at.y],{...joints,grips:0});table();slab(s,p,-tip,load,slide);hands(s,n,9,near,far)}
    else{table();person(s,n,9,at.beat,[at.x,at.y],{...joints,grips:2},()=>slab(s,p,-tip,load,slide))}
    if(f>=r.tip+4&&f<r.back){
      // It slides over the edge, and the broth jumps where it goes in.
      for(let q=0;q<12;q++){
        const born=4+q*.45,age=u-born;if(age<0||age>2.4)continue
        const t=min(1,age/2.1),from=[p[0]-7*cos(tip),p[1]+7*sin(tip)];slice(s,[mix(from[0],KETTLE[0]+3-(q%4)*2,t),mix(from[1],brim+1,t*t)],kind,q)
      }
      fall(s,u,{from:6,to:11,count:18,origin:()=>[KETTLE[0]+1,brim+.5],push:[0,-6.5],spread:[2.4,1.6],floor:brim+2,colors:[broth[2],broth[3],broth[4]],rest:0,g:3,seed:i})
    }
    return
  }
  // At the table: the knife hand works, the other one holds.
  const n1=f<r.slice?0:min(cuts,(f-r.slice)/CUT),k=floor(n1),v=f>=r.slice&&k<cuts?(f-r.slice)-k*CUT:0
  const left=1-k/(cuts+1),chopping=f>=r.chop&&f<r.lift,taking=f<r.slice&&f>=r.take,source=i?[44,TOP+3]:[18.6,TOP+1]
  let near=[bx+4,by-6],far=[bx-1,by-4],lean=2.6,blade=.05,item=null
  if(f<r.take||f>=r.down+4){near=[BEHIND[0]-5,BEHIND[1]-12];far=[BEHIND[0]-6,BEHIND[1]-13];lean=1}
  else if(taking){
    const u=f-r.take,l=r.slice-r.take,p=track(u,[0,[BEHIND[0]-5,-17]],[4,[source[0]+2,source[1]-2]],[l,[bx,by-3]])
    far=p;near=track(u,[0,[BEHIND[0]-5,-17]],[l,[bx+(i?4:9),by-8]]);if(u>=4)item=[p[0]-(i?0:1),p[1]+1.6]
  }else if(f<r.scrape){
    // The knife comes down before the knuckles, which draw back each time.
    const down=track(v,[0,-4.2],[1.6,.2,'blow'],[2.6,.2],[5,-4.2]),x=i?bx-3+6*((k+.5)/cuts):bx+6-12*((k+.5)/cuts)
    near=i?[x+1,by-3+down]:[x+3.4,by-2.6+down];far=i?[x+5.5,by-4.4]:[x-4.4,by-3.4];lean=2.8+.3*(down+4)/4
    blade=.12*(down+1)
  }else if(f<r.chop){
    const u=(f-r.scrape)/(r.chop-r.scrape);near=[bx+7-9*sin(u*PI),by-3];far=[bx+6*(1-u)-2,by-4.5];lean=3
  }else if(chopping){
    // Point down, handle up and down, slowly to and fro over the green.
    const u=(f-r.chop)%TURN,rock=max(0,cos(u*2*PI/CUT)),x=2.4*sin(u*2*PI/TURN)
    near=[bx+4.4+x,by-3.2-3.2*rock];far=[bx-2+x,by-5.2];lean=3+.4*(1-rock);blade=-.1+.42*rock
  }
  person(s,n,9,0,BEHIND,{near,far,left:true,lean,dip:1,nod:f>=r.take&&f<r.down?1:0,grips:0})
  table()
  const full=f>=r.down+4?0:f<r.slice?0:k,green=f<r.scrape+2?0:f>=r.down+4?0:min(1,(f-r.scrape-1)/5)
  const onBoard=heap(s,kind,full,green,1+.12*(chopping?1:0))
  slab(s,BOARD,0,at=>{onBoard(at);if(f>=r.slice&&k<cuts&&!item)i?whole(s,bx+1,by-3,1,1-k/cuts):whole(s,bx-2,by-1.6,0,1-k/cuts)})
  if(item)whole(s,...item,kind)
  const armed=f>=r.slice&&f<r.lift
  if(armed)knife(s,near,blade);else knife(s,[42,TOP+.6],0)
  if(f>=r.take&&f<r.down+4)hands(s,n,9,near,far)
}

function scene(s,n,f,people){
  const burning=f>0&&people
  if(!f||!people){
    kettle(s,f,false)
    trestle(s,TABLE,24);larder(s,f)
    const i=f<rounds[1].take-2?0:1,r=rounds[i],k=f<r.slice?0:min(i?7:8,floor((f-r.slice)/CUT)),gone=!f||f>=r.tip+4
    slab(s,BOARD,0,gone?null:heap(s,i,k,f<r.scrape+2?0:1));knife(s,[42,TOP+.6],0)
    rod(s,[KETTLE[0]-3,brim+1],[KETTLE[0]-12,brim-13],1.1,oakwood);bowls(s,f,false);return
  }
  kettle(s,f,burning)
  fumes(s,f)
  cutter(s,n,f)
  stirrer(s,n,f)
  bowls(s,f)
}

sheet('cooking',COUNT,(s,n,f)=>scene(s,n,f,true),(s,f)=>scene(s,0,f,false))
const at=f=>(f-1)/LAST,list=[]
for(const [i,r] of rounds.entries()){
  for(let k=0;k<(i?7:8);k+=2)list.push(['slice',at(r.slice+CUT*k+2)])
  for(let k=0;k<6;k+=2)list.push(['slice',at(r.chop+CUT*k+3)])
  list.push(['water',at(r.tip+7)])
}
list.push(['pour',at(SERVE+9)],['pour',at(SERVE+TURN+9)])
// The kettle is heard between the strokes of the knife.
for(const f of [52,148,240])list.push(['brew',at(f)])
cues('cooking',COUNT,list.sort((a,b)=>a[1]-b[1]))
