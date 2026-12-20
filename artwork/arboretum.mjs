import {palette, random, reseed, rnd} from './pixels.mjs'

// A plant has one permanent branching pattern. Lengths are in world units.
// Each node is [east, towards the viewer, height above soil].
const bark = {
  chestnut:'271e2c 42272d 653730 885035 b37142 d19855 ffca79',
  iron:'19232b 30252b 503237 794438 99563c be8053 e5ab65',
  pale:'2a2934 504345 80655a af9478 d4bb92 ebd8a4 fff3ca',
  silver:'222632 4c4445 62565a 9b917f d0cbb3 f6eacf fffbe1',
  sand:'2a2029 48292b 633936 8b5341 af7751 dba363 ffe598',
  russet:'2a212c 532632 813135 9f4935 c6773e e99953 ffd784'
}
const verdant = '132d34 174234 245733 336b30 49852b 6ca02f 8fba30 b9d341 dff05c fbf085'
const olive = '202d32 273d2f 354e2e 466527 637e2b 839830 a5ac32 c5c439 e2d44b f8ea79'
const forest = '102736 153739 18483e 1b5b40 286d41 398548 54994a 76ad52 a5cc62 d6de72'
const needle = '122334 153038 1c4240 1b534b 216555 2d7d60 469167 66a571 8dbc75 bcda85'
const flame = '311f2b 532632 812d2d a33928 c74a21 e06321 f37d26 f9992e ffbc44 ffe66a'
const gold = '2e292c 543629 754523 975321 b77122 d89123 f1ac25 f7c63e ffde50 fff078'
const yellow = '222b2e 2e472b 39582b 526f2d 698e34 8ca632 a7bf37 cdda44 e8e664 fcf98b'
const sage = '142d32 1b423c 285943 346e45 47844b 61984f 7baa51 9cbe65 c9d989 e7ee99'
const pink = '482339 733346 9d4655 b2596a d47882 f49499 ffb7af ffc9bb ffe2d7 fff7e9'

// Species, form, trunk height, maximum radius, butt radius, lean, bark, leaves.
export const trees = [
  ['Ash','round',78,36,4,-3,'chestnut',verdant],
  ['Oak','tower',71,39,6,2,'iron',olive],
  ['Copper beech','round',72,34,4,-4,'chestnut',flame],
  ['Fir','fir',106,24,3.8,1,'russet',forest],
  ['Spruce','spruce',117,23,3.7,-1,'iron',needle],
  ['Silver birch','spire',78,24,3,-7,'silver',yellow],
  ['Larch','larch',98,23,3.4,1,'chestnut',yellow],
  ['Rowan','spire',70,24,3,7,'pale',sage],
  ['Mountain pine','pine',83,31,4.4,-5,'russet',needle],
  ['Umbrella thorn','flat',63,46,4.3,9,'iron',olive],
  ['Date palm','palm',75,38,3.8,-8,'sand',verdant],
  ['Baobab','giant',76,40,11.4,2,'pale',yellow],
  ['Flame tree','flat',64,40,4,-5,'iron',flame],
  ['Weeping willow','willow',77,39,5.3,-4,'iron',verdant],
  ['Alder','tower',77,34,5.1,2,'chestnut',sage],
  ['Water cypress','spire',91,26,4.8,1,'russet',forest],
  ['Flowering cherry','round',62,32,3.6,4,'iron',pink],
  ['Wind pine','pine',68,35,4.5,17,'russet',forest],
  ['Stone pine','flat',78,37,4.5,-4,'russet',forest],
  ['Cork oak','tower',67,35,5.2,-4,'iron',sage]
].map(([name,form,h,w,r,lean,wood,leaf],id)=>({
  name,form,h,w,r,lean,id,bark:palette(bark[wood]),leaf:palette(leaf),
  needle:['fir','spruce','larch','pine'].includes(form)
}))

export const forms=6
// The same species growing on a different exposed slope takes another
// shape. Vary limb positions and proportions independently of its age.
export const plants=[...trees,...trees.map(t=>{
  const delta=t.id%4
  const pine=t.needle && t.form!=='pine'
  const palm=t.form==='palm'
  return {...t,variant:1,lean:palm?13:(t.id===17?-12:-t.lean+(pine?1.8:3.6)),
    h:t.h*(pine?.914:palm?1.194:.86+.056*delta),
    w:t.w*(pine?1.11:palm?.94:1.074-.049*delta), r:t.r*(delta<2?1.051:.958)}
}),...Array.from({length:forms-2},(_,n)=>trees.map(t=>{
  const k=(n+t.id)%4
  const spread=[.92,1.05,1,1.03][k]
  return {...t,variant:n+2,lean:t.lean*(k%2?-.88:.76),r:t.r*spread,
    h:t.h*[.89,.94,1.017,.98][k],w:t.w*spread}
})).flat()]

const tau=Math.PI*2
const ratio=()=>random()*2-1
export const mix=(a,b,t)=>a.map((v,i)=>v+(b[i]-v)*t)
export const add=(a,x,y,z)=>[a[0]+x,a[1]+y,a[2]+z]
export const at=(a,theta,r,z)=>add(a,Math.cos(theta)*r,Math.sin(theta)*r,z)
export function axis(tree,z) {
  const t=z/tree.h
  const offset=(['palm','fir','larch','spruce'].includes(tree.form)?.55:1.75)*(tree.growth??1)
  const lean=tree.lean*(t*t) + offset*Math.sin(t*7.37)
  return [lean,1.52*Math.sin(5.9*t)*(tree.growth??1),z]
}
export const radius=(tree,t)=>tree.r*(tree.form==='palm'?1-.35*t:1-.79*t**(tree.form==='giant'?2.15:1.24))

