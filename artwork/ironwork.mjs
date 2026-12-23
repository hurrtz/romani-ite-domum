import {actor,at,cues,sheet,sin,cos,ease,mix} from './yard.mjs'
import {table} from './shopfloor.mjs'
import {woods} from './timber-frame.mjs'
import {tint} from './pixels.mjs'
import {embers,flames,cloud,sparks,slim,heat,way,noise,wall,masonry,warm,over,STANCE} from './emberwork.mjs'

// A pane of blown glass, from the pot to the frame (2026-12-23): gather on the
// pipe, roll it on the stone, blow, swing the bubble long, open it on the
// stone while it is soft and lay the sheet flat. Each drawing is one pane.
const {round,floor,PI,max,min,hypot,sqrt}=Math
const COUNT=144,LAST=COUNT-2
const DOME=[-43,-1],HOLE=[-35.5,-15.5],SLAB=[4,-12.5],MOULD=[42,-10]
const OUT=22,ROLL=35,BLOW=51,SWING=71,LAY=89,CRACK=99,FLAT=106,FRAME=121,LIFT=130
const HOME=[-19,6],STAND=[-13,5],AWAY=[-17,6],SHE=[52,3],NEAR=[22,3]

const COOL=[0x1d7081,0x38afa9,0x74d8cc,0xdffcf2]
// How hot the glass is: it stays soft until it lies flat.
const warmth=f=>f<BLOW?.98:mix(mix(.98,.72,ease(BLOW,LAY,f)),0,ease(LAY,FRAME+6,f))
// Glass is clear when it cools: from yellow over orange to its own green.
const shade=(k,t)=>{
  const c=COOL[k],h=heat(max(.56,t*[.72,.86,1,1.04][k])),u=max(0,min(1,(t-.06)*1.9)),part=n=>round(mix(c>>n&255,h>>n&255,u))
  return part(16)*65536+part(8)*256+part(0)
}

function kiln(s,n,f){
  at(s,...DOME,()=>{
    s.fine(()=>{
      const {face,joint}=wall(n)
      s.ellipse(0,2,29,8,0x211810,100)
      for(let j=0;j<=46;j++){
        // Straight walls below, a dome above.
        const w=round(j<18?24:24*sqrt(max(0,1-((j-18)/30)**2)))
        for(let i=-w;i<=w;i++){
          const sag=round(5*sqrt(1-(i/max(1,w))**2)),row=floor(j/6),wide=9
          const k=floor((i+(row%2?4:0)+90)/wide),a=(i+(row%2?4:0)+90)%wide,q=i/max(1,w)
          const c=j%6===0||a===0?joint:face[floor(noise(k,row+n)*4)]
          const ink=Math.abs(i)===w?0x241a22:tint(c,(q<-.7?-10:q<-.1?12:q<.4?2:q<.75?-14:-28)+round(7*noise(i,j)-3)-(j>38?18:0))
          s.dot(i,sag-j-3,ink);if(j<46)s.dot(i,sag-j-4,ink)
        }
      }
      s.ellipse(0,-46,6,3,0x241a22);s.ellipse(0,-46,4,1,0x3b2420)
      // The mouth for the pipe and the fire below it.
      s.ellipse(14,-29,8,8,joint);s.ellipse(14,-29,7,7,0x241a22);s.ellipse(14,-29,6,6,heat(f?.78:.5));s.ellipse(13,-28,4,4,heat(f?.95:.6))
      for(let i=-6;i<=6;i++){const h=round(10*sqrt(1-(i/6.6)**2));s.line(-3+i,3-h,-3+i,3,Math.abs(i)>5?0x241a22:heat(f?.55:.36))}
    })
    if(f)flames(s,-1.5,1,5,9,f,2)
    if(f)warm(s,7,-14.5,20,.6)
  })
}

// A lump, a bubble, a bottle: one round shape on the line of the pipe.
function bubble(s,[x,y],angle,long,wide,t,spin,clear){
  s.fine(()=>{
    const c=cos(angle),d=sin(angle),r=max(long,wide)+1
    for(let j=-r;j<=r;j++)for(let i=-r;i<=r;i++){
      const a=(i*c+j*d)/long,b=(-i*d+j*c)/wide,q=a*a*a*a*.35+a*a*.65+b*b
      if(q>1.02)continue
      const e=q>.8||hypot(a,b)>.99
      const lit=(i+.3*j)/r<-.25&&j/r<-.12
      const col=q>.86?tint(shade(0,t),-26):q>.62?shade(1,t):lit?shade(3,t):shade(2,t)
      over(s,2*x+i,2*y+j,col,q>.86?245:mix(250,195,clear))
    }
    // A streak in the glass goes round with the pipe.
    for(let k=-round(long*.6);k<=long*.6;k++){
      const b=wide*.66*sin(spin),z=cos(spin)
      if(z>-.2)over(s,2*x+k*c-b*d,2*y+k*d+b*c,shade(3,min(1,t+.1)),120)
    }
  })
}

