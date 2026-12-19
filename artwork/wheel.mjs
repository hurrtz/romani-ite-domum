import {appendFileSync} from 'node:fs'
import {Sheet,palette,tint} from './pixels.mjs'
import {pack} from './atlas.mjs'
import {mills} from './district.mjs'
import {picture} from './elevation.mjs'
import {cultures,look} from './identity.mjs'

const {cos,sin,round,PI}=Math
const count=32
const s=new Sheet(144,144,8,cultures*count/8,[72,72])
const colours=[
  '311d2c 4a2930 753830 9e5034 c77a42 e49952 f9c879 fff0ae',
  '402235 512939 874032 ae5938 d5834b ea9f55 f8c981 fff1bd',
  '2f1e2d 47303a 6b3430 8c4631 b35c36 d67d38 e9a558 ffdb8b',
  '2f1a2a 4f2a30 7a3a29 915132 c47131 e3953d f8bb5b fff7a0'
].map(palette)
const metal=[0xe8a965,0xf5c17a,0x679496,0xf5b548]

// Project a pair of fellies around each measured axle. The buckets are
// attached to both wheels. Sort their boards from back to front before
// drawing the nearer spokes, rim straps, pins and the axle cap.
function wheel(n,phase){
  const c=colours[n]
  const [,,width,height,slope,depth]=mills[n].axle
  const p=(a,r=1,z=0)=>[round(r*width*cos(a)+z*depth),round(r*(height*sin(a)+slope*cos(a))-z*depth*.35)]
  const ring=(r,z=0)=>Array.from({length:96},(_,i)=>p(i*PI/48,r,z))
  const band=(a,b,inner,outer,z=0)=>[p(a,inner,z),p(b,inner,z),p(b,outer,z),p(a,outer,z)]
  const panel=(a,r,z1,z2)=>[p(a-.12,r,z1),p(a-.12,r,z2),p(a+.12,r,z2),p(a+.12,r,z1)]
  const beam=(a,z,width)=>[p(a-.2,.12,z),p(a-width,.9,z),p(a+width,.9,z),p(a+.2,.12,z)]
  const light=a=>round(-7*cos(a)-22*sin(a))
  const boards=Array.from({length:16},(_,i)=>phase+i*PI/8)
  const spokes=boards.filter((_,i)=>!(i%2))

  s.poly(ring(1,1),c[1],c[0])
  for(const a of spokes){
    s.poly(beam(a,.95,.12),c[2],c[0])
    s.line(...p(a,.15,.95),...p(a,.88,.95),c[3])
  }
  s.poly(ring(.92,.44),c[0],c[1],175)
  for(const a of [...boards].sort((a,b)=>cos(a)-cos(b))){
    const tone=light(a)
    s.poly(panel(a,1,0,1),tint(c[2],tone),c[0])
    const edge=[p(a,.78),p(a,1.083),p(a,1.083,1),p(a,.78,1)]
    s.poly(edge,tint(c[3],tone),c[1])
    s.line(...p(a,1.055),...p(a,1.055,.94),tint(c[4],tone))
    s.line(...p(a,1.083),...p(a,1.083,.98),tint(c[5],tone))
    s.line(...p(a,.96,.78),...p(a,.96,.92),c[2])
  }
  // The barrel and the faces of the spokes stand proud of their shadows.
  for(const a of spokes){
    const tone=light(a)
    s.poly(beam(a,.24,.093),c[0])
    s.poly(beam(a,0,.09),tint(c[3],tone*.52),c[1])
    s.line(...p(a,.2),...p(a,.885),c[4])
    s.line(...p(a-.15,.24),...p(a-.048,.89),tint(c[5],tone))
    s.line(...p(a+.12,.25),...p(a+.074,.81),c[1])
    s.dot(...p(a,.71),c[6])
  }
  for(const a of boards){
    const tone=light(a)
    for(let i=0;i<5;i++){
      const lo=a+i*PI/40,hi=a+(i+1)*PI/40
      s.poly(band(lo,hi,.82,1.026),tint(c[3],tone))
      s.line(...p(lo,1.04),...p(hi,1.04),c[0])
      s.line(...p(lo,1.012),...p(hi,1.012),tint(c[6],tone*1.35))
      s.line(...p(lo,.88),...p(hi,.88),tint(c[4],tone))
      s.line(...p(lo,.82),...p(hi,.82),c[1])
    }
    s.line(...p(a,.81),...p(a,1.043),c[0])
    s.line(...p(a+.034,.86),...p(a+.034,1.01),c[5])
    const [u,v]=p(a+.15,.94)
    s.ellipse(u,v,1,1,c[1]);s.dot(u,v-1,c[6]);s.dot(u,v,c[4])
  }
  for(let i=0;i<=6;i++){
    s.poly(ring(.225,-i/10),i===6?metal[n]:c[3],i%3?c[3]:c[0])
    s.line(...p(4.5,.185,-i/10),...p(5.71,.19,-i/10),c[6])
  }
  s.poly(ring(.162,-.65),c[2],c[1])
  s.poly(ring(.11,-.72),metal[n],c[0])
  s.line(...p(4,.09,-.75),...p(5.4,.09,-.75),c[7])
  s.dot(...p(1,0,-.8),c[2])
}

// A community with a paper mill of its own but no measured wheel keeps
// its painted wheel still: its axle is null and its frames are its look's.
const centers=[]
for(let slot=0;slot<cultures;slot++){
  const n=look(slot),{axle,pivot}=mills[n]
  const own=slot!==n&&picture('district','papermill',slot,'_')!==picture('district','papermill',n,'_')
  centers.push(own?'null':'Vector2('+[(axle[0]-pivot[0])*.5,(axle[1]-pivot[1])*.5].join(',')+')')
  for(let f=0;f<count;f++){
    s.frame(slot*count+f)
    wheel(n,PI/4*f/count)
  }
}
pack(s,'waterwheel',2)
appendFileSync('game/art/waterwheel_atlas.gd','\nconst AXLES := ['+centers.join(',')+']\n')
