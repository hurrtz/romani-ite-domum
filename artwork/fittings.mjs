import {appendFileSync} from 'node:fs'
import {actor,at,rivet,sheet,shaft,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,ease,mix,point} from './yard.mjs'
import {openings} from './woodtrades.mjs'
import {layouts} from './aprons.mjs'
import {coals,hot,blend} from './fire.mjs'

const bench=layouts.fitter
const mouths=openings.map(p=>p.map((v,i)=>v-bench.at[i]))
const waves=[.306,.437,.568]
const frames=256

function stake(s){
  at(s,4,0,()=>s.fine(()=>{
    s.ellipse(0,1,20,6,0x211c33,103)
    s.ellipse(0,0,12,4,ink)
    s.rect(-12,-12,25,13,ink)
    for(let i=-11;i<=11;i++){
      const top=(Math.abs(i*11)%7)<2
      s.line(i,-12,i,round(2-Math.abs(i)*.27),i%5===0?wood:i>4?oak:top?light:sun)
    }
    s.line(-12,-4,12,-4,ink);s.line(-11,-5,9,-5,steel)
    s.ellipse(0,-12,12,3,wood);s.ellipse(0,-13,11,2,oak)
    // The bright upper face is a working surface. A thin waist
    // separates the steel from the oak stump and its iron band.
    s.poly([[-13,-14],[-7,-18],[-7,-22],[-13,-24],[-14,-30],[23,-30],
      [19,-26],[8,-22],[5,-22],[5,-18],[11,-14],[10,-12],[-12,-12]],iron,ink)
    s.poly([[-14,-30],[-9,-33],[17,-33],[23,-30],[14,-28],[-12,-28]],silver,ink)
    s.line(-10,-30,18,-30,shine)
    s.line(-11,-27,10,-27,steel);s.line(16,-27,21,-29,silver)
    s.line(-11,-26,-5,-23,silver);s.line(-5,-23,-5,-19,steel)
    s.line(-8,-15,6,-15,steel);s.line(-10,-14,0,-14,silver)
    s.dot(-8,-31,iron);s.dot(-7,-31,ink)
    s.line(-3,-25,0,-24,steel)
  }))
}

function trough(s){
  at(s,23,1,()=>s.fine(()=>{
    s.ellipse(1,1,17,5,0x211c33,103)
    s.poly([[-14,-13],[-12,-1],[-6,2],[9,1],[13,-1],[15,-14]],wood,ink)
    for(let i=-11;i<13;i++){
      const y=round(.9-Math.abs(i)*.19)
      s.line(i,-10,i,y,i%4===0?wood:i>3?oak:sun)
    }
    s.line(-12,-4,12,-4,iron);s.line(-11,-5,-2,-5,silver)
    s.ellipse(0,-12,15,4,ink);s.ellipse(0,-12,13,3,oak)
    s.ellipse(0,-12,12,2,0x296084);s.line(-10,-11,8,-11,0x61baca)
    s.line(-7,-12,-2,-12,0xb7eae3)
  }))
}

function pump(s,n,f,t,hole){
  const turn=f?(.5-.5*cos(t*tau*12)):0
  const squeeze=turn*.88+.12
  const handle=[-33,round(-21+squeeze*8)]
  const machine=()=>{
    s.fine(()=>{
      const [x,y]=hole.map(v=>round(2*v))
      const top=handle[1]*2
      s.ellipse(-54,-3,14,4,0x211c33,103)
      shaft(s,[-46,-31],[x,y+3],iron,steel)
      s.line(-44,-32,x,y+2,shine)
      for(const a of [-61,-49]){
        s.rect(a-2,-20,5,17,ink);s.line(a,-19,a,-6,sun)
      }
      shaft(s,[-60,-6],[-48,-18],wood,oak)
      shaft(s,[-59,-19],[-49,-5],oak,sun)
      shaft(s,[-64,-3],[-45,-3],wood,oak)
      rivet(s,-54,-12)
      s.poly([[-63,top+1],[-54,top+1],[-40,-32],[-42,-26],[-57,-21],[-64,-22]],wood,ink)
      for(let j=0;j<3;j++){
        const fold=round(mix(top+2,-23,j/3))
        s.line(-61,fold,-55,fold,oak);s.line(-55,fold,-42,-32+j*2,j===0?light:sun)
      }
      shaft(s,[-64,-22],[-43,-27],oak,sun)
      shaft(s,[-43,-32],[-68,top],oak,light)
      rivet(s,-43,-31);rivet(s,-58,-22)
    })
  }
  if(!f){machine();return}
  actor(s,n,6,f,[-44,-2],{near:handle,far:[-35,handle[1]-1],dip:round(squeeze*4),lean:1+3*squeeze,nod:1,grips:2},machine)
}

function strap(s,[a,b],glow=0,formed=1){
  const c=[iron,steel,silver,shine].map((p,i)=>blend(p,hot[i],glow))
  s.fine(()=>{
    const x=round(2*a),y=round(2*b),w=round(6+6*formed)
    s.poly([[x-w-1,y],[x-w+2,y-5],[x+w-1,y-5],[x+w+1,y-1],[x+w,y+1],[x-w+1,y+1]],c[0],ink)
    s.line(x-w+1,y-2,x+w,y-2,c[1]);s.line(x-w+2,y-4,x+w-2,y-4,c[2])
    s.line(x-w+2,y-3,x-1,y-3,c[3]);s.line(x+3,y,x+w-1,y,c[1])
    if(formed>.66)for(const d of [-1,1]){
      const u=x+d*(w-4)
      s.ellipse(u,y-2,1,1,ink);s.dot(u-1,y-3,c[3])
    }
  })
}

