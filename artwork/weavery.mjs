import {sheet,tau,round,sin,cos,mix,clamp} from './yard.mjs'
import {tint} from './pixels.mjs'
import {woods,post,plank,brace} from './timber-frame.mjs'
import {wrap,noise,smooth,keys,walking,person,shade_,vessel,rod,veil} from './gestures.mjs'

// A weaver at an upright loom and a spinner with distaff and hand spindle, at
// nine pictures a second. The spinning wheel and the hinged beater went on
// 2026-12-23: nobody in antiquity had them. Romans, Celts and Northmen weave
// downwards on a loom whose warp is stretched by clay weights. On the Nile
// the warp runs between two beams and the cloth grows upwards. The Han loom
// is of the same shape, but a treadle rocks two arms that lift the heddles.
const COUNT=240,BEGIN=4,ROW=28,ROWS=6,CUT=BEGIN+ROW*ROWS
const CX=-34,HALF=17,HOME=[-37,6]
const thread=[0xad8370,0xffefcf],sky=0x65d9df,blue=0x2d99b2,deep=0x285578
const trim=[0xa13e2d,0x44368c,0x277159,0xd63121]
const hanging=n=>n!==1&&n!==3
const top=n=>hanging(n)?-62:-13
const grow=f=>f<=0?6:f>=CUT+34?6:6+[...Array(ROWS)].reduce((a,_,k)=>a+keys(f-BEGIN-k*ROW,[20,0],[21,3,'fast'],[24,3],[25,5,'fast']),0)
const fell=(n,f)=>top(n)+(hanging(n)?1:-1)*grow(f)

// The pattern belongs to the place on the cloth, not to the picture.
function pattern(n,i,j){
  const side=HALF-Math.abs(i),u=wrap(i,12),v=wrap(j,12)
  if(side<2)return deep
  if(side===2||v===1||v===4)return 0xffefcf
  if(side===3||v===2||v===3)return trim[n]
  const d=Math.abs(u-6)+Math.abs(v-8)
  if(d===3)return sky
  if(d===0)return 0xffefcf
  return (i+j)%3?blue:0x3288a3
}

// How far the heddle rod is pulled out: it changes with every row.
function lift(f){
  const c=wrap(f-BEGIN,ROW),k=Math.floor((f-BEGIN)/ROW)
  if(!f||f<BEGIN||f>=CUT)return 0
  return k%2?1-keys(c,[2,0],[6,1]):keys(c,[2,0],[6,1])
}
const rodAt=(n,f)=>(hanging(n)?-19:-53)+round(3*lift(f))

