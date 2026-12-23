import {actor,at,cues,sheet,ease,mix,sin,cos} from './yard.mjs'
import {stake,trough} from './forge.mjs'
import {table} from './shopfloor.mjs'
import {hearth,bellows,blowing,pumping,blast,embers,sparks,cloud,tongs,slim,haft,hammerhead,glowing,swing,way,STANCE} from './emberwork.mjs'

// Hinges, one after the other: a rod out of the fire, six quick blows, a
// bath, and the strap is ready. The boy at the bellows never stops. Each
// drawing is one piece, as long as a piece takes (2026-12-23).
const {round,PI,max,min}=Math
const COUNT=112,LAST=COUNT-2
const PUMP=16,BEAT=8
const HEARTH=[-42,-2],BLOW=[-16,-8],HOME=[-25,6],ANVIL=[17,4],PUMPING=[5,-9]
// The anvil stands to the right, so that nobody works in front of the bellows.
const BLOCK=26,FACE=[BLOCK+7,-16],TUB=[BLOCK+3,12],CLOSE=[ANVIL[0]+9,0]
const OUT=12,HITS=[38,46,54,62,70,78],DIP=82,PICK=97
const shape=f=>HITS.filter(h=>h<=f).length/HITS.length
function warmth(f){
  if(f<OUT)return .94
  return max(0,mix(.94,.5,ease(OUT+6,DIP,f))-.6*ease(DIP+3,DIP+8,f))
}

// A rod that becomes a strap with an eye at one end and holes for the nails.
export function strap(s,[x,y],form,hot,angle=0){
  s.fine(()=>{
    const c=cos(angle),d=sin(angle),p=(a,b)=>[2*x+a*c-b*d,2*y+a*d+b*c],tone=(v,k)=>glowing(v,hot,k)
    const l=mix(8,12,form),h=mix(2.4,3.6,form),tip=mix(2,.8,form),rim=hot>.3?0x5c2018:0x241a22
    s.poly([p(-l,-h-1),p(l-3,-h),p(l,-tip-1),p(l,0),p(l-3,.6),p(-l,1)],tone(0x6d6875,0),rim)
    for(let a=-l+1;a<l-2;a++){s.dot(...p(a,-h+.4),tone(0xb6b1ba,16));s.dot(...p(a,-1.2),tone(0x86808c,2))}
    if(form>.5){s.ellipse(...p(-l-1,-1.6),3,3,rim);s.ellipse(...p(-l-1,-1.6),2,2,tone(0x918b98,8));s.dot(...p(-l-1,-1.6),rim)}
    if(form>.75)for(const a of [-5,0,5])s.dot(...p(a,-1.6),rim)
  })
}

function bench(s,stock){
  table(s,54,-9,6,9)
  strap(s,[53,-10.5],1,0,-.1)
  if(stock)strap(s,[55,-12],1,0,.12)
}

