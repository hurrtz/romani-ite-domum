import {at,sheet,cues,ink,wood,sun,light,shine,tau,round,sin,cos,mix,clamp} from './yard.mjs'
import {tint} from './pixels.mjs'
import {bench} from './workyard.mjs'
import {joint} from './trade-props.mjs'
import {woods,post,plank,brace,pin} from './timber-frame.mjs'
import {wrap,bound,noise,smooth,keys,walking,person,shade_,turned,rod,fall,knife} from './gestures.mjs'

// The butcher and the saddler at nine pictures a second (owner, 2026-12-23).
// Each drawing is one piece of work from the first cut to the finished good
// in the arms, the second half that nobody ever saw is gone.

// A rail behind the bench, between two posts.
function rail(s,left,right,high=70){
  const p=woods(s.joinery??0)
  shade_(s,(left+right)/4,1.5,(right-left)/4+4,2.6)
  s.fine(()=>{
    for(const x of [left,right]){brace(s,p,x,-12,x+(x===left?-8:9),1);post(s,p,x-3,3,high,7)}
    plank(s,p,left-7,-high-2,right+8,-high-2,6)
  })
}

// ---- The butcher ---------------------------------------------------------
// The side of meat is parted with the cleaver, the hide scraped clean over
// the edge of the bench and folded, a joint tied up with cord. Both goods go
// out together on her arms. The second piece of a batch begins at the cord.
const MEAT=192,CHOP=2,BLOW=12,SCRAPE=57,FOLD=105,TIE=126,LAY=162,LIFT=172
const raw=[0x8a4a35,0xc9776a,0xe39d86,0xf6ceb4],clean=[0x74402a,0xa9653a,0xcb8751,0xe6b07a]
const flesh=[0x7d2430,0xa92f2c,0xd6493c,0xff9c80]

// Half an ox on its hook, the cut side with the ribs towards us.
function carcass(s,x,y){
  s.fine(()=>{s.line(x,y-6,x,y+2,0x3b3840);s.line(x+1,y-6,x+1,y+1,0xb9b4b0)})
  turned(s,[x/2,y/2],0,[-10,0,10,47],(u,v)=>{
    const w=v<9?2.4+v*.35:v<20?mix(5.5,9,smooth((v-9)/8)):v<30?mix(9,7,(v-20)/10):v<40?mix(7,8.6,(v-30)/8):mix(8.6,3,(v-40)/7)
    if(Math.abs(u)>w)return null
    const q=u/w
    if(q>.62)return q>.85?0xd9a982:0xffe6c4
    if(v>21&&v<41&&wrap(round(v+q*2),4)===0&&q>-.7)return 0xf3c7a0
    if(v<7)return q<-.3?0xffe6c4:flesh[1]
    if((q+.1)**2*5+((v-14)/6)**2<.5)return v<14?flesh[3]:0xffe6c4
    return q<-.75?flesh[0]:noise(round(u/2),round(v/4))<.3?flesh[2]:flesh[1]
  },0x4a1720)
}

const JOINTS=[-12,0,12]
function side(s,cuts){
  // Each part moves a little aside once it is free.
  const gap=[cuts>1?1.4:0,0,cuts>3?1.4:0]
  for(const [i,x] of JOINTS.entries())if(i<2&&cuts<(i?4:2))at(s,x,-14,()=>s.fine(()=>{
    s.poly([[2,-13],[15,-12],[22,-11],[22,-1],[16,0],[3,0]],0xa92f2c,0x4a1720)
    s.line(2,-12,22,-11,0xffe6c4);s.line(6,-7,20,-6,0xe9705a);s.line(8,-3,19,-3,0x7d2430)
    // The first blow leaves a deep notch.
    if(cuts===(i?3:1)){s.line(12,-13,12,-5,0x4a1720);s.line(13,-12,13,-6,0xff9c80)}
  }))
  for(const [i,x] of JOINTS.entries())if(i||cuts<9)joint(s,[x+gap[i]*(i-1),-14],0)
}

