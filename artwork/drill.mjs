import {appendFileSync} from 'node:fs'
import {actor,at,sheet,ink,wood,oak,sun,light,shine,steel,iron,tau,round,sin,cos,ease,mix,point,clamp} from './yard.mjs'
import {aim} from './garrison.mjs'

// A supervised drill takes one full recruitment. Times below are in
// simulation seconds. Share the actual contact frames with the soundscape.
const count=352,seconds=22,pivot=23,release=[2.18,4.62,7.06],flight=.36
const volleys=release.map(t=>t+flight)
const strikes=[12.15,14.23,16.31]
const cycle=f=>(f-1)*seconds/(count-2)
const index=t=>round(t*(count-2)/seconds)+1
const shots=release.map(t=>cycle(index(t))),hits=volleys.map(t=>cycle(index(t)))
const blows=strikes.map(t=>cycle(index(t)))
const leaving=index(18.9)
const chalk=0xf2dda4,crimson=0xc43525,red=0x86232a,linen=0xffeecc,reed=0xc57836
const colours=[0xbd3423,0x353892,0x21768a,0xd6312a]
const add=([x,y],[a,b])=>[x+a,y+b]
const polar=(p,r,a)=>add(p,[r*cos(a),r*sin(a)])
const pix=p=>p.map(x=>round(2*x))
const pulse=(a,b,c,t)=>ease(a,b,t)-ease(b,c,t)
const mark=(s,p,q,c)=>s.line(...pix(p),...pix(q),c)
const land=(n,i)=>add(aim[n],[[2.5,-pivot-3],[-2,-pivot+2],[0,-pivot]][i])
const rack=[-10,-12],swords=[31,-16],archer=[2,3],rest=[23,-3]
const shieldPoint=[-8,-10],boss=[-3,-10]

// Hold a blunt arrow with a leather cap. The narrow end remains at the
// fingers until the string lets go, then the cap flies into a marked ring.
function arrow(s,tip,angle){
  s.fine(()=>{
    const at=(d,h=0)=>polar(polar(tip,-d,angle),h,angle+Math.PI/2)
    for(const k of [-.5,0,.5])mark(s,at(0,k),at(16,k),k?ink:light)
    for(const k of [-1,1]){
      s.poly([at(11),at(13,1.3*k),at(16,1.5*k),at(15)].map(pix),k>0?linen:crimson,ink)
      mark(s,at(12,.5*k),at(15,k),k>0?linen:crimson)
    }
    const [x,y]=pix(tip)
    s.ellipse(x,y,3,3,ink);s.ellipse(x,y-1,2,2,wood)
    s.line(x-1,y-2,x+1,y-2,sun)
  })
}

function bow(s,grip,string,pull){
  s.fine(()=>{
    for(const side of [-1,1]){
      let a=grip
      const limb=[[1,4],[1,8],[3+pull,12],[4+pull*2,15]]
      for(const [x,y] of limb){
        const b=add(grip,[x,side*y*(1-pull*.12)])
        for(const k of [-1,-.5,0,.5,1])mark(s,add(a,[k,0]),add(b,[k,0]),Math.abs(k)==1?ink:k<0?light:oak)
        a=b
      }
      mark(s,a,string,ink);mark(s,add(a,[.5,0]),add(string,[.5,0]),linen)
      mark(s,add(a,[-1,0]),add(a,[1,0]),light)
    }
    const [x,y]=pix(grip)
    s.rect(x-2,y-6,5,12,ink)
    for(let i=-5;i<5;i++)s.line(x-1,y+i,x+1,y+i,i%2?wood:reed)
  })
}

function shield(s,centre,n){
  at(s,...centre,()=>s.fine(()=>{
    s.ellipse(0,0,13,22,ink)
    s.ellipse(-1,0,11,20,wood)
    s.ellipse(1,0,11,20,reed)
    s.ellipse(2,0,10,19,light)
    s.ellipse(2,0,9,17,wood)
    for(let y=-15;y<=15;y++){
      const l=round(8*Math.sqrt(1-y*y/256))
      for(let x=-l;x<=l;x++)
        s.dot(x+2,y,Math.abs(y)<3||Math.abs(x)<2?colours[n]:[oak,reed,sun,wood][(x+y*5+32)%4])
    }
    for(let k=0;k<8;k++)s.ellipse(round(10*cos(k*tau/8))+1,round(18*sin(k*tau/8)),1,1,ink)
    s.ellipse(3,0,5,8,ink);s.ellipse(4,-1,4,6,iron);s.ellipse(5,-2,3,4,steel)
    s.line(4,-5,6,-5,shine)
  }))
}