function smith(s,n,f){
  const hot=warmth(f),form=shape(f)
  if(f<OUT+20){
    const [x,y,w]=way([[OUT+2,...HOME],[OUT+19,...ANVIL]],f),pull=ease(OUT-2,OUT+2,f),side=f>=OUT+4
    const turn=.4*sin(2*PI*f/PUMP)
    const near=side?[x+7.5,y-15.5]:[x-8,y-15+turn-2*pull],far=side?[x+3,y-14]:[x-4,y-13.5+.5*turn]
    const tip=side?[x+15,y-19]:[mix(-43,x-17,pull),mix(-16.5,y-21,pull)]
    actor(s,n,22,f,[x,y],{near,far,left:!side,step:w,lean:2-2*pull,dip:1.5*(1-pull),nod:1-pull,boots:w||side?null:STANCE,grips:2},()=>{
      strap(s,tip,0,hot,side?0:.12)
      tongs(s,near,side?[tip[0]-3,tip[1]-1]:[tip[0]+3,tip[1]-1],1.6)
      slim(s,far,near,0x7a7480,0xb5afb8)
      if(pull<.3)embers(s,-41.5,-14.6,9,2,.8,f)
    })
    return
  }
  if(f<DIP){
    const u=f-HITS[0],lift=u<-2?mix(.35,1,ease(OUT+20,HITS[0]-3,f)):f>=HITS.at(-1)?.05+.3*ease(1,5,f-HITS.at(-1)):swing(u+BEAT,BEAT,2)
    const settle=ease(OUT+20,OUT+24,f),angle=-PI*(.02+.5*lift)
    const fist=[CLOSE[0]+mix(.8,-3.5,lift),mix(-19.5,-31,lift)]
    const hop=HITS.reduce((a,h)=>f>=h&&f<h+3?[.8,.5,.2][f-h]:a,0)
    const near=[CLOSE[0]-1.5,-13-hop*.6],go=u>3&&u%BEAT>3&&u%BEAT<6
    actor(s,n,22,f,ANVIL,{near,far:fist,lean:1.5+1.5*(1-lift),dip:1+1.4*(1-lift),nod:1,boots:STANCE,grips:2},()=>{
      strap(s,[mix(ANVIL[0]+15,FACE[0],settle)+(go?.8:0),mix(-15,FACE[1],settle)-hop*.4],form,hot,.04*(f>>3&1?1:-1))
      tongs(s,near,[FACE[0]-4-form,FACE[1]-1],1.6)
      for(const h of HITS)if(f>=h&&f<h+8)sparks(s,[FACE[0]+1,FACE[1]-1],f-h+.7,round(4+14*hot),h%5,.75)
      const tip=haft(s,fist,angle,7.4,2.5);hammerhead(s,tip,angle,4,3)
    })
    return
  }
  const g=f-DIP
  if(f<PICK){
    const down=ease(0,4,g)-ease(11,16,g),[wx,wy]=[TUB[0],TUB[1]-6]
    const tip=[mix(FACE[0],wx,down),mix(FACE[1]-3*sin(PI*min(1,g/4)),wy+2+1.2*sin(g*.9)*down,down)]
    const near=[CLOSE[0]+mix(-1.5,-3.5,down),mix(-14,-5,down)]
    actor(s,n,22,f,ANVIL,{near,far:[near[0]-4,near[1]-2.5],lean:1+3*down,dip:1+4*down,nod:1,boots:STANCE,grips:2},()=>{
      if(down<.75)strap(s,tip,1,hot,.6*down)
      tongs(s,near,[tip[0]-3,tip[1]-1],1.6);slim(s,[near[0]-4,near[1]-2.5],near,0x7a7480,0xb5afb8)
    })
    return
  }
  // Cold: he takes it from the anvil and has a look at it.
  const reach=ease(PICK,PICK+4,f),up=ease(PICK+4,PICK+10,f)
  const piece=[mix(FACE[0],CLOSE[0],up),mix(FACE[1],-18,up)]
  actor(s,n,22,f,[ANVIL[0]+2*reach,4],{near:[mix(CLOSE[0]-2,piece[0]-4,reach),mix(-12,piece[1]-.5,reach)],far:[mix(CLOSE[0]-5,piece[0]+4,reach),mix(-14,piece[1]-1.5,reach)],
    lean:1+1.5*reach*(1-up),dip:.5+reach*(1-up),nod:1+up,grips:reach>.7?2:0},()=>strap(s,piece,1,0,-.25*up))
}

function scene(s,n,f,active){
  const run=active&&f
  hearth(s,n,...HEARTH,run?.5+.4*blast(f-1,PUMP):.2,f)
  if(run)for(let i=0;i<2;i++)sparks(s,[-44,-20],(f+8*i)%16-3,4,f>>4,.45)
  const open=run?pumping(f-1,PUMP):.15
  bellows(s,n,...BLOW,open)
  if(run)blowing(s,n,6,f,PUMPING,BLOW,open)
  bench(s,true)
  at(s,BLOCK-4+4,1,()=>stake(s))
  if(run)smith(s,n,f)
  else if(f>=OUT)strap(s,FACE,shape(f),0)
  at(s,TUB[0]-23,TUB[1]-1,()=>trough(s))
  if(run)cloud(s,f,{x:TUB[0],y:TUB[1]-6,from:DIP+3,to:DIP+11,every:.6,life:13,rise:46,drift:9,size:7,spread:6,alpha:180})
}

sheet('fittings',COUNT,(s,n,f)=>scene(s,n,f,true),(s,f,t,n)=>scene(s,n,f,false),true)
cues('fittings',COUNT,[['fire',4/LAST],...HITS.map(t=>['anvil',(t-1)/LAST]),['sizzle',(DIP+3)/LAST],['coins',(PICK+3)/LAST]])