function loom(s,n,f){
  const p=woods(n),hang=hanging(n),l=lift(f),a=top(n),b=fell(n,f),rail=rodAt(n,f)
  const gone=f>=CUT+20,slack=f>CUT+5&&f<CUT+34?1:0
  shade_(s,CX/2,2,17,3.4)
  s.fine(()=>{
    for(const x of [CX-25,CX+24]){
      if(hang)brace(s,p,x+2,-40,x+(x<CX?-7:9),3)
      post(s,p,x-3,4,hang?70:74,7)
      if(!hang){plank(s,p,x-7,3,x+8,3,4,4)}
    }
    // The far beam, then the warp in two layers with the shed between them.
    if(hang)plank(s,p,CX-31,-66,CX+31,-66,6)
    else{plank(s,p,CX-30,-66,CX+30,-66,6);plank(s,p,CX-30,-11,CX+30,-11,7)}
    const from=hang?a+(gone?6:grow(f)):-60,to=hang?-5:a-(gone?6:grow(f))
    for(let i=-HALF+1;i<HALF;i++){
      const front=i&1,off=(front?1:-1)*(l>.5?1:0)
      for(let y=from;y<to;y++){
        const mid=1-Math.abs((y-rail)/18),bow=mid>0&&!slack?round(off*mid*1.4):0
        s.dot(CX+i+bow+(slack?round(sin(y*.3+i)*.8):0),y,front?y%9===0?0xd8c3a0:thread[1]:thread[0])
      }
    }
    if(hang)weights(s,n,f,l)
    else if(n===3)rocker(s,p,f,l,rail)
    // The heddle rod with its loops.
    for(let i=-HALF+2;i<HALF;i+=4)s.line(CX+i,rail-3,CX+i,rail+3,0xd9b98a)
  })
  rod(s,[(CX-22)/2,rail/2],[(CX+22)/2,rail/2],3)
  if(hang)rod(s,[(CX-24)/2,-5],[(CX+24)/2,-5],3)
  s.fine(()=>{
    const high=gone?6:grow(f)
    for(let j=0;j<high;j++)for(let i=-HALF;i<=HALF;i++){
      const y=hang?a+j:a-j
      s.dot(CX+i,y,tint(pattern(n,i,j),j===Math.ceil(high)-1?18:i>12?-14:0))
    }
    for(let i=-HALF;i<=HALF;i++)s.dot(CX+i,hang?a-1:a+1,0x2b1a18)
  })
}
// Rings of burnt clay pull every bundle of threads straight. They knock
// together when the shed changes.
function weights(s,n,f,l){
  const c=f>=BEGIN&&f<CUT?wrap(f-BEGIN,ROW):99
  const knock=c>=3&&c<13?sin((c-3)*1.6)*(1-(c-3)/10)*1.6:0
  for(const back of [1,0])for(let i=0;i<6;i++){
    const x=CX-15+i*6+(back?3:0)+round(knock*(i%2?1:.6)*(back?-.6:1)),y=back?-5:round(-1-l)
    s.ellipse(x,y,3,4,0x4a2018);s.ellipse(x,y,2,3,back?0xa24c2b:0xc76a3c)
    s.dot(x-1,y-2,back?0xc76a3c:0xf4b27c);s.dot(x,y-1,0x4a2018)
  }
}
// Two carved arms on top nod when the foot presses the treadle.
function rocker(s,p,f,l,rail){
  for(const x of [CX-21,CX+21]){
    s.line(x,-68+2*l,x,rail-1,0xd9b98a)
    plank(s,p,x-4,-70-round(2*l),x+5,-69+round(2*l),4,4)
  }
  s.line(CX+27,-66,CX+27,round(-3+2*l),0xb98a5a)
  plank(s,p,CX+8,round(1+2*l),CX+30,round(-1+2*l),3,4)
}

// The sword that beats the weft and the stick with the wound yarn.
const blade=[0x74472a,0xa8733c,0xd39b56,0xf0c887,0xffe7b4]
const sword=(s,[x,y],angle)=>{rod(s,[x-2,y-2*sin(angle)],[x+17*cos(angle),y+17*sin(angle)],4,blade)}
function bobbin(s,[x,y]){
  rod(s,[x-2,y],[x+4.5,y],2,blade)
  s.fine(()=>{for(let i=0;i<8;i++)for(let j=-2;j<=2;j++)s.dot(2*x+i,2*y+j,Math.abs(j)===2?deep:(i+j)%3?blue:sky)})
}
const LEANING=[[-30,-15],1.72]

