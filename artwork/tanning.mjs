import {sheet,tau,round,sin,cos,mix,clamp} from './yard.mjs'
import {tint} from './pixels.mjs'
import {woods,post,plank,brace,pin} from './timber-frame.mjs'
import {wrap,noise,smooth,keys,walking,person,rod,fall,knife} from './gestures.mjs'

// Two tanners at nine pictures a second (owner, 2026-12-23). One soaks the
// raw hide in the tub while the other whets the knives. Together they hang it
// into the frame, lace it tight and scrape it with two-handed knives, lane by
// lane, one stroke in 14 pictures. The same skin is seen all the way: over the
// arm, in the frame and folded at the end.
const COUNT=224,SOAK=14,LIFT=46,HANG=60,SCRAPE=100,BEAT=14,BEATS=6
const FREE=SCRAPE+BEAT*BEATS
const raw=[0x7d4a2b,0xc98f55,0xe9b877,0xf8d9a0],tan=[0x6d2f1d,0x9c4526,0xc05c30,0xd87a43]
const deep=0x6e3a26,tub=-27,centre=12

function bath(s,foam){
  const p=woods(s.joinery)
  s.fine(()=>{
    const x=tub*2
    s.ellipse(x,1,33,8,0x211c23,106)
    for(let i=-27;i<=27;i++){
      const foot=round(4-9*(i/27)**2)
      const board=(i+27)%7
      const color=board===0?p[0]:board===1?p[4]:i>11?p[1]:i<-7?p[3]:p[2]
      s.line(x+i,-20,x+i,foot,color)
      if(i%3===0)s.line(x+i,foot-7,x+i,foot-3,p[1],160)
      s.dot(x+i,foot,p[0])
      s.line(x+i,foot-5,x+i,foot-2,p[0])
      s.line(x+i,foot-4,x+i,foot-3,i>11?0x50443e:0x887968)
      if(board===3)s.dot(x+i,foot-4,0xe1c48b)
    }
    for(const [w,h,c] of [[28,10,p[0]],[27,9,p[4]],[25,8,p[2]],[23,7,p[0]],[21,5,0x365353]])
      s.ellipse(x,-20,w,h,c)
    s.ellipse(x,-18,19,3,0x547573)
    s.line(x-16,-19,x-5,-19,0xa2c9bd)
    if(foam)for(let i=0;i<18;i++)s.ellipse(x-14+i*17%28,-21+i%4,2,1,i%3?0x8db8ad:0xe6eac9)
  })
}

function rack(s){
  const p=woods(s.joinery)
  s.fine(()=>{
    const x=2*centre
    s.ellipse(x,1,54,9,0x211915,87)
    for(const u of [x-40,x+38]){
      brace(s,p,u,-31,u+13,1)
      post(s,p,u-4,4,84,9)
      plank(s,p,u-6,-4,u+12,0,5,4)
    }
    for(const y of [-72,-10]){
      plank(s,p,x-46,y-3,x+46,y-3,7)
      for(const u of [x-40,x+38]){
        for(let j=-4;j<=4;j+=2){
          s.line(u+j-1,y-5,u+j+2,y+5,0x4e301d)
          s.line(u+j,y-5,u+j+3,y+5,j%4?0xbb8750:0xe4c28b)
        }
        pin(s,u,y)
      }
      for(let j=-30;j<=30;j+=10){
        s.line(x+j,y,x+j+1,y+(y===-10?-7:7),p[0])
        s.dot(x+j,y-1,p[4])
      }
    }
  })
}

