import {actor,at,cues,sheet,sin,cos,ease,mix} from './yard.mjs'
import {trough} from './forge.mjs'
import {creel,pile} from './ore.mjs'
import {bellows,HANDLE,embers,flames,sparks,cloud,tongs,slim,glowing,heat,swing,way,noise,wall,masonry,warm,over,sledging,leaning,blowing,pumping,blast,STANCE} from './emberwork.mjs'
import {tint} from './pixels.mjs'

// A bloomery: ore and charcoal go in at the top of a clay shaft, the bellows
// blow, slag runs out at the foot, and a glowing lump of iron is pulled out
// and beaten into a bar. Until 2026-12-23 a man alone poured liquid iron from
// a cauldron as big as himself; nobody but the Han could melt iron.
const {round,floor,PI,max,min,hypot}=Math
const COUNT=320,LAST=COUNT-2
const PUMP=16,BEAT=14
const SHAFT=[-42,-1],BLOW=[-17,-8],STONE=[14,1],FACE=[14,-12],TUB=[0,12]
const TIP=16,TAP=58,PULL=136,CARRY=150,HIT=170,HITS=Array.from({length:8},(_,i)=>HIT+BEAT*i),DIP=276,TAKE=300,RETURN=298
const WORK=[-25,6],ANVIL=[-2,4],PUMPING=[4,-9]

const blowingNow=f=>f>0&&f<PULL-4
const open=f=>blowingNow(f)?pumping(f-1,PUMP):.15
const fire=f=>!f?.2:blowingNow(f)?.55+.4*blast(f-1,PUMP):mix(.7,.4,ease(PULL,PULL+30,f))
const shape=f=>[0,.14,.3,.3,.46,.62,.78,.78,1][HITS.filter(h=>h<=f).length]
function warmth(f){
  if(f<184)return mix(1,.88,ease(PULL,184,f))
  if(f<200)return .88
  if(f<240)return mix(.88,.7,ease(200,240,f))
  if(f<256)return .7
  return max(0,mix(.7,.52,ease(256,DIP,f))-.6*ease(DIP+3,DIP+9,f))
}

const CLAY=[[0x5f3525,0x8e5237,0xa9663f,0xc07c50],[0x70492a,0xa36f3c,0xc08a4c,0xd9a866],[0x413a34,0x6a5f52,0x82766a,0x9b8f7d],[0x3f4348,0x646a6e,0x7d8487,0x9aa09c],[0x4d3a2c,0x7a6148,0x96795a,0xb3946d]]
// The shaft: a cone of clay on a ring of masonry, the hearth door at its foot.
function shaft(s,n,f,door){
  at(s,...SHAFT,()=>{
    s.fine(()=>{
      const c=CLAY[[0,1,2,3][n]]??CLAY[0],own=wall(n)===wall(0)||n?c:CLAY[4],high=58
      s.ellipse(0,2,27,8,0x211810,100)
      for(let j=0;j<=high;j++){
        const t=j/high,w=round(21-8*t**.8),y=2-j+0
        for(let i=-w;i<=w;i++){
          const q=i/w,sag=round(5*Math.sqrt(1-q*q))*(1-t*.4),v=y+round(sag)-4
          const k=q<-.72?1:q<-.2?3:q<.35?2:q<.75?1:0
          const crack=noise(floor((i+3*sin(j*.21))/6),floor(j/9))<.13&&j%9<5
          const ink=Math.abs(i)===w?0x241a22:tint(own[k],(crack?-30:0)+round(8*noise(i,j)-4)-(t>.86?26:0)+(j%19===0?-16:0))
          s.dot(i,v,ink);if(j<high)s.dot(i,v-1,ink)
        }
      }
      for(let i=-21;i<=21;i++)s.dot(i,round(-2+5*Math.sqrt(1-(i/21)**2))+1,0x241a22)
      // Its mouth: soot, a rim, the glow within.
      const top=-high-2
      s.ellipse(0,top,14,5,0x241a22);s.ellipse(0,top,13,4,own[2]);s.ellipse(0,top+1,10,3,0x231a1f)
    })
    embers(s,0,-30,9,2,fire(f)*.9,f)
    if(f)flames(s,0,-29.5,8,3+9*fire(f),f,1)
    // The door is closed with clay but for a hole, and broken open at last.
    s.fine(()=>{
      const wide=8,tall=round(7+8*door),x=5
      for(let i=-wide-2;i<=wide+2;i++){const h=round((tall+3)*Math.sqrt(1-(i/(wide+2.5))**2));s.line(x+i,2-h,x+i,3,Math.abs(i)===wide+2?0x241a22:0x6d6259)}
      for(let i=-wide;i<=wide;i++){const h=round(tall*Math.sqrt(1-(i/(wide+.5))**2));s.line(x+i,2-h,x+i,3,heat(.32+.5*fire(f)*(1-Math.abs(i)/14)))}
    })
    if(f)flames(s,2.5,1,6,2+6*fire(f)*(.4+.6*door),f,4)
    warm(s,2.5,1,26,.5*fire(f))
  })
}

