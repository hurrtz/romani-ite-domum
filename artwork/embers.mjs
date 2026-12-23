import {creel} from './ore.mjs'
import {actor,at,cues,sheet,sin,cos,ease,mix} from './yard.mjs'
import {woods} from './timber-frame.mjs'
import {tint} from './pixels.mjs'
import {wearer} from './identity.mjs'
import {cloud,flames,glowing,heat,noise,slim,sparks,swing,track,warm,way,STANCE} from './emberwork.mjs'

// Charcoal comes out of a clamp: wood under a coat of earth that may glow but
// not burn (2026-12-23; before, a fire hung in the grass). He charges it,
// closes the hole with earth, waits until the white smoke turns blue, opens it
// and rakes the charcoal out. One drawing is one piece.
const {round,floor,PI,max,min,sqrt}=Math
const COUNT=320,LAST=COUNT-2
const CLAMP=[-39,0],HOLE=[-24,-4.5],SPOIL=[-9,13],HEAP=[-15,4],BASKET=[-29,9]
const STACK=[42,-3],HERE=[1,4]
const FEED=27,CLOSE=[50,64,78],PAT=[90,99],OPEN=124,DRAWS=[136,148,160,172,184],LOADS=[214,236,258],DUMP=11,END=280,LIFT=300
const EARTH=[[0x5d4330,0x7a5a3d,0x94704b],[0x80603a,0xa58150,0xc09c66],[0x4b4233,0x665a43,0x7d7153],[0x5f4a33,0x7d6444,0x977c55],[0x554632,0x705e41,0x887452]]
const earth=n=>EARTH[wearer(n)]
const share=f=>DRAWS.filter(h=>f>=h+4).length/DRAWS.length
const filled=f=>LOADS.filter(h=>f>=h+DUMP).length/LOADS.length
// The hole: open while he charges it, closed with three shovels of earth.
const gap=f=>f>=OPEN?ease(OPEN,OPEN+2,f):1-CLOSE.filter(h=>f>=h+8).length/CLOSE.length
const glow=f=>f>=OPEN?mix(.95,.5,ease(OPEN+10,LOADS[0],f)):mix(.55,1,ease(FEED+2,FEED+7,f))

function mound(s,n,f){
  at(s,...CLAMP,()=>{
    const c=earth(n),w=42,h=43
    s.fine(()=>{
      s.ellipse(1,2,w+4,9,0x211810,100)
      for(let i=-w;i<=w;i++){
        const q=sqrt(1-(i/(w+.6))**2),top=round(h*q**1.15+2*noise(floor(i/4),2)),low=round(7*q)
        for(let j=-top;j<=low;j++){
          const v=(low-j)/(low+top),clod=noise(floor((i+3*noise(floor(j/2)))/3),floor(j/2)+n)
          const side=i/w,lit=(v>.55?14:2)+(side<-.25?8:side>.35?-20:0)-(v<.16?14:0)
          const edge=j===-top||j===low||Math.abs(i)===w
          s.dot(i,j,edge?0x241a22:tint(c[clod<.12?0:clod<.88?1:2],lit+round(16*clod-8)+round(10*noise(i,j)-5)))
        }
        // The ends of the billets show at the foot, where the coat is thin.
        if((i+42)%6===0&&Math.abs(i)<w-5&&!(i>16&&i<37)){
          const y=low-4-(i%4===0?1:0),p=woods(s.joinery??n)
          s.ellipse(i,y,2,2,0x241a22);s.ellipse(i,y,1,1,p[4]);s.dot(i,y,p[2])
        }
      }
      // Turf patches keep the earth on the wood.
      for(let k=0;k<13;k++){
        const i=round(-34+68*noise(k,6)),q=sqrt(1-(i/w)**2),j=round(-h*q*(.2+.62*noise(k,7)))
        for(let a=-3;a<=3;a++)s.line(i+a,j-round(2*noise(a,k)),i+a,j+1,a%2?0x55713a:0x6d8a45)
      }
      // The flue at the top.
      s.ellipse(0,-h,8,3,0x241a22);s.ellipse(0,-h,6,2,f?heat(.42+.1*sin(f*.8)):0x33221f)
    })
  })
  const open=f?gap(f):1,x=HOLE[0],y=HOLE[1]
  s.fine(()=>{
    const a=round(2*x),b=round(2*y)
    if(open>.05){
      s.ellipse(a,b,9,8,0x33221c);s.ellipse(a,b,8,7,0x1d1418)
      if(f){const p=glow(f);s.ellipse(a,b+1,6,5,heat(.5*p));s.ellipse(a-1,b+2,4,3,heat(.86*p));for(let i=0;i<7;i++)s.dot(a-5+round(11*noise(i,1)),b-2+round(8*noise(i,2)),heat(p*(.7+.3*sin(f*.7+i*2))))}
    }
    // Every shovel of earth covers one more third, from below.
    if(open<.99){
      const c=earth(n),r=round(15*(1-open))
      for(let j=0;j<=r;j++)for(let i=-9;i<=9;i++){
        const v=b+8-j;if((i/9.5)**2+((v-b)/8.6)**2>1.05)continue
        s.dot(a+i,v,tint(c[noise(floor(i/3),floor(j/3)+5)<.4?0:1],round(10*noise(i,j)-9)-(j===r?-12:0)))
      }
    }
  })
  if(f&&open>.5){flames(s,x-.5,y+2.5,6,8*glow(f)*(f<OPEN?1:.55),f,1);warm(s,x+6,y+2,22,.55*glow(f)*open)}
}

