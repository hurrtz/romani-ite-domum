import {actor,at,cues,sheet,sin,cos,ease,mix} from './yard.mjs'
import {stake,trough} from './forge.mjs'
import {hearth,bellows,HANDLE,embers,sparks,cloud,tongs,haft,hammerhead,slim,glowing,swing,way,track,noise} from './emberwork.mjs'
import {woods,post,plank} from './timber-frame.mjs'
import {tint} from './pixels.mjs'

// A smith and a striker make one axe: two heats, two rounds at the anvil, a
// bath, a haft (owner, 2026-12-23). The smith holds and turns the iron with
// the tongs and shows with a light hammer where the sledge has to fall. The
// striker works the bellows while the iron lies in the fire.
const {round,PI,max,min}=Math
const COUNT=320,LAST=COUNT-2
const PUMP=16,BEAT=14
const HEARTH=[-42,-2],COALS=[-44,-17],BLOW=[-16,-8]
const FACE=[7,-17],TUB=[3,11]
// First pictures of what they do.
const OUT=[49,165],HITS=[[72,86,100,114],[188,202,216,230]],BACK=117,DIP=236,FIT=262,TAPS=[284,293,302]
const HOME=[-25,6],ANVIL=[-9,3],PUMPING=[5,-9],STRIKING=[26,0],RACK=[40,5]

const heating=f=>f<OUT[0]||f>=BACK+10&&f<OUT[1]
// 1 is open. The boards close in five pictures and open slowly.
function open(f){
  if(!f)return .15
  if(!heating(f))return .15
  const u=((f-1)%PUMP+PUMP)%PUMP
  return u<5?1-ease(-.5,5,u):ease(5,15,u)
}
function fire(f){
  if(!f)return .16
  if(!heating(f))return .34
  const u=((f-1)%PUMP+PUMP)%PUMP
  return .46+.4*(ease(0,5,u)-ease(6,15,u))
}
const blows=f=>HITS.flat().filter(h=>h<=f)
// How far the lump of iron has become an axe. It changes under the hammer
// only, and not in the strokes that are played again.
function shape(f){
  const n=blows(f).length
  return [0,.16,.34,.34,.5,.64,.84,.84,1][n]
}
function warmth(f){
  if(f<OUT[0])return ease(1,14,f)*.35+.62
  if(f<BACK+10)return f<87?mix(.97,.8,ease(OUT[0]+8,87,f)):f<101?.8:mix(.8,.5,ease(101,BACK+8,f))
  if(f<OUT[1])return mix(.5,.97,ease(BACK+12,BACK+30,f))
  if(f<203)return mix(.97,.74,ease(OUT[1]+8,203,f))
  if(f<217)return .74
  return max(0,mix(.74,.5,ease(217,DIP,f))-.5*ease(DIP+3,DIP+9,f))
}

// The iron, from a lump to a bearded axe head. x,y is its middle on the face.
const LUMP=[[-8,-5],[-2,-6],[4,-6],[8,-5],[8,0],[2,1],[-8,0]]
const AXE=[[-8,-5],[-3,-6],[4,-6],[13,-9],[14,5],[4,0],[-8,1]]
function iron(s,[x,y],form,hot,angle=0){
  s.fine(()=>{
    const c=cos(angle),d=sin(angle)
    const p=([a,b])=>[round(2*x+a*c-b*d),round(2*y+a*d+b*c)]
    const at=k=>LUMP[k].map((v,i)=>mix(v,AXE[k][i],form))
    const edge=LUMP.map((_,k)=>p(at(k)))
    const tone=(v,k)=>glowing(v,hot,k)
    s.poly(edge,tone(0x6d6875,0),hot>.3?0x5c2018:0x241a22)
    // Lit from above, dark below; the ground edge is bright when it is cold.
    const [a,b]=[at(0),at(3)]
    for(let i=1;i<9;i++){
      const t=i/9,u=mix(a[0]+1,b[0]-1,t),v=mix(a[1]+1,b[1]+1,t)
      s.line(...p([u,v]),...p([u+1.6,v]),tone(0xb6b1ba,18));s.line(...p([u,v+1]),...p([u+1.6,v+1]),tone(0x918b98,6))
    }
    if(form>.6){
      s.line(...p([12,-7]),...p([13,3]),tone(0xe6e3dc,26))
      s.ellipse(...p([-4,-2.5]),2,1,hot>.3?0x5c2018:0x241a22)
    }else if(form>.3)s.dot(...p([-3,-2.5]),tone(0x3a3440,-20))
  })
}

