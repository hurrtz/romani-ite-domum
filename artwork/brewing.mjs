import {sheet,ink,sun,tau,round,sin,cos,mix,clamp} from './yard.mjs'
import {woods,plank,post} from './timber-frame.mjs'
import {wrap,noise,smooth,keys,walking,marked,person,shade_,sack,vessel,spot,rod,billet,flames,fall,stream,steam,tankard} from './gestures.mjs'

// Two brewers at a copper kettle, at nine pictures a second (owner,
// 2026-12-23). One tips in the malt and stirs from a wooden step, the other
// brings the water and keeps the fire. At the end two mugs are drawn from
// the tap. A stroke of the paddle takes 14 pictures, a new log comes every 28.
const COUNT=240,STIR=66,BEAT=14,LAY=STIR+BEAT*7,TAP=[195,208]
const gleam=0xffefa4,rim=-22
const malt=[0xa8692b,0xc98a3c,0xe3ac56,0xf3cb7c],wort=[0xa85a1c,0xcf7a22,0xe6921e,0xf3b444,0xffefa4],water=[0x3c8fb0,0x5bcde3,0xbdeef0]

function kettle(s,f,heat,open){
  // A low masonry hearth, open in the middle for the stoker. Build
  // its arch from the same dressed stone or clay as the local chimney.
  const stone=[
    [0x312320,0x684239,0x996953,0xd19c71],
    [0x3e2018,0x71412c,0xa7653a,0xe29d63],
    [0x282123,0x50443e,0x837364,0xb7aa96],
    [0x26202a,0x4d4244,0x78605c,0xb19179]
  ][s.joinery]
  s.fine(()=>{
    const [outline,shade,block,sill]=stone
    s.ellipse(8,3,47,10,0x291e1a,100)
    s.ellipse(8,-5,34,11,outline)
    for(const [x,y,w] of [[-25,-6,12],[-12,-5,10],[19,-5,12],[32,-6,11],
      [-24,-13,15],[-8,-12,9],[17,-12,9],[27,-13,14]]){
      s.rect(x,y,w,8,outline);s.rect(x+1,y+1,w-2,6,x>18?shade:block)
      s.line(x+1,y+1,x+w-2,y+1,sill);s.line(x+2,y+6,x+w-2,y+6,shade)
      s.dot(x+3,y+3,shade)
    }
    for(let i=0;i<9;i++){
      const a=i*Math.PI/9,b=(i+1)*Math.PI/9
      const pt=(t,r)=>[8+round(r*cos(t)),1-round(r*sin(t))]
      s.poly([pt(a,9),pt(b,9),pt(b,15),pt(a,15)],i%2?sill:block,outline)
    }
    if(heat>0)flames(s,f,[8,2],8,7,heat,{period:14,seed:3,sparks:3})
    // A wide, burnished copper pan with hammered facets, thin rolled
    // seams and two iron ring handles. The bright band follows the lip.
    for(const x of [-30,46]){
      s.ellipse(x,-34,10,7,0x34211c);s.ellipse(x,-35,8,5,0xa3673e)
      s.ellipse(x,-35,6,4,0x382019);s.line(x-6,-39,x-1,-40,0xffcf84)
    }
    const copper=[0x34201b,0x552c20,0x793623,0x994526,0xb85b2e,0xd0743d,0xe79654,0xffc97e,0xffffb0]
    for(let i=-35;i<=35;i++){
      const x=8+i,edge=Math.sqrt(1-(i/35)**2),base=round(-37+26*edge)
      const band=round(-37+17*edge)
      for(let y=-44;y<=base;y++){
        const glitter=.36*sin(x*11+y*15)+.15*cos(x*3-y*7)
        const light=4.2+1.9*Math.cos((i+16)*.083)+1.2*Math.cos((i+19)*.28)+glitter
        const c=round(light-2*Math.pow((y+42)/31,2))
        s.dot(x,y,copper[y===base||!edge?0:Math.min(7,Math.max(1,c))])
      }
      s.line(x,band,x,band+2,copper[1])
      s.dot(x,band-1,copper[i<0?6:4])
      if(i%8===0){
        s.ellipse(x,band,2,2,copper[1])
        s.dot(x-1,band-1,copper[7]);s.dot(x,band,copper[5])
      }
    }
    for(const [rx,ry,c] of [[38,14,0],[36,13,5],[35,12,7],[33,11,2],[31,9,1],[29,7,0]])
      s.ellipse(8,-45,rx,ry,copper[c])
    s.line(-18,-35,-6,-32,copper[7]);s.line(-6,-32,7,-31,copper[8])
    s.line(4,-32,23,-33,copper[7])
    // Short spigot, bronze ferrule and stopcock.
    s.ellipse(-10,-24,5,5,copper[0]);s.ellipse(-10,-24,4,4,copper[6])
    for(let j=-3;j<=3;j++)s.line(-10,-24+j,-30,-20+j,copper[[0,7,6,5,3,2,0][j+3]])
    s.rect(-33,-23,7,10,copper[0]);s.rect(-32,-22,5,8,copper[4])
    s.line(-31,-22,-31,-15,copper[7])
  })
  s.line(-11,-13,-11,-16,ink)
  if(open)s.line(-11,-13,-10,-16,sun)
  else s.line(-13,-15,-9,-15,sun)
}

