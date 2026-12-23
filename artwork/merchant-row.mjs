import {appendFileSync} from 'node:fs'
import {at,beam,sheet,ink,wood,oak,sun,light,iron,shine,tau,round,sin,cos,ease,mix,clamp} from './yard.mjs'
import {tint} from './pixels.mjs'
import {bench} from './workyard.mjs'
import {wrap,noise,smooth,keys,walking,person,rod,vessel} from './gestures.mjs'

// The market stall at nine pictures a second (owner, 2026-12-23). The seller
// hauls the blind up and down hand over hand on its cord. The clerk enters
// the order line by line, seals it and brings the return goods out of a
// chest, three times down and up again.
const COUNT=224
const shown=t=>1-.47*(ease(.018,.1,t)-ease(.1,.226,t))-ease(.551,.727,t)+ease(.807,.974,t)
const brass=0xffac29,teal=0x187577,velvet=0xa1262b,red=0xe04a2d,paper=0xffebaf
const blind=[]
// The actual delivery icons sit on two shelves behind the striped blind.
// Register its bottom edge per frame so it can occlude any real order.
function casework(s,f,t){
  // Empty or waiting for the next order, both ends of a shift share
  // the same open counter. Draw the shade for inspection, then lower
  // it fully to pack the sale. Raise it when the lot has been cleared.
  const show=shown(t)
  const sill=-9-round(29*show)
  blind[f]=Math.min(-8,sill+1)
  bench(s,-1,-8,28,10)
  s.fine(()=>{
    s.rect(-56,-80,73,66,ink)
    for(let i=0;i<8;i++){
      const x=-55+9*i
      s.rect(x,-78,8,62,i%2?0x512d33:0x603333)
      s.line(x+3,-73,x+3,-64,wood)
    }
    for(const y of [-47,-17]){
      s.rect(-55,y,69,4,ink);s.line(-54,y,14,y,light);s.line(-54,y+1,14,y+1,oak)
    }
    for(const x of [-57,12]){
      s.rect(x,-82,6,69,ink);s.rect(x+1,-81,4,67,oak)
      s.line(x+1,-79,x+1,-17,sun)
      for(const y of [-71,-57,-36,-22])s.dot(x+2,y,light)
    }
    if(sill>-38){
      for(let x=-52;x<=12;x++){
        const edge=(x+52)%8,r=Math.floor((x+52)/8)
        const dark=r%2
        const base=dark?red:paper
        s.line(x,-79,x,sill*2,edge<1?dark?velvet:0xd9a25f:base)
        if(edge===2)s.line(x,-78,x,sill*2,dark?0xf56b3c:0xfff6d2)
      }
      for(let i=0;i<4;i++){
        const u=-46+i*16
        s.dot(u,sill*2-3,oak);s.dot(u+1,sill*2-4,light)
      }
    }
    s.rect(-59,sill*2-2,77,5,ink);s.line(-57,sill*2,16,sill*2,brass)
    s.line(-57,sill*2-1,16,sill*2-1,light)
    s.rect(-60,-84,81,6,ink);s.line(-59,-83,19,-83,sun)
    s.line(-56,-81,17,-81,oak)
    for(const x of [-59,18]){
      s.ellipse(x,-81,4,4,ink);s.ellipse(x,-81,3,3,brass)
      s.dot(x,-81,wood);s.dot(x+1,-82,shine)
    }
  })
  // A corner hitch stands beside the counting desk.
  s.ellipse(39,0,6,2,ink,97);beam(s,37,0,5,17)
  s.ellipse(38,-13,3,3,ink);s.ellipse(38,-13,2,2,sun);s.dot(38,-13,shine)
}

