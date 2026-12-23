import {sheet,cues} from './yard.mjs'
import {keyed,person,bar,shape,along,drawknife,ribbon,falling,litter,shadow,noise,shade,
  timber,fresh,fine,ease,mix,clamp,round,sin,cos,PI,abs,floor,min,max,hypot} from './handwork.mjs'

// One bow from the stave (owner, 2026-12-23). The bowyer takes a stave out of
// the stand, lays it against the stop of a high narrow bench and draws the
// knife towards himself, three long pulls. Then the bow goes over the head of
// the tiller post and he pulls the cord down to see whether both limbs bend
// alike, strings it over his foot, tries the draw, lets it down slowly and
// stands it in the rack. Fourteen seconds, so nothing is played again.
const COUNT=128
const PULL=[21,33,45],TILLER=[70,80],STRUNG=95,DRAWN=104,GO=110,SET=122
const STAND=[-44,1],TAKES=[-33,5],HOME=[-19,4],POST=[13,1],HEAD=-22.4,TOP=-12,BY=[2,7],RACK=[42,0]
const PIECE=[-14.6,TOP-1.4]
const LONG=26
const CORD=0xf7e8bd

// ---- the bow ----
// Seen from the side: the middle, the direction from the upper to the lower
// tip, how far the limbs are bent (0 is a straight stave) and to which side.
export function bow(s,[x,y],angle,{bend=0,side=1,string=null,half=.95,long=LONG}={}){
  const c=cos(angle),d=sin(angle),h=long/2
  const at=u=>{const a=u*h*(1-.16*bend*u*u),b=side*bend*8*u*u*(1-.18*abs(u));return [x+a*c-b*d,y+a*d+b*c]}
  const points=[];for(let i=0;i<=56;i++)points.push(at(i/28-1))
  const tips=[points[0],points.at(-1)]
  if(string){
    // Up to the hand and down again, or one straight line between the tips.
    const via=string===true?[]:[string]
    s.fine(()=>{const way=[tips[0],...via,tips[1]];for(let i=1;i<way.length;i++){
      const [a,b]=[way[i-1],way[i]].map(p=>p.map(v=>round(2*v)))
      s.line(...a,...b,CORD)
    }})
  }
  const xs=points.map(p=>2*p[0]),ys=points.map(p=>2*p[1])
  shape(s,[min(...xs)-3,min(...ys)-3,max(...xs)+3,max(...ys)+3],(px,py)=>{
    let best=99,k=0
    for(let i=0;i<points.length;i++){const e=hypot(2*points[i][0]-px,2*points[i][1]-py);if(e<best){best=e;k=i}}
    const u=abs(k/28-1),w=2*half*(1-.42*u)
    if(best>w+.2)return null
    if(u<.13)return u>.1?0x8f4329:0x6d2d20
    if(u>.955)return 0xf2f0e2
    const [cx,cy]=points[k],lit=(px-2*cx)*.6+(py-2*cy)*.8
    return lit<-.4?fresh[4]:lit>.7?fresh[2]:fresh[3]
  },0x3a2017)
  return tips
}
// The rough stave: split wood with its bark on the back.
function stave(s,p,angle,f){
  const cut=[0,...PULL.map(t=>t)].filter((t,i)=>i&&f>=t+8).length,k=PULL.find(t=>f>=t&&f<t+8),open=k===undefined?0:(f-k)/7
  const half=u=>{
    // Each pull makes it slimmer from the far end towards him.
    const here=(k!==undefined&&u>LONG*(1-.72*open)-1)?cut+1:cut
    return mix(1.75,1,here/3)*(1-.26*abs(u/LONG-.5)*2*here/3)
  }
  bar(s,p,angle,LONG,half,fresh,{line:0x3a2017,paint:(u,v)=>{
    const here=(k!==undefined&&u>LONG*(1-.72*open)-1)?cut+1:cut
    if(v>.35)return 0x6a4527
    if(here===0)return noise(floor(u*1.4),floor(v*2))<.35?0x8a5a30:0xa87444
    if(here===1)return noise(floor(u*.9),floor(v*2)+3)<.3?0xa87444:undefined
  }})
}

