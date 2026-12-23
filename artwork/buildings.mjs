import {harbour,halls,outline} from './harbour.mjs'
import {Bodies} from './bodies.mjs'
import {Thumbnails,layout} from './thumbnails.mjs'
import {monuments,civicFrames} from './monuments.mjs'
import {frontier,frontierNames} from './frontier.mjs'
import {businesses,district} from './district.mjs'
import {village} from './village.mjs'
import {shore,windmills,ovens,boards} from './shoreline.mjs'
import {Ramparts} from './rampart.mjs'
import {aprons} from './aprons.mjs'
import {guilds} from './guilds.mjs'
import {metals,machines} from './metals.mjs'
import {quayside} from './market-quarter.mjs'
import {woodtrades,forges} from './woodtrades.mjs'
import {watch,targets,decks,castles} from './garrison.mjs'
import {villagePlots} from './street.mjs'
import {waterfront,beacons,sheaves,troughs} from './waterfront.mjs'
import {courtyard} from './courtyard.mjs'
import {bells} from './bells.mjs'
import {timber} from './bark.mjs'
import {fittings} from './piles.mjs'
import {washing} from './textiles.mjs'
import {Entrances} from './threshold.mjs'
import {Standards} from './standards.mjs'
import {Lamplight} from './lamplight.mjs'
import { Masonry } from './masonry.mjs'
import { rnd, pick, random, reseed, palette, tint } from './pixels.mjs'

import {model} from './hull.mjs'
import {facing,honeysuckle} from './facing.mjs'
import {ground,eaves} from './eaves.mjs'
import {chimneyPot} from './chimneys.mjs'
import {courses} from './roofing.mjs'
import {joinery} from './joinery.mjs'
import {architecture} from './architecture.mjs'
import {workshops} from './workshops.mjs'
import {writeFileSync,copyFileSync} from 'node:fs'
import {banks,kin} from './identity.mjs'

// One bank per community. A community draws its code-made parts in the
// look it wears (heritage) and its pictures as its own (s.culture).
let s, heritage
const layouts = banks.map(bank=>'houses'+bank)
const firstShop = 66
const firstArmoury = firstShop+businesses.length
const firstMonument = firstArmoury+frontierNames.length
// The coal, gold and granite mines and the harbour open a further row
// (2026-12-22).
const firstPit = firstMonument+2
const stride = firstPit+13
const columns = 13
if(stride%columns)throw Error('Incomplete row of houses')
const belfries=[]
const masks=[]
const exposedFlues=[]
const sockets = new Map()
const standards = new Standards()
const entrances = new Entrances(layouts.length*stride)
// Keep full-size landmarks and the swinging windmill inside one cell.
// The atlas only stores the covered pixels of each drawing.
// The Hall reaches farthest from the middle of its plot, up and to the side.
const width=272, height=284, pivot=[152,228]
const lamps = new Lamplight(2*layouts.length*stride,width,height,pivot)
const flames = new Map()
const heights = []
const bounds = []
function anchor(bank,x,y) {
  const idx = s.profile*stride+(s.y / s.h) * s.cols + s.x / s.w
  const list = bank.get(idx) ?? []
  list.push([Math.round(s.flip*x),Math.round(y)])
  bank.set(idx,list)
}
const ink = 0x392937, wood = 0x714039, sun = 0xebae63, light = 0xffdc86
const red = palette('682f38 933837 b64834 d45a34 ef7539 ff9c4c ffbe65')
const sea = palette('273046 24495d 276275 348098 4f9fa8 71bab6 9ed4c2')
const moss = palette('3d3437 49523c 5d6e41 7c8b43 99a443 bdc657 e9d87c')
const straw = palette('683f33 8f5432 ae6c31 d7943b ecae44 f6c95d ffe488')
const ashlar = palette('362739 644346 856859 a18b7e baa183 dbc196 f6dfa9')
const slate = palette('252638 313654 424963 535b75 747f96 889bae b9bfc2')
const tile = palette('523248 71364a 904057 ab4d59 c8625f e27f70 f69b7a')

