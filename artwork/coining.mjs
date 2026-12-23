import {actor,at,cues,sheet,ink,sin,cos,ease,mix} from './yard.mjs'
import {table} from './shopfloor.mjs'
import {gold} from './bullion.mjs'
import {woods} from './timber-frame.mjs'
import {tint} from './pixels.mjs'
import {embers,flames,sparks,cloud,tongs,haft,hammerhead,glowing,swing,warm,noise,STANCE} from './emberwork.mjs'

// Coins were struck by hand until the Renaissance: a hot blank between two
// dies and three blows of the hammer (2026-12-23; before, the mint had a
// press). One coin takes ROUND pictures, and three of them are drawn. The
// bowl fills between the rounds, so that a round can be played again.
const {round,floor,PI,max,min}=Math
const COUNT=208,LAST=COUNT-2
const ROUND=52,FIRST=2,ROUNDS=3,END=FIRST+ROUND*ROUNDS
const FIRE=[-33,3],COALS=[-33,-11],DIE=[4,-15.5],BOWL=[25,-13],PEG=[-3,-9],HERE=[-7,4]
const BLOWS=[21,30,39],TOSS=46

function brazier(s,run,f){
  at(s,...FIRE,()=>{
    s.fine(()=>{
      s.ellipse(0,1,19,5,0x211810,96)
      for(const [a,b] of [[-12,-15],[12,15],[1,1]]){
        for(let d=-1;d<=1;d++)s.line(a+d,-20,b+d,1,d?0x241a22:0x77717d)
        s.rect(b-2,0,5,2,0x241a22)
      }
      s.line(-13,-9,13,-9,0x241a22);s.line(-13,-10,13,-10,0x5a5462)
      for(let j=0;j<9;j++){
        const w=round(18-j*j*.12)
        s.line(-w,-26+j,w,-26+j,j===8?0x241a22:[0x8d8794,0x5a5462,0x4b4552][min(2,j>>1)]);s.dot(-w,-26+j,0x241a22);s.dot(w,-26+j,0x241a22)
      }
      s.ellipse(0,-27,18,5,0x241a22);s.ellipse(0,-27,17,4,0x8d8794);s.ellipse(0,-27,15,3,0x231a1f)
    })
    embers(s,0,-13.5,14,3,run?.72:.26,f)
    if(run)flames(s,0,-13,10,8,f,3)
  })
  // The blanks lie on the coals.
  s.fine(()=>{for(const [a,b] of [[-10,0],[-3,2],[5,1]]){const u=2*COALS[0]+a,v=2*COALS[1]+b;s.rect(u-1,v+1,5,2,0x5c2018);s.rect(u,v,4,2,run?0xffb13a:0xb37a2a);s.line(u,v,u+2,v,run?0xfff2b4:0xe0b06a)}})
}

function block(s,n){
  s.fine(()=>{
    const x=8,p=woods(s.joinery??n)
    s.ellipse(x,1,17,5,0x211810,96)
    for(let i=-13;i<=13;i++){
      const lo=round(1+3*Math.sqrt(1-(i/13)**2)),k=noise(floor((i+20)/3),3)
      s.line(x+i,-24,x+i,lo,Math.abs(i)===13?0x241a22:tint(i<-6?p[3]:i<5?p[2]:p[1],round(18*k-8)));s.dot(x+i,lo+1,0x241a22)
    }
    for(const y of [-18,-5]){for(let i=-13;i<=13;i++){const v=round(2.4*Math.sqrt(1-(i/13)**2));s.dot(x+i,y+v,0x8d8794);s.dot(x+i,y+v+1,0x4b4552)}}
    s.ellipse(x,-24,13,4,0x241a22);s.ellipse(x,-24,12,3,p[4]);s.ellipse(x,-24,8,2,p[3]);s.ellipse(x,-24,4,1,p[2])
    // The lower die is let into the wood.
    s.poly([[x-5,-24],[x-4,-30],[x+5,-30],[x+6,-24]],0x5a5462,0x241a22);s.ellipse(x,-30,5,2,0xb5afb8);s.line(x-3,-28,x-3,-25,0x8d8794)
  })
}