const level=f=>keys(f,[20,0],[34,.35],[40,.5],[48,1],[TAP[0],1],[TAP[1]+10,.72])
const heat=f=>keys(f,[0,0],[4,.35],[60,.6],[80,1],[LAY,1],[TAP[1],.25],[COUNT,.15])
// What is in the kettle turns with the paddle and bubbles once it is hot.
function brew(s,f,still){
  const l=level(f);if(l<=.02)return
  const wet=smooth((f-30)/14),y=round(2*rim+7-5*l),a=round(29*(.62+.38*l)),b=round(a*.24),q=f<STIR||still?0:tau*(Math.min(f,LAY)-STIR)/28
  s.fine(()=>{
    for(let j=-b;j<=b;j++)for(let i=-a;i<=a;i++){
      const d=(i/a)**2+(j/b)**2;if(d>1)continue
      const r=Math.sqrt(d),w=Math.atan2(j/b,i/a)-q-r*2.2,foam=sin(w*3+r*9)+.7*sin(w*5-r*4)
      s.dot(8+i,y+j,wet<.5?malt[Math.floor(noise(i,j)*4)]:d>.86?wort[0]:foam>1.15?wort[4]:foam>.75?wort[3]:foam<-.9?wort[1]:wort[2])
    }
    if(f>STIR-6&&!still)for(let i=0;i<9;i++){
      const u=wrap(f/BEAT+i*.37,1),r=noise(i,1)*.8,w=noise(i,2)*tau
      if(u<.6){const x=round(8+cos(w)*a*r),v=round(y+sin(w)*b*r);s.dot(x,v,wort[4]);if(u>.2){s.dot(x+1,v,wort[4]);s.dot(x,v-1,0xfff8d7);s.dot(x+1,v-1,wort[3])}}
    }
  })
}

const STEP=[-28,-3]
function step(s,n){
  s.fine(()=>{
    const p=woods(n)
    shade_(s,-28,3,11,3,90)
    for(const x of [-74,-46])post(s,p,x,6,13,6)
    plank(s,p,-76,-8,-37,-8,6,7)
  })
}
// The paddle: a long shaft with a flat blade that is below the surface.
const oar=(s,a,b)=>rod(s,a,b,3,[0x4a2a1b,0x86572e,0xb98246,0xe0b06a,0xffdb93])
const LEAN=[[-16,2],[-13,-38]]
const EMPTY=[-45,7],TRAY=[-9.5,9],PAIL=[46,8],LOGS=[38,9]