// The sheet on the stone: it opens from a roll and becomes flat.
function flat(s,[x,y],open,t,framed=0){
  s.fine(()=>{
    const w=15,deep=round(mix(4,8,open)),high=round(mix(11,1,open)),p=woods(s.joinery??0)
    for(let j=0;j<=deep+high;j++)for(let i=-w;i<=w;i++){
      const u=2*x+i-round(j*.55),v=2*y-j
      const rim=j===0||j===deep+high||Math.abs(i)===w,band=(i+j+40)%14
      over(s,u,v,rim?tint(shade(0,t),-24):open<.6&&j>high+1?shade(1,t):band<3?shade(3,t):shade(2,t),235)
    }
    if(framed>0)for(let k=0;k<3;k++){
      const c=[p[0],p[4],p[2]][k]
      s.line(2*x-w-1,2*y+1-k,2*x+w+1,2*y+1-k,c)
      s.line(2*x-w-1-round((deep+1)*.55),2*y-deep-1-k,2*x+w+1-round((deep+1)*.55),2*y-deep-1-k,c)
    }
  })
}
// The pane in its frame, upright. x,y is the middle of its lower edge.
export function pane(s,[x,y],lean=.25){
  s.fine(()=>{
    const p=woods(s.joinery??0),w=13,h=27
    for(let i=-w-2;i<=w+2;i++)for(let j=0;j<=h+4;j++){
      const u=2*x+i,v=2*y-j+round((i+w)*lean),bar=i<-w||i>w||j<2||j>h+2
      const edge=i===-w-2||i===w+2||j===0||j===h+4,band=(i*2+j+80)%26
      s.dot(u,v,edge?p[0]:bar?(i<0||j>h?p[4]:p[2]):band<3?COOL[3]:band>5&&band<8?COOL[3]:j<9?COOL[1]:tint(COOL[2],i<0?6:-10))
    }
  })
}

function marver(s){
  table(s,5,-10,12,10)
  s.fine(()=>{
    s.poly([[-17,-21],[-13,-28],[30,-28],[34,-21]],0xd8d5cb,0x241a22)
    s.rect(-17,-21,52,3,0x8f8c88);s.line(-17,-18,34,-18,0x241a22)
    for(let i=0;i<20;i++)s.dot(-10+round(38*noise(i,3)),-27+round(5*noise(i,4)),0xb6b2aa)
    s.line(-13,-27,29,-27,0xf4f1e8)
  })
}
function easel(s,taken){
  table(s,...MOULD,8,10)
  // Frames of ash wood wait for the glass.
  s.fine(()=>{
    const p=woods(s.joinery??0),n=taken?1:2
    for(let k=0;k<n;k++){
      const x=78+k*7,y=-26-k
      for(const [a,b,c,d] of [[-7,0,7,0],[-7,-20,7,-20],[-7,0,-7,-20],[7,0,7,-20]]){
        s.line(x+a-1,y+b,x+c-1,y+d,p[0]);s.line(x+a+1,y+b,x+c+1,y+d,p[0]);s.line(x+a,y+b-1,x+c,y+d-1,p[0]);s.line(x+a,y+b,x+c,y+d,p[4])
      }
    }
  })
}

