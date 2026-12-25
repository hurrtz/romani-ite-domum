// What the soldiers of each people hold, and how it lies about once it has slipped out of their hands: a board and a
// blade on any slant, in the pixels of the pictures they are held in (duel.mjs). Places are those of falling.mjs.
import {ink,wood,shine,steel,silver,round} from './yard.mjs'
import {reed} from './archery.mjs'
import {add,sub,mul,unit} from './carriers/ink.mjs'

// What each shore fights with. The shield turns its face to the opponent
// and is seen from the side, so it is always narrower than it is tall.
export const kits=[
  {blade:15,kind:'scutum',field:[0x7f2233,0xb53432,0xde5134],boss:[0xac5225,0xffc857]},
  {blade:14,kind:'hide',field:[0xb98a5c,0xe8cd98,0xfff0c8],boss:[0x33347f,0x4b54bb]},
  {blade:16,kind:'round',field:[0x174e55,0x227c81,0x59bd9f],boss:[0x617192,0xeafbe6]},
  {blade:17,kind:'square',field:[0x832137,0xd02e25,0xf15929],boss:[0x7b3a1e,0xffd766]},
  {blade:19,kind:'long',field:[0x1f4a35,0x3f8a4d,0x86bd5a],boss:[0x86372a,0xeeb563]}
]
export const outline={
  scutum:[5,12,(u,v)=>Math.abs(v)<=1&&Math.abs(u)<=1],
  hide:[6,13,(u,v)=>u*u+Math.abs(v)**2.6<=1],
  round:[6,9,(u,v)=>u*u+v*v<=1],
  square:[5,11,(u,v)=>Math.abs(v)<=1&&Math.abs(u)<=1-.45*Math.max(0,Math.abs(v)-.6)],
  long:[5,13,(u,v)=>u*u+Math.abs(v)**3.4<=1]
}
// Emblems in fine pixels from the boss, mirrored to all four quarters.
export const emblem={
  scutum:(i,j)=>i<=1&&j>7&&j<17||j>=12&&j<=13&&i<7||i+j>18&&i+j<21&&i<7&&j<15,
  hide:(i,j)=>i<=1||j%7<2&&i<8,
  square:(i,j)=>(i===6||j===15)&&i<=6&&j<=15||i<=1&&j>15,
  round:()=>false,
  long:(i,j)=>i<=1||Math.abs(Math.hypot(i,j-13)-4)<.8
}

const TALL=Math.sqrt(.75)
// The camera looks down by thirty degrees. → [right, down, towards the viewer]
export const seen=([x,h,d])=>[x,.5*d-TALL*h,.5*h+TALL*d]
const cross=([x,y,z],[u,v,w])=>[y*w-z*v,z*u-x*w,x*v-y*u]