// Slag runs from the door into a hollow, brightest at the front, and gets a
// skin. `run` is how far it has come, `cold` how far it has cooled.
function slag(s,run,cold,f){
  if(run<=0)return
  s.fine(()=>{
    const from=[2*SHAFT[0]+3,2*SHAFT[1]+4]
    for(let k=0;k<=round(30*run);k++){
      const t=k/30,x=from[0]-22*t+3*sin(t*5),y=from[1]+17*Math.sqrt(t),w=round(2.5+t*t*8*run)
      for(let i=-w;i<=w;i++){
        const q=Math.abs(i)/(w+.5),skin=noise(floor((x+i)/3),floor((y-.12*f*(1-cold))/2))
        const h=.95-.35*q-1.05*cold*(.55+.6*skin)-(skin<.3?.2:0)
        s.dot(x+i,y+1,0x2b2024);s.dot(x+i,y,h<.16?[0x3a3336,0x4b4346][round(skin)]:heat(h))
      }
    }
  })
}

// From a ragged lump to a squared bar. x,y is the middle of its lower side.
function bloom(s,[x,y],form,hot,angle=0,roll=0){
  s.fine(()=>{
    const long=mix(10,17,form),high=mix(15,8,form),c=cos(angle),d=sin(angle)
    const p=(a,b)=>[2*x+a*c-b*d,2*y+a*d+b*c],tone=(v,k)=>glowing(v,hot,k)
    const rag=(1-form)*3.2,edge=[]
    for(let k=0;k<16;k++){
      const a=k/16*2*PI+roll*.7,q=max(Math.abs(cos(a)),Math.abs(sin(a))),square=mix(1,1/q,form*.92+.08)
      const r=1+rag*.09*(noise(k,3+roll)*2-1)
      edge.push(p(cos(a)*square*long*r*(form>.5?1:.96),-high/2+sin(a)*square*high/2*r))
    }
    s.poly(edge,tone(0x6d6875,-4),hot>.3?0x5c2018:0x241a22)
    for(let b=-high+2;b<-1;b++)for(let a=-round(long)+2;a<=long-2;a++){
      const q=(a/long)**2+((b+high/2)/(high/2))**2
      if(form<.6&&q>.72)continue
      const t=(b+high)/high,pit=(1-form)*noise(floor(a/1.7)+roll*9,floor(b/1.6))
      const k=t<.28?34:t<.6?10:-14
      s.dot(...p(a,b),pit>.8?glowing(0x3a3440,hot*.62,-10):glowing(t<.28?0xb6b1ba:0x86808c,hot-(1-form)*.22*Math.sqrt(q)-.1*pit,k-round(12*pit)))
    }
  })
}

