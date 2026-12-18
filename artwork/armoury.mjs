import {actor,at,cues,sheet,shaft,rivet,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,sin,cos,ease,mix,point,round} from './yard.mjs'
import {table,plank} from './shopfloor.mjs'
import {stake,trough,steam,hammer} from './forge.mjs'
import {coals,blend} from './fire.mjs'
import {pix,mark} from './archery.mjs'

// A shared trestle, the tool in hand and a separate rack for finished pieces.
// Animation time is local to one piece. Each batch fills the rack once.
const leather=0x8e3721,bronze=0xcf6c24,russet=0xb74826,flax=0xffefb8
const pulse=(u,t,w=.065)=>ease(t-w,t,u)-ease(t+.01,t+w,u)
const stroke=(u,times,w)=>times.reduce((v,t)=>v+pulse(u,t,w),0)
const rackSlot=i=>[17+4*i,-12-3*i]

function arm(s,hand,head,tint=oak){
  s.fine(()=>shaft(s,pix(hand),pix(head),tint,tint===iron?steel:light))
}
function flecks(s,u,at,x,y,tint=light){
  if(u<at||u>at+.105)return
  const p=(u-at)/.105
  for(let i=0;i<5;i++){
    const dx=x+p*(5+i*2),dy=y-p*(27+i*3)+45*p*p
    s.line(dx,dy,dx+2,dy+i%2,tint,round(248*(1-p)))
  }
}
function rack(s){
  table(s,29,-6,16,10)
  shaft(s,[17,-6],[17,-16])
  shaft(s,[43,-6],[43,-16])
  shaft(s,[17,-15],[43,-15],wood,sun)
}
function bench(s,name){
  table(s,0,-12,16,15)
  at(s,-30,3,()=>s.fine(()=>{
    s.ellipse(0,0,24,7,0x211c33,122)
    if(name==='ringmail'){
      // Wire wrapped around a spindle and a shallow box of cut rings.
      s.ellipse(-10,-4,10,5,ink)
      for(let j=0;j<20;j++){
        s.ellipse(-10,-4-j,9,4,iron)
        s.line(-16,-1-j,-7,-j,j%2?steel:silver)
      }
      s.ellipse(-10,-25,11,4,ink);s.ellipse(-10,-25,9,3,oak)
      s.ellipse(-10,-27,4,2,light)
      s.poly([[-1,-6],[5,-13],[21,-10],[16,1],[0,2]],wood,ink)
      for(let i=0;i<9;i++){
        const x=6+5*(i%3)-round(i/3),y=-10+3*Math.floor(i/3)
        s.ellipse(x,y,3,3,steel);s.ellipse(x,y,1,1,ink);s.line(x-2,y-2,x,y-2,shine)
      }
      s.line(0,-2,15,-1,sun)
      return
    }
    if(name==='lasts'){
      for(const [x,y,tint] of [[-13,-8,leather],[-4,-13,oak],[-3,-4,russet]]){
        s.poly([[x-8,y],[x-8,y-7],[x+10,y-14],[x+17,y-11],[x+16,y-4],[x,y+4]],tint,ink)
        s.line(x-6,y-6,x+10,y-12,sun)
        s.ellipse(x-3,y-2,6,6,ink);s.ellipse(x-3,y-2,5,5,bronze)
        s.ellipse(x-3,y-2,3,3,wood);s.ellipse(x-3,y-2,2,2,light)
      }
      s.line(-5,-19,4,-3,light)
      return
    }
    if(name==='staves'){
      s.ellipse(0,-3,15,5,ink)
      for(let i=-3;i<=3;i++){
        const x=i*3,h=33+Math.abs(i*11)%16
        shaft(s,[x,0],[2*x,-h],oak,i%2?bronze:light)
      }
      for(const y of [-18,-14,-9,-6]){
        s.line(-14,y-2,12,y+1,ink);s.line(-14,y-3,12,y,flax)
      }
      s.ellipse(12,-5,9,7,ink);s.ellipse(12,-6,8,6,light)
      for(let i=0;i<4;i++)s.line(5+i*2,-6-i,10+i*2,-1-i,flax)
      return
    }
    for(let i=0;i<4;i++){
      const x=-20+i%2*4,y=-i*5
      s.poly([[x,y],[x,y-6],[x+30,y-11],[x+36,y-8],[x+36,y-3],[x+6,y+3]],wood,ink)
      s.line(x,y-5,x+6,y-3,sun);s.line(x+6,y-3,x+35,y-8,light)
      s.line(x+7,y-1,x+33,y-6,oak);s.dot(x+1,y-2,bronze)
    }
    for(const x of [-10,10])shaft(s,[x,-1],[x-2,-21],leather,sun)
  }))
}
function task({name,seconds,units,build=bench,piece,work,events,slot:position=rackSlot}){
  const frames=seconds*16
  function yard(s,n,f,t,active){
    const batch=Math.min(units-1,Math.floor(t*units))
    const u=t*units-batch
    build(s,name)
    rack(s)
    if(name!=='handles')for(let i=0;i<batch;i++)piece(s,position(i),1)
    if(!f)return
    const slot=position(batch)
    work(s,n,f,u,active,slot)
  }
  sheet(name,frames,(s,n,f,t)=>yard(s,n,f,t,true),(s,f,t)=>yard(s,0,f,t,false))
  cues(name,frames,events,units)
}