// One lane after the other loses its hair, each half in the hands of one
// worker. Four lanes in four strokes, then the skin is smoothed once more.
const cleaned=(f,a,b)=>{
  const right=a>0,lane=Math.min(3,Math.floor(Math.abs(a)/3.6)),k=[2,1,3,0][lane]
  const u=f-SCRAPE-(right?BEAT/2:0)-k*BEAT
  return u>=7||u>1&&b<keys(u,[1,-31],[7,-8])
}
const outline=[[-14,-31],[-10,-32],[-6,-30],[0,-29.5],[6,-30],[10,-32],[14,-31],[12,-26],[13,-22],[11.5,-17],[14.5,-11],[12,-8],[6,-10.5],[0,-9.5],[-6,-10.5],[-12,-8],[-14.5,-11],[-11.5,-17],[-13,-22],[-12,-26]]
const patches=[[-6,-24,3.4,2.6],[1,-26,2.6,2],[7,-21,3,2.6],[-8,-14.5,2.4,2],[6,-13,1.8,1.4],[-1,-18,1.6,2.2]]
// The skin between four hands or in the frame. `wide` is how far it is spread,
// `top` where its upper edge is held, `taut` how flat it is.
function skin(s,f,{wide=1,top=-31,taut=0,done=false,x=centre}){
  s.fine(()=>{
    const long=mix(.62,1,smooth((wide-.3)/.5)),put=(a,b)=>{
      const sag=(1-taut)*(3.4*(1-(a/14)**2)*(1.2-.5*wide)),narrow=1-(1-taut)*.17*clamp((b+31)/22)
      return [2*(x+a*wide*narrow),2*(top+(b+31)*long*mix(.93,1,taut)+sag)]
    }
    const pts=outline.map(p=>put(...p)),ys=pts.map(p=>p[1]),lo=Math.floor(Math.min(...ys)),hi=Math.ceil(Math.max(...ys))
    s.poly(pts,tan[1],0x3f2217)
    for(let v=lo+1;v<hi;v++){
      const hits=[]
      for(let i=0;i<pts.length;i++){
        const [a,c]=pts[i],[d,e]=pts[(i+1)%pts.length]
        if(c<=v&&e>v||c>v&&e<=v)hits.push(a+(v-c)*(d-a)/(e-c))
      }
      hits.sort((p,q)=>p-q)
      for(let k=0;k+1<hits.length;k+=2)for(let u=Math.ceil(hits[k])+1;u<hits[k+1]-.5;u++){
        const a=(u/2-x)/wide,b=(v/2-top)/long-31,fold=(1-taut)*(.55*sin(a*1.05+b*.12)+.45*sin(a*.47-b*.09+1))
        const clean=done||cleaned(f,a,b),p=clean?tan:raw
        let c=p[Math.max(0,Math.min(3,round(2.1+fold*1.1-(Math.abs(a)>12?.8:0)+(noise(round(a*2),round(b))-.5)*.7)))]
        if(!clean&&patches.some(([m,n,r,q])=>((a-m)/r)**2+((b-n)/q)**2<.8+.5*noise(round(a*3),round(b*3))))c=tint(deep,fold*12)
        if(clean&&noise(round(a*1.7),Math.floor(b/5))<.12)c=tint(c,12)
        s.dot(u,v,c)
      }
    }
  })
}
// Cords from the edge of the skin to the frame, tightened one by one.
const TIES=[[-14,-31,-19,-36],[14,-31,19,-36],[-13,-22,-19,-22],[13,-22,19,-22],[-14.5,-11,-19,-5.5],[14.5,-11,19,-5.5],[0,-29.5,0,-36],[0,-9.5,0,-5.5]]
function ties(s,f){
  s.fine(()=>{
    for(const [i,[a,b,c,d]] of TIES.entries()){
      const row=i<2?0:i===6?.4:i<4?1:2,t=f<SCRAPE?smooth((f-HANG-22-row*5)/4):1-smooth((f-FREE-2-(2-row)*3)/3)
      if(t<=.05)continue
      const x=2*(centre+a),y=2*b,u=mix(x,2*(centre+c),t),v=mix(y,2*d,t)
      s.line(x,y+1,u,v+1,0x5b3a22);s.line(x,y,u,v,0xf0d9a4);s.dot(x,y,0x3f2217)
    }
  })
}
// The skin over both forearms, wet or finished.
function drape(s,[x,y],done,f,wet){
  s.fine(()=>{
    const u=round(2*x),v=round(2*y),p=done?tan:raw
    for(let i=-9;i<=9;i++){
      const down=round(17-2.5*Math.abs(sin(i*.9))-(i>4?3:0)),up=-round(3*Math.sqrt(1-(i/9.5)**2))
      for(let j=up;j<=down;j++){
        const edge=j===up||j===down||Math.abs(i)===9,spot_=!done&&((i+3)**2/9+(j-8)**2/14<1||(i-5)**2/5+(j-3)**2/5<1)
        s.dot(u+i,v+j,edge?0x3f2217:spot_?deep:p[Math.max(0,Math.min(3,round(2.2+1.1*sin(i*.75)-j*.05-(j===1?1:0))))])
      }
      if(done&&i%3===0)s.dot(u+i,v+down-2,0xe9b877)
    }
  })
  if(wet)fall(s,f,{count:16,period:14,from:(t,r)=>[2*x-8+r(1)*16,2*y+16],to:14,spread:1,start:.3,gravity:.6,tone:[0x65c6ca,0xa2e6e4]})
}
const HOOKS=[[centre-23,-19],[centre+24,-19]]
const hung=(s,[x,y])=>knife(s,[x-3,y],[x+3,y])