function cleaver(s,[x,y],angle){
  turned(s,[x,y],angle,[-8,-6,20,7],(u,v)=>{
    if(u<4)return Math.abs(v)>1.6?null:v<0?0xe2b377:0x9c6439
    if(v>6||v<-5||u>19)return null
    if((u-17)**2+(v+3)**2<1.6)return 0x2b1a18
    return v>4?0xf6f1e4:v<-3.5?0x77717a:u+v*2<12?0xc9c5c0:0xa7a29f
  })
}

const HIDE=[-49,-22]
// Spread over the edge of the bench, cleaned lane by lane, then folded.
function hide(s,f){
  if(f>=FOLD+17)return folded(s,[-24,-13])
  const flap=keys(f,[FOLD+1,17],[FOLD+8,-7]),half=keys(f,[FOLD+9,1],[FOLD+16,.5])
  const wide=round(27*half),lane=i=>{const k=[1,2,0,3][bound(Math.floor(i/7),0,3)],c=f-SCRAPE-k*BLOW;return c<0?-9:c>=6?99:keys(c,[1,-7],[6,18])}
  s.fine(()=>{
    const x0=HIDE[0]-13+27-wide
    for(let i=0;i<=wide;i++){
      const fringe=round(2.4*sin(i*.75)+1.6*sin(i*.37+2)),low=flap>0?round(flap+fringe*clamp(flap/8)):0
      const from=flap<0?-7:-7,wave=noise(i>>1,3)*8-4
      for(let j=from;j<=Math.max(0,low);j++){
        const edge=i===0||i===wide||j===from||j===Math.max(0,low),lit=j<0?3:2-(j>10?1:0)
        const under=flap<0&&j>=-7&&j<=0&&j>=flap
        const p=under?[0x4a2a1b,0x6d3f26,0x8a5433,0xa66d44]:lane(i)>j?clean:raw
        s.dot(x0+i+(j<0?round(-j*.3):0),HIDE[1]+j,edge?0x3f2217:j===0?p[1]:tint(p[lit],wave))
      }
    }
  })
}
// Three soft folds with the hair outside, thicker where the skin turns over.
function folded(s,[x,y]){
  const hair=[0x4a2a1b,0x6d3f26,0x8a5433,0xa66d44]
  s.fine(()=>{
    const u=round(2*x),v=round(2*y)
    for(let k=0;k<3;k++){
      const l=-13+k*1.5,r=12-(k===1?0:1.6),mid=v-2-k*4
      for(let i=Math.floor(l);i<=r;i++)for(let j=-3;j<=2;j++){
        const e=Math.min(i-l,r-i),h=e<2?e*1.2+.6:3
        if(Math.abs(j+.5)>h)continue
        const edge=Math.abs(j+.5)>h-1||e<.6,sag=round(.8*sin(i*.35+k))
        s.dot(u+i,mid+j+sag,edge?0x3f2217:k===2&&j<1?hair[noise(i>>1,j)<.35?3:2]:j<0?hair[2]:(k&1)===0&&i>4?clean[3]:hair[1])
      }
    }
    for(let i=-8;i<=8;i++)if(wrap(i,3))s.dot(u+i+1,v-13+round(.8*sin(i*.35+2)),hair[3])
  })
}
// The joint with as much cord around it as she has wound by now.
const cord=(s,at_,turns)=>joint(s,at_,Math.min(4,Math.floor(turns)))

function stand(s){
  rail(s,52,98)
  carcass(s,66,-62)
  // A ham and a string of sausages keep beside it.
  s.fine(()=>{
    for(const x of [82,90])s.line(x,-66,x,-58,0x3b3840)
    for(let i=0;i<5;i++){
      const y=-55+i*6,x=90+(i%2?1:-1)
      s.ellipse(x,y,3,4,0x4a1720);s.ellipse(x,y,2,3,0xa94a35);s.dot(x-1,y-1,0xe9886a)
    }
  })
  turned(s,[41,-29],0,[-8,0,8,24],(u,v)=>{
    const w=v<6?1.8:7.5*Math.sqrt(Math.max(0,1-((v-15)/9.5)**2))
    return Math.abs(u)>w?null:v<6?0xffe6c4:u>w-2.5?0xffe6c4:u<-w*.4?0xd6493c:0xa92f2c
  },0x4a1720)
  bench(s,-6,-11,24,13)
}