function lump(s,x,y,k,hot=0){
  const a=round(x),b=round(y),t=v=>glowing(v,hot)
  const w=2+k%2
  s.poly([[a-w,b],[a-w+1,b-3],[a+w-1,b-4],[a+w+1,b-1],[a+w-1,b+1],[a-w,b+1]],t(0x2b2835),hot>.3?0x5c2018:0x16121c)
  s.line(a-w+1,b-2,a+w-2,b-3,t(0x747b8e));s.line(a-w+1,b-1,a+w-1,b-1,t(0x454657))
}
// Lumps lie on lumps: the lowest row first, each row one shorter.
const PLACES=[0,1,2,3].flatMap(r=>Array.from({length:6-r},(_,i)=>[(i-(5-r)/2)*5.2+2*noise(i,r)-1,-r*3.4-1.5*noise(r,i),r]))
function coal(s,[x,y],amount,hot=0,wide=1,shadow=true){
  if(amount<=0)return
  s.fine(()=>{
    if(shadow)s.ellipse(2*x,2*y+1,round(17*wide*min(1,.5+amount)),4,0x211810,96)
    for(const [i,[a,b,r]] of PLACES.slice(0,round(PLACES.length*amount)).entries())lump(s,2*x+a*wide,2*y+b,i,max(0,hot*(.6+.6*noise(i,3))-.12*r))
  })
}
function spoil(s,n,left){
  s.fine(()=>{
    const c=earth(n),[x,y]=[2*SPOIL[0],2*SPOIL[1]],w=round(9+7*left),h=round(3+10*left)
    s.ellipse(x,y+1,w+3,4,0x211810,96)
    for(let i=-w;i<=w;i++){const q=sqrt(1-(i/(w+.5))**2),t=round(h*q),l=round(3*q);for(let j=-t;j<=l;j++)s.dot(x+i,y+j,j===-t||j===l||Math.abs(i)===w?0x2c1f1c:tint(c[noise(floor(i/3),floor(j/2))<.4?0:1],(j<-t*.4?14:-4)+round(10*noise(i,j)-5)))}
  })
}
function logs(s,[x,y],count){
  s.fine(()=>{
    const p=woods(s.joinery??0),a=round(2*x),b=round(2*y)
    for(let k=0;k<count;k++){
      const [i,j]=[[0,0],[3,-6],[-2,-11]][k],w=11
      s.rect(a+i-w-1,b+j-4,2*w+2,8,0x241a22)
      for(let q=0;q<6;q++)s.line(a+i-w,b+j-3+q,a+i+w,b+j-3+q,[p[4],p[3],p[3],p[2],p[2],p[1]][q])
      for(let q=0;q<4;q++)s.line(a+i-w+3+q*5,b+j-2+q%3,a+i-w+6+q*5,b+j-2+q%3,p[1])
      s.ellipse(a+i-w,b+j,3,4,0x241a22);s.ellipse(a+i-w,b+j,2,3,p[4]);s.ellipse(a+i-w,b+j,1,1,p[2])
    }
  })
}
function stack(s,rows){
  // Split wood between two posts.
  s.fine(()=>{
    const p=woods(s.joinery??0),[x,y]=[2*STACK[0],2*STACK[1]]
    s.ellipse(x,y+3,30,6,0x211810,96)
    for(let r=0;r<rows;r++)for(let i=0;i<6-(r%2);i++){
      const u=x-20+i*8+(r%2)*4,v=y-1-r*7
      s.ellipse(u,v,4,4,0x241a22);s.ellipse(u,v,3,3,p[noise(i,r)<.5?4:3]);s.ellipse(u,v,1,1,p[2]);s.dot(u+1,v+2,p[1])
    }
    for(const u of [-27,26]){s.rect(x+u-1,y-32,4,36,0x241a22);s.rect(x+u,y-31,2,34,p[3]);s.line(x+u,y-31,x+u,y+2,p[4])}
  })
}