const pipe=(s,a,b)=>slim(s,a,b,0x7a7480,0xb5afb8)
// Where the pipe is: the end at the mouth and the end with the glass.
function blower(s,n,f){
  const t=warmth(f),spin=2*PI*f/8
  if(f<OUT+3){
    // In front of the kiln. The pipe turns between the hands without rest.
    const pull=ease(OUT-4,OUT+3,f),roll=.7*sin(spin)
    const glass=[mix(HOLE[0],HOLE[0]+8,pull)+(f<OUT-4?1.2*sin(2*PI*f/16):0),HOLE[1]-pull]
    const near=[HOME[0]-6,-12.5+roll],far=[HOME[0]-1,-10.5-roll]
    const k=(p,q,u)=>[mix(p[0],q[0],u),mix(p[1],q[1],u)],tail=[HOME[0]+9,-6]
    const line=[k(tail,glass,.48),k(tail,glass,.3)]
    actor(s,n,22,f,HOME,{near:[line[0][0],line[0][1]+roll*.5],far:[line[1][0],line[1][1]-roll*.5],left:true,lean:2-pull,dip:1.4,nod:.6,boots:STANCE,grips:2},()=>{
      pipe(s,tail,glass)
      const size=mix(1.5,6.5,ease(6,OUT-4,f))
      if(pull>.35)bubble(s,glass,PI,size+1,size,t,spin,0)
      else s.fine(()=>s.ellipse(2*HOLE[0],2*HOLE[1],3,3,heat(1)))
    })
    return
  }
  if(f<ROLL){
    const [x,y,w]=way([[OUT+3,...HOME],[ROLL-3,...STAND]],f),dip=sin(2*PI*f/8)
    const tail=[x-9,y-13],glass=[x+17,y-19+.8*dip]
    const u=k=>[mix(tail[0],glass[0],k),mix(tail[1],glass[1],k)]
    actor(s,n,22,f,[x,y],{near:u(.42),far:u(.62),step:w,lean:1,nod:.5,grips:2},()=>{pipe(s,tail,glass);bubble(s,glass,-.25,7.5,6.5,t,spin,0)})
    return
  }
  if(f<BLOW){
    // To and fro on the cool stone, until the lump is even and slim.
    const g=f-ROLL,slide=3.4*sin(2*PI*g/8),down=ease(0,3,g)-ease(13,16,g)
    const glass=[SLAB[0]+2+slide,mix(-19,SLAB[1]-2,down)],tail=[glass[0]-25,glass[1]-4.5-3*(1-down)]
    const u=k=>[mix(tail[0],glass[0],k),mix(tail[1],glass[1],k)]
    const form=ease(2,14,g)
    actor(s,n,22,f,STAND,{near:u(.42),far:u(.64),lean:2.5+.35*slide,dip:1.8+.3*Math.abs(slide),nod:1,boots:STANCE,grips:2},()=>{
      pipe(s,tail,glass);bubble(s,glass,.17,mix(7.5,9.5,form),mix(6.5,5,form),t,spin*1.4,0)
    })
    return
  }
  if(f<SWING){
    // Two breaths: lean back, fill the chest, blow with the whole body.
    const g=f-BLOW,breath=g%10,push=ease(4,7,breath)-ease(8,10,breath)
    const mouth=[STAND[0]+3.6+1.4*push,STAND[1]-28.4+1.2*push],up=ease(0,4,g)
    const a=mix(.35,.72,up)+.04*sin(spin),l=25
    const glass=[mouth[0]+l*cos(a),mouth[1]+l*sin(a)],u=k=>[mix(mouth[0],glass[0],k),mix(mouth[1],glass[1],k)]
    const grow=.5*ease(4,8,g)+.5*ease(14,18,g),r=mix(6,10.5,grow)
    actor(s,n,22,f,STAND,{near:u(.42),far:u(.24),lean:-1+2.4*push,dip:.4+.8*push,nod:-1+1.6*push,boots:STANCE,grips:2},()=>{
      pipe(s,mouth,[mouth[0]+(l-3)*cos(a),mouth[1]+(l-3)*sin(a)]);bubble(s,glass,a,r+1.5,r,t,spin,.4*grow)
    })
    return
  }
  if(f<LAY){
    // The bubble hangs down and swings: its weight draws it long.
    const g=f-SWING,b=.62*sin(2*PI*g/12)*ease(0,3,g)*(1-ease(15,18,g)),lay=ease(13,18,g)
    const a=mix(mix(.72,PI/2-.12,ease(0,4,g))-b,.24,lay)
    const hand=[STAND[0]+mix(8.5,8,lay),STAND[1]-mix(23,19.5,lay)],l=mix(17,18.5,lay)
    const glass=[hand[0]+l*cos(a),hand[1]+l*sin(a)],back=[hand[0]-7.5*cos(a),hand[1]-7.5*sin(a)]
    const long=mix(12,15,ease(2,13,g)),r=mix(10.5,6.5,ease(2,13,g))
    actor(s,n,22,f,STAND,{near:hand,far:[hand[0]-4.5*cos(a),hand[1]-4.5*sin(a)],lean:1+1.8*b,dip:.6+.6*Math.abs(b)+lay,nod:1,boots:STANCE,grips:2},()=>{
      pipe(s,back,[glass[0]-(long/2-1)*cos(a),glass[1]-(long/2-1)*sin(a)]);bubble(s,glass,a,long,r,t,spin*.5,.7)
    })
    return
  }
  if(f<CRACK+9){
    // It lies on the stone; when she has cut the neck, the pipe comes free.
    const free=ease(CRACK,CRACK+7,f),turn=f<CRACK?.8*sin(spin):0
    const hand=[STAND[0]+mix(8,5,free),STAND[1]-mix(19.5,14,free)],a=mix(.24,-.2,free),tip=[hand[0]+mix(11,14,free),hand[1]+mix(11,14,free)*Math.tan(a)]
    actor(s,n,22,f,STAND,{near:[hand[0],hand[1]+turn*.6],far:[hand[0]-4.4,hand[1]-1.1-turn*.6],lean:2-free,dip:1.6-free,nod:1,boots:STANCE,grips:2},()=>pipe(s,[hand[0]-8,hand[1]-8*Math.tan(a)],tip))
    return
  }
  if(f<LIFT){
    // The pipe goes to the kiln, where it stays warm.
    const g=f-CRACK-9,lean=ease(0,6,g),back=ease(8,15,g),done=lean>=1
    const hand=[STAND[0]+mix(5,-6,lean),STAND[1]-mix(14,15,lean)]
    actor(s,n,22,f,[mix(STAND[0],STAND[0]+3,back),STAND[1]],{near:done?[mix(hand[0],SLAB[0]-7,back),mix(hand[1],SLAB[1]-1,back)]:hand,far:done?[mix(hand[0]+2,SLAB[0]-7,back),mix(hand[1]-5,SLAB[1]-4,back)]:[hand[0]-mix(4,-2,lean),hand[1]-mix(1,5,lean)],
      left:lean>.4&&back<.4,lean:1+1.5*back,dip:1.2*back,nod:1,grips:done?0:2},()=>{if(!done)pipe(s,[mix(hand[0]-8,-24,lean),mix(hand[1]+2,5,lean)],[mix(hand[0]+14,-17,lean),mix(hand[1]-3,-20,lean)])})
    return
  }
  const up=ease(LIFT+2,LAST-2,f),x=STAND[0]+3
  const foot=[mix(SLAB[0]+1,x+7,up),mix(SLAB[1],-7.5,up)-2*sin(PI*up)]
  actor(s,n,22,f,[x,STAND[1]],{near:[foot[0]-6,foot[1]-2-3*up],far:[foot[0]+5,foot[1]-3-3*up],lean:2-up,dip:1.5*(1-up),nod:1,grips:2},()=>{
    if(up<.25)flat(s,foot,1,0,1);else pane(s,foot)
  })
}