// Lift each finished piece from the bench, take it to its space and
// draw the hand back. Return the piece to the bench if work is interrupted.
function transfer(u,slot,from,active){
  const set=ease(.84,.924,u)
  const back=ease(.924,1,u)
  const pos=point(from,slot,active?set:Number(set>.5))
  if(active)pos[1]-=5*sin(set*Math.PI)
  const stride=round((slot[0]-10)*set*(1-back))
  return {pos,stride,set,back}
}
function benchHand(s,n,f,role,shift,tool,paint){
  const {pos,set,back,stride}=shift
  const foot=[-7+stride,1]
  const move=set>0
  const home=[foot[0]+7,-16]
  const near=point(point(tool.hand,[pos[0]-6,pos[1]],set),home,back)
  const far=point(point(tool.hold??[-3,-14],[pos[0]-8,pos[1]+1],set),home,back)
  actor(s,n,role,f,foot,{near,far,lean:2+(tool.dip??0),dip:1+(tool.dip??0),nod:1,step:move,grips:2},()=>{
    paint()
    if(!move)tool.draw(near,far)
  })
}

function shield(s,centre,u){
  const rim=ease(.26,.76,u)
  at(s,...centre,()=>s.fine(()=>{
    for(let i=-3;i<=3;i++){
      const h=round(mix(15,Math.sqrt(225-i*i*20),ease(.05,.24,u)))
      const x=i*4
      s.rect(x-2,-h,5,2*h+1,ink)
      s.rect(x-1,1-h,3,2*h-1,i%2?oak:sun)
      s.line(x-1,-h+1,x-1,h-2,light)
    }
    for(let j=0;j<68*rim;j++){
      const a=tau*j/68
      const x=round(14*sin(a)),y=round(-14*cos(a))
      s.ellipse(x,y,3,3,ink);s.ellipse(x,y,2,2,leather)
      if(j%8===0)rivet(s,x,y)
      else if(y<3)s.dot(x,y-1,sun)
    }
    if(u<.77)return
    s.ellipse(0,0,8,8,ink);s.ellipse(0,0,7,7,bronze)
    s.ellipse(0,0,5,5,iron);s.ellipse(-1,-1,4,4,steel)
    s.ellipse(-2,-3,2,1,shine)
    for(let k=0;k<4;k++)rivet(s,round(6*sin(k*tau/4)),round(6*cos(k*tau/4)))
  }))
}

function shieldwork(s,n,f,u,active,slot){
  const shift=transfer(u,slot,[2,-20],active)
  const paint=()=>shield(s,shift.pos,u)
  if(!active)return paint()
  const cut=u<.26,fit=u>=.76
  const a=tau*ease(.26,.76,u),hit=pulse(u,.824,.07)
  const touch=[2+7*sin(a),-20-7*cos(a)]
  const hand=cut?[-1+3*sin(8*tau*u),-23]:fit?[-3,-26+6*hit]:[-1+5*sin(a),-20-6*cos(a)]
  benchHand(s,n,f,8,shift,{hand,dip:cut?1:2*hit,draw(p){
    if(cut){
      arm(s,p,[p[0]+5,-14],iron)
      flecks(s,u,.06,6,-14);flecks(s,u,.18,5,-14)
    }else if(fit)hammer(s,p,[3+5*(1-hit),-30+8*hit],-1)
    else s.fine(()=>{
      const end=[10,-11]
      mark(s,touch,end,ink);mark(s,[touch[0]-.5,touch[1]],end,leather)
      shaft(s,pix(p),pix(touch),oak,light)
    })
  }},paint)
}

task({name:'bucklers',seconds:16,units:3,piece:shield,work:shieldwork,
  events:[['scrape',.06],['scrape',.18],['stitch',.34],['stitch',.55],['hammer',.824]]})

