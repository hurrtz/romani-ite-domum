import {actor,at,sheet,shaft,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,ease,mix,point} from './yard.mjs'
import {flecks} from './shopfloor.mjs'
import {bench,tub,press,winch} from './workyard.mjs'
import {reed,page,inkwell,sheetWhite,indigo} from './paper.mjs'

const water=0x3e959e,foam=0xa8f4e3

function rushes(s,x,y,t,u){
  // A cut stand keeps its short stubble as the stems fold together.
  at(s,x,y,()=>s.fine(()=>{
    for(let i=0;i<8;i++){
      const a=i*2-7,b=-(i*7%5),dx=a*1.6+sin(t*tau*5+i*.12)*3
      s.line(a,b,a*.95,b-6,ink);s.line(a+1,b,a*.95+1,b-5,0xb7c649)
      if(u>=1)continue
      const p=dx-29*u,v=b-(40+i*7%15)*(1-u*.68)
      s.line(a,b-5,p,v,ink);s.line(a+1,b-5,p+1,v,0x6da847)
      s.line(a+2,b-5,p+2,v,i%2?0xaac53d:light)
      s.poly([[a,b-6],[p*.62+10,v*.57],[p*.52+5,v*.54]],0x4c8839,0x244531)
      if(i%3===0){
        s.line(p,v-11,p,v,wood);s.ellipse(p,v-3,3,7,ink)
        s.ellipse(p,v-4,2,5,oak);s.line(p-1,v-8,p-1,v-4,light)
      }
    }
  }))
}

function sickle(s,a,angle){
  const pos=(u,v)=>[round(2*(u*cos(angle)-v*sin(angle))),round(2*(u*sin(angle)+v*cos(angle)))]
  at(s,...a,()=>s.fine(()=>{
    s.poly([[0,-1],[6,-1],[6,1],[0,1]].map(p=>pos(...p)),oak,ink)
    s.poly([[5,-1],[10,-2],[12,-5],[12,-9],[10,-12],[14,-10],[16,-6],[15,-2],[12,1],[5,1]].map(p=>pos(...p)),steel,ink)
    s.line(...pos(10,0),...pos(14,-2),shine)
    s.line(...pos(14,-3),...pos(14,-7),silver)
  }))
}

function reedbed(s,n,f,t){
  const run=t/.53*3
  s.ellipse(10,2,26,7,0x292335,150)
  s.ellipse(10,1,25,6,0x2a575e)
  s.ellipse(10,0,24,5,water)
  for(let i=0;i<8;i++){
    const u=i*11%39-9+(f?round(2*sin(t*25+i)):0),v=i*7%5
    s.line(u,v,u+2,v,i%3?foam:0x79c6af)
  }
  for(const a of [23,29,34])rushes(s,a,-1,t,0)
  for(let j=2;j>=0;j--)rushes(s,-4+j*9,2,t,ease(j+.55,j+.91,run))
  bench(s,-24,-8,14,12)
  if(!f)return
  const i=Math.min(2,Math.floor(run)),phase=run-i
  const turn=ease(.53,.59,t)
  const foot=round(-18+9*ease(.08,1.08,run)+9*ease(1.08,2.08,run)-13*turn)
  const bundleX=-23,base=-11
  if(t<.53){
    const sweep=ease(.15,.55,phase)-ease(.65,.97,phase)
    const cut=ease(.26,.65,phase)
    const pull=ease(.57,.98,phase)
    const hand=[foot+round(10+5*sweep),round(-14+8*sweep)]
    const far=[round(foot+14-6*pull),round(-19+7*pull)]
    if(i)reed(s,bundleX,base)
    actor(s,n,7,f,[foot,4],{near:hand,far,lean:3+sweep*2,dip:2+4*sweep,nod:1,step:phase<.12},()=>{
      sickle(s,hand,.62-1.11*cut)
      if(phase>.65)reed(s,mix(far[0],bundleX,pull),mix(far[1],base,pull)-5*sin(pull*Math.PI))
      if(phase>.45&&phase<.7)flecks(s,6,[foot+17,-6],phase*4,9,7,[light,0xbcd442,shine])
    })
    return
  }
  const stand=ease(.83,.91,t),wrap=ease(.59,.84,t)*2
  const lift=ease(.84,.95,t),pack=ease(.92,1,t)
  const x=bundleX+round(3*lift-10*pack),y=base-round(7*lift)
  const side=Math.min(1,Math.floor(wrap))
  const v=side*10-5,angle=wrap*tau
  const hand=point([foot-8,-10],[x+v+round(2*sin(angle)),y+round(4*cos(angle))],turn)
  const far=point([foot-10,-13],[x,y-3],turn)
  actor(s,n,7,f,[foot-10*pack,4],{near:hand,far,left:true,grips:2,lean:3-stand*2,dip:4-stand*4,nod:1-stand,step:turn<1||pack>0},()=>{
    reed(s,x,y,Math.round(wrap))
    if(wrap<2&&turn>.95){
      s.line(x+v,y-3,...hand,ink);s.line(x+v+1,y-3,hand[0]+1,hand[1],light)
    }
  })
}