function helper(s,n,f){
  // She planes a frame until the glass comes, then works on the soft bubble.
  const go=LAY-10,[x,y,w]=way([[go,...SHE],[go+13,...NEAR],[FLAT+7,...NEAR],[FLAT+10,31,3],[FLAT+12,31,3],[FRAME,...NEAR],[LIFT+3,...NEAR],[LAST,35,3]],f)
  if(f<go+2){
    const u=2*PI*f/12,rub=3.6*cos(u)
    actor(s,n,9,f,[x,y],{near:[43.5+rub,-13+.6*sin(u)],far:[40,-12],left:true,lean:2+.4*rub,dip:1.2+.2*rub,nod:1,boots:STANCE,grips:2},()=>{
      s.fine(()=>{
        const p=woods(s.joinery??0),a=round(87+2*rub)
        s.line(66,-22,96,-22,p[0]);s.line(66,-23,96,-23,p[4]);s.line(66,-24,96,-24,p[0])
        s.rect(a-5,-28,10,5,p[0]);s.rect(a-4,-27,8,3,p[2]);s.line(a-4,-27,a+3,-27,p[4])
        // Shavings curl off and drop from the bench.
        for(let i=0;i<5;i++){const v=((f+i*5)%12)/12;s.dot(70-5*v+4*noise(i,f/12|0),-25+34*v*v*(i%2?1:.4),0xf3d394);s.dot(71-5*v+4*noise(i,f/12|0),-26+34*v*v*(i%2?1:.4),0xe0b06a)}
      })
    })
    return
  }
  if(f<FLAT){
    // Wet shears round the neck: a hiss, a crack, and it is off.
    const cut=ease(go+13,CRACK-3,f),snip=f>go+12&&f<CRACK?Math.abs(sin((f-go)*.8)):0,off=ease(CRACK+2,FLAT,f)
    const hand=[mix(x-6,12.5,cut)+3*off,mix(y-15,-19,cut)+3*off],neck=[mix(hand[0]-6,-2.5,cut)+8*off,mix(hand[1]-3,-18.5,cut)+2*off]
    actor(s,n,9,f,[x,y],{near:hand,far:[hand[0]+2,hand[1]-2.5],left:true,step:w,lean:1+2*cut,dip:1+1*cut,nod:1,grips:2},()=>{
      const o=mix(1,2.4,snip)
      slim(s,hand,[neck[0],neck[1]-o],0x7a7480,0xb5afb8);slim(s,[hand[0]+2,hand[1]-2.5],[neck[0],neck[1]+o],0x7a7480,0xb5afb8)
    })
    if(f>=CRACK)sparks(s,[-2.5,-18],f-CRACK+.5,9,3,.5)
    return
  }
  if(f<FLAT+8){
    const u=f-FLAT,push=sin(PI*min(1,u/7))
    actor(s,n,9,f,[x,y],{near:[mix(16,9,push),-16+1.4*push],far:[mix(17,12,push),-18.5+1.4*push],left:true,lean:2+2.4*push,dip:1+2*push,nod:1.4,grips:2},()=>s.fine(()=>{
      const p=woods(s.joinery??0),a=round(2*mix(12,4,push)),b=-29+round(2*push)
      s.rect(a-6,b-3,14,6,p[0]);s.rect(a-5,b-2,12,4,p[2]);s.line(a-5,b-2,a+6,b-2,p[4])
    }))
    return
  }
  const has=f>=FLAT+12&&f<FRAME+2,lay=ease(FRAME-3,FRAME+3,f)-ease(FRAME+4,LIFT,f)
  const right=f<FLAT+12||f>=LIFT+3
  actor(s,n,9,f,[x,y],{near:has||lay>0?[mix(x-7,13,lay),mix(-15,-14.5,lay)]:[x+(right?6:-6),-14],far:has||lay>0?[mix(x-9,11,lay),mix(-17,-17,lay)]:[x+(right?7:-7),-15],left:!right,step:w,lean:1+2.2*lay,dip:.6+1.4*lay,nod:1,grips:has?2:0},()=>{
    if(has)s.fine(()=>{
      const p=woods(s.joinery??0),c=[2*mix(x-10,SLAB[0]+2,lay),2*mix(-15,-14,lay)]
      for(const d of [-1,0,1])for(const [a,b] of [[0,0],[-5,-9]])s.line(c[0]-16+a,c[1]+b+d,c[0]+16+a,c[1]+b+d,d?p[0]:p[4])
      for(const a of [-16,16])s.line(c[0]+a,c[1],c[0]+a-5,c[1]-9,p[4])
    })
  })
}