const cutsBy=f=>[9,21,33,45].filter(k=>f>=k).length
function counter(s,f,held){
  // What lies on the bench, whoever is there.
  if(!f){folded(s,[-24,-13]);side(s,9);return}
  if(held||f<LIFT)hide(s,f)
  const cuts=cutsBy(f)
  side(s,held&&f>=TIE?9:f>=TIE?9:cuts)
  if(f>=TIE&&(held||f<LAY))cord(s,f>=LAY?[-24,-19]:[JOINTS[0]-1.4,-14],held&&f<LAY?4*clamp((f-TIE)/36):(f-TIE+2)/9)
  if(f>=SCRAPE-3)cleaver(s,[-1,-12.5],.05)
}
function butcher(s,n,f){
  stand(s)
  counter(s,f)
  if(!f)return
  if(f<SCRAPE){
    const c=wrap(f-CHOP,BLOW),go=keys(f,[CHOP+BLOW*2-3,0],[CHOP+BLOW*2+4,1]),end=keys(f,[50,0],[53,1]),x=mix(-19,-7,go)
    const up=f<CHOP?.6:f<50?keys(c,[0,.35],[4,1,'slow'],[5.5,1],[7,0,'fast'],[9,0],[12,.35]):0
    const cut=x+13,hand=[mix(mix(cut-5,cut-8,up),14,end*.4),mix(-17,-29.5,up)],w=f>=51?keys(f,[51,0],[57,1]):0
    if(f>=54)return walk(s,n,f,w)
    person(s,n,21,f,[x,5],{near:hand,far:[cut-8.5,mix(-17,-19,up)],lean:2+2*(1-up),dip:3.2*(1-up),nod:1,step:walking(f,[CHOP+BLOW*2-3,CHOP+BLOW*2+4]),
      boots:walking(f,[CHOP+BLOW*2-3,CHOP+BLOW*2+4])?undefined:[[4,0,0],[-4.5,0,0]]},()=>cleaver(s,hand,mix(.08,-1.25,up)))
    if(c>=7&&f>=CHOP&&f<50)fall(s,c-7,{count:14,period:9,from:[2*cut,-30],to:-21,spread:5,drift:3.4,start:-2.6,gravity:.6,tone:[0xff9c80,0xd6493c,0xffe6c4],when:()=>true,seed:Math.floor(f/BLOW)})
    return
  }
  if(f<TIE)return cleaning(s,n,f)
  const u=f-TIE
  if(f<LAY){
    // Round and round with the cord, pulled tight at every turn.
    const c=wrap(u,9),k=Math.floor(u/9),knot=JOINTS[0]-1.4-3.5+2*k,a=keys(c,[0,0],[5,tau*.8],[9,tau]),pull=keys(c,[5,0],[7,1,'slow'],[9,0])
    const near=[knot+4*sin(a)*(1-pull)+7*pull,-17.5-4.5*cos(a)-3*pull]
    person(s,n,21,f,[2,5],{near,far:[JOINTS[0]-4.5,-18],left:true,lean:2+1.2*(1-pull),dip:2,nod:2,grips:2,boots:[[4.5,0,0],[-4,0,0]]},()=>
      s.fine(()=>s.line(2*knot,-34,2*near[0],2*near[1],0xfff9e9)))
    return
  }
  // The joint goes on top of the folded hide, then both onto her arms.
  const carry=keys(u,[36,0],[46,1]),x=keys(f,[LAY,2],[LAY+8,-10,'even'],[LIFT+14,-10]),lay=[mix(JOINTS[0]-1.4,-24,carry),mix(-14,-18.5,carry)-3*sin(Math.PI*carry)]
  if(f<LIFT){
    person(s,n,21,f,[x,5],{near:[lay[0]+5,lay[1]-1],far:[lay[0]-3,lay[1]-1.5],left:true,step:walking(f,[LAY,LAY+8]),lean:2.5,dip:2,nod:2,grips:2},()=>cord(s,lay,4))
    return
  }
  const up=keys(f,[LIFT+1,0],[LIFT+9,1,'slow']),at_=[mix(-24,x-8,up),mix(-13,-16,up)]
  person(s,n,21,f,[x,5],{near:[at_[0]+4,at_[1]+.5],far:[at_[0]-4,at_[1]-.5],left:true,lean:3-2*up,dip:3-3*up,nod:2-up,grips:2},()=>{folded(s,at_);cord(s,[at_[0],at_[1]-5.5],4)})
}
function walk(s,n,f,w){
  person(s,n,21,f,[mix(-7,-13,w),5],{near:[mix(1,-20,w),mix(-15,-17,w)],far:[mix(1,-26,w),mix(-16,-17,w)],left:w>.4,step:true,lean:1.5,nod:1})
}
function cleaning(s,n,f){
  const x=keys(f,[SCRAPE,-13],[FOLD+16,-13],[TIE,2,'even'])
  if(f<FOLD){
    const c=wrap(f-SCRAPE,BLOW),k=Math.floor((f-SCRAPE)/BLOW),lane=[-24,-20.5,-27.5,-17.5][k]
    const down=keys(c,[0,0],[1,0],[6,1],[8,1],[12,0]),off=keys(c,[7,0],[9,1],[12,0])
    const hand=[lane+.8*off,mix(-15.5,-4,down)-1.5*off]
    person(s,n,21,f,[x,5],{near:[hand[0]+3.6,hand[1]],far:[hand[0]-3.6,hand[1]-.4],left:true,lean:2.5+1.5*down,dip:1.5+4*down,nod:2,grips:2,boots:[[4.5,0,0],[-4,0,0]]},(a,b)=>knife(s,a,b))
    fall(s,f,{count:14,period:BLOW,from:[2*lane,-8],to:(u,r)=>4+r(9)*5,spread:8,start:.2,gravity:.4,tone:raw,when:t=>{const w=wrap(t-SCRAPE,BLOW);return w>3&&w<8},seed:2})
    return
  }
  const u=f-FOLD,turn=keys(u,[1,0],[8,1]),over=keys(u,[9,0],[16,1])
  const a=u<8.5?[-24,mix(-5,-18,turn)-4*sin(Math.PI*turn)]:[mix(-30,-19,over),-15-6*sin(Math.PI*over)],b=u<17
  person(s,n,21,f,[x,5],{near:b?[a[0]+4,a[1]]:[x-6,-14],far:b?[a[0]-3,a[1]-1]:[x-5,-15],left:u<17,step:u>17,lean:b?3:1,dip:b?3.5*(1-turn)+1:0,nod:b?2:1,grips:b?2:0})
}
function shop(s,f){
  stand(s)
  counter(s,f,true)
}