function weaver(s,n,f){
  if(f>=CUT)return taking(s,n,f)
  const c=f<BEGIN?0:wrap(f-BEGIN,ROW),k=Math.floor((f-BEGIN)/ROW),right=k%2===0
  const y=fell(n,f)/2,d=hanging(n)?1:-1,rail=rodAt(n,f)/2
  // Her weight goes over to the right foot while the thread passes through.
  const pass=f<BEGIN?0:right?keys(c,[7,0],[14,1]):1-keys(c,[8,0],[15,1])
  const sway=f<BEGIN?0:keys(c,[1,0],[5,.5],[8,right?.4:1],[14,right?1:.4],[18,.5],[25,.6],[28,0])
  const x=HOME[0]+2+4.5*sway*keys(f,[1,0],[BEGIN+2,1]),shed=y+d*4.5
  const thrown=[mix(-26,-15.5,pass),shed]
  // One hand works, the other keeps the sword and lays it into the shed.
  const beat=y+d*keys(c,[17,5],[19.5,5.6],[21,1.2,'fast'],[23,4.6],[25,1.2,'fast'],[26,4.6])
  const inside=f<BEGIN?0:keys(c,[14,0],[18,1])*(1-keys(c,[25,0],[28,1]))
  const grip=[mix(x+5,-27.5,inside),mix(-13,beat,inside)],angle=mix(1.25,0,inside)
  const near=f<BEGIN?[x+6,-12]:keys(c,[0,[x+6,-13]],[2,[-25.5,rail]],[6,[-25.5,rail]],[8,[thrown[0]-1.5,shed]])
  const work=c<8?near:c<16?[thrown[0]-1.5,shed]:[mix(thrown[0]-1.5,-22,keys(c,[16,0],[18,1])),mix(shed,beat,keys(c,[16,0],[18,1]))]
  const both=inside>.6&&c>=18&&c<26?[-22.5,beat]:work,low=clamp((both[1]+17)/12)
  const bob=c>=16&&!right?null:c<8&&right?null:c<8?[-15.5,shed]:c<16?thrown:[-15.5,shed]
  if(bob&&f>=BEGIN){
    s.fine(()=>s.line(right?2*CX/2-HALF:CX+HALF,round(2*y),2*bob[0]+(right?-2:9),2*bob[1],sky))
    bobbin(s,bob)
  }
  if(inside>.3)sword(s,grip,angle)
  person(s,n,4,f,[x,HOME[1]],{near:both,far:grip,lean:2+2.2*sway,dip:3*low,nod:mix(-.5,1.6,low),grips:2,
    boots:[[HOME[0]+6-x,0,0],[HOME[0]-2-x,0,0]]},()=>{if(inside<=.3)sword(s,grip,angle)})
  if(f>=BEGIN&&c>19&&c<27&&(c<22||c>23))s.fine(()=>{for(let i=0;i<9;i++)veil(s,CX-14+i*3.6,2*y+d*(3+noise(i,c)*5),0xfff3d6,120)})
}