function axe(s,foot,angle,length=17){
  const tip=haft(s,foot,angle,length,1)
  iron(s,[tip[0]-cos(angle)*2,tip[1]-sin(angle)*2],1,0,angle+PI/2-PI)
}

// A low rack with hafts of ash wood.
function rack(s,n,left){
  at(s,43,1,()=>s.fine(()=>{
    const p=woods(s.joinery??n)
    s.ellipse(0,1,20,5,0x211810,82)
    for(const u of [-15,11])post(s,p,u,0,12,5)
    plank(s,p,-17,-13,17,-13,4,6)
  }))
  for(let i=0;i<left;i++)slim(s,[34+i*2,-7-i],[52+i,-7-i],0xc08a4c,0xe8c083,1)
}

function sledge(s,f){
  // Nobody holds it: it leans against the stump.
  const top=haft(s,[21,0],-PI/2-.5,14,0)
  hammerhead(s,[20.5,-1.5],-PI/2-.5,5,4)
  return top
}

function yard(s,n,f,active){
  hearth(s,n,...HEARTH,fire(f),f)
  if(f)for(let i=0;i<3;i++){
    const b=[8,24,40][i]
    if(active&&f<OUT[0]+6)sparks(s,[-44,-20],((f-b)%48+48)%48,5,i,.45)
  }
}

function blowing(s,n,f,xy,walking,u){
  // Push down with the weight of the body, then let the air in.
  const o=open(f),[hx,hy]=HANDLE(o),k=[BLOW[0]+hx,BLOW[1]+hy]
  actor(s,n,10,f,xy,{near:[k[0]+1,k[1]],far:[k[0]-2,k[1]-.5],left:true,lean:1+3*(1-o),dip:3.6*(1-o),nod:1-o,boots:[[-4.5,.5,0],[4,-1,0]],grips:2},()=>{})
}