// ---- The saddler ---------------------------------------------------------
// A saddle with four horns, as riders from Rome to the Danube used it: a
// wooden tree is covered with leather, sewn with two needles along the hem
// and set with bronze studs.
const SEAT=208,CUTTING=2,PUSH=14,TAKE=44,COVER=58,SEW=78,STUDS=162,UP=186
const hidey=[0x4a2016,0x7c3b22,0xab5b34,0xcf8049,0xeeae76],TREE=[9,-14]

// Side view in fine pixels around the middle of its underside: where the top
// and the hem of the saddle are at every place along it.
const crown=i=>{const q=Math.abs(i)/17;return -7-3.4*q*q-(q>.7?9*Math.sin(Math.min(1,(q-.7)/.2)*1.57)*(q>.94?.72:1):0)}
const hem=i=>5+5*Math.sqrt(Math.max(0,1-(i/17)**2))
function saddle(s,[x,y],{cover=1,tight=1,stitches=6,studs=2,straps=1}={}){
  s.fine(()=>{
    const X=round(2*x),Y=round(2*y),seen=new Map(),put=(i,j,c)=>seen.set((i+99)*999+j+99,[i,j,c])
    for(let i=-17;i<=17;i++){
      const a=round(crown(i)-(1-tight)*1.4*(1+sin(i*.8))),b=round(cover?mix(hem(i)+3*sin(i*.7)+3,hem(i),tight):0)
      for(let j=a;j<=b;j++){
        const q=clamp((j-a)/(b-a+1)),bow=Math.abs(i)>12
        put(i,j,cover?tint(hidey[q<.12?4:q<.35?3:q<.8?2:1],(1-tight)*16*sin(i*1.1+j*.2)+(bow&&i>0?-12:0)):q<.3?0xe2b377:wrap(i,6)===0?0x74472a:0xb07b45)
      }
    }
    for(const [i,j] of seen.values())for(const [a,b] of [[1,0],[-1,0],[0,1],[0,-1]])if(!seen.has((i+a+99)*999+j+b+99))s.dot(X+i+a,Y+j+b,0x2b1512)
    for(const [i,j,c] of seen.values())s.dot(X+i,Y+j,c)
    if(!cover)return
    // The seam and its waxed thread, stitch by stitch from left to right.
    const n=round(stitches*5)
    for(let i=0;i<30;i++)if(i<n||tight>.9&&stitches>0){const u=-14+i,v=round(hem(u)-3);s.dot(X+u,Y+v,i<n?(i%3===2?0x7c3b22:0xfff0cf):0x7c3b22)}
    for(let k=0;k<studs;k++)for(const u of [k?-9:9]){s.ellipse(X+u,Y-1,3,3,0x3a2118);s.ellipse(X+u,Y-1,2,2,0xd9983a);s.dot(X+u-1,Y-2,0xffefa4)}
    if(straps)for(const u of [-6,6]){s.rect(X+u-2,Y+round(hem(u))-1,4,13,0x2b1512);s.rect(X+u-1,Y+round(hem(u))-1,2,12,0x9c4b2c);s.rect(X+u-2,Y+round(hem(u))+9,4,3,0xd9983a)}
  })
}
function buck(s){
  const p=woods(s.joinery??0)
  shade_(s,TREE[0],1.5,14,3)
  s.fine(()=>{
    for(const x of [2,33]){brace(s,p,x+2,-20,x+9,2);brace(s,p,x-1,-20,x-8,3)}
    plank(s,p,-4,-25,42,-25,8)
    pin(s,2,-21);pin(s,34,-21)
  })
}
function moon(s,[x,y],angle){
  // The half-moon knife: a wide curved edge below a round grip.
  turned(s,[x,y],angle,[-7,-7,7,8],(u,v)=>{
    if(v<1)return Math.abs(u)<=(v<-4?2.6:1.6)?(u<0?0xe2b377:0x9c6439):null
    const r=u*u/49+(v-1)*(v-1)/42
    return r>1?null:r>.72?0xf6f1e4:0x9a949a
  })
}
const BENCH=[-38,-10]
function bolt_(s,f,whole){
  // The skin on the bench. A line runs through it behind the knife.
  const done=whole?0:clamp((f-CUTTING)/(PUSH*3))
  s.fine(()=>{
    for(let j=0;j<8;j++)for(let i=0;i<40;i++){
      const x=-98+i+j,y=-28+j,edge=j===0||j===7||i===0||i===39
      const cut=j===round(3+1.5*sin(i*.12)),u=1-i/39
      s.dot(x,y,edge?0x2b1512:cut&&u<done?0x2b1512:tint(hidey[3],(noise(i>>2,j>>1)-.5)*16+(cut?0:0)))
    }
  })
}
// The cut piece hanging from both hands.
function sheet_(s,[x,y],wide,long){
  s.fine(()=>{
    for(let i=0;i<=wide;i++){
      const sag=round(2.4*Math.sin(Math.PI*i/wide)),h=round(long-2*(i-wide/2)**2/wide/4+sin(i*.8))
      for(let j=0;j<=h;j++)s.dot(2*x+i,2*y+sag+j,i===0||i===wide||j===0||j===h?0x2b1512:tint(hidey[3],14*sin(i*.7+j*.05)-j*.6))
    }
  })
}
function mallet(s,[x,y],angle){
  turned(s,[x,y],angle,[-4,-4,13,5],(u,v)=>u<9?(Math.abs(v)<=1?0xc48a52:null):Math.abs(v)<=4&&u<=12.5?(u<10.5?0xb9b4b0:0x77717a):null)
}