function sword(s,p,angle,tip){
  s.fine(()=>{
    const at=(d,h=0)=>polar(polar(p,d,angle),h,angle+Math.PI/2)
    const length=Math.hypot(tip[0]-p[0],tip[1]-p[1])
    s.poly([at(1,-2),at(length-2,-1.5),tip,at(length-2,1.5),at(1,2)].map(pix),sun,ink)
    mark(s,at(2,-.5),at(length-2,-.5),oak)
    mark(s,at(2,.5),at(length-2,.5),shine)
    for(const d of [1,1.5,2,2.5,3])mark(s,at(d,-4),at(d,4),d==1||d==3?ink:d==2?light:oak)
    for(const k of [-1,-.5,0,.5,1])mark(s,at(-4,k),at(1,k),Math.abs(k)==1?ink:k<0?sun:wood)
    s.ellipse(...pix(at(-4)),3,3,ink);s.ellipse(...pix(at(-4)),2,2,light)
  })
}

function yard(s){
  s.fine(()=>{
    // Chalk guide marks are behind both fencers.
    for(const [x,y] of [[-19,7],[17,7],[2,3]]){
      const X=2*x,Y=2*y
      s.line(X-4,Y+5,X+8,Y-3,wood,128)
      s.line(X-4,Y+4,X+7,Y-3,chalk,209)
      s.line(X-5,Y+4,X-12,Y,chalk,162)
    }
    for(const [x,y] of [rack,swords]){
      s.ellipse(2*x,2*y+31,13,3,ink,110)
      for(let k=-2;k<=2;k++)s.line(x*2+k,y*2-3,x*2+k,y*2+30,[ink,sun,reed,wood,ink][k+2])
      s.rect(x*2-9,y*2-2,18,5,ink);s.rect(x*2-8,y*2-1,16,2,reed)
      s.line(2*x-7,y*2-1,2*x+5,y*2-1,light)
    }
  })
}
// The games stance leaves both hands free of the marching kit. Bring
// the boots forward in turn for the short walk and the lunge.
function exercise(s,n,role,f,foot,arms,held){
  const boots=[0,4].map(beat=>{
    const a=tau*(beat+f)/8,u=Math.max(0,sin(a))
    return [round(5*cos(a))+(beat?2:-2),round(-2*u)-(beat?1:0),u]
  })
  actor(s,n,role,f,foot,{playing:true,boots:arms.step?boots:null,...arms},held)
}

// The caller lifts the pennant before each command. A ripple travels out
// from the staff while the colours and the length of cloth stay the same.
function standard(s,n,f,t){
  const high=[.29,...shots,...blows,18.55,20.78].reduce((a,v)=>a+pulse(v-.73,v-.15,v+.38,t),0)
  const base=[47,0],hand=[54-round(high*3),-16-round(high*7)]
  exercise(s,n,19,f,base,{near:hand,far:add(hand,[0,6]),lean:-high,nod:1-high,left:true,grips:2},()=>{
    s.fine(()=>{
      const x=hand[0]*2,y=hand[1]*2
      s.rect(x-2,y-39,5,62,ink);s.rect(x-1,y-38,3,60,oak)
      s.line(x-1,y-38,x-1,y+20,light)
      s.poly([[x-4,y-37],[x,y-45],[x+4,y-37],[x,y-33]],sun,ink)
      s.line(x-1,y-39,x,y-42,shine)
      for(let j=1;j<=29;j++){
        const w=sin(j*.25-6*t),a=x-j,b=round(y-31+w*1.6+(1-high)*j*.12)
        const h=round(14*(1-j/30))
        s.line(a,b,a,b+h+2,ink)
        s.line(a,b+1,a,b+h+1,w<-.64?red:colours[n])
        s.dot(a,b+1,light);s.dot(a,b+h+1,sun)
        if(j>=5&&j<13)s.line(a,b+6,a,b+6+round(4-Math.abs(j-9)),linen)
      }
    })
  })
}