// A tool is its working end T and the direction from the hands to it. Both
// hands stay on the haft, `near` and `far` say how far up.
const grasp=([x,y,a,near,far])=>[[x-near*cos(a),y-near*sin(a)],[x-far*cos(a),y-far*sin(a)]]
const wood3=s=>{const p=woods(s.joinery??0);return [p[3],p[4]]}
function shovel(s,[x,y,a,near,far],load=null){
  const c=cos(a),d=sin(a),p=(t,o)=>[2*(x-t*c)-o*d,2*(y-t*d)+o*c]
  slim(s,[x-(far+3)*c,y-(far+3)*d],[x-6*c,y-6*d],...wood3(s))
  s.fine(()=>{
    // A blade of wood with an iron edge.
    s.poly([p(7,-3),p(5.5,-5),p(.6,-5),p(-.4,-2),p(-.4,2),p(.6,5),p(5.5,5),p(7,3)],wood3(s)[0],0x241a22)
    s.poly([p(1.6,-4),p(0,-2),p(0,2),p(1.6,4)],0x918894,0x4c4557);s.line(...p(6,0),...p(2.4,0),wood3(s)[1])
    if(load)load(p)
  })
}
function rake(s,[x,y,a,near,far]){
  slim(s,[x-(far+3)*c0(a),y-(far+3)*sin(a)],[x,y],...wood3(s))
  s.fine(()=>{
    const u=round(2*x),v=round(2*y)
    s.line(u-5,v-3,u+5,v+2,0x241a22);s.line(u-5,v-2,u+5,v+3,0x918894);s.line(u-5,v-1,u+5,v+4,0x241a22)
    for(const k of [-5,-1,3])for(const o of [0,1])s.line(u+k+o,v+round(k*.5)+1,u+k+o,v+round(k*.5)+6,o?0xb5afb8:0x241a22)
  })
}
const c0=cos
const RACK=[[13,-19],[17,-18]]
const stored=(s,tool,k)=>tool(s,[RACK[k][0]+(k?1:2),k?-19:2.5,k?-PI/2+.1:PI/2+.05,16,k?17:19])
function rack(s){
  // A forked post holds the tools that he does not need.
  slim(s,[19,1],[19,-15],...wood3(s));slim(s,[10,1],[10,-15],...wood3(s));slim(s,[9,-13],[20,-13],...wood3(s))
}