function workshop(s,f,held){
  rail(s,58,98,66)
  s.fine(()=>{
    // Reins, a girth and a bridle that are waiting for their horse.
    for(const [x,l,c] of [[66,30,0x9c4b2c],[75,38,0x6d3322],[84,26,0xb9653a],[91,34,0x7c3b22]]){
      for(let i=-4;i<=4;i++){const v=-66+l+round(4*Math.sqrt(1-(i/4.5)**2));s.line(x+i,v,x+i,v+2,0x2b1512);s.dot(x+i,v+1,c)}
      for(const d of [-4,4]){s.rect(x+d-1,-65,3,l,0x2b1512);s.line(x+d,-65,x+d,-67+l,c)}
      s.rect(x-2,-62+l-7,5,5,0x2b1512);s.rect(x-1,-62+l-6,3,3,0xd9983a);s.dot(x,-62+l-5,0x2b1512)
    }
  })
  bench(s,...BENCH,14,12)
  buck(s)
  const taken=f>=TAKE+4
  if(!f||!taken)bolt_(s,f,!f)
  else s.fine(()=>{for(let i=0;i<40;i++)for(let j=4;j<8;j++)s.dot(-98+i+j,-28+j,j===7||j===4||i===0||i===39?0x2b1512:hidey[2])})
  const on=held?f>=COVER:f>=COVER+7
  if(held||f<UP+4)saddle(s,TREE,!f||!on?{cover:0}:stage(f))
  if(!f||f>=TAKE+4)moon(s,[-46,-15],1.45)
  if(!f||f<STUDS-1||f>UP-1)mallet(s,[-34,-13],.1)
}
const stage=f=>({cover:1,tight:keys(f,[COVER+7,0],[SEW-2,1]),stitches:clamp((f-SEW-3)/(PUSH*6))*6,studs:f>=STUDS+20?2:f>=STUDS+8?1:0,straps:f>=STUDS?1:0})