const LINES=4,line=(i,t)=>smooth((t-.185-i*.074)/.056)
function ledger(s,t){
  at(s,18,-10,()=>s.fine(()=>{
    s.poly([[-17,1],[-13,-18],[9,-19],[14,2]],0x481e2a,ink)
    s.poly([[-14,-1],[-11,-16],[7,-17],[11,-1]],paper,wood)
    s.line(-2,-17,0,-1,sun)
    for(let i=0;i<LINES;i++){
      s.line(-11,-13+i*3,-5,-13+i*3,i%2?wood:velvet)
      for(let k=0;k<7*line(i,t);k++)if(k%4!==3)s.dot(1+k,-13+i*3,iron)
    }
    if(t>.56){
      s.ellipse(6,-6,4,4,velvet);s.ellipse(5,-7,3,3,red);s.dot(4,-8,shine)
      s.line(4,-5,6,-6,brass)
    }
    s.ellipse(14,-13,4,4,ink);s.ellipse(13,-15,3,2,teal);s.dot(12,-16,shine)
  }))
}
const CHEST=[37,9],TALL=19
// Shadow and lid lie behind whoever bends over the chest, the box before him.
function lid(s,open){
  s.stand(CHEST[0],CHEST[1]+1,7)
  s.fine(()=>{
    const [X,Y]=[2*CHEST[0],2*CHEST[1]],h=round(mix(3,9,open))
    for(let i=-13;i<=13;i++)for(let j=-2;j<=2;j++)if((i/13)**2+(j/2.4)**2<=1)s.dot(X+i,Y+j+1,0x2a2118)
    for(let i=-11;i<=11;i++)for(let j=0;j<h;j++)s.dot(X+i,Y-TALL-1-j,j===h-1||Math.abs(i)===11||j===0?0x2b1a18:open>.5?0x5a3a24:0xd9a563)
  })
}
function chest(s){
  s.fine(()=>{
    const [X,Y]=[2*CHEST[0],2*CHEST[1]]
    for(let i=-11;i<=11;i++)for(let j=-TALL;j<=0;j++){
      const edge=Math.abs(i)===11||j===0||j===-TALL
      s.dot(X+i,Y+j,edge?0x2b1a18:j===-6||j===-14||Math.abs(i)===7?0x6d6660:tint(i<-3?0xc48a52:0x9c6439,j%4===0?-18:0))
    }
  })
}
const chestOpen=t=>keys(t,[.655,0],[.685,1],[.915,1],[.945,0])
function calm(s,f,t,still=true){
  casework(s,f,t);ledger(s,t);lid(s,f?chestOpen(t):0)
  if(!f||still)chest(s)
}

const CORD=-29.5,GRIP=7.5
function seller(s,n,f,t){
  const x=keys(f,[1,-43],[8,-37,'even'],[212,-37],[222,-43,'even']),y=keys(f,[1,-3],[8,4,'even'],[212,4],[222,-3,'even'])
  // The cord runs over a roller: every unit of the blind passes her hands.
  let run=0
  for(let k=2;k<=f;k++)run+=Math.abs(shown((k-1)/(COUNT-2))-shown((k-2)/(COUNT-2)))*29
  const busy=Math.max(...[-3,0,3].map(d=>Math.abs(shown(t+d/222+.004)-shown(t+d/222-.004))))>.004?1:0
  const phase=run/(2*GRIP),down=shown(t+.004)>shown(t-.004)
  const hand=k=>{
    const u=wrap(phase+k,1),grip=u<.5,v=grip?u*2:(1-u)*2,q=down?v:1-v
    return [CORD+(grip?0:1.4),mix(-31,-31+2*GRIP,smooth(q)*.4+q*.6)+y-4]
  }
  const on=busy*keys(f,[5,0],[9,1])*(1-keys(f,[210,0],[213,1]))
  // In between she tells the customer about the goods on the shelf.
  const talk=.5+.5*sin(tau*f/28),a=hand(0),b=hand(.5),rest=[x+7.5+3*talk,-17-5*talk+y-4],low=[x+6,-14+y-4]
  s.fine(()=>{
    for(const [d,c] of [[-1,ink],[0,0xe8d3a8]])for(let v=-80;v<-6;v++)s.dot(2*CORD+d,v,d?c:wrap(v+round(run*2)*(down?-1:1),6)<2?0xb08a54:c)
    s.ellipse(2*CORD,-4,3,4,ink);s.ellipse(2*CORD,-5,2,3,brass)
  })
  const near=[mix(rest[0],a[0],on),mix(rest[1],a[1],on)],far=[mix(low[0],b[0],on),mix(low[1],b[1],on)],pull=on*(down?1-wrap(phase*2,1):0)
  person(s,n,1,f,[x,y],{near,far,lean:1+.6*on+.8*pull,dip:.4+.8*pull,nod:on?-.4:1-1.4*talk,grips:on?2:0,step:walking(f,[1,8],[212,222])},()=>{})
}

