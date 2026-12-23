import {actor,at,beam,sheet,shaft,rivet,ink,wood,oak,sun,light,shine,round,sin,cos,tau,mix,clamp} from './yard.mjs'
import {tint} from './pixels.mjs'
import {bench} from './workyard.mjs'
import {cask} from './trade-props.mjs'
import {honey,gold,cream} from './preserves.mjs'
import {cider,meal} from './tableware.mjs'
import {wearer} from './identity.mjs'
import {wrap,noise,smooth,keys,walking,person,rod,stream,tankard,clay,shade} from './gestures.mjs'

// The inn at nine pictures a second (owner, 2026-12-23: there was too little
// going on). The host fills two cups one after the other and drinks to the
// guests with the second. The other one sets the food down, serves it with
// three measured movements and wipes the table.
const COUNT=160,FIRST=22,SWAP=44,SECOND=56,TURNED=78,TOAST=108
const brass=0xed8d39,red=0xe03c27,leaf=0x6da73d
const tapped=f=>keys(f,[FIRST-3,0],[FIRST,1],[SWAP-3,1],[SWAP,0],[SECOND-3,0],[SECOND,1],[TURNED-3,1],[TURNED,0])
const southern=n=>[0,1,3].includes(wearer(n))

// A wine jar lies in a wooden cradle with its neck over the edge of the
// table. The bung swings aside while the cup is filled.
function amphora(s,open){
  const clay=[0x7c3f2b,0xa9583a,0xc9774a,0xe3a06a,0xf7cfa0]
  s.fine(()=>{
    const wall=u=>u<-22?3:u<-12?3+(u+22)*.35:u<16?6.5+4*Math.sqrt(Math.max(0,1-((u-1)/17)**2)):Math.max(1,9-(u-16)*.8)
    for(const x of [-13,9]){s.rect(x,-31,6,14,ink);s.rect(x+1,-30,4,12,oak);s.line(x+1,-30,x+1,-20,sun)}
    s.rect(-15,-21,34,5,ink);s.rect(-14,-20,32,3,oak);s.line(-14,-20,17,-20,sun)
    for(let u=-28;u<=26;u++){
      const h=round(wall(u)),y=-38-round(u*.18)
      s.line(u-4,y-h-1,u-4,y+h+1,ink)
      for(let v=-h;v<=h;v++){
        const d=v/Math.max(1,h)
        s.dot(u-4,y+v,clay[d<-.72?3:d<-.25?4:d<.2?3:d<.65?2:1])
      }
    }
    // Two handles from the neck to the shoulder.
    for(const [a,b] of [[-49,1],[-28,-1]]){
      s.line(-27,a+2,-20,a,ink);s.line(-20,a,-14,a+5*b+(b<0?2:0),ink)
      s.line(-26,a+3*b,-20,a+b,clay[3])
    }
    s.ellipse(-32,-33,2,5,ink);s.ellipse(-32,-33,1,4,open>.1?wood:clay[4])
    const x=round(-34-3*open),y=round(-33-10*open)
    s.ellipse(x,y,2,3,ink);s.ellipse(x,y,1,2,light)
    // A band of paint tells the year of the wine.
    s.line(3,-50,3,-29,0x8a2f2b);s.line(4,-50,4,-29,0x8a2f2b)
  })
}