function first(s,n,f){
  if(f<54){
    // Up the step with the sack, over the rim with it, then lay it aside.
    const [x,y]=keys(f,[2,[-41,4],'even'],[10,STEP,'even'],[40,STEP],[47,[-41,4],'even'])
    const tip=keys(f,[11,0],[18,1,'slow'],[33,1],[39,0]),down=keys(f,[47,0],[53,1]),shake=f>20&&f<33?Math.abs(sin((f-20)/13*tau*1.5)):0
    const full=1-smooth((f-18)/15),side=f>40?-1:1,a=1.75*tip
    const foot=[mix(mix(x+side*8,x+7,tip),EMPTY[0],down),mix(mix(y-9,y-30-1.5*shake,tip),EMPTY[1],down)]
    const p=v=>{const q=spot(foot,a,v);return [q[0]/2,q[1]/2]}
    marked(s,9,[-41,4],()=>person(s,n,9,f,[x,y],{near:p([-side*5,-5]),far:p([side*3,-13]),left:side<0,step:walking(f,[2,10],[40,47]),
      lean:1+2*tip+3*down,dip:4*down,nod:1+down-tip,grips:2,aloft:y<3},()=>sack(s,foot,full*.8,0,a,malt[2])))
    if(f>17&&full>.02)fall(s,f,{count:60,period:9,from:()=>spot(foot,a,[3,-25]),to:2*rim+3,spread:7,push:.35,start:.3,gravity:.6,tone:malt})
    return
  }
  if(f<LAY+10){
    const [x,y]=keys(f,[54,[-41,4],'even'],[60,STEP,'even']),on=keys(f,[59,0],[66,1])*(1-keys(f,[LAY,0],[LAY+8,1]))
    const q=tau*(f-STIR)/BEAT,go=f>=STIR&&f<LAY?1:0
    const tip=[mix(LEAN[0][0],6+go*11*cos(q),on),mix(LEAN[0][1],rim+1.5+go*3*sin(q),on)]
    const top=[mix(LEAN[1][0],-19+go*3*cos(q),on),mix(LEAN[1][1],-40+go*1.5*sin(q),on)]
    const at=k=>[mix(top[0],tip[0],k),mix(top[1],tip[1],k)],hold=keys(f,[57,0],[60,1])
    const a=at(.1),b=at(.32)
    if(on<=0)oar(s,top,tip)
    marked(s,9,[-41,4],()=>person(s,n,9,f,[x,y],{near:[mix(x+6,b[0],hold),mix(y-13,b[1],hold)],far:[mix(x+8,a[0],hold),mix(y-14,a[1],hold)],step:walking(f,[54,60]),
      lean:1+on*(1.5+go*2.6*cos(q)),dip:on*(.6+go*.9*sin(q)),nod:1+on,grips:2,aloft:y<3},()=>{if(on>0){oar(s,top,tip);wake(s,f,tip,on*go)}}))
    return
  }
  oar(s,...LEAN)
  draw_(s,n,f)
}
function wake(s,f,[x,y],k){
  if(k<=0)return
  s.fine(()=>{for(let i=-5;i<=5;i++)s.dot(2*x+i,2*y+1+round(Math.sqrt(26-i*i)*.4),Math.abs(i)>3?wort[3]:wort[4])})
}
// Two mugs on a board under the tap, one after the other.
function tray(s,[x,y],a,b){
  s.fine(()=>{plank(s,woods(s.joinery??0),2*x-17,2*y,2*x+17,2*y,4,4)})
  tankard(s,[x-5,y-.5],a);tankard(s,[x+4.5,y-.5],b)
}
const mugs=f=>TAP.map(k=>clamp((f-k)/10))
function draw_(s,n,f){
  const u=f-LAY-10,[x,y]=keys(u,[0,STEP],[8,[-31,9],'even'],[TAP[1]+16-LAY-10,[-31,9]],[TAP[1]+22-LAY-10,[-41,5],'even'])
  const bend=keys(u,[7,0],[11,1],[13,1],[18,.55],[TAP[1]+10-LAY-10,.55],[TAP[1]+16-LAY-10,0]),hold=keys(u,[7,0],[11,1])
  const at=keys(u,[12,TRAY],[18,[-9.5,0],'slow'],[TAP[0]+10-LAY-10,[-9.5,0]],[TAP[1]-LAY-10,[-19,0]],[TAP[1]+10-LAY-10,[-19,0]],[TAP[1]+16-LAY-10,[x+9,-10]],[60,[x+9,-10]])
  const [a,b]=mugs(f)
  marked(s,9,[-41,4],()=>person(s,n,9,f,[x,y],{near:[mix(x+6,at[0]-7,hold),mix(y-12,at[1],hold)],far:[mix(x+8,at[0]-3,hold),mix(y-13,at[1]-.5,hold)],step:walking(u,[0,8],[TAP[1]+16-LAY-10,TAP[1]+22-LAY-10]),
    lean:1+3*bend,dip:4*bend,nod:1+bend,grips:2,aloft:y<3},()=>{if(u>=10)tray(s,at,a,b)}))
  if(u<10)tray(s,TRAY,0,0)
  for(const k of TAP)if(f>k&&f<k+10)stream(s,f,[-29,-14],[-29,-6],{tone:[wort[1],wort[2],0xfff8d7],wide:3,period:7})
}

