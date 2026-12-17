// Broken granite, with a bright upper lip, slab faces and darker seams.
// Sample the visible face at pixel centres so that a broken plane can
// cast its own narrow edge shadow across the one below it.
import {palette, random, rnd, pick, reseed} from './pixels.mjs'

const gneiss = [
  palette('242436 353446 464354 595768 73717b 938e8b b5b2a1 d2ceb4 eae1bd fdf2d2'),
  palette('202336 343347 434658 545a6a 71767a 8e9390 aab2a6 c5cab1 dfdfbf f7edc9'),
  palette('272439 3d3748 4f4959 665f67 82797c a1988e b8afa0 d6c5a5 e8d9b2 f7ecc6'),
]
const lichen = palette('343939 474d38 606436 7d833d 989d41 b7b74a d6cc62')
const stratum = n => Math.sin(n) + .42*Math.cos(n*2.7) + .21*Math.sin(n*6.31)
const clamp = (v,lo,hi) => Math.min(hi,Math.max(lo,v))

function block(s,x,y,rx,h,stone,moss,cut=0){
  const shift = rnd(0,599), angle = (random()-.5)*.37
  const side = random()*.44-.02
  const shear = rnd(-3,4)*2
  const ridge = rnd(4,9)*.01
  const cap = .23+.19*random()
  const bevel = .08+.24*random()
  const summit = rnd(0,4)
  const green = random()<moss
  const horizontal = .25+random()*.49
  const n = Math.round(2*h)
  const width = Math.round(2*rx)
  const stoneMask = []
  s.ellipse(x+2,y,rx+1,Math.max(1,Math.round(rx*.25)),0x252731,175)
  // Bounding profile cut from a larger, tilted slab. Recesses leave a
  // ragged skyline, not a row of near-identical triangles.
  for(let yy=-4;yy<=n+5;yy++){
    const row = new Map()
    const v=yy/n, shiftX=shear*(1-v)
    for(let i=-width-5; i<=width+5; i++){
      const u=(i-shiftX)/width
      const ra = stratum(v*7+shift)
      const shearY=angle*u+.025*stratum(shift*.6+u*5)
      const r = Math.abs(u)
      const b = v - shearY
      const top = .032*stratum(shift+u*8)+Math.max(0,r-.36)*(.26+bevel)+Math.max(0,-u-.63)*.23
      const left = -1+Math.max(0,.63-b)*.19+Math.max(0,.29-b)*.33+Math.max(0,v-.81)*.54+.045*ra
      const right = 1-Math.max(0,.47-b)*.36-.04*ra-Math.max(0,b-.78)*.19
      const foot = 1-.15*r*r+.035*stratum(u*4+shift*4)
      if (b<top || v>foot || u<left || u>right) continue
      const seam = .047*stratum(shift*.7+u*6)
      const horizon = cap+.092*u+Math.min(.08,Math.max(0,-u)*.26)+seam
      const face = u - side+ridge*stratum(v*8+shift)
      const channel = b-(horizontal+.048*stratum(u*4+shift)+.065*u)
      const depth = Math.sin(i*.66+shift+Math.floor(yy*.28))*.27+Math.cos(yy*1.72+i*.26)*.22
      let level = b<horizon ? 7.72-Math.max(0,u)*2.1+Math.min(0,u+.1)*.86 : (face<0 ? 5.38 : 3.26)
      if(u < left+.13 || u > right-.11) level -= 1.15
      if(b > horizon && face<-.4 && u>=left+.14) level += .65
      if(b >= horizon && face>0 && face<.15) level-=.82
      if(v>.69) level-=Math.min(2,(v-.69)*6)
      if(b>=horizon-.05 && b<horizon) level+=1.36
      if(b<horizon+(.78/n) && b>=horizon) level-=1
      level += depth+Math.sin(yy*.56+u*1.8)*.21
      if(channel<.013 && channel>-.063 && u<-.19+side) level-=1.5
      if(channel>=.013 && channel<.06 && u<-.11+side) level+=1.3
      if(b<horizon && (u<-.63 || u>.6))level-=.6
      if(moss && v>foot-.075) level-=.8
      const edge = Math.min((b-top)*n,(foot-v)*n,(u-left)*width,(right-u)*width)
      if(edge < .97 && !(b<top+.08 && u<-.2)) level=Math.min(level-.8,2.1)
      if(random()<.071) level+=pick([-1.2,-1,.87,1.15])
      const spot = (green && (v<top+.11 || (face>0 && b<horizon+.09)) &&
        stratum(u*6+shift)+Math.sin(yy*1.45+shift)*.62+random()*.6>1.08)
      const ramp = spot?lichen:stone
      const idx = clamp(Math.floor(level+summit*.09)-(spot?2:0),0,ramp.length-1)
      if(cut>0){
        // A newly split bench keeps the bottom of the original rock.
        const lip=cut+.067*r+.033*stratum(u*9+shift)+.06*u
        if(b<lip)continue
        if(b<lip+.105){
          const pale=clamp(Math.round(7.7+depth*1.6-u+.35*stratum(i+shift)),5,9)
          s.speck(x+i*.5,y+(yy-n)*.5,stone[pale])
          continue
        }
      }
      row.set(i,[ramp,idx])
      s.speck(x+i*.5,y+(yy-n)*.5,ramp[idx])
    }
    stoneMask[yy]=row
  }
  if(rx<=8)return
  // Draw a dry fissure following the grain, plus a lit edge facing the sun.
  let a=rnd(-Math.ceil(width*.6),Math.ceil(width*.52))
  const stop=rnd(Math.ceil(n*.34),Math.ceil(n*.78))
  for(let yy=0;yy<stop;yy++){
    if(random()<.43)a+=pick([-1,-1,0,1,1,2])
    if(yy===stop-1)a-=2
    for(const i of [a-1,a]){
      const cell=stoneMask[yy]?.get(i)
      if(!cell)continue
      const level=clamp(cell[1]+(i===a?-2.8:1.04),1,cell[0].length-1)
      s.speck(x+i*.5,y+(yy-n)*.5,cell[0][Math.floor(level)])
    }
  }
}