// Scraping: the weight goes down with the blade, then a lighter way back up.
function scraping(s,n,f,right){
  const d=right?1:-1,c=wrap(f-SCRAPE-(right?BEAT/2:0),BEAT),k=Math.floor((f-SCRAPE-(right?BEAT/2:0))/BEAT)
  const on=keys(f,[SCRAPE-6,0],[SCRAPE,1])*(1-keys(f,[FREE-1,0],[FREE+5,1]))
  const down=keys(c,[0,0],[7,1],[8.5,1],[14,0]),off=keys(c,[7,0],[9,1],[12,1],[14,0])
  const lane=[9,5,12.6,2.6][clampK(k)],x=centre+d*mix(8,lane,.55)+d*1.2*off,y=mix(-29,-9.5,down)
  const hand=[mix(HOOKS[right?1:0][0],x,on),mix(HOOKS[right?1:0][1],y,on)]
  person(s,n,right?12:8,f,[centre+d*21.5,7],{near:[hand[0]+d*3.6,hand[1]],far:[hand[0]-d*3.6,hand[1]-.6],left:right,
    lean:2+on*(1.6-1.4*off),dip:on*(4.6*down),nod:1+on*down,grips:2,boots:on>.5?[[3,0,0],[-4.5,0,0]]:undefined},(a,b)=>knife(s,a,b))
  if(on>=1&&f<FREE)fall(s,f-(right?BEAT/2:0),{count:18,period:BEAT,from:t=>[2*x,2*mix(-29,-9.5,keys(wrap(t-SCRAPE,BEAT),[0,0],[7,1]))+3],to:(u,r)=>14+r(9)*5,spread:9,start:.2,gravity:.35,
    tone:k<4?[raw[3],raw[2],deep]:[tan[3],raw[2]],when:t=>{const w=wrap(t-SCRAPE,BEAT);return w>1&&w<7},seed:right?3:1,big:k<4})
}
const clampK=k=>k<4?Math.max(0,k):0
function shavings(s,f){
  const much=f<SCRAPE?.25:.25+.75*clamp((f-SCRAPE-4)/(BEAT*4))
  s.fine(()=>{for(let i=0;i<70*much;i++){
    const x=round(2*centre+(noise(i,1)-.5)*54),y=round(14+(noise(i,2)-.3)*8)
    s.line(x,y,x+1+i%2,y,[raw[2],raw[3],tan[3],raw[1]][i%4]);s.dot(x+1,y-1,[raw[3],raw[2]][i%2])
  }})
}