// The finished cloth between her hands. What hangs over droops in folds.
function free(s,n,[x,y],wide,long,fold){
  s.fine(()=>{
    const w=round(2*HALF*wide)
    const at=(i,j)=>{
      const u=i/w,sag=fold*(3*Math.sin(Math.PI*clamp(u*1.4))+(u>.72?(u-.72)*26:0))
      return [2*x+i,round(2*y+j+sag)]
    }
    for(let i=0;i<=w;i++){
      const wave=fold*sin(i*.75+1),h=round(long-fold*1.6*(1+sin(i*.9)))
      for(let j=-1;j<=h+1;j++){
        const edge=j<0||j>h||i===0||i===w
        s.dot(...at(i,j),edge?0x1f2d45:tint(pattern(n,round(-HALF+i/w*2*HALF),j),wave*22))
      }
    }
  })
}
function drape(s,n,[x,y]){
  s.fine(()=>{
    const u=round(2*x),v=round(2*y)
    for(let i=-9;i<=9;i++){
      const down=round(15-1.6*Math.abs(sin(i*.8))),up=-round(4*Math.sqrt(1-(i/9.5)**2))
      for(let j=up;j<=down;j++)
        s.dot(u+i,v+j,j===up||j===down||Math.abs(i)===9?0x1f2d45:j>1&&(j===6||j===11)?0x1d6f8c:tint(pattern(n,round(i*1.7),j+20),14*sin(i*.7)-(j===1?20:0)))
    }
  })
}
function taking(s,n,f){
  const u=f-CUT,hang=hanging(n),y=fell(n,CUT)/2,long=grow(CUT),edge=hang?top(n)/2:y
  if(u<20){
    // The sword goes back to the post, then the knife runs along the threads.
    const at=keys(u,[0,0],[4,1]),x=mix(HOME[0]+2,-33,keys(u,[4,0],[8,1])),line=y+(hang?1.5:-1.5)
    const cut=keys(u,[4,[x+7,-14]],[7,[-13.5,line]],[18,[-25.5,line],'even']),low=clamp((cut[1]+17)/12)
    if(u>=4)sword(s,...LEANING)
    person(s,n,4,f,[x,HOME[1]],{near:cut,far:u<4?[mix(x+5,-30,at),mix(-13,-15,at)]:[-26,y+(hang?-2:2)],lean:2+2.4*(u>5&&u<15?1:.4),dip:3*low,nod:1,grips:2,
      boots:[[HOME[0]+6-x,0,0],[HOME[0]-2-x,0,0]]},()=>{
      if(u<4)sword(s,[mix(x+5,-30,at),mix(-13,-15,at)],mix(1.25,1.72,at))
      else rod(s,[cut[0],cut[1]],[cut[0]+3,cut[1]+(hang?-1.6:1.6)],2,[0x3b3840,0x77717a,0xb9b4b0,0xf1ecdc,0xf1ecdc])
    })
    return
  }
  sword(s,...LEANING)
  // Off the loom, gathered in, and over the arm.
  const go=keys(u,[24,0],[38,1]),wide=mix(1,.55,go),fold=keys(u,[20,0],[28,1])
  const x=keys(u,[20,-33],[24,-33],[36,HOME[0]+1],[46,HOME[0]+1],[54,HOME[0],'even'])
  const hold=[mix(-25.5,x+6,go),mix(edge,-20,go)]
  if(u<40){
    const right=hold[0]+Math.min(10.5,HALF*wide*.72)
    if(u<24)free(s,n,hold,wide,long,fold)
    person(s,n,4,f,[x,HOME[1]],{near:[right,hold[1]+1+fold],far:[hold[0]+1,hold[1]+.5],lean:2+2*(1-go),nod:mix(-1,1,go),grips:2,
      boots:u<26?[[HOME[0]+6-x,0,0],[HOME[0]-2-x,0,0]]:undefined,step:u>=26&&u<36},()=>{if(u>=24)free(s,n,hold,wide,long,fold)})
    return
  }
  const over=[x+7,-15]
  person(s,n,4,f,[x,HOME[1]],{near:[over[0]-2,over[1]+1],far:[over[0]+3,over[1]],lean:1,nod:1,grips:2},()=>drape(s,n,over))
}

// Wool: soft clumps with a shadow on the lower right.
function wool(s,[x,y],r,seed=0){
  s.fine(()=>{
    const X=round(2*x),Y=round(2*y),R=Math.ceil(r)+1
    for(let j=-R;j<=R;j++)for(let i=-R;i<=R;i++){
      const edge=r+.9*sin(Math.atan2(j,i)*5+seed),d=Math.hypot(i,j)
      if(d>edge)continue
      const q=noise(Math.floor((i+j)/2)+seed,Math.floor((i-j)/3))
      s.dot(X+i,Y+j,d>edge-1?0x8a6a62:i+j>r*.7?0xcdb3a0:q<.3?0xe2cdb4:0xffefcf)
    }
  })
}
// Balls of yarn in the colours of the cloth.
function ball(s,x,y,tone,r=5){
  s.fine(()=>{
    for(let j=-r;j<=r;j++)for(let i=-r;i<=r;i++){
      const d=Math.hypot(i,j)
      if(d<=r+.3)s.dot(2*x+i,2*y+j,d>r-.7?0x2b2033:tint(tone,(wrap(i+j,3)<1?-22:10)-(i+j)*3))
    }
  })
}
function stores(s,n){
  const p=woods(n)
  shade_(s,10,6,17,3.4)
  s.fine(()=>{for(const x of [2,24])post(s,p,x-2,8,15,5);plank(s,p,-3,-7,29,-7,5,5)})
  ball(s,2.5,-5.5,trim[n]);ball(s,7.5,-5.5,blue);ball(s,12,-5.5,0xe9d3ae);ball(s,5,-9.5,0xe9d3ae);ball(s,9.8,-9.5,deep)
  for(const [x,y,r,k] of [[16,1,6,1],[21,0,7,2],[18.5,-3,7,3]])wool(s,[x,y],r,k)
  s.stand(19,11,6)
  vessel(s,[19,10],0,{mouth:12,foot:9,high:12,woven:true,bands:[],what:[0xffefcf,0xe2cdb4,0xf6e3c8],fill:.9})
}