const line=([x,y],[a,b])=>Math.atan2(b-y,a-x)
const drawHand=add(archer,[1,-23])
const starts=[9.33,9.78,10.23]
function target(s,n,t){
  for(const [i,landed] of hits.entries()){
    if(t<shots[i]||t>starts[i]+.37)continue
    const through=clamp((t-shots[i])/(landed-shots[i]))
    const centre=land(n,i),direction=line(drawHand,centre)
    const begin=polar(drawHand,16,direction)
    const p=point(begin,centre,through)
    p[1]-=3.2*sin(through*Math.PI)
    const u=ease(starts[i],starts[i]+.23,t)
    const retreat=ease(starts[i]+.22,starts[i]+.37,t)
    const pull=point(polar(p,-7*u,direction),[-33,-18],retreat)
    arrow(s,pull,direction+.18*cos(through*Math.PI)*(1-through)-.63*retreat)
  }
}

function aimBow(s,n,f,t){
  const i=shots.findIndex(start=>t<start+.6),j=i<0?2:i
  const time=t-shots[j]
  const pick=ease(.28,.92,t)-ease(7.84,8.35,t)
  const draw=ease(-.97,-.25,time)-ease(0,.085,time)
  const aim=ease(-1.3,-.74,time)-ease(.16,.56,time)
  const fingertip=point([-1,-14],drawHand,aim)
  const tip=land(n,j),angle=line(drawHand,tip)
  const grip=point(rack,point([-8,-14],polar(drawHand,12,angle),aim),pick)
  const cord=point(add(grip,[4,0]),fingertip,draw)
  const near=point(cord,add(archer,[5,-25]),pulse(-1.66,-1.47,-1.02,time))
  const far=point(add(archer,[-6,-11]),grip,ease(.04,.31,t)-ease(8.35,8.51,t))
  const loaded=time>=-1.42&&time<0
  const hand=point(near,add(drawHand,[4,0]),pulse(-.02,.08,.54,time))
  const arm=point([0,-16],hand,ease(0,.3,t)-ease(8.,8.44,t))
  exercise(s,n,18,f,archer,{near:arm,far,left:true,lean:2*aim-draw,nod:1-aim,dip:2-2*aim,grips:2},()=>{
    bow(s,grip,cord,draw)
    if(loaded)arrow(s,polar(arm,16,angle),angle)
  })
}

// After the last arrow lands, the instructor crosses the clear range,
// retrieves the arrows in turn and brings the shield into the chalk ring.
function master(s,n,f,t){
  const walk=ease(7.86,9.25,t)
  const turn=ease(10.64,11.38,t)
  const back=ease(17.31,18.86,t)
  const handoff=[-27,-5]
  const recoil=blows.reduce((u,v)=>u+pulse(v,v+.13,v+.53,t),0)
  const guard=add([-19,6],[-4*recoil,recoil])
  const p=point(point(point(rest,handoff,walk),guard,turn),rest,back)
  const step=(walk>0&&walk<1)||(turn>0&&turn<1)||(back>0&&back<1)
  const face=t<10.67||t>18.89
  const held=add(p,[face?9:11,-16])
  const shieldHand=point(held,shieldPoint,turn*(1-back))
  shieldHand[0]-=4*recoil
  let hand=add(p,[-6,-15])
  if(t>9.14&&t<10.76){
    for(let i=0;i<3;i++){
      const target=land(n,i)
      const reach=ease(starts[i]-.16,starts[i],t)-ease(starts[i]+.12,starts[i]+.31,t)
      hand=point(hand,polar(target,-12-6*ease(starts[i],starts[i]+.16,t),line(drawHand,target)),reach)
    }
  }else if(!face)hand=add(p,[6,-12])
  else hand[1]-=7*pulse(.2,.48,1.,t)
  const stride=round(8*(50*walk+14*turn+43*back)/38)
  exercise(s,n,11,step?stride:f,p,{near:hand,far:shieldHand,step,lean:step?1:2-4*recoil,dip:recoil,nod:recoil,left:face},()=>{
    shield(s,shieldHand,n)
  })
}