function master(s,n,f){
  if(f>=SCRAPE-6&&f<FREE+5)return scraping(s,n,f,false)
  if(f<HANG+6){
    // Into the tub, twice pushed under, up again with a straight back.
    const x=keys(f,[2,-48],[10,-41,'even'],[LIFT+6,-41],[HANG+6,-3.4,'even']),y=keys(f,[2,3],[10,6,'even'],[LIFT+6,6],[HANG+6,7])
    const inn=keys(f,[9,0],[15,1])*(1-keys(f,[LIFT-6,0],[LIFT+3,1,'slow'])),c=wrap(f-SOAK,BEAT),push=f>=SOAK&&f<LIFT-4?keys(c,[0,0],[5,1],[9,.8],[14,0]):0
    const at=[mix(x+8,tub-3+2*push,inn),mix(y-18,-10.5+3*push,inn)]
    if(inn<.75)person(s,n,8,f,[x,y],{near:[at[0]-2,at[1]+1],far:[at[0]+3,at[1]],step:walking(f,[2,10],[LIFT+6,HANG+6]),lean:1+3*inn,dip:4*inn,nod:1+inn,grips:2},()=>drape(s,at,false,f,f>LIFT-6))
    else person(s,n,8,f,[x,y],{near:[at[0]-3,at[1]],far:[at[0]+4,at[1]-1],lean:3+2.4*push,dip:3+2.4*push,nod:2,grips:push>.55?0:2},()=>soaking(s,f,push))
    return
  }
  lacing(s,n,f,-1)
}
// Bulges of the wet hide stay above the water where nobody presses.
function soaking(s,f,push){
  s.fine(()=>{
    const x=2*tub,y=-19
    for(let i=-13;i<=13;i++){
      const h=round((3.5-3*push)*Math.sqrt(1-(i/13.5)**2)*(1+.3*sin(i*.8)))
      for(let j=0;j<h;j++)s.dot(x+i,y-j,j===h-1?raw[3]:(i+4)**2<14?deep:raw[2])
      if(h)s.dot(x+i,y-h,0x3f2217)
    }
    for(let k=0;k<2;k++){
      const a=wrap((f-SOAK)/BEAT+k/2,1),r=9+11*a
      for(let i=0;i<40;i++){const w=i*tau/40,px=x+cos(w)*r,py=-18+sin(w)*r*.17;if(Math.abs(px-x)<20&&a<.9)s.dot(px,py,a<.5?0xc9ebdf:0x8db8ad)}
    }
  })
  fall(s,f-SOAK,{count:14,period:BEAT,from:(t,r)=>[2*tub+(r(1)-.5)*22,-20],to:-17,spread:4,drift:2.4,start:-3.4,gravity:.42,tone:[0xa2e6e4,0x65c6ca,0xe8fbf4],when:t=>{const w=wrap(t,BEAT);return w>2&&w<6}})
}
// Both hold the skin by its corners, then tie the cords from top to bottom.
const spread=f=>f<SCRAPE?keys(f,[HANG+2,.3],[HANG+12,1]):keys(f,[FREE+18,1],[FREE+25,.35])
const height=f=>f<SCRAPE?keys(f,[HANG+8,-15],[HANG+18,-31,'slow']):keys(f,[FREE+10,-31],[FREE+17,-17])
function lacing(s,n,f,d){
  const before=f<SCRAPE,role=d<0?8:12,w=spread(f),top=height(f),u=before?f-HANG-22:FREE+13-f
  const corner=[centre+d*13.5*w,top+1]
  // From above to below while lacing, from below to above while taking it out.
  const row=keys(u,[0,0],[4,0],[7,1],[9,1],[12,2]),tie=u>0&&u<16?1:0,knot=tie*sin(u*1.5)*1.2
  const ty=row<1?mix(-32,-22,row):mix(-22,-9,row-1),spot_=[centre+d*(16.5+knot),ty+.6*Math.abs(knot)]
  const hold=before?1-keys(f,[HANG+18,0],[HANG+22,1]):keys(f,[FREE+9,0],[FREE+13,1])
  const back=keys(f,[SCRAPE-9,0],[SCRAPE-6,1])*(before?1:0),x=mix(centre+d*(13.5*w+8),centre+d*21.5,1-hold)
  const hand=[mix(mix(spot_[0],corner[0],hold),HOOKS[d<0?0:1][0],back),mix(mix(spot_[1],corner[1],hold),HOOKS[d<0?0:1][1],back)]
  const squat=clamp((hand[1]+20)/11)
  person(s,n,role,f,[x,7],{near:[hand[0]+d*2,hand[1]+1],far:[hand[0]-d*(tie?1:2),hand[1]-1],left:d>0,step:f>HANG+2&&f<HANG+12||f>FREE+18&&f<FREE+25,
    lean:2+1.5*squat,dip:4*squat,nod:mix(-1,2,squat),grips:2},()=>{})
}
function helper(s,n,f){
  if(f>=SCRAPE-6&&f<FREE+5)return scraping(s,n,f,true)
  if(f<HANG+6){
    // Long strokes of the whetstone along the edge of a knife.
    const c=wrap(f,7),go=keys(f,[LIFT,0],[LIFT+7,1]),x=keys(f,[LIFT+6,46],[LIFT+13,centre+25,'even'],[LIFT+15,centre+25],[HANG+6,27.4,'even'])
    const at=[mix(x-8,HOOKS[1][0],go*(f>LIFT+12?1:0)),mix(-13,HOOKS[1][1],go*(f>LIFT+12?1:0))],rub=f<LIFT?keys(c,[0,0],[4,1],[7,0]):0
    const held=f<LIFT+15
    person(s,n,12,f,[x,5],{near:[at[0]+3.5-5*rub,at[1]+1.2],far:[at[0]-4,at[1]+.5],left:true,step:walking(f,[LIFT+6,LIFT+13],[LIFT+15,HANG+6]),lean:1+rub,dip:.8*rub,nod:2,grips:2},()=>{
      if(held)knife(s,[at[0]-4,at[1]+.5],[at[0]+4,at[1]+1])
      if(f<LIFT)s.fine(()=>{const u=round(2*(at[0]+3.5-5*rub)),v=round(2*at[1]);s.rect(u-3,v-3,6,3,0x3b3840);s.line(u-2,v-3,u+1,v-3,0xaba59f)})
    })
    return
  }
  if(f>=FREE+25)return person(s,n,12,f,[keys(f,[FREE+26,centre+13],[FREE+34,46,'even']),keys(f,[FREE+26,7],[FREE+34,5])],{near:[keys(f,[FREE+26,centre+5],[FREE+34,40,'even']),-13],far:[keys(f,[FREE+26,centre+3],[FREE+34,41,'even']),-14],
    left:f<FREE+27,step:walking(f,[FREE+26,FREE+34]),lean:1,nod:1,grips:0},()=>{})
  lacing(s,n,f,1)
}
function folded(s,n,f){
  // Folded once, it goes over the arms and away.
  const u=f-FREE-25,x=keys(u,[0,centre-13],[2,centre-13],[9,-17,'even']),y=keys(u,[2,7],[9,9])
  const at=[mix(centre-3,x+(u>2?-8:8),keys(u,[0,0],[3,1])),y-18]
  person(s,n,8,f,[x,y],{near:[at[0]-2,at[1]+1],far:[at[0]+3,at[1]],left:u>2,step:walking(u,[2,9]),lean:1,nod:1,grips:2},()=>drape(s,at,true,f,false))
}