function pair(s,p,u){
  at(s,...p,()=>s.fine(()=>{
    if(u<.28){
      const shape=[[-17,-6],[-8,-10],[3,-7],[12,-9],[17,-3],[10,4],[12,8],[1,6],[-11,10],[-16,3]]
      s.poly(shape,leather,ink)
      for(let j=0;j<15*ease(.06,.27,u);j++)s.line(j-7,-3,j-8,3,oak)
      s.line(-11,-6,-3,-9,sun)
      return
    }
    for(const d of [1,-1]){
      const x=d*5,y=d*-2
      s.poly([[x-6,y-11],[x+5,y-12],[x+4,y],[x+10,y+3],[x+11,y+10],[x-6,y+10]],leather,ink)
      s.rect(x-4,y-8,5,16,oak)
      s.rect(x-6,y-11,12,4,ink);s.line(x-5,y-9,x+5,y-9,sun)
      s.line(x+3,y+1,x+8,y+4,light)
      for(let k=0;k<4*ease(.31,.77,u);k++){
        const v=y-7+k*2
        s.line(x,v,x+4,v+1,shine)
      }
      if(u>.785){
        s.rect(x-6,y+8,17,3,ink)
        s.line(x-5,y+8,x+9,y+8,bronze)
        s.rect(x-6,y+10,7,3,iron)
      }
    }
  }))
}
function stitch(s,p,to){
  const high=point(p,to,.5)
  high[1]+=2
  s.fine(()=>{
    mark(s,p,high,flax)
    mark(s,high,to,flax)
    shaft(s,pix(p),pix([p[0]+3,p[1]-3]),iron,silver)
  })
}
function soles(s,n,f,u,active,slot){
  const shift=transfer(u,slot,[2,-18],active)
  const paint=()=>pair(s,shift.pos,u)
  if(!active)return paint()
  const cut=u<.3,fit=u>=.78
  const lift=stroke(u,[.36,.48,.60,.72],.054)
  const hit=pulse(u,.822,.048)
  const hand=cut?[-4+8*ease(.03,.25,u),-21+sin(tau*6*u)]:fit?[-3,-24+9*hit]:[1-7*lift,-18-8*lift]
  benchHand(s,n,f,16,shift,{hand,dip:fit?2*hit:1-lift,draw(p){
    if(cut)arm(s,p,[p[0]+2,-15],iron)
    else if(fit)hammer(s,p,[3+4*(1-hit),-26+12*hit],-1)
    else stitch(s,p,[2,-22+5*ease(.31,.77,u)])
  }},paint)
}

task({name:'lasts',seconds:14,units:3,piece:pair,work:soles,
  events:[['slice',.12],['stitch',.36],['stitch',.48],['stitch',.60],['stitch',.72],['mallet',.822]]})

function stave(s,p,u){
  const bend=ease(.31,.76,u)
  at(s,...p,()=>s.fine(()=>{
    const x=k=>round(bend*13*(1-(k/26)**2))
    for(let i=-26;i<26;i++){
      const a=x(i),b=x(i+1)
      const width=round(mix(4,1,ease(.04,.31,u)))
      s.line(i,a-width,i,a+width,ink)
      s.line(i,a-1,i+1,b-1,sun)
      s.line(i,a,i+1,b,light)
    }
    s.rect(-5,x(0)-2,11,5,ink)
    s.rect(-4,x(0)-1,9,3,leather)
    for(let i=-4;i<=4;i+=2)s.line(i,x(0)-1,i+1,x(0)+1,bronze)
    if(u>.76)s.line(-26,0,round(mix(-26,26,ease(.76,.83,u))),0,flax)
    for(const sign of [-1,1])rivet(s,25*sign,1)
  }))
}

function bows(s,n,f,u,active,slot){
  const shift=transfer(u,slot,[2,-20],active)
  const paint=()=>{
    for(const x of [-10,13])s.rect(x,-19,2,7,iron)
    stave(s,shift.pos,u)
  }
  if(!active)return paint()
  const shaving=u<.31,cord=u>.74
  const pass=sin(3*tau*ease(0,.31,u))
  const flex=ease(.31,.76,u)
  const hand=shaving?[5*pass,-23]:cord?[-6+11*ease(.76,.83,u),-23]:[3,-21+6*flex]
  benchHand(s,n,f,15,shift,{hand,hold:[-5,-19],dip:2*flex,draw(p){
    if(shaving){
      arm(s,p,[p[0]+3,-19],iron)
      for(const beat of [.062,.153,.245])flecks(s,u,beat,3,-20)
    }else if(cord)stitch(s,p,[10,-20])
    else arm(s,p,[3,-18+6*flex],oak)
  }},paint)
}