// ---- furniture ----
function stand(s,left){
  const [x,y]=STAND
  shadow(s,x,y+1,8,2.2)
  for(const d of [-6,6])bar(s,[x+d,y],-PI/2,17,.9,timber)
  bar(s,[x-7,y-15],0,14,.8,timber)
  for(let i=0;i<left;i++)bar(s,[x-5+[0,7.4,2.6,10,5][i],y+1+(i%2)*.8],-PI/2+[.09,-.06,-.03,-.12,.04][i],LONG+(i*7%3)-1,1.1,timber,{line:0x2b1a14,paint:(u,v)=>
    v>.3?undefined:u>LONG-2.4?0xe0b270:noise(floor(u*1.1),i)<.45?0xa87444:0xc08548})
  bar(s,[x-7,y-6],0,14,.9,timber)
}
function bench(s){
  const left=-12,right=15,t=round(2*TOP)
  shadow(s,(left+right)/2,3,15,2.4)
  for(const [u,k] of [[left+3,-.16],[right-4,.14]])bar(s,[u+k*12,2],-PI/2-k,-TOP+1,.95,timber)
  for(const [u,k] of [[left+5,-.16],[right-7,.14]])bar(s,[u+k*12,4.4],-PI/2-k,-TOP+4,1.15,timber)
  shape(s,[2*left-3,t-3,2*right,t+4],(a,b)=>{
    const d=t-b
    if(d>0)return a>=2*left-d&&a<=2*right-d&&d<=3?(d===3?timber[4]:noise(a>>3,d)<.25?timber[2]:timber[3]):null
    return a>=2*left&&a<=2*right?(d===0?timber[4]:shade(timber.slice(1),.45+.3*(noise((a>>3)+d,1)-.5)+d*.05)):null
  },timber[0])
}
// The post stands behind the end of the bench. Its lower notch holds the end
// of the stave, the fork on its head the grip of the bow.
function post(s){
  const [x,y]=POST
  bar(s,[x,y+1],-PI/2,y+1-HEAD,1.35,timber)
  for(const d of [-1.5,1.5])bar(s,[x+d,HEAD+.6],-PI/2+d*.16,2.6,.6,timber)
  bar(s,[x-2.4,TOP-2.8],0,4.2,.75,timber);bar(s,[x-2,TOP+.2],0,3.6,.6,timber)
}
function rack(s,done){
  const [x,y]=RACK
  shadow(s,x,y+1,10,2.4)
  for(const d of [-8.5,8.5])bar(s,[x+d,y+1],-PI/2,24,.95,timber)
  bar(s,[x-10,y-20],0,20,.9,timber)
  bow(s,[x+7,y-14.4],PI/2,{bend:.42,string:true})
  if(done)bow(s,HUNG,PI/2,{bend:.42,string:true})
  bar(s,[x-9,y-1.4],0,18,1.1,timber)
}
const HUNG=[RACK[0]-.6,RACK[1]-14.4]

// ---- what happens when ----
const pulled=f=>max(...TILLER.map(t=>f<t-1||f>t+8?0:keyed(f,[[t-1,0],[t+3,1,'out'],[t+5,1],[t+8,.1]])))

function scene(s,n,f,people){
  stand(s,!f||f<5?5:4)
  rack(s,f>=SET)
  litter(s,[-10,8],[12,3.2],38,f&&f<PULL[2]+10?[.35,.55,.8][PULL.filter(t=>f>=t+10).length]:1,{seed:4})
  post(s)
  bench(s)
  const idle=!f||f<PULL[0]-5||f>PULL[2]+13
  if(idle)drawknife(s,[-8,TOP-.4],[-1,TOP-2])
  if(!f)return
  if(!people){
    if(f>=16&&f<60)stave(s,PIECE,0,f)
    else if(f>=66&&f<89)bow(s,[POST[0],HEAD-.8],0,{bend:0})
    return
  }
  bowyer(s,n,f)
}