const nibAt=t=>{const i=Math.max(0,Math.min(LINES-1,Math.floor((t-.185)/.074)));return [[18.5+3.4*line(i,t),-16.5+1.5*i],i]}
function clerk(s,n,f,t){
  const land=ease(.004,.09,t),leave=ease(.935,1,t)
  const trips=[158,175,192],c=trips.findIndex(k=>f>=k&&f<k+17),u=c<0?-1:f-trips[c]
  const home=[31,4],x=u>=0?keys(u,[0,31],[4,33],[8,33],[13,31],[17,31]):mix(38,home[0],land)+6*leave,y=mix(-3,home[1],land)-6*leave
  if(u>=0){
    // Into the chest, up again, and onto the counter with it.
    const low=keys(u,[0,0],[5,1],[7,1],[12,0]),h=keys(u,[0,[23,-13]],[5,[CHEST[0]-2,1.5]],[7,[CHEST[0]-2,1.5]],[12,[25,-17]],[15,[20-3*c,-12],'fast'],[17,[23,-13]]),left=u<2||u>8
    person(s,n,15,f,[x,y],{near:h,far:[h[0]+(left?2.4:-2.4),h[1]-.6],left,lean:1.6+2.4*low+(u>12&&u<16?1.4:0),dip:1+2.4*low,nod:2,grips:2,step:walking(u,[1,4],[9,12])},()=>{
      if(u>=6&&u<15)parcel(s,[h[0],h[1]+2.5])
    })
    return
  }
  const [nib,i]=nibAt(t),writing=keys(t,[.12,0],[.17,1],[.47,1],[.49,0]),between=wrap(t-.185,.074)/.074,dip=t>.18&&t<.47&&between>.78?Math.sin(Math.PI*(between-.78)/.22):0
  const pen=[mix(nib[0]+.35*sin(f*2.4),24.5,dip),mix(nib[1],-18,dip)-2*dip]
  const seal=keys(t,[.485,0],[.53,1,'slow'],[.541,1],[.556,2,'fast'],[.585,2],[.62,1],[.65,0]),spot_=[20.5,-13.5]
  const rest=[x-7.5,y-16],up=[spot_[0]+3,spot_[1]-11],press=[spot_[0]+2.4,spot_[1]-4.6]
  let near=[mix(rest[0],pen[0]+4,writing),mix(rest[1],pen[1]-3.4,writing)]
  if(seal>0)near=seal<=1?[mix(rest[0],up[0],seal),mix(rest[1],up[1],seal)]:[mix(up[0],press[0],seal-1),mix(up[1],press[1],seal-1)]
  const bend=Math.max(writing,Math.max(0,seal-1))
  person(s,n,15,f,[x,y],{near,far:[mix(x-7,24.5,bend),mix(y-15,-10.5,bend)],left:leave<.1,lean:1.2+1.2*bend,dip:.8+.8*bend,nod:1+bend,grips:writing>.4||seal>0?1:0,step:walking(f,[1,21],[209,223])},()=>{
    if(writing>.4){
      const [a,b]=[near,[near[0]-4,near[1]+3.4]]
      s.fine(()=>{s.line(2*b[0],2*b[1],2*a[0]+5,2*a[1]-9,ink);s.line(2*b[0]+1,2*b[1]-1,2*a[0]+5,2*a[1]-8,0xf2dfae)})
    }else if(seal>0){
      rod(s,[near[0]-1.5,near[1]-1.5],[near[0]-2,near[1]+3],3)
      s.fine(()=>{const X=round(2*near[0]-4),Y=round(2*near[1]+6);s.rect(X-4,Y,9,4,ink);s.rect(X-3,Y+1,7,2,brass)})
    }
  })
}
// What he brings is wrapped until it lies on the counter.
function parcel(s,[x,y]){
  s.fine(()=>{
    const X=round(2*x),Y=round(2*y)
    for(let i=-8;i<=8;i++)for(let j=-9;j<=0;j++){
      if(Math.abs(i)+Math.max(0,-j-6)*1.6>8)continue
      const edge=Math.abs(i)+Math.max(0,-j-6)*1.6>7||j===0||j===-9
      s.dot(X+i,Y+j,edge?0x4a3322:Math.abs(i)<1||j===-4?0x8e3a2a:i<-2?0xf0dcae:0xd3b47c)
    }
  })
}

function sell(s,n,f,t){
  calm(s,f,t,false)
  if(!f)return
  seller(s,n,f,t)
  clerk(s,n,f,t)
  chest(s)
}
sheet('checking',COUNT,sell,calm)
appendFileSync('game/art/checking_atlas.gd','\nconst BLIND := ['+blind.join(',')+']\n')