function mould(s,x,y,full,tip){
  at(s,x,y,()=>s.fine(()=>{
    const rise=round(tip*13)
    s.poly([[-20,-6-rise],[16,-6-rise],[21,7],[-15,7]],sun,ink)
    s.poly([[-16,-4-rise],[14,-4-rise],[17,4],[-14,4]],full?sheetWhite:0x588f8a,wood)
    for(let i=0;i<7;i++){
      if(full)s.line(-11+3*i,-1-i%3,-9+3*i,-1-i%3,0xe6d6aa)
      else s.line(-15+i*4,-3-rise,-12+i*4,3,silver)
    }
    s.line(-17,-5-rise,13,-5-rise,light)
    s.line(-14,6,19,6,oak)
  }))
}

function mill(s,n,f,t){
  const crank=ease(.714,.962,t),angle=tau*2.7*crank
  const drop=ease(.81,.928,t)-ease(.95,1,t)
  press(s,13,-10,drop,crank*36,()=>{
    if(t>=.809)page(s,0,-1,'blank',t>.946?2:1)
  })
  const wheel=[25,-17],grasp=[wheel[0]+7*cos(angle),wheel[1]+7*sin(angle)]
  winch(s,...wheel,angle,7)
  const soak=ease(0,.15,t)-ease(.35,.47,t)
  const strike=sin(tau*5*ease(.18,.62,t))
  const cross=ease(.584,.728,t)
  const x=round(6+30*cross+cos(angle)*4*cross)
  const lift=ease(.41,.57,t),move=ease(.67,.809,t),away=ease(.83,1,t)
  const dip=ease(.04,.27,t)-ease(.411,.55,t)
  const xx=round(-14+25*move+2*cos(t*31)*(1-move))
  const yy=round(-20+10*dip-4*lift+10*move)
  tub(s,-13,-10,t>.23?0x9cae8c:water,foam,()=>{
    if(!f)return
    for(let j=0;j<20;j++){
      const u=j*17%32-16,v=(j*7%5)-2
      s.line(u/2,v,u/2+2,v,j%3===0?shine:light)
    }
    if(dip>.82)mould(s,xx+13,yy+10,false,0)
  })
  if(!f)return
  const beat=round(-19+5*strike)
  const maul=[-2,beat]
  const beater=point(t<.22?[2,-17+6*soak]:maul,grasp,cross)
  beater[0]+=sin(cross*Math.PI)*8
  const far=point(t<.22?[-5,-14+5*soak]:[-6,beat+4],[28,-11],cross)
  far[0]+=sin(cross*Math.PI)*5
  actor(s,n,10,f,[x,4+4*sin(Math.PI*cross)],{near:beater,far,left:true,grips:2,dip:2+2*strike*(1-cross)+2*sin(angle),lean:3+sin(angle),nod:1,step:cross>0&&cross<1},()=>{
    if(t<.22)reed(s,-3-4*soak,-18+8*soak)
    else if(t<.64){
      shaft(s,[beater[0]+2,beater[1]-7],[beater[0]-5,beater[1]+7])
      const [u,v]=beater
      s.rect(u-9,v+4,9,5,ink);s.rect(u-8,v+5,7,3,sun);s.line(u-8,v+5,u-2,v+5,light)
      if(strike>.55)flecks(s,7,[-6,-11],t*13,10,7,[foam,shine,water])
    }else{
      winch(s,...wheel,angle,7)
      shaft(s,grasp,beater,wood,light)
    }
  })
  const left=round(xx-16-3*away)
  const tilt=ease(.49,.65,t)-ease(.7,.8,t)
  const hand=[xx-8-4*away,yy+3+2*away],hold=[xx-3-7*away,yy-3-5*tilt+3*away]
  actor(s,n,5,f,[left,4+5*sin(move*Math.PI)],{near:hand,far:hold,dip:2+dip*3,lean:2+dip*2,nod:1,grips:2,step:move>0&&move<1},()=>{
    if(t<.809&&dip<=.82)mould(s,xx,yy,t>.42,tilt)
    if(t>.946)page(s,13,-11,'blank',2)
    if(t>.439&&t<.687)for(let i=0;i<8;i++){
      const v=(t*8+i*.353)%1
      s.line(xx+i*2-7,yy+v*12,xx+i*2-7,yy+v*12+1,foam,round(244-v*112))
    }
  })
}