function bowyer(s,n,f){
  if(f<16){
    // A stave from the stand, turned and laid down against the stop.
    const u=clamp((f-6)/5),at=[mix(TAKES[0],HOME[0],u),mix(TAKES[1],HOME[1],u)],down=ease(11,15.5,f)
    const p={at,left:f<6,lean:f<6?2.5:mix(0,4,down),dip:down,nod:.5}
    if(f>6&&f<11)p.walk=f-6
    if(f<6){
      const up=ease(3,6,f)
      p.near=[mix(-41,-39,up),mix(-15,-17,up)];p.far=[mix(-41,-39,up),mix(-22,-23,up)]
      if(f<2)p.near=[-38,-13]
      if(f>=5)person(s,n,15,f,p,()=>stave(s,[-39.6,2.4-2.6*up],-PI/2+.03,1));else person(s,n,15,f,p)
      return
    }
    // The upper end comes down in front of him until the piece lies flat.
    const angle=mix(-1.25,0,down),butt=[mix(at[0]+5,PIECE[0],down),mix(at[1]-6,PIECE[1],down)]
    p.near=along(butt,angle,mix(6.5,2.6,down));p.far=along(butt,angle,mix(12,9,down))
    person(s,n,15,f,p,()=>stave(s,butt,angle,1));return
  }
  if(f<PULL[2]+13){
    const start=PULL.filter(t=>t<=f).at(-1),k=start===undefined?f-PULL[0]:f-start
    const y=PIECE[1]-.9,far=[-1,y,9,3],near=[-15+3.4,y+.4,1,1.5]
    const v=start===undefined?keyed(k,[[-5,[-10,TOP-2,4,2]],[-3,[-6,TOP-3,5,2]],[0,far]]):k<12?keyed(k,[[0,far],[1,[-1,y+.3,9,3.4]],[7,near,'even'],[8,[near[0]-.4,near[1]-1.6,.5,1]],[12,start===PULL[2]?[-6,TOP-2,5,2]:far]]):[-6,TOP-2,5,2]
    const p={at:HOME,boots:[[-5,.6,0],[4.6,-.4,0]],lean:v[2],dip:v[3],nod:1.4,near:[v[0]-1.2,v[1]+1.8],far:[v[0]+1.6,v[1]-2.8]}
    if(k>7&&k<12&&start!==undefined){p.near[1]-=1.2;p.far[1]-=1.2}
    if(start===undefined&&f<PULL[0]-3)p.boots=undefined
    stave(s,PIECE,0,f)
    person(s,n,15,f,p,(a,b)=>{if(f>=PULL[0]-5)drawknife(s,a,b)})
    if(start===undefined)return
    if(k>=1&&k<8)ribbon(s,[v[0]-1,y+.5],(k-1)/6)
    if(k>=8)falling(s,k-7,[near[0]-1,TOP-1],8,{seed:start,drift:3,big:true,life:5})
    for(const [i,from,d] of [[0,2,-3],[1,4,-6],[2,6,-9]])if(k>=from&&k<12)falling(s,k-from+1,[d,TOP-.4],8,{seed:start+i+3,drift:3,big:i===1,life:12-from})
    return
  }
  if(f<TILLER[0]-1){
    // Round the bench with the slim bow and up on the post with it.
    const a=PULL[2]+13,u=clamp((f-a-1)/8),up=ease(a+9,TILLER[0]-2,f),at=[mix(HOME[0],BY[0],u),mix(HOME[1],BY[1],u)]
    const c=[mix(at[0]+9,POST[0],up),mix(at[1]-14,HEAD-.8,up)-1.5*sin(PI*up)],angle=mix(-.22,0,up)
    const p={at,lean:mix(.5,2,up),dip:0,nod:.5,near:along(c,angle,mix(-5,-6,up),1),far:along(c,angle,mix(3,1,up),1)}
    if(u>0&&u<1)p.walk=f-a
    person(s,n,15,f,p,()=>bow(s,c,angle,{bend:0}));return
  }
  if(f<TILLER[1]+9){
    // The cord hangs loose. He takes it in both hands and leans back into it.
    const u=pulled(f),bend=.95*u,c=[POST[0],HEAD-.8],h=LONG/2
    const tip=[h*(1-.16*bend),bend*8*.82],hand=[POST[0]-.5,mix(c[1]+6,-9.5,u)]
    const p={at:BY,boots:[[-4.8,.6,0],[4.8,-.4,0]],lean:mix(3,-1.5,u),dip:mix(0,3,u),nod:mix(0,-.5,u),near:[hand[0]-1.5,hand[1]],far:[hand[0]+1,hand[1]-.4]}
    if(f<TILLER[0]+1){const v=ease(TILLER[0]-2,TILLER[0]+1,f);p.near=[mix(7,p.near[0],v),mix(-21,p.near[1],v)];p.far=[mix(14,p.far[0],v),mix(-21,p.far[1],v)]}
    person(s,n,15,f,p,()=>{
      s.fine(()=>{for(const k of [-1,1])for(const [e,color] of [[1,0x6b4a2c],[0,CORD]])
        s.line(round(2*(c[0]+k*tip[0])),round(2*(c[1]+tip[1]))+e,round(2*hand[0]),round(2*hand[1])+e,color)})
      bow(s,c,0,{bend})
    });return
  }
  if(f<GO){
    // Stood on the foot and bent over the knee, the loop slides into its nock.
    const a=TILLER[1]+9,b=99,down=ease(a,a+3,f),lift=ease(STRUNG+1,b,f)
    const draw=f<b?0:keyed(f,[[b,0],[DRAWN,1,'out'],[DRAWN+2,1],[GO-1,0]])
    const strung=f>=STRUNG,bend=strung?.42+.5*draw:f<a+3?0:.5*ease(a+3,STRUNG-1,f)
    const low=[BY[0]+7,mix(HEAD+6,-10,down)],c=[mix(mix(POST[0],low[0],down),BY[0]+12-1.6*draw,lift),mix(low[1],-17,lift)]
    const angle=mix(mix(0,PI/2,down),PI/2,lift)
    const side=1
    const p={at:BY,boots:[[-4.8,.6,0],[4.8,-.4,0]]}
    p.lean=mix(mix(2,5,down),-.5-.8*draw,lift);p.dip=mix(3*down,0,lift);p.nod=mix(1.5,0,lift)
    // One hand presses the grip, the other works up the limb with the loop.
    const slide=ease(a+3,STRUNG-1,f)
    const grip=[c[0]-.4,c[1]],upper=[c[0]-1,c[1]-mix(4,9.5,slide)]
    const nocked=[mix(c[0]-3.6,BY[0]-3.4,draw),c[1]-1]
    p.far=[mix(upper[0],grip[0],lift),mix(upper[1],grip[1],lift)]
    p.near=[mix(grip[0],nocked[0],lift),mix(grip[1]+1,nocked[1],lift)]
    if(f<a+2){p.near=[mix(POST[0]-2,grip[0],down),mix(HEAD+4,grip[1]+1,down)];p.far=[mix(POST[0]+1,upper[0],down),mix(HEAD+3,upper[1],down)]}
    person(s,n,15,f,p,near=>bow(s,c,angle,{bend,side,string:!strung?null:draw>.03?near:true}))
    return
  }
  // To the rack, and stood between its rails.
  const to=[RACK[0]-13,RACK[1]+5],u=clamp((f-GO)/(SET-3-GO)),at=[mix(BY[0],to[0],u),mix(BY[1],to[1],u)],down=ease(SET-3,SET,f)
  const c=[mix(at[0]+9,HUNG[0],down),mix(at[1]-19,HUNG[1],down)],angle=mix(PI/2-.12,PI/2,down)
  const p={at,lean:mix(.5,3,down),dip:0,nod:.3,near:[c[0]-1,c[1]+2],far:[c[0]-1,c[1]-3]}
  if(u>0&&u<1)p.walk=f-GO
  if(f>SET){const v=ease(SET,SET+4,f);p.near=[mix(c[0]-1,at[0]+3,v),mix(c[1]+2,at[1]-12,v)];p.far=[mix(c[0]-1,at[0]+6,v),mix(c[1]-3,at[1]-14,v)];p.lean=3*(1-v)}
  person(s,n,15,f,p,()=>{if(f<SET)bow(s,c,angle,{bend:.42,side:1,string:true})})
}

sheet('staves',COUNT,(s,n,f)=>scene(s,n,f,true),(s,f)=>scene(s,0,f,false))
const heard=p=>(p-1)/(COUNT-2)
cues('staves',COUNT,[...PULL.map(p=>['scrape',heard(p+1)]),...TILLER.map(p=>['strain',heard(p)]),['stitch',heard(STRUNG)],['pull',heard(DRAWN-3)]])