// The two menus share a table, drink measure, feet and delivery route.
// Everything the inn serves comes from a different workshop.
function room(s,n,f,banquet){
  // Every table is bare. Romans, the Saffron League and the Jade Rivers pour
  // from a clay jar; the northern peoples had wooden casks (2026-12-23).
  s.joinery=0
  const open=f?tapped(f):0
  bench(s,0,-8,26,10)
  if([0,1,3].includes(wearer(n))){amphora(s,open);return}
  // A low cradle holds the tapped cask clear of the cups.
  for(const x of [-10,-2])beam(s,x,-11,4,10)
  shaft(s,[-11,-19],[3,-19])
  at(s,-4,-20,()=>cask(s))
  s.ellipse(-5,-28,5,5,wood)
  s.ellipse(-5,-28,4,4,banquet?0xf9e499:0x9b4424)
  if(banquet){
    s.ellipse(-6,-28,2,2,red);s.ellipse(-4,-28,2,2,0xce331d)
    s.line(-5,-30,-3,-32,leaf);s.dot(-7,-29,cream)
  }else{
    for(let j=0;j<4;j++)s.line(-7+j,-29,-7+j,-26,j%2?sun:gold)
    s.ellipse(-5,-30,3,1,cream);s.dot(-7,-28,shine)
  }
  shaft(s,[-10,-26],[-16,-24],brass,gold)
  s.rect(-17,-25,4,5,ink);s.rect(-16,-24,2,3,brass)
  shaft(s,[-13,-25],[-15-4*open,-29+3*open],brass,light)
  rivet(s,-13,-25)
}


const drinks=(n,banquet)=>banquet?[0xa8501a,0xe8801e,0xffd27a]:southern(n)?[0x5a1626,0x9a2338,0xe0657a]:[0xa85a1c,0xe6921e,0xffefa4]
// Beakers of clay in the south, mugs of staves in the north.
function cup(s,n,[x,y],level,banquet){
  if(!southern(n)&&!banquet)return tankard(s,[x,y],level)
  s.fine(()=>{
    const X=round(2*x),Y=round(2*y),drink=drinks(n,banquet)
    for(let j=0;j<=14;j++){
      const w=j<2?4:round(mix(4,6.4,(j-2)/12))
      for(let i=-w;i<=w;i++)s.dot(X+i,Y-j,Math.abs(i)===w||j===0?0x3f1c12:j===9||j===10?0x2f6f78:shade(clay,i/w))
    }
    for(let i=-5;i<=5;i++)for(let j=-1;j<=1;j++)if((i/5.6)**2+j*j*.8<=1)s.dot(X+i,Y-14+j,level>.15?j<0||i<-2?drink[1]:drink[0]:0x4a2018)
    if(level>.8)s.line(X-3,Y-14,X,Y-14,drink[2])
  })
}
const PUT=[[-22,-10],[-8,-10]]
// Where the host's cup is and how full both of them are.
const full=(f,k)=>clamp((f-(k?SECOND:FIRST))/20)
function host(s,n,f,banquet){
  const x=keys(f,[1,-41],[13,-29,'even'],[TURNED,-29],[TURNED+6,-31],[144,-31],[156,-40,'even']),y=keys(f,[1,1],[13,5,'even'],[144,5],[156,1,'even'])
  const spout=[-16.5,-10],up=keys(f,[13,0],[19,1])
  const one=keys(f,[1,[x+7,-15+y-3]],[13,[-22,-13]],[19,spout],[SWAP,spout],[SWAP+5,PUT[0]])
  const two=keys(f,[SWAP+5,[-27,-9]],[SECOND-3,spout],[TURNED,spout],[TURNED+8,[-22,-15]],[TOAST-9,[-22,-15]],[TOAST,[-21,-27],'fast'],[TOAST+7,[-21,-27]],[TOAST+13,[-24.5,-20.5]],[TOAST+22,[-24.5,-20.5]],[TOAST+29,[-22,-15]],[TOAST+35,[-16,-9.5]])
  const later=f>=SWAP+5,held=later?two:one,done=f>=TOAST+35
  const sip=keys(f,[TOAST+13,0],[TOAST+17,1],[TOAST+22,1],[TOAST+27,0]),cheer=keys(f,[TOAST-9,0],[TOAST,1],[TOAST+7,1],[TOAST+13,0])
  const tap=tapped(f),reach=keys(f,[13,0],[FIRST-3,1],[TURNED,1],[TURNED+6,0]),wipe=done?sin(tau*(f-TOAST-35)/14):0
  const near=done?[mix(held[0]-4,x+6,clamp((f-TOAST-35)/5)),mix(held[1]-3,-14,clamp((f-TOAST-35)/5))]:[held[0]-(southern(n)||banquet?3.4:4),held[1]-4]
  const a=()=>{
    if(!done)cup(s,n,held,later?full(f,1)*(1-.5*sip):full(f,0),banquet)
  }
  person(s,n,3,f,[x,y],{near,far:[mix(x+5,-17.5,reach),mix(y-16,-25-1.5*tap,reach)],lean:1+1.5*reach-1.6*cheer-1.2*sip,dip:.8*reach,nod:1.4*reach-1.6*cheer-1.5*sip,grips:done?0:2,step:walking(f,[1,13],[144,156])},a)
  if(done)cup(s,n,[-16,-9.5],.5,banquet)
}
function pouring(s,n,f,banquet){
  for(const [a,b] of [[FIRST,SWAP-2],[SECOND,TURNED-2]])if(f>=a&&f<b){
    const level=clamp((f-a)/20)
    stream(s,f,[-33,-41],[-33,-35-6*level+(f<a+2?6:0)],{tone:drinks(n,banquet),wide:3,period:7,power:Math.min(1,(b-f)/3)})
  }
}