const shelves = [
  [[6,-6,16,34],[-12,-1,17,29],[21,1,13,22],[-25,3,11,16],[1,8,16,19],[27,8,8,9],[-14,10,7,9]],
  [[-12,-6,19,37],[7,-3,14,28],[24,4,10,14],[-25,5,12,22],[6,7,17,12],[-8,9,9,17],[19,12,8,7]],
  [[12,-7,14,45],[-2,-1,16,35],[21,2,14,27],[-23,3,16,17],[12,7,11,17],[28,8,9,8],[-14,10,12,12]],
  [[-3,-7,25,24],[-20,0,15,28],[18,1,17,28],[5,4,18,19],[-21,7,13,12],[23,9,11,11],[-3,11,10,8]],
  [[-7,-3,17,44],[-22,0,15,26],[8,1,17,33],[24,5,11,26],[-4,7,15,23],[-22,9,10,10],[13,13,8,12]],
  [[-18,-7,16,23],[-7,-1,16,32],[17,0,17,34],[-22,6,14,17],[25,8,11,13],[3,9,13,22],[-12,14,9,9]],
  [[9,-6,26,21],[-16,-3,18,36],[6,1,15,36],[25,2,11,24],[-19,7,15,22],[17,7,9,16],[0,10,10,12]],
  [[-12,-4,20,24],[11,-4,16,26],[26,1,11,17],[-23,5,15,17],[3,6,22,18],[19,10,8,8],[-18,11,12,8]]
]

// Work away the high shelves first. The last split comes out of a
// central block, so the hammer and sledge keep a point of contact.
// Consume the same noise for an absent slab to preserve the grain on
// every surviving face, the surrounding grass and the fallen pebbles.
const discarded={ellipse(){},speck(){}}
const cuts=[
  [0,1,3,2,5,6,4],[0,2,3,5,6,1,4],[0,3,2,5,6,4,1],[1,2,0,4,5,6,3],
  [0,1,3,2,5,6,4],[2,0,3,1,4,6,5],[1,0,3,4,5,6,2],[0,1,3,2,6,5,4],
]
export function outcrop(s,index,grass,stage=0) {
  reseed(915+index*1981)
  s.ellipse(6,0,42,16,0x293628,87-6*stage)
  s.ellipse(2,1,38,14,0x233434,136-12*stage)
  const stone=gneiss[[0,1,0,2,1,0,1,2][index]]
  for(let i=0;i<36;i++){
    const x=rnd(-39,38)
    const y=rnd(-11,11)
    s.ellipse(x,y,rnd(2,9),rnd(1,3),pick([0x303828,0x624a35,0x7d7939]),120)
  }
  grass(-28,0,14);grass(26,3,13)
  for(const [id,[x,y,rx,h]] of shelves[index].entries()){
    const split=Math.max(0,1-[55,47,37,29,23,17,11][stage]/h)
    block(cuts[index].indexOf(id)<stage?discarded:s,x,y,rx,h,stone,.68,split)
    if (random()<.81) grass(x+rnd(-rx,rx),y+1,rnd(3,8))
  }
  for(let i=0;i<29;i++){
    const d=random()*2.9+.08, r=rnd(29,43),x=Math.cos(d)*r,y=Math.sin(d)*r*.43
    const width=rnd(1,4)
    s.ellipse(x+.5,y+1,width,1,0x262935)
    s.ellipse(x,y,width,Math.min(3,width),stone[pick([2,3,4])])
    s.line(x-width+1,y-1,x,y-1,stone[pick([5,6,7])])
  }
  grass(-17,11,13,index%4===0)
  grass(rnd(2,10),14,9)
  grass(26,9,10,index%3===0)
}

export function pebbles(s){
  block(s,-6,0,9,12,gneiss[0],.95)
  block(s,7,3,6,9,gneiss[0],.6)
  block(s,-1,5,4,5,gneiss[0],.35)
}