function striker(s,n,f){
  const paths=[[OUT[0]+2,OUT[0]+4,OUT[0]+14],[OUT[1]+2,OUT[1]+4,OUT[1]+14]]
  if(heating(f)&&f>1&&!(f>=BACK&&f<BACK+13)||f<=1){blowing(s,n,f,PUMPING);return ()=>{}}
  const second=f>=OUT[1],from=second?OUT[1]:OUT[0]
  if(!second&&f>=BACK){
    // Back to the bellows. The sledge stays at the stump.
    const [x,y]=way([[BACK+2,...STRIKING],[BACK+12,...PUMPING]],f),w=f>BACK+2&&f<BACK+12
    const rest=ease(BACK+9,BACK+13,f),[hx,hy]=HANDLE(open(f))
    actor(s,n,10,f,[x,y],{near:[mix(x-5,BLOW[0]+hx+1,rest),mix(y-14,BLOW[1]+hy,rest)],far:[mix(x-7,BLOW[0]+hx-2,rest),mix(y-15,BLOW[1]+hy-.5,rest)],left:true,step:w,grips:0,lean:1})
    return ()=>{}
  }
  if(f<from+15){
    const [x,y]=way([[from+2,...PUMPING],[from+11,...STRIKING]],f),w=f>from+2&&f<from+11
    const take=ease(from+11,from+15,f)
    return ()=>actor(s,n,10,f,[x,y],{near:[mix(x+4,20,take),mix(y-14,-14,take)],far:[mix(x+6,22,take),mix(y-15,-9,take)],left:f>=from+10,step:w,grips:take>.7?2:0,lean:1+take,dip:2*take},()=>{
      if(f>=from+13)sledge(s,f)
    })
  }
  const hits=HITS[second?1:0]
  if(f<hits.at(-1)+5){
    const u=f-hits[0],lift=u<-3?mix(.25,1,ease(-11,-5,u)):swing(BEAT+u,BEAT)
    const angle=PI*(1+.68*lift)
    const near=[mix(18.6,23,lift)-3*sin(PI*lift),mix(-18.8,-32,lift)]
    const c=cos(angle),d=sin(angle),grip=5
    const far=[near[0]-c*grip,near[1]-d*grip]
    return ()=>{
      actor(s,n,10,f,STRIKING,{near,far,left:true,lean:1+3.4*(1-lift),dip:3*(1-lift)-.5*lift,nod:1-lift,boots:[[-4.5,.5,0],[4,-1,0]],grips:2},()=>{
        const tip=haft(s,near,angle,11.5,grip+1.5)
        hammerhead(s,tip,angle,6,4)
      })
    }
  }
  // Put the sledge down, fetch a haft and hold it upright on the anvil.
  const g=f-DIP
  if(g<2)return ()=>actor(s,n,10,f,STRIKING,{near:[20,-14],far:[22,-9],left:true,lean:2,dip:2,grips:2},()=>sledge(s,f))
  const [x,y,w]=way([[DIP+2,...STRIKING],[DIP+9,36,7],[DIP+15,36,7],[DIP+22,24,2]],f)
  const reach=ease(DIP+8,DIP+12,f)-ease(DIP+12,DIP+16,f),got=f>=DIP+12,hold=ease(FIT-6,FIT+2,f)
  const away=ease(TAPS[2]+6,TAPS[2]+9,f)
  return ()=>actor(s,n,10,f,[x,y],{near:[mix(mix(x+(got?-4:3),40,reach),13,hold)+3*away,mix(mix(y-14,-7,reach),-22,hold)+6*away],
    far:[mix(mix(x+(got?-7:5),43,reach),12,hold)+4*away,mix(mix(y-15,-8,reach),-27,hold)+10*away],left:got,
    step:w,lean:1+2*reach+hold,dip:4*reach,grips:got&&away<.2?2:0},()=>{
    if(got&&f<TAPS[2]+6){
      const foot=[mix(mix(x-10,36,reach),11,hold),mix(mix(y-9,-7,reach),-17,hold)]
      const lean=mix(mix(-PI*.32,0,reach),-PI/2,hold)
      haft(s,foot,lean,16,0)
    }
  })
}