const PLATE=[14,-9.5]
function spread(s,[x,y],f,banquet,served){
  at(s,0,0,()=>s.fine(()=>{
    const X=round(2*x),Y=round(2*y)
    for(let i=-29;i<=29;i++)for(let j=-2;j<=3;j++){const e=(i/29.5)**2+((j-.5)/3)**2;if(e<=1)s.dot(X+i,Y+j,e>.8&&j>0||j===3?0x3f1c12:j<0?0xe8b46a:0xb0733a)}
  }))
  at(s,x,y,()=>{
    if(banquet){
      const t=served?f/48:0
      meal(s,-7,-2,t);meal(s,7,-2,served?t+.19:0,f<DISH||f>=DISH+42)
      return
    }
    const used=clamp((f-DISH)/42)
    s.fine(()=>{
      s.ellipse(-13,-8,14,6,0x3f1c12);s.ellipse(-13,-9,13,5,0xf0e0bd);s.ellipse(-13,-9,11,4,0xb98a52)
      // Flat cakes that shine more with every spoon of honey.
      for(const [i,j] of [[-19,-10],[-8,-10],[-13,-8]]){s.ellipse(i,j,5,2,0x7a4a1f);s.ellipse(i,j-1,5,2,used>0?0xf0a23a:0xdcab62);if(used>.3)s.line(i-3,j-2,i+1,j-2,0xffe08a)}
    })
    honey(s,6,-3,1-used*.67,f<DISH-4||f>=DISH+46)
  })
}
const DISH=60
function server(s,n,f,banquet){
  const x=keys(f,[1,45],[26,30,'even'],[DISH+50,30],[DISH+56,33],[146,33],[157,44,'even']),y=keys(f,[1,1],[26,5,'even'],[146,5],[157,1,'even'])
  const down=keys(f,[34,0],[48,1]),tray=[mix(x-12,PLATE[0],keys(f,[26,0],[40,1])),mix(y-17,PLATE[1],down)]
  if(f<50){
    const c=f<26?.5*Math.abs(sin(f*tau/8)):0
    person(s,n,9,f,[x,y],{near:[tray[0]+9,tray[1]-c+.5],far:[tray[0]-2,tray[1]-c],left:true,lean:1+1.8*down,dip:1.8*down,nod:1+down,grips:2,step:walking(f,[1,26])},()=>spread(s,[tray[0],tray[1]-c],f,banquet,false))
    return
  }
  spread(s,PLATE,f,banquet,f>=DISH&&f<DISH+42)
  const u=f-DISH,c=wrap(u,14),grab=keys(f,[50,0],[DISH-2,1]),off=keys(f,[DISH+42,0],[DISH+49,1])
  if(f<DISH+50){
    // Down into the pot, a turn, over to the plate, and let it run.
    const pot=[PLATE[0]+(banquet?-7:6),-15],dish=[PLATE[0]+(banquet?-2:-6),-19]
    const path=keys(c,[0,[pot[0]+.6,pot[1]-3]],[3,[pot[0],pot[1]+1.5]],[5,[pot[0]+1.5,pot[1]+1.2]],[8,[mix(pot[0],dish[0],.8),dish[1]-2]],[10,[dish[0]-1.4,dish[1]]],[12,[dish[0]+1,dish[1]-.4]],[14,[pot[0]+.6,pot[1]-3]])
    const bowl=u<0?[pot[0]+3*(1-grab),pot[1]-3-2*(1-grab)]:u>=42?[mix(pot[0]+.6,pot[0]+4,off),pot[1]-3-2*off]:path,hand=[bowl[0]+5,bowl[1]-4.5]
    person(s,n,9,f,[x,y],{near:[mix(x-6,hand[0],grab*(1-off)),mix(-13,hand[1],grab*(1-off))],far:[mix(x-7,PLATE[0]+11,grab*(1-off)),-12.5],left:true,lean:2+1.4*(1-off),dip:1+.5*sin(tau*c/14)*(u>=0&&u<42?1:0),nod:2,grips:2,
      step:walking(f,[DISH+48,DISH+50])},()=>{
      if(grab>.4&&off<.6){
        rod(s,hand,bowl,2)
        s.fine(()=>{const [X,Y]=[round(2*bowl[0]),round(2*bowl[1])];s.ellipse(X,Y,4,3,0x3f1c12);s.ellipse(X,Y-1,3,2,u>=0&&c>3&&c<13?banquet?0xe08a3c:gold:0xc48a52)})
      }
    })
    if(!banquet&&u>=0&&u<42&&c>=9&&c<=13)stream(s,f,[2*bowl[0]-1,2*bowl[1]+3],[2*bowl[0]-1,-29],{tone:[0xd98a2a,0xffc84a,0xffefa4],wide:2,period:7})
    return
  }
  // She answers the toast, then wipes the board with a cloth.
  const cheer=keys(f,[DISH+50,0],[DISH+56,0]),v=f-120,on=keys(f,[118,0],[123,1],[140,1],[146,0]),q=tau*v/14
  const rag=[mix(x-7,22+4*cos(q),on),mix(-13,-9.8+1.1*sin(q),on)],clap=f>=TOAST&&f<TOAST+10?Math.abs(sin((f-TOAST)*tau/10)):0
  person(s,n,9,f,[x,y],{near:[rag[0]-clap,rag[1]-3*clap],far:[mix(x-8,x-9,on)+clap,mix(-14,-13,on)-3*clap],left:true,lean:1+1.8*on+cheer,dip:1.2*on,nod:mix(.4,2,on),grips:1,step:walking(f,[DISH+50,DISH+56],[146,157])},()=>{
    s.fine(()=>{const X=round(2*rag[0]),Y=round(2*rag[1])+3;for(let i=-6;i<=6;i++)for(let j=-2;j<=(on>.5?2:7);j++)if(Math.abs(i)+Math.abs(j)*.8<7.5)s.dot(X+i,Y+j,Math.abs(i)+Math.abs(j)*.8>6.3?0x6f5a48:tint(0xf0e6cf,8*sin(i*1.2+f*.7)))})
  })
}

function setRoom(s,n,f,banquet){
  room(s,n,f,banquet)
  if(banquet)cider(s,-1,-10,f>8&&f<118)
}
for(const banquet of [false,true]){
  const work=(s,n,f)=>{
    setRoom(s,n,f,banquet)
    cup(s,n,f<SWAP+5?[-27,-9]:PUT[0],f<SWAP+5?0:1,banquet)
    if(!f)return
    server(s,n,f,banquet)
    host(s,n,f,banquet)
    pouring(s,n,f,banquet)
  }
  const held=(s,f,t,n)=>{
    setRoom(s,n,0,banquet)
    // Set carried crockery down before the workers leave the inn.
    cup(s,n,PUT[0],f>SWAP?1:full(f,0),banquet)
    cup(s,n,[-16,-9.5],f>TURNED?1:full(f,1),banquet)
    spread(s,PLATE,f,banquet,false)
  }
  sheet(banquet?'banquets':'serving',COUNT,work,held,true)
}