const SCOOP=[[0,-19,-1,2.5,18,26],[4,-13.5,10,2.15,19,27],[6,-11,11,2.2,19,27],[9,-14,-5,2.9,18,26]]
function throwing(s,n,f,g,keys,load,feet=HERE,extra=null){
  const [x,y,a,near,far]=track(keys,g),tool=[x,y,a,near,far],[p,q]=grasp(tool),deep=ease(3,10,y)
  actor(s,n,6,f,feet,{near:p,far:q,left:true,lean:1.5+2.5*deep+max(0,(-15-x)*.22),dip:1+4*deep,nod:1,boots:STANCE,grips:2},()=>{
    shovel(s,tool,load);if(extra)extra()
  })
}
const REST=[-13,4,2.35,17,25]

function man(s,n,f){
  if(f<44){
    const [x,y,w]=way([[9,28,4],[FEED-5,-6,5]],f),up=ease(1,8,f),push=ease(FEED-4,FEED+2,f)-ease(FEED+4,FEED+10,f),gone=f>=FEED+2
    const load=[mix(mix(STACK[0]-9,x-10,up),HOLE[0]+7,push),mix(mix(-6,y-14,up),HOLE[1]+1,push)-2*sin(PI*up)*(up<1)]
    const back=ease(FEED+8,FEED+16,f),stepx=way([[FEED+9,-6,5],[FEED+13,...HERE]],f)
    const p=w||f<FEED?[x,y]:[stepx[0],stepx[1]]
    actor(s,n,6,f,p,{near:gone?[mix(load[0]+3,p[0]-4,back),mix(load[1],p[1]-12,back)]:[load[0]+3,load[1]+2],far:gone?[mix(load[0]+6,p[0]+1,back),mix(load[1]-3,p[1]-13,back)]:[load[0]-3,load[1]+1],
      left:true,step:w||stepx[2],lean:2+2.5*(1-up)+3*push,dip:.8+4*(1-up)+3.5*push,nod:1,boots:w||stepx[2]||p[0]===x&&f<9?null:STANCE,grips:gone?0:2},()=>{if(!gone)logs(s,load,3)})
    return
  }
  if(f<CLOSE.at(-1)+12){
    // Earth on the hole: dig, lift, throw, three times.
    const k=max(0,CLOSE.findLastIndex(h=>f>=h)),g=f-CLOSE[k]
    const keys=[[0,...REST],[3,-10,10,2.12,18,26],[4,-9.5,12,2.12,18,26],[7,-15,-2,2.8,17,25],[9,HOLE[0]+5,HOLE[1]-1,3,17,25],[10,HOLE[0]+5.5,HOLE[1]-.5,3,17,25],[14,...REST]]
    const seize=[[-6,14.5,-16.5+19,PI/2+.05,16,19],[0,...REST]]
    throwing(s,n,f,g,g<0?seize:keys,g>=4&&g<9?p=>{const c=earth(n);s.ellipse(...p(3,0).map((v,i)=>v-(i?2:0)),5,3,0x2c1f1c);s.ellipse(...p(3,0).map((v,i)=>v-(i?3:0)),4,2,c[2])}:null)
    // The clods fly the last bit.
    if(g>=9&&g<12)s.fine(()=>{for(let i=0;i<9;i++){const t=(g-8.4)/3,u=2*(HOLE[0]+5-6*t)+8*noise(i,4)-4,v=2*HOLE[1]-3+9*t*t+8*noise(i,5)-4;s.rect(u,v,2,2,earth(n)[i%3])}})
    return
  }
  if(f<106){
    // Two pats with the back of the blade.
    const h=f<PAT[1]-2?PAT[0]:PAT[1],l=f-PAT[1]>2?.5*ease(PAT[1]+1,PAT[1]+6,f):swing(f-h,9,2)
    const tool=[HOLE[0]+3+4*l,HOLE[1]-1-9*l,PI-.12-.3*l+.6*l,17,25],[p,q]=grasp(tool)
    actor(s,n,6,f,HERE,{near:p,far:q,left:true,lean:3-1.5*l,dip:1.5-l,nod:1,boots:STANCE,grips:2},()=>shovel(s,tool))
    return
  }
  if(f<OPEN-6){
    // He changes the shovel for the rake and looks at the smoke: it is blue.
    const put=ease(106,111,f),take=ease(111,117,f)
    const a=track([[106,HOLE[0]+6,HOLE[1]-5,2.96,17,25],[111,-8,3,2.1,17,25]],f)
    const b=track([[111,-9,3,2.2,18,26],[117,-17,-8,2.8,19,27]],f),tool=f<111?a:b,[p,q]=grasp(tool)
    actor(s,n,6,f,HERE,{near:p,far:q,left:true,lean:1,dip:.5+.4*sin(PI*put)*(1-take),nod:-1,boots:STANCE,grips:2},()=>(f<111?shovel:rake)(s,tool))
    return
  }
  if(f<DRAWS.at(-1)+12){
    // The rake goes in, bites and comes back with the weight of the body.
    const first=f<DRAWS[0]-6,k=max(0,DRAWS.findLastIndex(h=>f>=h-6)),g=first?f-OPEN:f-DRAWS[k]
    const inn=[HOLE[0]+1,HOLE[1]+1,PI-.36,19,27],out=[HEAP[0]+1,HEAP[1]-2,2.42,18,26]
    const keys=first?[[-6,-17,-8,2.8,19,27],[-3,-15,-12,2.95,18,26],[0,HOLE[0]+2,HOLE[1]-2,PI-.3,19,27],[2,HOLE[0]+2,HOLE[1]+1,PI-.3,19,27],[6,...inn]]
      :[[-6,out[0],out[1]-3,...out.slice(2)],[-1,...inn],[1,inn[0],inn[1]+1,...inn.slice(2)],[5,...out],[6,out[0],out[1]-3,...out.slice(2)]]
    const tool=track(keys,g),[p,q]=grasp(tool),pull=first?0:ease(1,5,g)
    actor(s,n,6,f,HERE,{near:p,far:q,left:true,lean:first?2:mix(4,-1,g<1?1-ease(-6,-1,g):pull),dip:first?1.4:mix(2.4,1.6,pull)+sin(PI*pull),nod:1,boots:STANCE,grips:2},()=>{
      if(!first&&g>=1&&g<=5)s.fine(()=>{for(let i=0;i<5;i++)lump(s,2*tool[0]-3+3.4*i-7*noise(i,k),2*tool[1]+7-3*noise(k,i),i,.9-.1*g)})
      rake(s,tool)
    })
    return
  }
  if(f<END){
    const k=max(0,LOADS.findLastIndex(h=>f>=h-2)),g=f-LOADS[k]
    const change=DRAWS.at(-1)+12
    if(f<LOADS[0]-2){
      // Rake away, shovel again.
      const half=change+5,tool=f<half?track([[change,HEAP[0]+1,HEAP[1]-5,2.42,18,26],[half,-7,3,2.1,18,26]],f):track([[half,-7,3,2.1,17,25],[LOADS[0]-2,...REST]],f),[p,q]=grasp(tool)
      actor(s,n,6,f,HERE,{near:p,far:q,left:true,lean:1,dip:1,nod:1,boots:STANCE,grips:2},()=>(f<half?rake:shovel)(s,tool))
      return
    }
    const over=[BASKET[0]+6,BASKET[1]-7.5,2.85,18,26]
    const keys=[[-2,...REST],[3,HEAP[0]+1,HEAP[1]+1,2.5,18,26],[5,HEAP[0]-2,HEAP[1]+.5,2.6,18,26],[9,...over],[DUMP-1,over[0]-1,over[1],...over.slice(2)],[DUMP+1,over[0]-2,over[1]+2.5,2.6,19,27],[DUMP+4,...over],[20,...REST]]
    throwing(s,n,f,g,keys,g>=4&&g<DUMP?p=>{for(let i=0;i<6;i++){const [u,v]=p(1.4+i%3*2,i<3?-2:2);lump(s,u,v-2-(i<3?2:0),i,.0)}}:null,HERE,()=>{
      if(g>=DUMP&&g<DUMP+4)s.fine(()=>{for(let i=0;i<7;i++){const t=(g-DUMP+.4)/4;lump(s,2*BASKET[0]+8-10*t*noise(i,2)+7*noise(i,1)-3,2*BASKET[1]-14+11*t*t+5*noise(i,6),i,0)}})
    })
    return
  }
  // The full basket: down on the knees, up with the back, home.
  const [x,y,w]=way([[END+6,...HERE],[END+13,-14,8]],f),down=ease(END+11,END+17,f),up=ease(LIFT,LIFT+12,f)
  const tool=track([[END-2,...REST],[END+6,-9,3,1.9,17,20]],f),holding=f<END+6,[p,q]=grasp(tool)
  const load=[mix(BASKET[0],x-10,up),mix(BASKET[1],y-15,up)-1.5*sin(PI*up)]
  actor(s,n,6,f,[x,y],{near:holding?p:[mix(x-5,load[0]+6,down),mix(y-13,load[1]-.5,down)],far:holding?q:[mix(x-6,load[0]-4,down),mix(y-14,load[1]+.5,down)],left:true,step:w,
    lean:1+4*down*(1-up)-.8*up,dip:.6+5*down*(1-up)+.6*up,nod:1,boots:holding||w?null:STANCE,grips:holding||down>.8?2:0},()=>{
    if(holding)shovel(s,tool)
    if(f>=LIFT)basket(s,load,1)
  })
}
function basket(s,p,fill){
  creel(s,p)
  if(fill>0)coal(s,[p[0],p[1]+1.2-.8*fill],.45+.5*fill,0,.72,false)
}