function master(s,n,f){
  const hot=warmth(f),form=shape(f)
  const early=f<OUT[1]?0:1,out=OUT[f<BACK+9?0:1]
  const inFire=f<OUT[0]||f>=BACK+9&&f<OUT[1]
  const turn=.35*sin(2*PI*(f-1)/PUMP)
  if(inFire||f<out+10&&f>=out){
    // The iron lies in the coals; the smith turns it now and then.
    const go=f>=out?ease(out,out+3,f):0,come=f>=BACK+9&&f<OUT[1]?1-ease(BACK+9,BACK+13,f):0
    const [x,y,w]=way([[out+2,...HOME],[out+9,...ANVIL]],f)
    const pull=max(go,come)
    const side=f>=out+4
    const near=side?[x+8,y-15]:[x-8-2*sin(turn)*(1-pull),y-15+turn-2*pull]
    const far=side?[x+4,y-14]:[x-4,y-13.5+.5*turn]
    const tip=side?[x+16,y-20]:[mix(-43,x-18,pull),mix(-16.5,y-22,pull)]
    actor(s,n,22,f,[x,y],{near,far,left:!side,step:w,lean:2-2*pull,dip:1.5*(1-pull),nod:1-pull,boots:w||side?null:[[-4,.5,0],[3.5,-1,0]],grips:2},()=>{
      const show=!inFire||pull>.4
      if(show)iron(s,tip,form,hot,side?0:PI*0+.2)
      tongs(s,near,side?[tip[0]-3,tip[1]-1]:[tip[0]+3,tip[1]-1],2)
      slim(s,far,near,0x7a7480,0xb5afb8)
      if(!show){iron(s,[tip[0],tip[1]],form,hot,.15);embers(s,-41,-14.6,9,2,fire(f),f)}
    })
    return
  }
  if(f>=BACK&&f<BACK+9){
    const [x,y,w]=way([[BACK+1,...ANVIL],[BACK+8,...HOME]],f),side=f<BACK+3
    const near=side?[x+8,y-15]:[x-8,y-16],tip=side?[x+16,y-20]:[x-17,y-21]
    actor(s,n,22,f,[x,y],{near,far:side?[x+4,y-14]:[x-4,y-14],left:!side,step:w,lean:1,grips:2},()=>{
      iron(s,tip,form,hot);tongs(s,near,side?[tip[0]-3,tip[1]-1]:[tip[0]+3,tip[1]-1],2)
    })
    return
  }
  if(f<DIP){
    const hits=HITS[early]
    // His light hammer answers the sledge, half a beat later.
    const u=f-hits[0]-BEAT/2,lift=f<hits[0]+4||f>hits.at(-1)+2?.35:swing(u,BEAT,3)
    const small=.35+.65*lift,angle=-PI*(.02+.5*small)
    const fist=[mix(1,-3.5,small),mix(-20,-31,small)]
    const jump=hits.reduce((a,h)=>max(a,f>=h&&f<h+3?[1,.6,.2][f-h]:0),0)
    const near=[-1.5,-14-jump*.6]
    actor(s,n,22,f,ANVIL,{near,far:fist,lean:1.5+1.2*(1-small),dip:1+(1-small),nod:1,boots:[[-4.5,.5,0],[4,-1,0]],grips:2},()=>{
      iron(s,[FACE[0],FACE[1]-jump*.5],form,hot,.05*(blows(f).length%2?1:-1))
      tongs(s,near,[FACE[0]-3.5,FACE[1]-1],2)
      const contact=[...hits.map(h=>[h,18,1]),...hits.slice(0,-1).map(h=>[h+BEAT/2,8,.6])]
      for(const [h,k,force] of contact)if(f>=h&&f<h+8)sparks(s,[FACE[0]+1,FACE[1]-2],f-h+.7,round(k*(.4+hot)),h%7,force)
      const tip=haft(s,fist,angle,7,2.5)
      hammerhead(s,tip,angle,4,3)
    })
    return
  }
  // The bath in front of the anvil, then the head goes onto its haft.
  const g=f-DIP
  if(f<FIT){
    const down=ease(0,4,g)-ease(17,22,g),[wx,wy]=[TUB[0],TUB[1]-6]
    const tip=[mix(FACE[0],wx,ease(0,3,g)-ease(18,23,g)),mix(FACE[1]-3,wy+2+1.2*sin(g*.8)*down,down)]
    const near=[mix(-1.5,-3.5,down),mix(-15,-6,down)]
    const under=down>.75
    actor(s,n,22,f,[-10,5],{near,far:[near[0]-4,near[1]-2.5],lean:1+3*down,dip:1+4*down,nod:1,boots:[[-4.5,.5,0],[4,-1,0]],grips:2},()=>{
      if(!under)iron(s,tip,1,hot,.6*down)
      tongs(s,near,[tip[0]-2.5,tip[1]-1],2)
      slim(s,[near[0]-4,near[1]-2.5],near,0x7a7480,0xb5afb8)
    })
    return
  }
  const lay=ease(FIT,FIT+8,f),taken=f>=TAPS[2]+6,end=ease(TAPS[2]+6,TAPS[2]+13,f)
  const k=TAPS.filter(h=>f>=h).length,rate=TAPS[1]-TAPS[0]
  const lift=f<TAPS[0]-8?0:f>TAPS[2]+2?0:f<TAPS[0]?swing(f-TAPS[0]+rate,rate,3)*1:swing(f-TAPS[0],rate,3)
  const seat=[11,-32+k*.9]
  if(!taken){
    const angle=-PI*(.06+.42*lift)
    const strike=ease(TAPS[0]-10,TAPS[0]-4,f)
    const fist=[mix(-1,3.5,strike)-3*lift*strike,mix(-22,-34.5+k*.8,strike)-3.5*lift*strike]
    const head=[mix(FACE[0],seat[0],lay),mix(FACE[1]-3,seat[1],lay)]
    const near=[mix(-1.5,2.5,lay)*(1-strike)+strike*0,mix(-15,-29,lay)*(1-strike)+strike*-17]
    actor(s,n,22,f,[-7,2],{near,far:fist,lean:2,dip:-lift*.5,nod:-1,boots:[[-4.5,.5,0],[4,-1,0]],grips:2},()=>{
      iron(s,head,1,0,0)
      if(strike<.4)tongs(s,near,[head[0]-3,head[1]],2)
      if(strike>.05){const tip=haft(s,fist,angle,7,2.5);hammerhead(s,tip,angle,4,3)}
    })
    return
  }
  // The finished axe stays in his hands.
  const x=-7,hand=[mix(3,1,end),mix(-24,-15,end)],lean=-PI*mix(.5,.36,end)
  actor(s,n,22,f,[x,2],{near:hand,far:[hand[0]+4.5*cos(lean),hand[1]+4.5*sin(lean)],lean:1,grips:2},()=>{
    axe(s,[hand[0]-3*cos(lean),hand[1]-3*sin(lean)],lean,17)
  })
}