function steam(s,when){
  if(when<0||when>.18)return
  s.fine(()=>{
    for(let j=0;j<9;j++){
      const t=when/.18-j*.032
      if(t<0||t>1)continue
      const x=46+round(sin(t*7+j)*5+j%3*5-6),y=-11-round(t*(22+(j%4)*4))
      s.line(x,y,x+2,y-5,0xb0f2ff,round(210*(1-t)))
      s.dot(x+1,y-2,0xfffeea,round(190*(1-t)))
    }
  })
}

function hammer(s,hand,tip,contact){
  s.fine(()=>{
    const a=hand.map(v=>round(v*2)),[x,y]=tip.map(v=>round(v*2))
    shaft(s,a,[x,y],oak,sun)
    s.poly([[x-4,y-4],[x+5,y-5],[x+5,y+2],[x-3,y+3],[x-5,y+1]],iron,ink)
    s.line(x-4,y-3,x+4,y-4,silver)
    s.line(x-4,y-1,x+3,y-2,steel);s.line(x-4,y-2,x-4,y+1,shine)
    if(contact<0||contact>.055)return
    for(let j=0;j<10;j++){
      const u=contact/.055
      const dx=round((.24+j*.075)*u*(j%2?34:-32))
      const dy=-round((.6+(j%3)*.2)*23*u*(1-u*1.14))
      s.line(x+dx,y+4+dy,x+dx+Math.sign(dx)*3,y+dy+3,hot[1+j%3],round(250*(1-u)))
    }
  })
}

function scene(s,n,f,t,active){
  const hole=mouths[n]
  const batch=Math.min(2,Math.floor(t*3))
  const u=t*3-batch
  if(active&&f)coals(s,hole,t,.73+.27*cos(u*8*Math.PI),6)
  pump(s,n,active?f:0,t,hole)
  stake(s);trough(s)
  at(s,31,9,()=>s.fine(()=>{
    s.ellipse(0,6,24,5,0x211c33,122)
    s.poly([[-22,-4],[17,-4],[21,0],[21,6],[-18,6],[-22,2]],wood,ink)
    s.poly([[-22,-6],[17,-6],[21,0],[-18,0]],oak,ink)
    s.line(-18,-5,15,-5,sun);s.line(-17,1,20,1,light)
    for(const x of [-14,16]){
      s.rect(x-2,0,5,7,ink);s.line(x,1,x,5,steel);s.dot(x-1,2,shine)
    }
  }))
  if(!f)return
  const stack=i=>[33-i*2,9-i*3]
  for(let i=0;i<batch;i++)strap(s,stack(i))
  const pull=ease(.038,.238,u),dip=ease(.575,.685,u),set=ease(.71,.81,u)
  const back=batch===2?0:ease(.803,1,u)
  const formed=ease(.29,.57,u)
  const strike=waves.reduce((a,h)=>a+ease(h-.067,h,u)-ease(h+.008,h+.065,u),0)
  const quench=point(bench.anvil,bench.sizzle,dip)
  const plate=point(point(hole,quench,pull),stack(batch),set)
  plate[1]-=3*sin(Math.PI*pull)+4*sin(Math.PI*dip)+6*sin(Math.PI*set)
  const heat=1-.33*formed-.67*ease(.646,.717,u)
  if(!active){
    const place=u<.238?bench.anvil:u<.6?plate:u<.75?bench.sizzle:stack(batch)
    strap(s,place,0,formed)
    return
  }
  const along=round(mix(3+17*pull+15*dip+9*set,3,back))
  const foot=[along,round(mix(-1+6*pull-3*dip+5*set,-1,back))]
  const force=ease(.185,.265,u)-ease(.573,.632,u)
  const target=[along-9,foot[1]-16+2*set*(1-back)]
  const hold=point(target,[plate[0]+7,plate[1]-2],.54*(1-back))
  const fist=point([along-4,foot[1]-14],[11,-25+6*strike],force)
  const head=point([along-5,foot[1]-5],[3+round((1-strike)*6),-34+14*strike],force)
  const moving=(pull>0&&pull<1)||(dip>0&&dip<1)||(set>0&&set<1)||(back>0&&back<1)
  actor(s,n,22,f,foot,{near:fist,far:hold,left:true,grips:2,lean:2+3*strike,dip:1+2*strike+5*set*(1-back),nod:1,step:moving},()=>{
    strap(s,plate,heat,formed)
    const tips=point([plate[0]+2,plate[1]-1.5],[along-16,foot[1]-13],back)
    s.fine(()=>{
      const u=hold.map(v=>round(2*v)),v=tips.map(x=>round(2*x))
      for(const d of [-1,1])shaft(s,[u[0],u[1]+2*d],[v[0],v[1]-d],iron,steel)
      rivet(s,round((u[0]+v[0])/2),round((u[1]+v[1])/2))
    })
    steam(s,u-.664)
    hammer(s,fist,head,force>.7?waves.reduce((a,h)=>u>=h?u-h:a,-1):-1)
  })
}

sheet('fittings',frames,(s,n,f,t)=>scene(s,n,f,t,true),(s,f,t)=>scene(s,0,f,t,false))
const cues=[]
for(let i=0;i<3;i++){
  for(const [id,t] of [['fire',.04],...waves.map(t=>['anvil',t]),['sizzle',.664],['coins',.81]]){
    const f=round((i+t)/3*(frames-2))
    cues.push('["'+id+'",'+(f/(frames-2)).toFixed(8)+']')
  }
}
appendFileSync('game/art/fittings_atlas.gd','\nconst CUES := ['+cues.join(',')+']\n')