sheet('reedcutting',144,reedbed)
sheet('pulping',128,mill)
// Tilt the flask around the hand, keeping the lip at the head of the pour.
function flask(s,hand,turn){
  const angle=turn*2.08
  const p=(u,v)=>[round(2*(u*cos(angle)-v*sin(angle))),round(2*(u*sin(angle)+v*cos(angle)))]
  at(s,...hand,()=>s.fine(()=>{
    s.poly([[-2,-8],[2,-8],[2,-3],[5,1],[4,5],[2,6],[-3,6],[-5,3],[-5,1],[-2,-3]].map(a=>p(...a)),0xd68d2c,ink)
    s.poly([[-3,1],[0,-3],[1,-1],[0,4],[-3,4]].map(a=>p(...a)),light)
    s.line(...p(-2,-5),...p(2,-5),wood)
    s.line(...p(-2,-7),...p(2,-7),shine)
    s.line(...p(-2,3),...p(-1,1),shine)
  }))
  return [hand[0]+sin(angle)*8,hand[1]-cos(angle)*8]
}

function mortar(s,x,y,t,tilt=0){
  at(s,x,y,()=>s.fine(()=>{
    s.rect(-14,-3,27,5,ink);s.rect(-12,-2,23,2,0xdfc095)
    s.poly([[-19,-18],[18,-18],[14,-6],[8,-3],[-10,-3],[-16,-8]],0xb78b7a,ink)
    s.poly([[-17,-16],[-8,-15],[-5,-4],[-13,-7]],0xf8dfb2)
    s.poly([[8,-16],[17,-16],[13,-7],[6,-4]],0x684454)
    s.ellipse(0,-17,20,6,ink);s.ellipse(0,-17,18,5,shine)
    s.ellipse(0,-18,16,4,0x714950)
    s.ellipse(0,-17,15,3,indigo)
    for(let i=0;i<5;i++){
      const u=(i*17%27-13),v=-17-i%3
      if(t<.42){
        s.ellipse(u,v,3,3,ink);s.line(u-2,v-2,u,v-2,steel)
      }else s.dot(u,v,0x9a83b9)
    }
    s.line(-16,-11,11,-11,0x297979);s.line(-14,-10,10,-10,0x60b1ad)
    s.line(-13,-14,-8,-14,0xffffff)
    s.line(-8,-2,2,-2,sheetWhite)
    if(tilt>0){
      s.poly([[8,-18],[21,-16],[20,-10],[16,-10],[12,-13]],silver,ink)
      s.line(8,-18,19,-16,indigo);s.line(16,-12,21,-12,shine)
    }
  }))
}