function scene(s,n,f,active){
  const run=active&&f
  kiln(s,n,run?f:0)
  if(run)cloud(s,f,{x:DOME[0],y:-26,from:-30,to:COUNT,every:3.5,life:30,rise:34,drift:9,size:5,color:0x8f8a86,alpha:75,spread:3})
  easel(s,run&&f>=FLAT+12)
  marver(s)
  const stored=!run||f>=CRACK+15
  if(stored)pipe(s,[-24,5],[-17,-20])
  if(!run){
    if(!f)return
    if(f<LAY)return
    if(f<FRAME)flat(s,[SLAB[0]+1,SLAB[1]],f<FLAT?0:1,0,0)
    else if(f<LAST-6)flat(s,[SLAB[0]+1,SLAB[1]],1,0,1)
    else pane(s,[SLAB[0]+2,SLAB[1]+1])
    return
  }
  if(f>=LAY&&f<FLAT)bubble(s,[SLAB[0]+mix(1.5,1,ease(LAY,CRACK,f)),SLAB[1]-3.2],.1*(1-ease(LAY,LAY+5,f)),15,6.5,warmth(f),2*PI*f/16,.7)
  else if(f>=FLAT&&f<LIFT+2)flat(s,[SLAB[0]+1,SLAB[1]],ease(FLAT,FLAT+7,f),warmth(f),f>=FRAME+2?1:0)
  helper(s,n,f)
  blower(s,n,f)
}

sheet('molten',COUNT,(s,n,f)=>scene(s,n,f,true),(s,f,t,n)=>scene(s,n,f,false),true)
cues('molten',COUNT,[['fire',4/LAST],['breath',(BLOW+4)/LAST],['breath',(BLOW+14)/LAST],['crystal',CRACK/LAST],['scrape',(FLAT+3)/LAST]])