function stone(s){
  at(s,...STONE,()=>s.fine(()=>{
    s.ellipse(0,3,24,7,0x211810,100)
    s.poly([[-19,-22],[-22,-4],[-18,4],[-4,7],[12,6],[20,0],[19,-20],[12,-16],[-10,-16]],0x64626a,0x241a22)
    s.poly([[-19,-22],[-14,-29],[13,-30],[20,-21],[12,-16],[-10,-16]],0x9d9b9c,0x241a22)
    for(let j=0;j<20;j++)for(let i=-20;i<20;i++){
      const v=-14+j
      if(i< -19+j*.12||i>18-j*.1||j>17-Math.abs(i)*.18)continue
      const m=noise(floor((i+j)/4),floor(j/4))
      s.dot(i,v,tint([0x64626a,0x5a5860,0x706e75][floor(m*3)],round(9*noise(i,v))-(i>8?14:i<-10?-8:0)))
    }
    for(let i=-14;i<14;i+=3)s.dot(i,-25+round(3*noise(i,2)),0xb9b7b4)
    s.line(-13,-28,12,-29,0xc6c4bf);s.line(-18,-21,-10,-16,0xb3b1b0);s.line(-10,-15,12,-15,0x85838a)
  }))
}

function basket(s,[x,y],full,tilt=0){
  at(s,x,y,()=>{
    s.fine(()=>{
      const c=cos(tilt),d=sin(tilt),p=(a,b)=>[a*c-b*d,a*d+b*c]
      s.poly([p(-11,-12),p(11,-12),p(8,0),p(-8,0)],0xa86a35,0x241a22)
      for(let j=-10;j<0;j+=2)for(let i=-9;i<=9;i++){
        const w=10+j*-.0-(-j<4?1:0)
        if(Math.abs(i)<=w-1)s.dot(...p(i,j),(i+j)%4<2?0xd79a55:0x7a4726)
      }
      s.poly([p(-11,-12),p(-7,-15),p(7,-15),p(11,-12),p(7,-10),p(-7,-10)],0x4a2d1c,0x241a22)
      s.line(...p(-11,-12),...p(-7,-10),0xe8b877);s.line(...p(-7,-10),...p(7,-10),0xe8b877);s.line(...p(7,-10),...p(11,-12),0xc98f4c)
    })
    if(full>.05&&tilt>-.5)s.fine(()=>{
      for(let i=0;i<round(9*full);i++){
        const u=-6+(i*5)%13,v=-13-(i%3)-round(2*noise(i,3)*full)
        const dark=i%3===0
        s.ellipse(u,v,2,2,0x241a22);s.ellipse(u,v,2,1,dark?0x3d3743:0x9a4a30);s.dot(u-1,v-1,dark?0x7a7486:0xe08a52)
      }
    })
  })
}

// Lumps that fall from the basket into the shaft.
function falling(s,f){
  s.fine(()=>{
    for(let i=0;i<26;i++){
      const born=TIP+9+12*noise(i,1),t=f-born
      if(t<0||t>5)continue
      const x=2*-36.5-3*t+2*noise(i,2),y=2*-35.5+1.2*t+.9*t*t
      if(y>-61)continue
      const dark=i%3===0
      s.rect(round(x),round(y),3,2,dark?0x3d3743:0x9a4a30);s.dot(x,y,dark?0x7a7486:0xe08a52)
    }
  })
}