function pigments(s,n,f,t){
  bench(s,3,-11,25,14)
  const tip=ease(.03,.11,t)-ease(.16,.208,t)
  const lift=ease(.727,.802,t),across=ease(.752,.905,t)
  const x=round(-3+15*across),y=round(-13-10*lift)
  const foot=round(-21+17*across)
  for(const u of [14,23])inkwell(s,u,-12)
  if(!f){mortar(s,x,y,1);return}
  if(t<.203){
    const hand=[-12+tip*3,-20-tip*11]
    actor(s,n,9,f,[foot,2],{near:hand,far:[-9,-18],lean:3,dip:2-3*tip,nod:-1},()=>{
      mortar(s,x,y,t)
      const [u,v]=flask(s,hand,tip)
      if(tip>.79){
        s.line(u,v,u+1,-21,sun)
        s.line(u-1,v,u,-22,shine)
        s.dot(u+2,-22+round(sin(t*190)),light)
      }
    })
    return
  }
  const theta=7*tau*(t-.2)/.56
  const loop=1-ease(.68,.75,t)
  const grip=[round(x-6+loop*4*cos(theta)),round(y-9-loop*(5+4*sin(theta)))]
  actor(s,n,9,f,[foot,2],{near:grip,far:[x-3,y-5],lean:3+loop*cos(theta),dip:1-loop*sin(theta)-lift,grips:2,nod:1,step:lift>0&&across<1},()=>{
    mortar(s,x,y,t,lift)
    if(t<.755){
      const end=[round(x+cos(theta)*4),round(y-8+sin(theta)*2)]
      shaft(s,[grip[0]-3,grip[1]-3],end,steel,silver)
      s.ellipse(...end,2,1,iron)
      if(t<.42)flecks(s,6,end,theta/tau,9,6,[iron,steel,indigo])
      else s.ellipse(end[0]+1,end[1]+1,3,1,indigo)
    }else if(t>.804&&t<.978){
      const target=t<.89?14:23
      const u=x+9
      const v=y-6
      s.poly([[u-2,v],[u,v-1],[u+2,v+2],[target+1,-21],[target-1,-21],[u,v+3]],0x312243,ink)
      s.dot(target,-21,0x8566a8)
    }
  })
}
sheet('pigments',128,pigments)
function typecase(s,x,y,t){
  at(s,x,y,()=>s.fine(()=>{
    s.poly([[-23,-11],[17,-11],[22,2],[-18,2]],wood,ink)
    s.line(-22,-10,16,-10,light)
    for(let i=0;i<3;i++)for(let j=0;j<7;j++){
      const u=-20+i*2+j*5,v=-9+i*3
      s.rect(u,v,4,3,ink)
      if(i*7+j>Math.round(t*14)){
        s.line(u+1,v+1,u+3,v+1,silver);s.dot(u+2,v+2,steel)
      }
    }
    s.line(-17,1,20,1,sun)
  }))
}

function inkBall(s,x,y,grip){
  shaft(s,[x,y],grip)
  s.ellipse(x,y,5,4,ink);s.ellipse(x,y-1,4,2,0xbc7652)
  s.ellipse(x,y+1,4,1,0x231c41);s.line(x-2,y-2,x,y-2,light)
  s.dot(x+2,y,wood)
}

function printer(s,n,f,t){
  bench(s,28,-10,14,12)
  typecase(s,28,-12,ease(0,.35,t))
  bench(s,-24,-10,10,12)
  inkwell(s,-29,-12)
  s.ellipse(-19,-12,6,2,ink);s.ellipse(-19,-13,4,1,indigo)
  const pressDown=ease(.43,.58,t)-ease(.63,.758,t)
  const lay=ease(.3,.434,t),lift=ease(.76,.842,t),carry=ease(.845,.981,t)
  const loaded=t>=.431&&t<.762
  press(s,0,-12,pressDown,pressDown*18,()=>{
    if(!f)return
    s.rect(-9,-3,19,3,ink)
    for(let i=0;i<9;i++){
      s.line(-8+2*i,-2,-8+2*i,-3,i/9<t/.35?indigo:steel)
      if(i/9>t/.36)s.dot(-8+2*i,-4,silver)
    }
    if(loaded)page(s,0,-1,t>.65?'print':'blank')
  })
  const lever=[-22-3*sin(pressDown*Math.PI),-25+17*pressDown]
  shaft(s,[-5,-31+pressDown*11],lever)
  if(!f)return
  const spread=ease(.03,.25,t)
  const place=ease(.258,.358,t)
  const roller=[-19+14*spread+4*cos(t*tau*9),-17+2*cos(t*tau*6)]
  const liftHand=[-9-5*carry,-16-8*lift+7*carry]
  const hand=t<.43?point([roller[0]-4,roller[1]-3],lever,place):point(lever,liftHand,ease(.708,.769,t))
  const near=point([-14,-14],[-15,-21+pressDown*10],place-ease(.68,.77,t))
  const left=hand[0]-10+3*place-4*lift
  const slide=ease(.299,.436,t)
  const set=ease(.02,.07,t)-ease(.215,.32,t)
  const index=(t*12)%1
  const setter=[16+7*cos(index*tau)*set,-15-4*set*sin(index*Math.PI)]
  const paperX=round(21-21*slide+24*carry)
  const paperY=round(-13-7*sin(lay*Math.PI)-9*lift+9*carry)
  const right=point(setter,[paperX+8,paperY-3],ease(.265,.316,t))
  const back=ease(.45,.517,t)-ease(.669,.75,t)
  right[0]+=back*7;right[1]+=back*3
  const rFoot=round(26-slide*6+5*back+15*carry)
  actor(s,n,15,f,[rFoot,3],{near:right,far:[right[0]+5,right[1]-3],grips:2,left:true,lean:3,dip:2+sin(t*tau*7)-2*lift,step:carry>0&&carry<1,nod:1},()=>{
    if(t<.29){
      s.rect(right[0]-3,right[1]-4,4,4,ink)
      s.dot(right[0]-2,right[1]-3,shine)
    }else if(!loaded){
      page(s,paperX,paperY,t>.6?'print':'blank',t>.942?3:1)
    }
  })
  actor(s,n,1,f,[left,3],{near:hand,far:near,lean:3,dip:2+pressDown*3-2*lift,step:(t<.15||place<1&&place>0||t>.71&&lift<1),nod:1},()=>{
    if(t<.325)inkBall(s,...roller,hand)
    if(t>=.326&&t<.747)shaft(s,[-6,-31+pressDown*11],hand)
    if(t>.76&&t<.855)page(s,paperX,paperY,'print')
  })
}
sheet('typesetting',144,printer)
// Rotate both the loose pages and the leather cover about the gutter.
function fold(s,x,y,t,leather=false){
  const u=round(cos(Math.PI*t)*29),v=round(sin(Math.PI*t)*27)
  at(s,x,y,()=>s.fine(()=>{
    const edge=leather?ink:wood
    const a=leather?0x752835:0xdbb57e,b=leather?0xb04337:sheetWhite
    s.poly([[-1,-13],[u-1,-13-v],[u+6,-v],[5,0]],t>.5?b:a,edge)
    s.line(0,-12,u-2,-12-v,t>.5?light:silver)
    if(u<0&&leather){
      s.line(u+3,-10-v,u+7,-3-v,sun)
      s.line(u+8,-2-v,3,-2,light)
      s.line(u+3,-11-v,0,-11,sun)
      s.line(-1,-10,1,-2,wood)
      s.ellipse(2+u*.48,-6-v*.5,3,2,light)
      s.dot(2+u*.48,-6-v*.5,shine)
    }else if(!leather){
      for(const row of [-10,-8,-6,-4]){
        s.line(4,row,u*.8+3,row-.8*v,indigo)
        s.dot(u*.32+3,row-.32*v,sheetWhite)
      }
    }
  }))
}