function practice(s,n,f,t){
  bow(s,rack,add(rack,[4,0]),0)
  const approach=ease(8.52,9.12,t),recover=ease(17.94,18.73,t)
  const ready=ease(9.76,10.54,t)-ease(16.81,17.37,t)
  const lunge=blows.reduce((a,v)=>a+pulse(v-.41,v,v+.72,t),0)
  const wind=blows.reduce((a,v)=>a+pulse(v-1.09,v-.35,v,t),0)
  const advance=blows.reduce((a,v)=>a+pulse(v-.32,v,v+.46,t),0)
  const p=point(point(archer,[21,5],approach),archer,recover)
  p[0]+=2*wind-5*lunge;p[1]+=lunge
  const step=approach>0&&approach<1||lunge>0&&lunge<1||recover>0&&recover<1
  const strike=blows.findIndex(v=>Math.abs(t-v)<.78)
  const impact=add(boss,[0,[-5,4,0][strike]??0])
  const hand=point(point(swords,add(p,[-7,-18]),ready),add(p,[-2,-25]),wind)
  const near=point(hand,add(p,[-5,-15]),advance)
  const contact=line(near,impact)
  const angle=mix(-Math.PI/2-.62*ready+1.62*wind,contact,advance)
  const end=point(polar(near,15,angle),impact,advance)
  const carrying=t>=9.27&&t<=17.55
  const offer=point(add(p,[7,-13]),near,ease(8.95,9.27,t)-ease(17.55,17.84,t))
  const other=point(add(p,[-6,-13]),add(near,[2,1]),ready)
  const left=t>10.07&&t<16.99||t>17.91
  const salute=pulse(18.37,18.73,19.15,t)
  offer[1]-=9*salute
  if(!carrying)sword(s,swords,-Math.PI/2,add(swords,[0,-15]))
  if(f>=leaving)return
  const stride=round((19*approach+19*recover+5*lunge)*8/38)
  exercise(s,n,18,step?stride:f,p,{near:offer,far:other,left,step,
    lean:1+3*lunge-2*wind,nod:lunge,dip:2*lunge,grips:carrying?1:0},()=>{
    if(carrying)sword(s,near,angle,end)
  })
}

sheet('drilling',count,(s,n,f,phase)=>{
  const t=phase*seconds
  yard(s)
  if(!f){
    bow(s,rack,add(rack,[4,0]),0)
    sword(s,swords,-Math.PI/2,add(swords,[0,-15]))
    return
  }
  standard(s,n,f,t)
  if(t<11||t>17.5)master(s,n,f,t)
  target(s,n,t)
  if(t<8.5){
    sword(s,swords,-Math.PI/2,add(swords,[0,-15]))
    aimBow(s,n,f,t)
  }else practice(s,n,f,t)
  if(t>=11&&t<=17.5)master(s,n,f,t)
})

const vectors=rows=>'['+rows.map(p=>'Vector2('+p.join(',')+')').join(',')+']'
const contacts=[...shots.map(t=>[index(t),'bow']),...hits.map(t=>[index(t),'straw']),...blows.map(t=>[index(t),'shield'])]
contacts.sort((a,b)=>a[0]-b[0])
const sounds=contacts.map(([frame,id])=>'["'+id+'",'+((frame-1)/(count-2)).toFixed(8)+']')
appendFileSync('game/art/drilling_atlas.gd',[
  '', 'const LEAVING := '+leaving,
  'const LINE := Vector2(0,'+pivot+')',
  'const RELEASE := Vector2('+drawHand.join(',')+')',
  'const IMPACT := Vector2('+boss.join(',')+')',
  'const RINGS := '+vectors([0,1,2].map(i=>land(0,i).map((v,d)=>v-aim[0][d]+(d?pivot:0)))),
  'const CUES := ['+sounds.join(',')+']',''
].join('\n'))