function scene(s,n,f,active){
  const run=active&&f
  stack(s,f>=9||!f&&false?3:4)
  mound(s,n,f)
  // White smoke while the wood gives off its water, blue when it is done.
  if(run){
    cloud(s,f,{x:CLAMP[0],y:-22,from:-40,to:104,every:2,life:34,rise:46,drift:16,size:10,color:0xe6e4dc,alpha:120,spread:4})
    cloud(s,f,{x:CLAMP[0],y:-22,from:105,to:COUNT,every:3,life:30,rise:44,drift:14,size:6,color:0x9fb2cc,alpha:85,spread:3})
    for(const [i,[x,y]] of [[-54,-12],[-33,-17]].entries())cloud(s,f,{x,y,from:-30+i,to:112,every:4,life:20,rise:22,drift:8,size:4,color:0xe6e4dc,alpha:90,seed:i+2,spread:1})
  }
  rack(s)
  const has=run?(f>=46&&f<111||f>=DRAWS.at(-1)+17&&f<END+6?'shovel':f>=111&&f<DRAWS.at(-1)+17?'rake':''):''
  if(has!=='rake')stored(s,rake,1)
  if(has!=='shovel')stored(s,shovel,0)
  const dug=CLOSE.filter(h=>f>=h+4).length
  if(f)coal(s,HEAP,share(f)*(1-.33*LOADS.filter(h=>f>=h+4).length-(f>LOADS[2]+4?.01:0)),.75*(1-ease(DRAWS[1],LOADS[0]-4,f)))
  if(!run||f<LIFT)basket(s,BASKET,f?filled(f):0)
  spoil(s,n,1-dug*.3)
  if(!run)return
  man(s,n,f)
  sparks(s,[HOLE[0]+2,HOLE[1]],f-FEED-3,14,2,.5);sparks(s,[HOLE[0]+2,HOLE[1]],f-OPEN,12,4,.5)
}

sheet('charcoal',COUNT,(s,n,f)=>scene(s,n,f,true),(s,f,t,n)=>scene(s,n,f,false),true,8)
const cue=h=>(h-1)/LAST
cues('charcoal',COUNT,[['planks',cue(FEED+1)],['fire',cue(FEED+5)],...CLOSE.map(h=>['dig',cue(h+4)]),['fire',cue(OPEN)],
  ...DRAWS.map(h=>['rake',cue(h+1)]),...LOADS.map(h=>['sift',cue(h+DUMP)])])