function second(s,n,f){
  if(f<64){
    const x=keys(f,[2,47],[10,34,'even'],[50,34],[56,40,'even']),tip=keys(f,[24,0],[31,1,'slow'],[45,1],[50,0]),down=keys(f,[56,0],[62,1])
    const a=-1.45*tip,foot=[mix(mix(x-8,x-6,tip),PAIL[0],down),mix(mix(-7,-28,tip),PAIL[1],down)]
    const p=v=>{const q=spot(foot,a,v);return [q[0]/2,q[1]/2]},right=down>0
    person(s,n,6,f,[x,4],{near:p([right?-6:6,-7]),far:p([right?5:-3,-9]),left:!right,step:walking(f,[2,10],[50,56]),lean:1+2.5*tip+3*down,dip:4*down,nod:1+down-tip,grips:2},()=>
      vessel(s,foot,a,{mouth:10,foot:8,high:15,what:water,fill:.62*(1-smooth((f-30)/15))}))
    if(tip>.8&&f<46){const lip=spot(foot,a,[-9,-15]);stream(s,f,lip,[Math.min(lip[0]-5,30),2*rim+3],{tone:water,push:1,wide:4,period:8,power:1-.6*smooth((f-38)/8)})}
    return
  }
  const pail=()=>vessel(s,PAIL,0,{mouth:10,foot:8,high:15,fill:0})
  if(f>=LAY+18){
    // The fire may burn down. He takes his bucket for the next water.
    const u=f-LAY-18,x=keys(u,[0,29],[6,38,'even'],[16,38],[21,47,'even']),bend=keys(u,[5,0],[10,1],[11,1],[16,0]),lift=keys(u,[10,0],[16,1,'slow']),hold=keys(u,[5,0],[10,1])
    const foot=[mix(PAIL[0],x+(u>16?-8:8),u>16?1:lift),mix(PAIL[1],-7,lift)],side=u>16?-1:1
    if(u<10)pail()
    person(s,n,6,f,[x,mix(7,4,keys(u,[0,0],[6,1]))],{near:[mix(x+7,foot[0]-side*4,hold),mix(-10,foot[1]-6,hold)],far:[mix(x+8,foot[0]+side*3,hold),mix(-11,foot[1]-7,hold)],left:side<0,
      step:walking(u,[0,6],[16,21]),lean:1+3*bend,dip:4*bend,nod:1+bend,grips:2},()=>{if(u>=10)vessel(s,foot,0,{mouth:10,foot:8,high:15,fill:0})})
    return
  }
  pail()
  if(f<STIR+2){
    // Round to the wood pile.
    const x=keys(f,[63,40],[67,29,'even']),right=f>=67
    person(s,n,6,f,[x,keys(f,[63,4],[67,7])],{near:[right?35:x-6,-10],far:[right?33:x-5,-12],left:!right,step:!right,lean:1.4,dip:.4,nod:1,grips:0},()=>{})
    return
  }
  // Take a log from the pile, turn, push it under the kettle, rest.
  const c=wrap(f-STIR-2,28),x=keys(c,[0,29],[14,29],[17,25,'even'],[21,25],[25,29,'even']),right=c<9||c>25
  const bend=keys(c,[0,.15],[5,1],[9,.15],[15,.5],[18,1,'fast'],[20,1],[25,.15])
  const hand=keys(c,[0,[36,-9]],[5,[36,4]],[9,[31,-10]],[13,[20,-8]],[15,[20,0]],[18,[14,4],'fast'],[20,[14,4]],[24,[22,-10]],[28,[36,-9]])
  const carry=c>=5&&c<20,dir=c<9?1:-1
  person(s,n,6,f,[x,7],{near:hand,far:[hand[0]+(right?-3:3),hand[1]-2],left:!right,step:walking(c,[14,17],[21,25]),lean:1+3.2*bend,dip:4.6*bend,nod:1+bend,grips:2},()=>{
    if(carry)billet(s,[hand[0]-dir*6,hand[1]+1],[hand[0]+dir*5,hand[1]+1+(c>13?1:0)])
  })
}
function logs(s){
  shade_(s,LOGS[0]-1,LOGS[1]+1,9,2.4,90)
  for(const [x,y] of [[0,0],[1,-2.4],[-1,-4.6]])billet(s,[LOGS[0]-7+x,LOGS[1]+y],[LOGS[0]+5+x,LOGS[1]+y])
}

function draw(s,n,f){
  s.joinery=n
  const feed=f>STIR&&f<LAY+18?keys(wrap(f-STIR-2,28),[18,0],[21,.35],[28,0]):0
  kettle(s,f,heat(f)+feed,TAP.some(k=>f>k&&f<k+10))
  if(f)brew(s,f)
  step(s,n)
  if(f>42&&f<LAY+30)steam(s,f,[8,2*rim-2],{count:9,period:28,high:46,wide:13,size:6,power:1.25*smooth((f-42)/30)*(1-smooth((f-LAY-10)/20))})
  logs(s)
  if(f<59)oar(s,...LEAN)
  if(f>=54&&f<LAY+20){s.stand(...EMPTY,5);sack(s,EMPTY,0)}
  if(f<LAY+20){s.stand(TRAY[0],10,10);tray(s,TRAY,0,0)}
  if(!f){vessel(s,PAIL,0,{mouth:10,foot:8,high:15,fill:0});return}
  second(s,n,f)
  first(s,n,f)
}
// Nobody there: the fire is banked, the paddle leans on the kettle and the
// board with the mugs stands on the ground.
function stored(s,f,t,n){
  s.joinery=n
  kettle(s,0,0,false)
  if(f)brew(s,f,true)
  step(s,n);logs(s);oar(s,...LEAN)
  if(f>=54&&f<LAY+20){s.stand(...EMPTY,5);sack(s,EMPTY,0)}
  s.stand(TRAY[0],10,10);tray(s,TRAY,...mugs(f))
  vessel(s,PAIL,0,{mouth:10,foot:8,high:15,what:water,fill:f<30?.6:0})
}

sheet('brewing',COUNT,draw,stored,true,6)