function saddler(s,n,f){
  workshop(s,f)
  if(!f)return
  if(f<COVER){
    const x=keys(f,[TAKE+6,-21],[COVER,-7,'even']),y=5
    if(f<TAKE){
      // Both hands on the grip, the weight behind it, one long push each.
      const c=wrap(f-CUTTING,PUSH),k=f<CUTTING?0:Math.floor((f-CUTTING)/PUSH),q=keys(c,[1,0],[8,1],[10,1],[14,0]),off=keys(c,[8,0],[10,1],[12,1],[14,0])
      const at_=[-29-k*4.2-4.2*q+4.2*off*(k<2?0:0),-15.5-2.5*off]
      const reach=clamp((-29-at_[0])/12)
      person(s,n,8,f,[x-4*reach,y],{near:[at_[0]+1,at_[1]-3],far:[at_[0]-1,at_[1]-4],left:true,lean:2+2.4*q*(1-off),dip:1.5+1.6*q*(1-off),nod:2,grips:2,boots:[[4.5+4*reach,0,0],[-4+4*reach,0,0]]},()=>moon(s,at_,.15-.4*q))
      return
    }
    const take=keys(f,[TAKE,0],[TAKE+7,1]),left=f<TAKE+7,hold=[mix(-44,x+(left?-14:5),take),mix(-14,-22,take)]
    const a=left?[hold[0]+9,hold[1]+1]:[hold[0]+1,hold[1]+1],b=left?[hold[0]+1,hold[1]+1]:[hold[0]+9,hold[1]+1]
    person(s,n,8,f,[x-4*(1-take),y],{near:a,far:b,left,step:walking(f,[TAKE+6,COVER]),lean:3-2*take,dip:2-2*take,nod:1,grips:2},()=>{if(f>=TAKE+4)sheet_(s,hold,20,mix(8,18,take))})
    return
  }
  if(f<SEW){
    // Over the tree with it, then two pulls until it lies without a fold.
    const lay=keys(f,[COVER,0],[COVER+7,1]),c=f-COVER-8,pull=c>0?Math.abs(sin(c/6*Math.PI*.5+0))*keys(f,[SEW-3,1],[SEW,0]):0
    const h=[mix(-2,1,lay),mix(-26,-13,lay)+2.6*pull]
    person(s,n,8,f,[-7,5],{near:[h[0]-pull*1.5,h[1]],far:[h[0]+9,h[1]-1],lean:2+lay-pull*2,dip:1.5*lay+1.6*pull,nod:1.5,grips:2,boots:[[4,0,0],[-4.5,0,0]]},()=>{if(f<COVER+7)sheet_(s,[h[0]-1,h[1]-1],22,18)})
    return
  }
  if(f<STUDS){
    // Two needles cross in one hole, then both arms draw the thread tight.
    const c=wrap(f-SEW,PUSH),k=Math.floor((f-SEW)/PUSH),place=i=>TREE[0]-6.5+Math.min(5,i)*2.5
    const px=place(k),q=[px,TREE[1]+hem((px-TREE[0])*2)/2-1.5],pull=keys(c,[3,0],[8.5,1,'slow'],[10,1],[14,0])
    const near=[q[0]-1-6*pull,q[1]+1-1.5*pull],far=[q[0]+1.4+5*pull,q[1]-1-7.5*pull]
    const x=mix(px,place(k+1),keys(c,[10,0],[14,1]))-11
    person(s,n,8,f,[x,5],{near,far,lean:2.6-1.8*pull,dip:3.2-2*pull,nod:2,grips:2,boots:c>10?[[4,-1.4*sin((c-10)/4*Math.PI),0],[-4.5,0,0]]:[[4,0,0],[-4.5,0,0]]},()=>s.fine(()=>{
      s.line(2*q[0],2*q[1],2*near[0],2*near[1],0xfff0cf);s.line(2*q[0],2*q[1],2*far[0],2*far[1],0xfff0cf)
      for(const [h,d] of [[near,-1],[far,1]])s.line(2*h[0],2*h[1],2*h[0]-d*4,2*h[1]+(d<0?-2:3),0xd9d6d0)
    }))
    return
  }
  if(f<UP){
    const c=wrap(f-STUDS,12),k=Math.floor((f-STUDS)/12),up=keys(c,[0,.4],[4,1,'slow'],[5,1],[7,0,'fast'],[8,.25],[12,.4]),t=[TREE[0]+(k?-4.5:4.5),TREE[1]-1]
    const x=k?keys(c,[0,2],[4,-5,'even']):keys(c,[0,4],[3,2]),hand=[t[0]-6.5+1.2*up,mix(t[1]-1.5,t[1]-9.5,up)]
    person(s,n,8,f,[x,5],{near:hand,far:[t[0]-3,t[1]+4],lean:2.6-.8*up,dip:2.4*(1-up),nod:2,boots:k&&c<4?[[4,-1,0],[-4.5,0,0]]:[[4,0,0],[-4.5,0,0]]},()=>mallet(s,hand,mix(.05,-1.15,up)))
    if(c>=7&&c<10)s.fine(()=>{for(let i=0;i<5;i++){const a=-2.8+i*.5,r=3+(c-7)*2.4;s.dot(2*t[0]+cos(a)*r,2*t[1]-1+sin(a)*r,c<9?0xffefa4:0xd9983a)}})
    return
  }
  // Off the buck, the girth straps swing below it.
  const lift=keys(f,[UP+4,0],[UP+13,1,'slow']),x=keys(f,[UP,-5],[UP+4,-1,'even'],[UP+13,-4]),grab=keys(f,[UP,0],[UP+4,1])
  const at_=[mix(TREE[0],x+10,lift),mix(TREE[1],-19,lift)]
  person(s,n,8,f,[x,5],{near:[mix(x+6,at_[0]-6,grab),mix(-15,at_[1]+3.5,grab)],far:[mix(x+8,at_[0]+4,grab),mix(-15,at_[1]+3,grab)],lean:3-3.4*lift,dip:3*grab*(1-lift),nod:2-lift,grips:2,step:f<UP+4||lift>0&&lift<1},()=>{if(f>=UP+4)saddle(s,at_,stage(UP))})
}

sheet('butchery',MEAT,butcher,(s,f)=>shop(s,f),false,8)
sheet('saddles',SEAT,saddler,(s,f)=>workshop(s,f,true),false,8)
const moment=(count,f)=>(f-1)/(count-2)
const every=(id,count,first,step,times)=>Array.from({length:times},(_,k)=>[id,moment(count,first+k*step)])
cues('butchery',MEAT,[...every('chop',MEAT,CHOP+7,BLOW,4),...every('scrape',MEAT,SCRAPE+2,BLOW,4),...every('stitch',MEAT,TIE+6,9,4)])
cues('saddles',SEAT,[...every('scrape',SEAT,CUTTING+2,PUSH,3),...every('stitch',SEAT,SEW+6,PUSH,6),...every('coins',SEAT,STUDS+7,12,2)])