// How broad each board really is. Held out to the opponent it shows only the part of this in its outline.
const broad={scutum:8,hide:8,round:9,square:8,long:8.5}
// A shield with its middle at c: u points to its right edge and v to its lower one.
// aged: weathered, for boards that have lain in the grass. sunk: nothing is drawn below the ground. gap: where
// a piece has broken out.
export function board(s,n,c,u,v,more={}){
  const {map,boss,at,open}=planks(n,c,u,v,more)
  const has=(x,y)=>map.has(spot(x,y))
  s.fine(()=>{
    for(const [x,y,,colour] of map.values())
      s.dot(x,y,has(x-1,y)&&has(x+1,y)&&has(x,y-1)&&has(x,y+1)?colour:ink)
    const [x,y]=at.map(round)
    s.ellipse(x,y,4,open?4:5,ink);s.ellipse(x,y,3,open?3:4,boss[0]);s.ellipse(x+1,y-1,2,2,boss[1])
    if(!more.aged)s.dot(x+1,y-2,shine)
  })
}
const spot=(x,y)=>(y+512)*1024+x+512
// Every pixel of a board with its depth, and where its boss sits.
export function planks(n,c,u,v,{aged=0,sunk=false,gap=-1}={}){
  const {kind,field,boss}=kits[n],[w,h,inside]=outline[kind],W=2*w,H=2*h,R=2*broad[kind]
  u=unit(u);v=unit(sub(v,mul(u,u[0]*v[0]+u[1]*v[1]+u[2]*v[2])))
  const out=mul(cross(u,v),1),front=seen(out)[2]<0?mul(out,-1):out
  const curve=kind==='scutum'?a=>4.6*(1-a*a):kind==='round'?(a,b)=>1.5*(1-a*a-b*b):()=>0
  const map=new Map(),flat=q=>Math.max(.45,Math.hypot(...seen(q).slice(0,2)))
  const ku=2.1/flat(u)/R,kv=2.1/flat(v)/H
  const put=(p,colour)=>{
    if(sunk&&p[1]<0)return
    const x=round(p[0]),y=round(.5*p[2]-TALL*p[1]),z=.5*p[1]+TALL*p[2],name=spot(x,y),old=map.get(name)
    if(!old)map.set(name,[x,y,z,colour])
    else if(z>old[2]){old[2]=z;old[3]=colour}
  }
  for(let b=-1;b<=1;b+=.35/H)for(let a=-1;a<=1;a+=.35/R){
    if(!inside(a,b)||gap>=0&&broken(a,b,gap))continue
    const p=add(c,add(mul(u,a*R),add(mul(v,b*H),mul(front,curve(a,b)))))
    // The edge of the wood, seen from the side.
    for(const deep of [1,2])put(sub(p,mul(front,deep)),field[0])
    const i=round(a*W),j=round(b*H),rim=!inside(a+Math.sign(a||1)*ku,b)||!inside(a,b+Math.sign(b||1)*kv)
    const turn=(a+1)/2-.12*b*(kind==='scutum'||kind==='square'?0:1),tone=turn<.3?0:turn<.68?1:2
    const split=kind==='round'&&(a>0)===(b>0)
    let colour=rim?(turn<.5?boss[0]:boss[1]):emblem[kind](Math.abs(i),Math.abs(j))?(turn<.4?boss[0]:boss[1]):
      split?[0xb9a68c,0xe6dabb,0xfff6da][tone]:field[tone]
    if(aged)colour=worn(colour,aged,Math.floor(a*R/3)*7+Math.floor(b*H/2)*13)
    put(p,colour)
  }
  return {map,at:seen(add(c,mul(front,curve(0,0)+1.5))),open:Math.abs(front[1])>.8,boss:aged?boss.map(b=>worn(b,aged*.6,3)):boss}
}
// A bite out of the edge and a split along the grain.
const broken=(a,b,n)=>{
  const [x,y,r]=[[.95,-.7,.5],[-.9,.75,.55],[.8,.95,.6]][n],jag=.06*Math.sin(a*9+b*14)
  return Math.hypot(a-x,(b-y)*1.3)<r+jag||Math.abs(a-[-.45,.4,-.2][n]-.03*Math.sin(b*17))<.045&&b*[1,-1,1][n]>-.1
}
// Rain and sun take the colour out of paint, unevenly.
const part=(c,n)=>c>>n&255
export function worn(c,by,spot=0){
  const grey=(part(c,16)*.4+part(c,8)*.45+part(c,0)*.15),k=by*((Math.imul(spot+7,48271)>>>4)%5<2?1:.7)
  const to=[grey*.86+14,grey*.78+10,grey*.62+6]
  return [16,8,0].reduce((sum,n,i)=>sum+(round(part(c,n)*(1-k)+to[i]*k)<<n),0)
}

// A sword from the grip p along the way d; e lies across it, in the plane of the blade.
export function brand(s,n,p,d,e,{aged=0,broken=false}={}){
  const {blade:length,boss}=kits[n],curve=n===1?.16:n===3?.07:0
  d=unit(d);e=unit(e)
  const at=(a,h=0)=>{
    const t=-curve*(a/length)**2,x=a*Math.cos(t)-h*Math.sin(t),y=a*Math.sin(t)+h*Math.cos(t)
    return seen(add(p,add(mul(d,2*x),mul(e,2*y)))).slice(0,2).map(round)
  }
  const line=(a,b,c)=>s.line(...at(...a),...at(...b),c),old=c=>aged?worn(c,aged,2):c
  s.fine(()=>{
    const wide=n===0?1.9:1.6,tip=broken?length*.62:length
    s.poly([at(2,-wide),at(tip-(broken?1:3),-wide),at(tip,broken?-wide*.5:0),at(tip-(broken?0:3),wide),at(2,wide)],old(silver),ink)
    line([3,-.5],[tip-2,-.4],old(shine))
    line([3,.6],[tip-3,.6],old(steel))
    for(const a of [1,1.5,2])line([a,-3.4],[a,3.4],a===1.5?old(boss[1]):ink)
    for(const k of [-1,-.5,0,.5,1])line([-3.5,k],[1,k],Math.abs(k)===1?ink:old(k<0?reed:wood))
    s.ellipse(...at(-4),2,2,ink);s.ellipse(...at(-4),1,1,old(boss[1]))
  })
}