// Spinning with a falling spindle: a twirl, the thread grows between her
// fingers until the whorl is near the ground, then it is wound up.
const TURN=56
const SPOT=[35,5]
function spindle(s,[x,y],spin,full,angle=0){
  const c=cos(angle),d=sin(angle),at=v=>[x-d*v,y+c*v]
  rod(s,at(-4),at(4.5),2,blade)
  s.fine(()=>{
    for(let v=-4;v<5;v++){
      const w=round((2.2+2.2*full)*Math.sqrt(1-(v/5.5)**2)),q=[2*x-d*(v-1),2*y+c*(v-1)]
      for(let i=-w;i<=w;i++)s.dot(q[0]+c*i,q[1]+d*i,Math.abs(i)===w&&w>2?0xb59a80:wrap(v+i+round(spin*3),3)?0xffefcf:0xd8c3a0)
    }
    const q=[2*x-d*6,2*y+c*6]
    for(let i=-5;i<=5;i++)for(let j=0;j<3;j++)
      s.dot(q[0]+c*i-d*j,q[1]+d*i+c*j,Math.abs(i)===5||j===2?0x4a2018:wrap(i-round(spin*8),8)<2?0xf4b27c:0xa24c2b)
  })
}
function spinner(s,n,f){
  const c=wrap(f+6,TURN),k=Math.floor((f+6)/TURN),[x,y]=SPOT,full=clamp((k+keys(c,[40,0],[52,1]))/4)
  // 0-34 the thread grows, 34-40 she takes it up, 40-52 winds, 52-56 twirls.
  const sink=keys(c,[0,-14],[33,1.5,'even'],[40,-15],[52,-15],[56,-14]),draw=keys(c,[0,0],[33,1,'even'],[36,0])
  const pinch=[x-8,-24+1.2*sin(tau*c/14)*(c<33?1:0)],wind=c>=39&&c<53
  const tip=x-8+(c<34?.6*sin(tau*c/14)*draw:0),turn=wind?(c-40)*.9:c
  const hand=wind?[tip+1.2*cos(tau*c/6),-15+1.2*sin(tau*c/6)]:keys(c,[0,[pinch[0],-16]],[4,[pinch[0]+1,-20]],[18,[pinch[0]+1.4,-22]],[33,[pinch[0]+1,-20]],[37,[pinch[0]+.5,-12]],[39,[tip,-15]],[53,[tip,-15]],[56,[pinch[0],-16],'fast'])
  const staff=[[x-4.5,-11],[x-8.5,-35]]
  person(s,n,16,f,[x,y],{near:hand,far:[pinch[0]+1,pinch[1]],left:true,lean:1.2,dip:.5*draw,nod:c>20&&c<41?2:1.2,grips:2},()=>{
    rod(s,...staff,2,blade)
    wool(s,[x-8,-32],6,1);wool(s,[x-7.6,-29.5],5,4)
    s.fine(()=>{s.line(2*x-20,-65,2*x-11,-61,trim[n]);s.line(2*x-20,-64,2*x-11,-60,trim[n])})
    const low=wind?-15:sink-4
    s.fine(()=>{const a=[2*pinch[0],2*pinch[1]+1],b=[wind?2*tip+4*sin(tau*c/6):2*tip,2*low];s.line(...a,...b,0xfff6df)})
    spindle(s,[tip,wind?-15:sink],turn,full,wind?1.35:0)
  })
}

function draw(s,n,f){
  loom(s,n,f)
  stores(s,n)
  if(!f){sword(s,...LEANING);return}
  weaver(s,n,f)
  spinner(s,n,f)
}
sheet('spinning',COUNT,draw,undefined,undefined,0)