function blank(s,[x,y],hot,struck,flat=1){
  s.fine(()=>{
    const a=round(2*x),b=round(2*y),w=round(mix(3,5,flat)),c=k=>hot>.05?glowing(gold[k],hot):gold[k]
    s.ellipse(a,b,w+1,3,ink);s.ellipse(a,b+1,w,2,c(1));s.ellipse(a,b,w,2,c(2));s.line(a-w+1,b-1,a+1,b-1,c(4))
    if(struck){s.dot(a-1,b,c(0));s.dot(a+1,b,c(0));s.dot(a,b-1,c(0))}
  })
}
// The upper die: a short iron pin with a beaten head.
function trussel(s,[x,y]){
  s.fine(()=>{
    const a=round(2*x),b=round(2*y)
    s.rect(a-4,b-13,9,13,0x241a22);s.rect(a-3,b-12,7,12,0x6a6371);s.line(a-2,b-11,a-2,b-1,0xb5afb8);s.line(a+3,b-11,a+3,b-1,0x4b4552)
    s.rect(a-5,b-15,11,4,0x241a22);s.rect(a-4,b-14,9,2,0xd9d4cf)
  })
}
function bowl(s,[x,y],coins){
  s.fine(()=>{
    const a=round(2*x),b=round(2*y)
    s.ellipse(a,b+1,13,3,0x211810,90)
    for(let j=0;j<8;j++){const w=round(8+5*Math.sqrt(j/7));s.line(a-w,b-j,a+w,b-j,j?[0x7a4a2a,0x9c6440,0xb07a48][min(2,j>>1)]:0x241a22);s.dot(a-w-1,b-j,0x241a22);s.dot(a+w+1,b-j,0x241a22)}
    s.ellipse(a,b-8,13,4,0x241a22);s.ellipse(a,b-8,12,3,0xd4a367);s.ellipse(a,b-8,10,2,0x4a2d1c)
    for(let i=0;i<coins;i++){
      const ring=floor(i/5),u=a+round((noise(i,2)-.5)*(17-4*ring)),v=b-8-round(ring*2.2)+round(2*noise(i,5))
      s.ellipse(u,v,3,1,gold[0]);s.line(u-2,v-1,u+2,v-1,gold[2+i%2]);s.dot(u-1,v-1,gold[4])
    }
  })
}

function hold(s,n,f,g){

  // Turn to the fire, pinch a blank, turn back, lay it on the die.
  if(g<18){
    const go=ease(0,4,g)-ease(8,12,g),left=g<9,pinch=g>=6
    const near=left?[mix(HERE[0]-6,HERE[0]-9.5,go),mix(-14,-13,go)]:[mix(-2,-3.5,ease(12,15,g)),mix(-16,-19,ease(12,15,g))]
    const tip=left?[mix(near[0]-9,COALS[0]+7-1,go),mix(-20,COALS[1]-2.6,go)]:[mix(6,DIE[0]-1,ease(12,15,g)),mix(-23,DIE[1]-.8,ease(12,15,g))]
    const down=ease(15,18,g)
    if(down>0){near[0]=mix(near[0],PEG[0],down);near[1]=mix(near[1],PEG[1]-3,down)}
    actor(s,n,10,f,HERE,{near,far:left?[HERE[0]+4.5,-13]:[mix(-1,-5,down),mix(-14,-17,down)],left,lean:1.4+1.2*go,dip:1+.8*go,nod:1,boots:left?null:STANCE,grips:1},()=>{
      if(pinch&&g<15)blank(s,[tip[0]-(left?1:-1),tip[1]+.4],.85,false,.4)
      if(down<1)tongs(s,near,down?[mix(tip[0],PEG[0]+2,down),mix(tip[1],PEG[1]+9,down)]:tip,1.4)
    })
    return
  }
  // Three blows on the upper die. The left hand keeps it upright.
  const seize=ease(18,20,g)
  const u=g-BLOWS[0],lift=u<0?ease(18,21,g)*(g<20?.7:1)*(u===-1?.55:1):g>BLOWS[2]?.05+.35*ease(BLOWS[2]+1,BLOWS[2]+6,g):swing(u,9,2)
  const angle=-PI*(.02+.53*lift),hop=BLOWS.reduce((a,h)=>g>=h&&g<h+2?[.6,.3][g-h]:a,0)
  const top=[DIE[0],DIE[1]-(g<BLOWS[0]?1.4:.8)]
  // After the last blow it goes back to its place on the block, and the
  // hand picks up the coin and throws it into the bowl.
  const away=ease(40,43,g),grab=ease(43,TOSS-1,g),throwing=ease(TOSS-1,TOSS+2,g)
  const pin=[mix(top[0],DIE[0]+7,away),mix(top[1],-12,away)-2.5*sin(PI*away)]
  const near=g<43?[pin[0]-1,pin[1]-4.5-hop]:[mix(mix(pin[0]-1,DIE[0],grab),HERE[0]+15,throwing),mix(mix(pin[1]-4.5,DIE[1]-1,grab),-21,throwing)]
  if(g<20){near[0]=mix(PEG[0],near[0],seize);near[1]=mix(PEG[1]-3,near[1],seize)}
  const fist=[mix(-3.4,-8,lift),mix(-24.6,-35,lift)]
  actor(s,n,10,f,HERE,{near,far:fist,lean:2.4+1.2*(1-lift)+throwing,dip:1+1.4*(1-lift),nod:1.2,boots:STANCE,grips:2},()=>{
    if(g<TOSS)blank(s,[mix(DIE[0],near[0]+1,grab*throwing),mix(DIE[1],near[1],throwing)],.85-.8*ease(20,44,g),g>BLOWS[0]+1,min(1,.4+.3*(g>=BLOWS[0])+.3*(g>=BLOWS[1])))
    trussel(s,g<20?[DIE[0]+7,-12]:g<21?[mix(DIE[0]+7,top[0],seize),mix(-12,top[1],seize)]:pin)
    for(const [i,h] of BLOWS.entries())if(g>=h&&g<h+7)sparks(s,[DIE[0],DIE[1]-1],g-h+.6,7-i,h%5,.6)
    const tip=haft(s,fist,angle,7.4,2.5);hammerhead(s,tip,angle,4.5,3)
  })
}
function flying(s,g){
  // The coin turns in the air and falls into the bowl.
  const t=(g-TOSS)/(ROUND-TOSS)
  if(t<0||t>=1)return
  const x=mix(HERE[0]+16,BOWL[0],t),y=mix(-21,BOWL[1]-4,t)-15*t*(1-t)
  s.fine(()=>{
    const a=round(2*x),b=round(2*y),h=round(Math.abs(3*cos(t*9)))
    s.ellipse(a,b,3,h+1,ink);s.ellipse(a,b,2,h,gold[2]);s.dot(a-1,b-h,gold[4])
    if(h>2){s.line(a,b-6,a,b-5,0xfffdd8);s.line(a-5,b,a-4,b,0xfffdd8);s.line(a+4,b,a+5,b,0xfffdd8)}
  })
}