task({name:'staves',seconds:17,units:3,piece:stave,work:bows,
  events:[['scrape',.062],['scrape',.153],['scrape',.245],['strain',.45],['pull',.71],['stitch',.813]]})

function handles(s,p,u){
  at(s,...p,()=>s.fine(()=>{
    if(u<.24){
      plank(s,-19,5,38)
      plank(s,-21,0,38)
      return
    }
    const split=ease(.21,.32,u),thin=round(4-ease(.31,.71,u)*3)
    for(const d of [-1,1]){
      const y=round((3+split*2)*d)
      s.rect(-19,y-thin,37,2*thin+1,ink)
      s.line(-18,y,17,y,oak);s.line(-18,y-1,17,y-1,light)
      if(u>.76){
        const x=12*d
        s.rect(x-4,y-7,9,15,ink)
        s.rect(x-3,y-6,7,12,d>0?oak:steel)
        s.line(x-2,y-6,x-2,y+5,shine)
        rivet(s,x,y)
      }
    }
  }))
}
function joinery(s,n,f,u,active,slot){
  const shift=transfer(u,slot,[1,-17],active)
  const paint=()=>{if(shift.set<1)handles(s,shift.pos,u)}
  if(!active)return paint()
  const chop=u<.28,plane=!chop&&u<.76
  const strike=stroke(u,[.092,.217,.82],.07)
  const sweep=sin(4*tau*ease(.29,.76,u))
  const hand=plane?[-1+5*sweep,-21]:[-4,-27+8*strike]
  benchHand(s,n,f,8,shift,{hand,hold:[-4,-16],dip:plane?1:2*strike,draw(p){
    if(plane){
      s.fine(()=>{
        const [x,y]=pix(p)
        s.rect(x-6,y+3,17,5,ink);s.rect(x-5,y+3,15,3,oak)
        s.line(x,y,x+2,y+7,silver)
      })
      for(const beat of [.35,.47,.59,.71])flecks(s,u,beat,3,-17)
    }else{
      const head=[chop?2:6,-32+12*strike]
      hammer(s,p,head,-1)
      if(chop){
        s.line(head[0]-3,head[1]+2,head[0]+3,head[1]+2,silver)
        for(const beat of [.092,.217])flecks(s,u,beat,2,-16)
      }
    }
  }},paint)
}

task({name:'handles',seconds:13,units:2,piece:handles,work:joinery,
  events:[['chop',.092],['chop',.217],['scrape',.35],['scrape',.47],['scrape',.59],['scrape',.71],['mallet',.82]]})

function mail(s,p,u){
  const courses=round(11*ease(0,.42,u))
  at(s,...p,()=>s.fine(()=>{
    for(let i=0;i<courses;i++){
      const count=i<4?7:4
      for(let j=-count;j<=count;j++){
        if(Math.abs(j)<2&&i<2)continue
        const x=3*j+i%2,y=-16+2*i+round(.08*j*j)
        s.ellipse(x,y,2,2,iron)
        s.line(x-1,y,x,y+1,(i+j)%3?silver:shine)
        s.dot(x+1,y,iron)
        if(u>.42&&(i*7+j)%5===0)s.dot(x,y-1,shine)
      }
    }
    if(u<.77)return
    const cap=round(10*ease(.76,.82,u))
    s.ellipse(10,6,12,cap+1,ink)
    s.ellipse(10,5,11,cap,steel)
    s.ellipse(8,5,8,cap,silver)
    s.line(3,3,7,5-cap,shine)
    s.rect(-2,4,25,6,ink);s.rect(-1,5,23,3,bronze)
    s.rect(4,5,4,8,iron);s.line(5,5,5,11,silver)
    for(const i of [1,8,15,20])rivet(s,i,6)
  }))
}

function rings(s,n,f,u,active,slot){
  const stand=[2,-20]
  const shift=transfer(u,slot,stand,active)
  const paint=()=>{
    for(const x of [-10,12])s.rect(x,-28,2,16,wood)
    s.line(-11,-28,14,-28,sun)
    mail(s,shift.pos,u)
  }
  if(!active)return paint()
  const loop=u<.41
  const strikes=[.474,.587,.70,.816]
  const impact=stroke(u,strikes,.045)
  const hand=loop?[-1+3*sin(tau*10*u),-21-5*cos(tau*10*u)]:[-3,-27+6*impact]
  benchHand(s,n,f,10,shift,{hand,hold:[-5,-22],dip:impact*2,draw(p){
    if(loop){
      const tip=[0,-27+11*ease(.03,.41,u)]
      for(const d of [-1,1])arm(s,[p[0]+d,p[1]],tip,iron)
      s.ellipse(...tip,1,1,silver)
    }else{
      const latest=strikes.filter(t=>t<=u).at(-1)
      hammer(s,p,[(u>.76?7:2)+3*(1-impact),-34+11*impact],latest===undefined?-1:u-latest)
    }
  }},paint)
}