function turf(r = 47) {
  s.ellipse(6, 8, r + 4, 19, 0x263933, 88)
  s.ellipse(4, 6, r, 19, 0x3e382d, 90)
  for (let i = 0; i < r * 2; i++) {
    const x = rnd(-r, r), y = rnd(-19, 22)
    if ((x*x)/(r*r) + y*y / 471 < 1)
      s.ellipse(x, y, rnd(1, 4), 1, pick([0x78623c, 0xaa8749, 0xbe9958, 0x99894a]), 195)
  }
}
function bush(x,y,w=6,flowers=false) {
  s.ellipse(x+1,y,w+1,2,0x293d32,135)
  for (let i = 0; i < w; i++) {
    const u = x + rnd(-w+2,w-2), v = y + rnd(-4,-2)
    s.ellipse(u,v,3,3,0x324432)
    s.ellipse(u,v-1,2,2,pick([0x457039,0x56823d,0x658237]))
    s.line(u-2,v-2,u,v-3,0xb1b935)
    if (flowers && random() < 0.6) s.dot(u,v-2,pick([0xffae4e,0xfffcab,0xe5643e]))
  }
}
function veneer(x,y,w,shade){
  // Scalloped shop awning in screen space, held up by a pair of stakes.
  for(let i=-w;i<=w;i++){
    const v=y-Math.round(i*.46)
    const color=Math.floor((i+w)/5)%2?shade[4]:0xffdf96
    s.line(x+i,v,x+i+5,v+6,color)
    s.line(x+i+5,v+7,x+i+5,v+8-Number((i+w)%5===0),tint(color,-42))
    s.dot(x+i,v-1,wood);s.dot(x+i+5,v+9,ink)
  }
  for (const i of [-w,w]){
    const v=y-Math.round(i*.46)
    s.line(x+i+5,v+7,x+i+5,v+24,ink)
    s.line(x+i+4,v+8,x+i+4,v+24,sun)
  }
}
function chimney(x,y,h) {
  h=Math.min(Math.round(h),Math.floor(y)+123)
  const v=y-h
  anchor(flames,x,v-3)
  exposedFlues.push([s.x/s.w+s.y/s.h*s.cols,Math.round(s.flip*x),Math.round(v)])
  chimneyPot(s,heritage,x,y,h)
}
// Isometric facade in local wall coordinates. The ridge runs along b.
function timberHouse({x=0,y=0,a=17,b=20,h=24,pitch=22,roof=red,mirror=false,
                stone=false,open=false,smoke=false,loft=false,door=true}) {
  s.flip = mirror ? -1 : 1
  const idx = s.x/s.w+s.y/s.h*s.cols
  const sod = [1,4,5,8,9,12,22,23,29,31,34,48,49,57,62].includes(idx)
  const grand = [0,11,33,35,36,37,39,59,60,61].includes(idx)
  roof = sod ? moss : (stone ? slate : ([0,11,16,24,27,34,35].includes(idx)?sea:roof))
  if(grand) pitch+=5
  const u = x*s.flip
  const at = (i,j,z) => [u+i-j,y+(i+j)/2-z]
  const line = (p,q,c) => s.line(...at(...p), ...at(...q),c)
  const poly = (ps,c,e=ink) => s.poly(ps.map(p=>at(...p)),c,e)
  const gable = (z,c) => poly([[-a,b,z],[a,b,z],[0,b,z+pitch]],c)
  ground(s,at,a,b,h)
  gable(h,mirror?0x623433:0xc07d44)
  for(let side of [1,0]) {
    const bright = mirror ? side : !side
    const len = side ? b : a
    const v = (t,z,out=0) => side ? [a+out,t,z] : [t,b+out,z]
    const beam = (p,r,q,k,c) => line(v(p,r),v(q,k),c)
    const block = (i,z,w,height,c,e=c) =>
      poly([v(i,z),v(i+w,z),v(i+w,z+height),v(i,z+height)],c,e)
    const stucco = bright ? 0xce8947 : 0x874732
    const timber = bright ? 0x935039 : 0x60333a
    block(-len,0,2*len,h,open?0x462e32:stucco,ink)
    const {entrance,pane,store,back}=joinery({s,at:(...p)=>at(...v(...p)),beam,block,bright,id:idx,nation:heritage,glow:(t,z)=>anchor(sockets,...at(...v(t,z)))})
    if(open)store(len,h,side)
    facing(s,{at:(...p)=>at(...v(...p)),len,height:h,bright,heritage,id:idx,skin:stucco,
      course:ashlar,stone,open})
    for (let z of [4, h-2, ...(loft?[h-18]:[])]) {
      block(-len,z,2*len,2,timber,ink)
      beam(-len,z+2,len,z+2,bright?sun:0xa46242)
    }
    for(let i of [-len+1, len-1, ...(side ? [0]:[])]) {
      block(i-1,2,2,h-2,timber,ink)
      beam(i-1,3,i-1,h-1,bright?0xb97047:0x86503d)
    }
    if (!stone) {
      for(let f of [-1,1]) {
        beam(f*(len-2),h-10,f*(len-9),h-3,ink)
        beam(f*(len-2),h-11,f*(len-9),h-4,timber)
      }
    }
    if (side && !open) {
      for(const mid of [-Math.round(b/2),Math.round(b/2)]){
        pane(mid,10,Math.min(5,Math.floor((b-6)/2)),13)
        if(loft)pane(mid,h-16,4,9)
      }
    }
    if (!side && !open && door) {
      entrance(len,h)
      honeysuckle(s,(...p)=>at(...v(...p)),len,h,idx,heritage)
      if(!back)for(let z=0;z<3;z++) {
        line([-10,b+5-2*z,z],[10,b+5-2*z,z],ink)
        line([-10,b+5-2*z,z+1],[10,b+5-2*z,z+1],0xcfad83)
      }
      if (loft) pane(0,h-13,5,8)
    }
    eaves({s,at:(i,z)=>at(...v(i,z)),beam,len,height:h,bright,side,heritage})
    if (!side) {
      beam(0,h,0,h+pitch,ink); beam(-1,h,-1,h+pitch-1,wood)
      for(let f of [-1,1]) beam(0,h+3,f*(a-2),h+9,wood)
      if (pitch>=16) pane(0,h+4,4,7,'lattice')
    }
  }
  // Courses of individually staggered, sunlit roof tiles.
  s.exposed=true
  const A=a+4, B=b+4, base=h-2
  poly([[0,-B,h+pitch],[0,B,h+pitch],[A,B,base],[A,-B,base]],roof[1])
  const profile=i=>h+pitch-i*(pitch+2)/A
  courses(s,{at,A,B,mirror,roof,id:idx,profile,style:sod?'sod':'shakes'})
  for (let z of [0,1,2]) {
    line([A,-B,base+z],[A,B,base+z],[ink,roof[1],roof[4]][z])
    line([0,-B,h+pitch+z],[0,B,h+pitch+z],[roof[1],roof[4],roof[6]][z])
  }
  s.exposed=false
  for(let dir of [-1,1]) for(let z=0;z<5;z++) {
    line([0,B,h+pitch+z-2],[dir*A,B,base+z-2],[ink,wood,0xb15635,roof[4],roof[6]][z])
  }
  if(sod) {
    for(let i=0;i<80;i++){
      const t=rnd(1,A-1), j=rnd(-B+2,B-2)
      const [x0,y0]=at(t,j,h+pitch-t*(pitch+2)/A)
      s.line(x0,y0,x0+rnd(-1,1),y0-rnd(1,3),pick([moss[3],moss[4],moss[5],moss[6]]))
    }
    for(let j=-B;j<B;j+=2){
      line([A,j,h-1],[A,j,h-rnd(2,5)],moss[rnd(2,4)])
    }
  }
  for(const d of [-1,1]){
    const [xp,yp]=at(0,B,h+pitch)
    const length=grand?10:6
    for(let t=-1;t<=2;t++){
      s.line(xp,yp+t,xp+d*length,yp-length+t,[ink,0xbe6e3a,sun,ink][t+1])
    }
    if(grand){
      s.line(xp+d*length,yp-length,xp+d*(length+3),yp-length+3,wood)
      s.dot(xp+d*length,yp-length-1,light)
    }
  }
  const [xp,yp]=at(0,B,h+pitch-4)
  s.ellipse(xp,yp,4,4,ink);s.ellipse(xp,yp,3,3,sea[3])
  s.ellipse(xp,yp,1,1,sun);s.dot(xp-1,yp-1,light)
  if(smoke){
    if(!idx)chimney(u-9,y-h-pitch+20,29)
    else chimney(u+b-4,y-b/2-h-pitch+15,29)
  }
  s.flip=1
}