function scene(s,n,f,active){
  const run=active&&f,g=f<FIRST?0:(f-FIRST)%ROUND,turn=min(ROUNDS,floor((f-FIRST)/ROUND))
  brazier(s,run,f)
  table(s,BOWL[0],-11,8,11)
  const coins=f<END?[0,3,8][max(0,turn)]:14
  const e=f-END,take=ease(8,13,e),up=ease(13,20,e)
  const carried=run&&e>=13
  if(!carried)bowl(s,[BOWL[0],BOWL[1]+1],f?f<END?coins:14:0)
  block(s,n)
  // The tongs hang at the block while the hands are busy with the hammer.
  if(!run||g>=18||e>=0)tongs(s,[PEG[0],PEG[1]-3],[PEG[0]+2,PEG[1]+9],1.4)
  if(!run||e>=0){trussel(s,[DIE[0]+7,-12]);if(f&&e<0)blank(s,DIE,0,g>=BLOWS[0])}
  if(!run||e>=5){haft(s,[-5.5,2],-PI/2+.32,14,0);hammerhead(s,[-5.8,1],-PI/2+.32,4.5,3)}
  if(!run)return
  if(e<0){
    if(g<18)trussel(s,[DIE[0]+7,-12])
    hold(s,n,f,g);flying(s,g)
    return
  }
  // The hammer stands at the block; he takes the full bowl.
  const x=mix(HERE[0],11,ease(4,12,e)),down=ease(0,4,e),walk=e>4&&e<12
  const spot=[mix(BOWL[0],x+6.5,up),mix(BOWL[1]+1,-13,up)-1.5*sin(PI*up)]
  actor(s,n,10,f,[x,4],{near:e<5?[mix(1,-2,down),mix(-20,-14,down)]:[mix(x+5,spot[0]-5.5,take),mix(-14,spot[1]-2,take)],
    far:e<5?[mix(-6,-3,down),mix(-28,-13,down)]:[mix(x+6,spot[0]+4,take),mix(-15,spot[1]-3,take)],step:walk,lean:1+1.6*take*(1-up),dip:.6+2*(1-Math.abs(2*down-1))*(e<5)+take*(1-up),nod:1,grips:take>.7?2:0},()=>{
    if(e<5){const a=mix(-.35*PI,PI/2+.3,down),fist=[mix(-6,-3,down),mix(-28,-13,down)],tip=haft(s,fist,a,mix(7.4,12,down),2);hammerhead(s,tip,a,4.5,3)}
    if(carried)bowl(s,spot,14)
  })
}

sheet('minting',COUNT,(s,n,f)=>scene(s,n,f,true),(s,f,t,n)=>scene(s,n,f,false),true)
cues('minting',COUNT,Array.from({length:ROUNDS},(_,i)=>{const b=FIRST+i*ROUND-1;return [['fire',(b+4)/LAST],...BLOWS.map(h=>['hammer',(b+h)/LAST]),['coins',(b+ROUND-1)/LAST]]}).flat())