function spray(tree,branches){
  const {h,w,form}=tree
  const tiers=form==='larch'?8:10
  for(let j=0;j<tiers;j++){
    const t=j/tiers
    const z=h*(.214+t*.83)
    const base=axis(tree,z)
    const steps=6+rnd(0,2)
    for(let i=0;i<steps;i++){
      const angle=(i/steps+.33*j+ratio()*.047)*tau
      const length=w*(1-.835*t)*(.95+ratio()*.14)
      const dh=(form==='fir'?-.36:form==='larch'?-.09:-.58)*length
      const end=at(base,angle,length,dh+ratio()*1.7)
      const mid=at(base,angle,length*.56,dh*.76-1.6)
      branches.push({type:'spray',z,base,mid,end,angle,length,t,seed:rnd(1,1e6)})
    }
  }
}

function palms(tree,branches){
  for(let i=0;i<22;i++){
    const z=tree.h-(i%3)*1.45
    const base=axis(tree,z)
    const angle=(i*.382+(tree.variant?.26:.04))*tau
    const row=i%4
    const length=tree.w*(.97-.145*row+ratio()*.1)
    const mid=at(base,angle,length*.48,17.2+row*3.0)
    const end=at(base,angle,length,-20+row*12+ratio()*5.0)
    branches.push({type:'frond',z,base,mid,end,angle,length,seed:rnd(1,1e6)})
  }
}

function crown(tree,branches){
  const {form,h,w}=tree
  const flat=form==='flat', pine=form==='pine', thick=form==='giant', narrow=form==='spire', weep=form==='willow'
  // Several whorls connect at different heights. The crown opens around
  // the centre, with a different lower outline for each species.
  const tiers=flat||thick?2:pine?4:narrow?5:3
  const start=flat?.355:thick?.52:weep?.32:pine?.38:narrow?.27:.22
  for(let j=0;j<tiers;j++){
    const t=j/tiers
    const steps=(flat||thick?8:pine?5:narrow?4:7)-Math.floor(t*2.7)
    for(let i=0;i<steps;i++){
      const a=i/steps*tau+2.01*j+ratio()*.27
      const z=h*(start+(.965-start)*t+.041*ratio())
      const base=axis(tree,z)
      const level=h*((flat?.87:thick?.89:weep?.69:pine?.54:narrow?.447:.584)+t*(flat||thick?.132:pine?.49:narrow?.636:.50))
      const reach=w*((flat?.81:thick?.77:pine?.74:.64)*(1-t*(pine?.59:.70))+.08*ratio())
      const shift=tree.id===17?(tree.variant?-5.1:5.8):0
      const end=add(at(axis(tree,level),a,reach,rnd(-4,3)),shift,0,0)
      const mid=add(mix(base,end,.45),ratio()*4,ratio()*2,pine?-4.5:ratio()*4)
      const fork=at(mix(mid,end,.66),a+1.17,w*.19,2+ratio()*8)
      const width=(flat?.3:thick?.262:pine?.244:.391)*w*(.97+ratio()*.24)
      const thickBase=(thick?3.7:narrow?1.54:pine?1.76:2.45)*(1-t*.58)
      branches.push({type:'bough',z,base,mid,end,fork,width,r:thickBase,t,seed:rnd(1,1e6)})
    }
  }
  const base=axis(tree,h*.89), end=axis(tree,h)
  branches.push({type:'crown',base,mid:base,end,width:w*(flat?.32:narrow?.30:.371),z:h,t:1,seed:2311})
}

export function pattern(tree){
  const branches=[]
  reseed(737291+tree.id*183+(tree.variant??0)*72341)
  if(['fir','spruce','larch'].includes(tree.form))spray(tree,branches)
  else if(tree.form==='palm')palms(tree,branches)
  else crown(tree,branches)
  return branches
}

// Each tier develops from the same whorls that make up the adult.
// Young plants put on height first. Older side shoots fill out later.
export const stages=[.32,.56,.81]
export function juvenile(adult,branches,stage){
  const g=stages[stage], spread=g*[.73,.85,.96][stage]
  const tree={...adult,growth:g,h:adult.h*g,w:adult.w*spread,lean:adult.lean*g,
    r:Math.max(.66,adult.r*g*[.48,.67,.85][stage])}
  const treeLimbs=[]
  for(const [i,b] of branches.entries()){
    if(b.type!=='crown' && (i*37+adult.id)%11>[3,6,9][stage])continue
    const resize=([x,y,z])=>{
      const [a,c]=axis(adult,z)
      return add(axis(tree,z*g),(x-a)*spread,(y-c)*spread,0)
    }
    const limb={...b,z:b.z*g,base:resize(b.base),mid:resize(b.mid),end:resize(b.end)}
    if(b.fork)limb.fork=resize(b.fork)
    if(b.width)limb.width=Math.max(2.4,b.width*spread)
    if(b.length)limb.length=b.length*spread
    if(b.r)limb.r=Math.max(.31,b.r*g*.76)
    treeLimbs.push(limb)
  }
  return [tree,treeLimbs]
}