function bookbinder(s,n,f,t){
  bench(s,2,-11,23,14)
  const gold=0xffc159
  s.rect(16,-26,5,14,ink);s.rect(17,-25,3,12,sun)
  for(const z of [-23,-15])shaft(s,[14,z],[22,z])
  for(let i=0;i<7;i++)s.line(15,-22+i,21,-21+i,i%2?light:0xef8346)
  s.line(16,-16,11,-14,gold)
  s.line(11,-14,6,-14,shine)
  s.ellipse(14,-13,4,1,iron);s.line(11,-14,16,-14,silver)
  if(!f)return
  const leaves=ease(.03,.307,t),cover=ease(.778,.958,t)
  const sew=ease(.328,.77,t)
  const x=round(-5+sew*8),lift=ease(.946,1,t)
  const y=round(-14-lift*4)
  const phase=sew*5
  const taut=sin(phase*Math.PI)**2
  const opening=t<.36?leaves:cover
  const work=[x-6+5*sew-8*taut,y-4-10*taut]
  const draw=[x+7*cos(Math.PI*opening),y-6-10*sin(opening*Math.PI)]
  const grip=point(draw,work,ease(.28,.355,t)-ease(.72,.81,t))
  const left=round(x-15+5*(cos(opening*Math.PI)*(1-ease(.28,.35,t)+ease(.754,.809,t)))-6*taut)
  actor(s,n,8,f,[left,2],{near:grip,far:[x-7,y-3],lean:3,dip:2-2*taut,grips:2,step:lift>0,nod:1},()=>{
    s.poly([[x-15,y-4],[x+10,y-4],[x+12,y],[x-11,y]],0x892d2a,ink)
    page(s,x-5,y,'print',2)
    if(t<.78)fold(s,x+2,y-2,leaves)
    if(t>=.326&&t<=.81){
      const start=[x-1,y-6+sew*4]
      s.line(...start,grip[0]+1,grip[1]+1,wood)
      s.line(...start,...grip,light)
      s.line(grip[0]-1,grip[1]-3,grip[0]+2,grip[1]+1,silver)
      s.dot(grip[0]-1,grip[1]-3,sheetWhite)
      for(let i=0;i<phase;i++)s.line(x-1+i*.7,y-7+i,x+2+i*.7,y-7+i,gold)
    }
    if(t>.763)fold(s,x+2,y-2,cover,true)
  })
}
sheet('bookbinding',160,bookbinder)