function helper(s,n,f){
  if(blowingNow(f)||f>=LAST+1){blowing(s,n,6,f,PUMPING,BLOW,open(f));return ()=>{}}
  const feet=[FACE[0]+19,STONE[1]-1]
  if(f<PULL+14){
    const [x,y,w]=way([[PULL-3,...PUMPING],[PULL+8,...feet]],f),take=ease(PULL+8,PULL+12,f)
    return ()=>actor(s,n,6,f,[x,y],{near:[mix(x+4,31,take),mix(y-14,-12,take)],far:[mix(x+6,33,take),mix(y-15,-7,take)],left:f>=PULL+8,step:w,lean:1+take,dip:2.5*take,grips:take>.7?2:0},()=>{
      if(f>=PULL+11)leaning(s,[32,1],-.35)
    })
  }
  if(f<HITS.at(-1)+6){
    const u=f-HIT,lift=u<-3?mix(.25,1,ease(-14,-5,u)):swing(BEAT+u,BEAT)
    return ()=>sledging(s,n,6,f,feet[1],[FACE[0],FACE[1]-5.5+2.5*shape(f)],lift)
  }
  // The iron is done: back behind the stone to the bellows, for the next heat.
  if(f>=RETURN){
    const [x,y,w]=way([[RETURN,...feet],[RETURN+12,...PUMPING]],f),bend=ease(RETURN+12,LAST,f)
    return ()=>actor(s,n,6,f,[x,y],{near:[x-6-3*bend,y-13+2*bend],far:[x-3-4*bend,y-14+2*bend],left:true,step:w,lean:1+bend,dip:.5+bend,nod:1,grips:0})
  }
  const down=ease(HITS.at(-1)+6,HITS.at(-1)+10,f),gone=ease(HITS.at(-1)+12,HITS.at(-1)+16,f)
  return ()=>actor(s,n,6,f,feet,{near:[mix(mix(26,31,down),30,gone),mix(mix(-20,-12,down),-15,gone)],far:[mix(mix(29,33,down),34,gone),mix(mix(-18,-7,down),-14,gone)],left:true,lean:1+down-gone,dip:2.5*(down-gone),grips:gone>.4?0:2},()=>{
    if(gone<.5)leaning(s,[32,1],-.35)
  })
}

function charging(s,n,f){
  // Bend for the basket, swing it up to the mouth, tip it, set it down.
  const up=ease(6,TIP+2,f)-ease(TIP+20,TIP+32,f),over=ease(TIP+5,TIP+10,f)-ease(TIP+18,TIP+22,f)
  const crouch=1-ease(2,9,f)+ease(TIP+26,TIP+31,f)-ease(TIP+33,TIP+39,f)
  const full=1-ease(TIP+8,TIP+18,f),shaken=f>TIP+10&&f<TIP+19?1.2*sin(f*2.2):0
  const spot=[-33.5,9],low=[-33.5,6]
  const bx=mix(low[0],-33.5,up),by=mix(low[1]+3,-27+shaken,up)-3*sin(PI*up)
  const held=f>1&&f<TIP+33
  const x=-24
  actor(s,n,22,f,[x,6],{near:held?[bx+5,by-3]:[mix(bx+5,x-7,ease(TIP+33,TIP+39,f)),mix(by-3,-9,ease(TIP+33,TIP+39,f))],
    far:held?[bx+3,by-7]:[mix(bx+3,x-6,ease(TIP+33,TIP+39,f)),mix(by-7,-9,ease(TIP+33,TIP+39,f))],
    left:true,lean:1+3*crouch,dip:6*crouch-1*up,nod:1-2*up,boots:STANCE,grips:held?2:0},()=>basket(s,[bx,by],full,-1.9*over))
}