function scene(s,n,f,active){
  yard(s,n,f,active)
  const o=active?open(f):.15
  bellows(s,n,...BLOW,o)
  rack(s,n,!f||f<DIP+12?3:2)
  if(!active||!f){
    stake(s);sledge(s,0)
    at(s,TUB[0]-23,TUB[1]-1,()=>trough(s))
    if(!f)return
    if(f<LAST-14)iron(s,FACE,shape(f),0)
    else axe(s,[-2,-17],-.12,17)
    return
  }
  const front=striker(s,n,f)
  stake(s)
  const second=f>=OUT[1],from=second?OUT[1]:OUT[0]
  // The sledge leans at the stump until the striker has it.
  const held=f>=from+13&&f<DIP+2&&!(f>=BACK+1&&f<OUT[1])
  if(!held)sledge(s,f)
  if(f>=FIT&&f<TAPS[2]+6||f>=OUT[0]&&f<BACK||f>=OUT[1]&&f<DIP+2){master(s,n,f);front()}
  else{front();master(s,n,f)}
  at(s,TUB[0]-23,TUB[1]-1,()=>trough(s))
  cloud(s,f,{x:TUB[0],y:TUB[1]-6,from:DIP+3,to:DIP+16,every:.7,life:16,rise:52,drift:10,size:8,spread:6,alpha:185})
}

sheet('toolkits',COUNT,(s,n,f)=>scene(s,n,f,true),(s,f,t,n)=>scene(s,n,f,false),true)
cues('toolkits',COUNT,[['fire',20/LAST],...HITS[0].map(t=>['anvil',(t-1)/LAST]),['fire',(BACK+20)/LAST],...HITS[1].map(t=>['anvil',(t-1)/LAST]),
  ['sizzle',(DIP+3)/LAST],...TAPS.map(t=>['hammer',(t-1)/LAST])])