task({name:'ringmail',seconds:24,units:2,piece:mail,work:rings,
  events:[['coins',.08],['coins',.23],['coins',.36],['hammer',.474],['hammer',.587],['hammer',.70],['anvil',.816]]})

function furnace(s){
  at(s,-18,-14,()=>s.fine(()=>{
    s.ellipse(0,29,25,6,ink,96)
    for(let j=0;j<4;j++)for(let i=0;i<4;i++){
      const x=-19+i*9+2*(j%2),y=4+j*6
      s.rect(x,y,11,7,ink);s.rect(x+1,y+1,9,5,j%2?leather:wood)
      s.line(x+1,y+1,x+8,y+1,bronze)
    }
    s.ellipse(0,3,20,7,iron);s.ellipse(0,1,19,6,ink)
    s.line(-17,5,15,5,steel)
  }))
  stake(s);trough(s)
}
function blade(s,p,u){
  // Stretch the billet on the anvil, quench it point first and add
  // the crossguard before leaving the cool sword in the rack.
  const length=mix(13,40,ease(.28,.717,u))
  const tilt=ease(.71,.81,u)*1.13-ease(.815,.87,u)*2.65
  const angle=tilt-.04
  const heat=ease(0,.16,u)-ease(.72,.825,u)
  const edge=blend(silver,0xffd34c,heat)
  const mid=blend(steel,0xe6421e,heat)
  at(s,...p,()=>s.fine(()=>{
    const atPoint=(x,y)=>[round(x*cos(angle)-y*sin(angle)),round(x*sin(angle)+y*cos(angle))]
    const line=(x,y,i,j,c)=>s.line(...atPoint(x,y),...atPoint(i,j),c)
    const b=length*.5
    s.poly([atPoint(-b,-3),atPoint(b-4,-3),atPoint(b,0),atPoint(b-4,3),atPoint(-b,3)],mid,ink)
    line(-b,-2,b-4,-2,edge);line(-b,1,b-4,1,edge)
    line(-b,0,b-2,0,heat>.4?shine:iron)
    if(u>=.814){
      shaft(s,atPoint(-b,0),atPoint(-b-11,0),leather,bronze)
      shaft(s,atPoint(-b,-7),atPoint(-b,7),bronze,light)
      rivet(s,...atPoint(-b-11,0))
    }
  }))
}
const hits=[.318,.437,.556,.675]
function swords(s,n,f,u,active,slot){
  const pull=ease(.107,.273,u),dip=ease(.691,.806,u),set=ease(.81,.868,u),back=ease(.862,1,u)
  const place=point(point(point([-18,-15],[3,-17],pull),[23,-13],dip),slot,set)
  place[1]-=5*sin(pull*Math.PI)+4*sin(dip*Math.PI)+7*sin(set*Math.PI)
  if(!active)return blade(s,u<.25?[-18,-14]:u<.79?[4,-17]:u<.85?[23,-14]:slot,u)
  coals(s,[-18,-15],u,.8+.2*sin(tau*7*u))
  const strike=stroke(u,hits,.057)
  const force=ease(.17,.28,u)-ease(.674,.755,u)
  const x=round(mix(-7+19*pull+13*dip+4*set,-7,back))
  const hand=point([x-3,-15],[10,-26+6*strike],force)
  const head=point([x-4,-6],[5+round((1-strike)*5),-34+15*strike],force)
  const grip=[x-6,-15+2*dip]
  const moving=[pull,dip,set,back].some(t=>t>0&&t<1)
  actor(s,n,6,f,[x,1],{near:hand,far:grip,left:true,grips:2,step:moving,lean:2+3*strike,dip:1+3*strike,nod:1},()=>{
    blade(s,place,u)
    const tip=point(place,[x-12,-12],back)
    for(const d of [-1,1])arm(s,[grip[0]+d,grip[1]+d],[tip[0]-d,tip[1]-d],iron)
    const latest=hits.filter(t=>t<=u).at(-1)
    hammer(s,hand,head,latest===undefined?-1:u-latest)
    steam(s,u-.8)
  })
}
task({name:'blades',seconds:21,units:3,build:furnace,piece:blade,work:swords,slot:i=>[33+i*5,-17],
  events:[['fire',.059],...hits.map(t=>['anvil',t]),['sizzle',.801],['coins',.87]]})