function master(s,n,f){
  const hot=warmth(f),form=shape(f)
  if(f<TIP+39){charging(s,n,f);return}
  if(f<PULL-2){
    // The rod: he breaks the clay plug, then keeps the hole free.
    const take=ease(TIP+39,TIP+46,f),u=(f-1)%PUMP,rest=ease(PULL-10,PULL-4,f)
    const poke=take*(1-rest)*(f<TAP+1?ease(TAP-6,TAP,f):.5+.5*cos(2*PI*(u-9)/PUMP))
    const hand=[-32.5-4*poke,-9+2.5*poke],aim=[-39.5-3*poke,-1.5]
    const back=[hand[0]+6,hand[1]-3.8-.6*poke]
    actor(s,n,22,f,[-24,6],{near:back,far:hand,left:true,lean:2+2.5*poke,dip:2+2.5*poke,nod:1,boots:STANCE,grips:2},()=>{
      const k=1.9
      slim(s,[hand[0]+(back[0]-hand[0])*k,hand[1]+(back[1]-hand[1])*k],[mix(hand[0]-6,aim[0],1),aim[1]],0x6a6371,0xb5afb8)
    })
    return
  }
  if(f<CARRY){
    // Pull with the weight of the body until the lump comes loose.
    const reach=ease(PULL-2,PULL+3,f),tug=ease(PULL+4,PULL+9,f)*.4+ease(PULL+9,PULL+12,f)*.6,jerk=f>PULL+3&&f<PULL+9?sin(f*2.4):0
    const tip=[-38.5+12*tug+jerk*.6,.5-7*ease(PULL+10,CARRY,f)]
    const near=[-31+4*reach*0+9*tug,-8-3*ease(PULL+10,CARRY,f)],far=[near[0]+4.5,near[1]-4]
    actor(s,n,22,f,[-23+4*tug,6],{near:far,far:near,left:true,lean:3.5-4*tug,dip:4.5-2.5*ease(PULL+9,CARRY,f),nod:1,step:tug>.4&&tug<1,grips:2},()=>{
      if(tug>.05)bloom(s,[tip[0]-3,tip[1]+3],0,hot)
      tongs(s,near,tip,3);slim(s,far,near,0x7a7480,0xb5afb8)
      if(tug>.05)sparks(s,[tip[0],tip[1]],(f*3)%8,7,floor(f/3),.45,8)
    })
    return
  }
  if(f<HIT-8){
    const [x,y,w]=way([[CARRY,-19,6],[CARRY+7,...ANVIL]],f),side=f>=CARRY+2,lay=ease(CARRY+7,CARRY+11,f)
    const near=side?[x+7,y-11-3*lay]:[x-7,y-12]
    const tip=side?[mix(x+16,FACE[0],lay),mix(y-10,FACE[1]-.5,lay)]:[x-16,y-10]
    actor(s,n,22,f,[x,y],{near,far:[near[0]-(side?4:-4),near[1]-3],left:!side,step:w,lean:2,dip:1+1.5*lay,nod:1,grips:2},()=>{
      bloom(s,tip,0,hot);tongs(s,near,side?[tip[0]-4,tip[1]-3]:[tip[0]+4,tip[1]-3],3)
    })
    return
  }
  if(f<DIP){
    // Between two blows he lifts the lump and turns it on another side.
    const u=((f-HIT)%BEAT+BEAT)%BEAT,k=max(0,floor((f-HIT)/BEAT)),turning=f>=HIT&&f<HITS.at(-1)+BEAT&&u>4&&u<10?sin(PI*(u-4)/6):0
    const jump=f>=HIT?[1,.5,.2][u]??0:0
    const near=[FACE[0]-10.5,FACE[1]+1.5-2.2*turning-.6*jump],far=[near[0]-4.5,near[1]-2.6]
    actor(s,n,22,f,ANVIL,{near,far,lean:2.4-.8*turning,dip:2.4-turning,nod:1.4,boots:STANCE,grips:2},()=>{
      const side=u>=7?k+1:k
      bloom(s,[FACE[0],FACE[1]-1.6*turning],form,hot,.12*turning,form<.7?side%2:0)
      tongs(s,near,[FACE[0]-mix(4.5,7,form),FACE[1]-2.5-1.6*turning],3)
      for(const [i,h] of HITS.entries())if(f>=h&&f<h+8)sparks(s,[FACE[0]+1,FACE[1]-3],f-h+.7,round(26-2*i),i%4,1.1,3)
      scale(s,f)
    })
    return
  }
  const g=f-DIP
  if(f<TAKE){
    const down=ease(0,5,g)-ease(16,21,g),lay=ease(20,24,g)
    const tip=[mix(FACE[0],TUB[0]+2,down),mix(FACE[1]-2.5*sin(PI*min(1,g/5)),TUB[1]-3+1.1*sin(g*.8)*down,down)]
    const near=[mix(FACE[0]-10.5,-4,down),mix(FACE[1]+1.5,-4,down)]
    // One step back from the stone, to the tub.
    const back=ease(0,4,g),steps=back>0&&back<1
    actor(s,n,22,f,[mix(ANVIL[0],-9,back),mix(ANVIL[1],6,back)],{near,far:[near[0]-4.5,near[1]-2.6],lean:2+2*down,dip:2+3.5*down,nod:1,step:steps,boots:steps?null:STANCE,grips:2},()=>{
      if(down<.8)bloom(s,tip,1,hot)
      tongs(s,near,[tip[0]-mix(7,3,down),tip[1]-2.5],3)
    })
    return
  }
  // The bar is cold enough for the hands now.
  const pick=ease(TAKE,TAKE+6,f)-0,hold=ease(TAKE+7,TAKE+14,f)
  const at0=[mix(FACE[0],1,hold),mix(FACE[1],-11,hold)-2*sin(PI*hold)]
  actor(s,n,22,f,[mix(-9,-3,pick),mix(6,4,pick)],{near:[mix(-1,at0[0]-5,pick),mix(-9,at0[1]-.5,pick)],far:[mix(-4,at0[0]+4,pick),mix(-11,at0[1]-1.5,pick)],
    lean:1+2*pick*(1-hold),dip:2*pick*(1-hold),nod:1,step:pick>0&&pick<1,grips:pick>.8?2:0},()=>bloom(s,at0,1,0))
}