function scene(s,n,f){
  s.joinery=n
  rack(s)
  bath(s,false)
  shavings(s,f)
  if(f<LIFT+15||f<SCRAPE-6&&f>=LIFT+15||f>=FREE+5||!f){hung(s,HOOKS[0]);if(f>=LIFT+15||!f)hung(s,HOOKS[1])}
  if(!f)return
  const out=f>=FREE+25
  if(f>=HANG+6&&!out){
    const laced=f<SCRAPE?smooth((f-HANG-24)/14):1-smooth((f-FREE-2)/8)
    skin(s,f,{wide:spread(f),top:height(f),taut:laced,done:f>=FREE})
    ties(s,f)
  }
  helper(s,n,f)
  if(out)folded(s,n,f);else master(s,n,f)
}

function stored(s,f,t,n){
  s.joinery=n
  rack(s);bath(s,false);shavings(s,f)
  hung(s,HOOKS[0]);hung(s,HOOKS[1])
  if(!f)return
  if(f<HANG+18){s.fine(()=>{for(let i=-13;i<=13;i++){const h=round(3*Math.sqrt(1-(i/13.5)**2));for(let j=0;j<h;j++)s.dot(2*tub+i,-19-j,(i+4)**2<14?deep:raw[2])}})}
  else if(f<FREE+25){skin(s,f,{taut:1,done:f>=FREE});ties(s,SCRAPE)}
  else drape(s,[centre-10,-6.5],true,f,false)
}

sheet('tanning',COUNT,scene,stored,true)