function drawVillage(){
const {fence,barrel,logs}=fittings(s)
const {house,pagoda,trim} = architecture({
  s,heritage,timberHouse,chimney,window:(x,y)=>anchor(sockets,x,y),
  ink,wood,sun,light
})
const pennant = (x,y)=>standards.mark(s,x,y)
reseed(27)
harbour(s,heritage,turf,(x,y)=>anchor(sockets,x,y),(x,y)=>anchor(flames,x,y),pennant)
if(!s.rear)masks.push(outline(s))
// Keep neighbouring roofs on their original garden seeds.
reseed([1638592745,819907278,1808260760,2007086239,3742150827,3705493005,3575046327,4100952079][heritage+(s.rear?4:0)])
s.frame(14); turf(42)
for(let x of [-18,18]) for(let y of [-18,18]) {
  s.rect(x-y,(x+y)/2-34,4,35,ink);s.rect(x-y+1,(x+y)/2-33,2,33,sun)
}
for(let k of [-22,-6,0]) {
  fence(-36,k,5);fence(0,18+k,5,-1)
}
logs(-22,11);barrel(19,14);pennant(0,-49)
s.frame(15)
s.pivot = [2*pivot[0],2*pivot[1]-80] // Rotating blades need the full radius below their anchor.
for(let step=0;step<4;step++) {
  const rot=(x,y)=>[[x,y],[-y,x],[-x,-y],[y,-x]][step]
  const trim=[0xbc4432,0x444290,0x238578,0xd63121][heritage]
  const line=(x,y,u,v,c)=>s.stroke(...rot(x,y),...rot(u,v),c)
  s.poly([rot(0,-10),rot(.5,-40),rot(9,-38),rot(6,-12)],0xf4ddae,ink)
  for(let z=12;z<=38;z+=.5){
    const w=4.2+z*.116
    const dye=z>=34&&z<36||z===32
    line(1,-z,w-1,-z,dye?trim:((2*z)%7===0?0xf9eccd:0xf1ce8a))
    line(w-1,-z,w,-z,0xb2754c)
  }
  for(let z=12;z<=39;z+=5)line(0,-z,4+z*.117,-z+1,0x945635)
  line(1,-14,8,-38,0xc28b5e)
  line(-1.5,0,-1.5,-42,ink)
  line(1.5,0,1.5,-42,ink)
  for(let i=-1;i<=1;i+=.5)line(i,0,i,-42,i<0?sun:wood)
  line(-1,-42,1,-42,ink)
  for(let z of [6,8,11,36,39])line(-1.5,-z,1.5,-z,ink)
}
s.ellipse(0,0,6,6,ink);s.ellipse(0,-.5,5,5,0x8c4031)
s.ellipse(-.5,-1,4,4,sun);s.ellipse(0,-.5,3,3,0x674038)
s.ellipse(0,0,2,2,ink);s.ellipse(-.5,-.5,1,1,0xadada1);s.speck(-1,-1,light)

s.pivot = pivot.map(n=>n*2)
// Matching static previews for the crossing panel.
for(let stage=1;stage<=3;stage++){
  s.frame(16+stage)
  model(s,heritage,stage+4)
}
workshops({s,turf,bush,barrel,fence,logs,flag:pennant,chimney,house,pagoda,trim,
  red,sea,slate,moss,straw,tile,ink,wood,sun,light,
  smoke:(x,y)=>anchor(flames,x,y),window:(x,y)=>anchor(sockets,x,y),heritage})
courtyard(s,65,heritage,turf,(x,y)=>anchor(sockets,x,y),(x,y)=>anchor(flames,x,y))
district(s,firstShop,heritage,turf,(x,y)=>anchor(sockets,x,y),(x,y)=>anchor(flames,x,y))
village(s,heritage,turf,(x,y)=>anchor(sockets,x,y),(x,y)=>anchor(flames,x,y),pennant)
shore(s,heritage,turf,(x,y)=>anchor(sockets,x,y),(x,y)=>anchor(flames,x,y),pennant)
waterfront(s,heritage,turf,(x,y)=>anchor(sockets,x,y),(x,y)=>anchor(flames,x,y),pennant)
watch(s,heritage,turf,(x,y)=>anchor(sockets,x,y),(x,y)=>anchor(flames,x,y),pennant)
guilds(s,heritage,turf,(x,y)=>anchor(sockets,x,y),(x,y)=>anchor(flames,x,y),pennant)
woodtrades(s,heritage,turf,(x,y)=>anchor(sockets,x,y),(x,y)=>anchor(flames,x,y),pennant)
frontier(s,firstArmoury,heritage,turf,(x,y)=>anchor(sockets,x,y),(x,y)=>anchor(flames,x,y),pennant)
monuments(s,firstMonument,heritage,turf,(x,y)=>anchor(sockets,x,y),(x,y)=>anchor(flames,x,y),pennant)
metals(s,firstPit,heritage,turf,(x,y)=>anchor(sockets,x,y),(x,y)=>anchor(flames,x,y),pennant)
quayside(s,firstPit+3,heritage,turf,(x,y)=>anchor(sockets,x,y),(x,y)=>anchor(flames,x,y),pennant)
}
const ramparts=new Ramparts()
const bodies=new Bodies()
// The salting house and the cooperage are gone (2026-12-22). The catapult
// has the first of their places. The other stays empty so that no building
// after it changes its number.
const retired=[51,...Array.from({length:stride-firstPit-4},(_,i)=>firstPit+4+i)]
for(let profile=0;profile<layouts.length*2;profile++){
  const culture=profile%layouts.length
  heritage=kin(culture)
  const thumbnails=profile<layouts.length?new Thumbnails(stride):null
  // The smoke point of each masonry flue needs to clear the final roof.
  exposedFlues.length=0
  s = new Masonry(width,height,columns,stride/columns,pivot)
  s.entrances=entrances
  s.profile=profile
  s.culture=culture
  s.rear=profile>=layouts.length
  drawVillage()
  if(!s.bell)throw new Error('Hall needs a bell')
  if(!s.rear)belfries.push('Vector2('+s.bell.join(', ')+')')
  for(const [id,x,y] of exposedFlues){
    const col = id%columns*s.w+s.pivot[0]+2*x, row = Math.floor(id/columns)*s.h+s.pivot[1]+2*y-2
    if(s.data.readUIntBE(row*s.stride+col*4+1,3)!==ink)
      throw new Error('Buried chimney in '+layouts[culture]+' frame '+id+' at '+x+', '+y)
  }
  standards.collect(s,culture,stride)
  entrances.collect(s,culture,stride)
  // The enlarged elevations keep snow anchored to the original roof grid.
  s.winter('house',2,null,[160,256])
  if(!s.rear)ramparts.collect(s,culture,stride,castles)
  s.save(layouts[culture]+(s.rear?'_rear':''),{retired:[...retired,...retired.map(id=>id+stride)]})
  // Highest painted row of each elevation. Construction uses the same
  // roofline as the finished building, including high flags and turrets.
  const row = []
  for(let id=0;id<stride;id++){
    s.frame(id)
    // The empty plot, the sails and the ship on the slip stand on no walls.
    bodies.collect(s,id>=14&&id<20&&id!==16||retired.includes(id))
    let top = s.pivot[1]
    for(let y=0;y<top;y++) for(let x=0;x<s.w;x++){
      if(s.data[(s.y+y)*s.stride+(s.x+x)*4+4] > 80) { top=y;break }
    }
    row.push(pivot[1]-Math.floor(top/2))
    let left = s.w, right = 0, bottom = 0, edge = s.h
    for(let y=0;y<s.h;y++) for(let x=0;x<s.w;x++){
      if(!s.data[(s.y+y)*s.stride+(s.x+x)*4+4]) continue
      left = Math.min(left,x)
      edge = Math.min(edge,y)
      right = Math.max(right,x+1)
      bottom = Math.max(bottom,y+1)
    }
    const rect = [left/2-pivot[0],edge/2-pivot[1]+(id===15?40:0),(right-left)/2,(bottom-edge)/2]
    if(retired.includes(id)){
      bounds.push('\tRect2(),')
      continue
    }
    if(rect[2]<=0 || rect[3]<=0) throw new Error('Empty elevation in frame '+id)
    bounds.push('\tRect2('+rect.join(', ')+'),')
    thumbnails?.collect(s,id,left,edge,right,bottom)
  }
  heights.push(row)
  thumbnails?.save('thumbs'+banks[culture])
  for(let id=0;id<stride;id++){
    const site=profile*stride+id
    const points=lamps.collect(s,site,id,sockets.get(site)??[])
    if(points.length)sockets.set(site,points)
    else sockets.delete(site)
  }
}
function locations(name,bank) {
  const lines=Array.from(bank.entries()).map(([idx,points])=>{
    const params=points.map(([x,y])=>'Vector2('+x+', '+y+')')
    return '\t'+idx+': ['+params.join(', ')+'],'
  })
  return 'const '+name+' := {\n'+lines.join('\n')+'\n}\n'
}
washing()
timber()
bells()
writeFileSync('game/art/sockets.gd',
  '# Generated by artwork/buildings.mjs. Offsets relative to the sprite pivot.\nextends RefCounted\n\nconst COLUMNS := '+columns+'\nconst STRIDE := '+stride+'\nconst DISTRICT := '+JSON.stringify(businesses)+'\nconst FRONTIER := '+JSON.stringify(frontierNames)+'\nconst CIVIC := '+JSON.stringify(civicFrames)+'\n\n'+
  ramparts.save()+aprons()+machines+
  'const TARGETS := '+targets+'\nconst DECKS := '+decks+'\n'+
  'const VILLAGE := '+JSON.stringify([...villagePlots])+'\n'+
  'const BEACONS := '+beacons+'\nconst SHEAVES := '+sheaves+'\nconst TROUGHS := '+troughs+'\n'+
  'const BAKING := '+boards+'\n'+
  'const FORGES := '+forges+'\n'+
  'const OVENS := '+ovens+'\n'+
  'const WINDMILLS := '+windmills+'\n'+
  'const HALLS := '+JSON.stringify(masks)+'\n\n'+
  'const BELLS := ['+belfries.join(', ')+']\nconst BELL_SCALE := ['+halls.map(h=>h.bell[2]).join(', ')+']\n\n'+entrances.save()+'\n'+standards.save()+'\n'+lamps.save()+'\n'+locations('WINDOWS',sockets)+'\n'+locations('FLUES',flames)+'\nconst HEIGHTS := [\n'+
  heights.map(row=>'\t['+row.join(', ')+'],').join('\n')+'\n]\n\n'+
  'const BOUNDS := [\n'+bounds.join('\n')+'\n]\n')
writeFileSync('game/art/bodies.gd',bodies.save())
writeFileSync('game/art/thumbs.gd',layout)
copyFileSync(new URL('./monuments/ruins.png',import.meta.url),'game/art/ruins.png')