// Flakes of slag lie round the stone and lose their glow.
function scale(s,f){
  s.fine(()=>{
    for(const [i,h] of HITS.entries()){
      if(f<h+4)continue
      for(let k=0;k<5;k++){
        const x=2*STONE[0]+round((noise(i,k)-.5)*66),y=2*STONE[1]+5+round(8*noise(k,i+9)),t=.7-(f-h)/34
        if(t>0){s.line(x,y,x+k%2,y,heat(t))}
      }
    }
  })
}

function scene(s,n,f,active){
  const door=active?ease(PULL+3,PULL+9,f):f>=PULL?1:0
  // It keeps one colour while the pictures of the raking are played again.
  const cold=.35*ease(TAP+14,96,f)+.65*ease(129,PULL+16,f)
  bellows(s,n,...BLOW,open(active?f:0))
  shaft(s,n,active?f:0,door)
  if(f>=TAP)slag(s,active?ease(TAP,TAP+24,f):1,active?cold:1,f)
  if(active&&f){
    cloud(s,f,{x:SHAFT[0],y:-32,from:-40,to:PULL+20,every:3,life:30,rise:36,drift:10,size:6,color:0x8d8a88,alpha:95,spread:5})
    if(f>TIP)cloud(s,f,{x:SHAFT[0],y:-32,from:TIP+10,to:TIP+22,every:.8,life:22,rise:40,drift:8,size:7,color:0x6f6a6a,alpha:130,spread:6,seed:5})
    for(let k=0;k<4;k++)sparks(s,[SHAFT[0],-31],f-(TIP+12+3*k),8,k,.75,-28)
  }
  // At the bellows, and on the way from there, the helper is behind the stone.
  const front=active&&f?helper(s,n,f):null,behind=f<PULL+7||f>=RETURN+3
  if(front&&behind)front()
  stone(s)
  if(!active||!f){
    leaning(s,[32,1],-.35)
    basket(s,[-33.5,9],f&&f>TIP+8?0:1)
    slim(s,[-24,8],[-27,-14],0x6a6371,0xb5afb8)
    at(s,TUB[0]-23,TUB[1]-1,()=>trough(s))
    if(f>=CARRY)bloom(s,FACE,active?0:shape(f),0)
    return
  }
  if(f<PULL+11||f>=HITS.at(-1)+14)leaning(s,[32,1],-.35)
  if(f>=TIP+33)basket(s,[-33.5,9],0)
  master(s,n,f)
  if(!behind)front()
  if(f<TIP+39)falling(s,f)
  at(s,TUB[0]-23,TUB[1]-1,()=>trough(s))
  cloud(s,f,{x:TUB[0],y:TUB[1]-6,from:DIP+4,to:DIP+17,every:.6,life:17,rise:54,drift:10,size:9,spread:7,alpha:195})
}

sheet('ironbars',COUNT,(s,n,f)=>scene(s,n,f,true),(s,f,t,n)=>scene(s,n,f,false),true,16)
cues('ironbars',COUNT,[['fire',(TIP+10)/LAST],['pour',TAP/LAST],['fire',103/LAST],...HITS.map(h=>['anvil',(h-1)/LAST]),['sizzle',(DIP+4)/LAST]])
