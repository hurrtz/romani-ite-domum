// The six plot markers: a flag for a road end, four little buildings for
// the sizes of a plot and a mine for a point on the mountain. Each is modelled from boxes, roofs, drums and
// domes on the building grid, lit from the upper left and outlined
// afterwards, so the texels match those of the town at its regular zoom.
import {writeFileSync} from 'node:fs'
import {Sheet} from './pixels.mjs'

const INK=0x2f2130
const hash=(a,b,c=0)=>{
  let n=Math.imul(a*374761393+b*668265263+c*2147483647|0,1274126177)
  n^=n>>>15
  return ((Math.imul(n,2246822519)>>>0)%10007)/10007
}
const mix=(a,b,t)=>{
  const ch=s=>Math.round(((a>>s)&255)*(1-t)+((b>>s)&255)*t)
  return (ch(16)<<16)|(ch(8)<<8)|ch(0)
}
// Daylight comes from the upper left of the picture, a little in front.
const SUN=[-.56,.42,.72]
const lit=([x,y,z])=>x*SUN[0]+y*SUN[1]+z*SUN[2]
// Four tones per material, from shade to full light.
const tone=(ramp,light)=>ramp[light<-.1?0:light<.3?1:light<.62?2:3]

class Model{
  constructor(){this.cells=new Map()}
  // Nearest surface wins. A point nearer the viewer has a larger i+j+z.
  put(i,j,z,color,bias=0){
    const x=Math.round(i-j),y=Math.round((i+j)/2-z),key=x+','+y,depth=i+j+z+bias
    const old=this.cells.get(key)
    if(!old||depth>=old.depth)this.cells.set(key,{x,y,color,depth})
  }
  // A flat patch spanned by two edges from one corner. The paint
  // receives its place on both edges and the light on the patch.
  patch(corner,a,b,paint,bias=0){
    const normal=[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]]
    const size=Math.hypot(...normal)
    let light=lit(normal.map(n=>n/size))
    if(normal[0]+normal[1]+normal[2]<0)light=-light
    const la=Math.hypot(...a),lb=Math.hypot(...b)
    for(let s=0;s<=la;s+=.25)for(let t=0;t<=lb;t+=.25){
      const color=paint(s,t,light,la,lb)
      if(color===null)continue
      this.put(corner[0]+a[0]*s/la+b[0]*t/lb,corner[1]+a[1]*s/la+b[1]*t/lb,corner[2]+a[2]*s/la+b[2]*t/lb,color,bias)
    }
  }
  box([i0,j0,z0],[i1,j1,z1],walls,top=walls){
    this.patch([i0,j1,z0],[i1-i0,0,0],[0,0,z1-z0],walls)
    this.patch([i1,j0,z0],[0,j1-j0,0],[0,0,z1-z0],walls)
    this.patch([i0,j0,z1],[i1-i0,0,0],[0,j1-j0,0],top)
  }
  // A pitched roof with its ridge along i, overhanging by `eave`.
  gable([i0,j0,z],[i1,j1],rise,eave,roof,wall){
    const mid=(j0+j1)/2,half=(j1-j0)/2+eave,lift=rise*half/((j1-j0)/2)
    this.patch([i0-eave,mid,z+rise],[i1-i0+2*eave,0,0],[0,half,-lift],roof)
    this.patch([i0-eave,mid,z+rise],[i1-i0+2*eave,0,0],[0,-half,-lift],roof)
    for(let j=j0;j<=j1;j+=.25)for(let h=0;h<=rise*(1-Math.abs(j-mid)/((j1-j0)/2));h+=.25)
      this.put(i1,j,z+h,wall(j-j0,h,lit([1,0,0])))
  }
  // A four-sided spire.
  spire([i,j,z],half,rise,roof){
    const tip=[i,j,z+rise]
    for(const [a,b] of [[[-1,1],[1,1]],[[1,1],[1,-1]],[[-1,-1],[-1,1]],[[1,-1],[-1,-1]]]){
      const p=[i+a[0]*half,j+a[1]*half,z],q=[i+b[0]*half,j+b[1]*half,z]
      const edge=[q[0]-p[0],q[1]-p[1],0],up=[tip[0]-p[0],tip[1]-p[1],rise]
      const normal=[edge[1]*up[2]-edge[2]*up[1],edge[2]*up[0]-edge[0]*up[2],edge[0]*up[1]-edge[1]*up[0]]
      const size=Math.hypot(...normal)
      let light=lit(normal.map(n=>n/size))
      if(normal[0]+normal[1]+normal[2]<0)continue
      for(let s=0;s<=1;s+=.02)for(let t=0;t<=1-s+.001;t+=.02)
        this.put(p[0]+edge[0]*s+up[0]*t,p[1]+edge[1]*s+up[1]*t,z+rise*t,roof(s,t,light))
    }
  }
  dome([i,j,z],radius,paint,squash=1){
    for(let a=0;a<Math.PI*2;a+=.03)for(let b=0;b<=Math.PI/2;b+=.03){
      const n=[Math.cos(a)*Math.cos(b),Math.sin(a)*Math.cos(b),Math.sin(b)]
      this.put(i+n[0]*radius,j+n[1]*radius,z+n[2]*radius*squash,paint(a,b,lit(n)))
    }
  }
  drum([i,j,z],radius,height,paint){
    for(let a=0;a<Math.PI*2;a+=.03)for(let h=0;h<=height;h+=.25)
      this.put(i+Math.cos(a)*radius,j+Math.sin(a)*radius,z+h,paint(a,h,lit([Math.cos(a),Math.sin(a),0])))
  }
  contour(){
    const rim=[]
    const has=(x,y)=>this.cells.has(x+','+y)
    for(const cell of this.cells.values()){
      const {x,y}=cell
      if(!has(x-1,y)||!has(x+1,y)||!has(x,y-1)||!has(x,y+1))rim.push(cell)
      else for(const [dx,dy] of [[1,0],[0,1]]){
        // A step back in depth reads as an edge inside the outline.
        const other=this.cells.get((x+dx)+','+(y+dy))
        if(other&&cell.depth-other.depth>5.5)other.color=mix(other.color,INK,.55)
        else if(other&&other.depth-cell.depth>5.5)cell.color=mix(cell.color,INK,.55)
      }
    }
    for(const cell of rim)cell.color=INK
    // A second line outside keeps the marker legible over a busy town.
    for(const {x,y} of rim)for(const [dx,dy] of [[1,0],[-1,0],[0,1],[0,-1]])
      if(!has(x+dx,y+dy))this.cells.set((x+dx)+','+(y+dy),{x:x+dx,y:y+dy,color:INK,depth:-1e9})
  }
  print(s,ox,oy){
    for(const {x,y,color} of this.cells.values())s.dot(x+ox,y+oy,color)
  }
}

const STONE=[0x8a7f7a,0xb3a698,0xd9ccb4,0xf3ead2]
const PLASTER=[0xa88f74,0xcdb48f,0xead6ab,0xfff2cf]
const TIMBER=[0x4f2f26,0x70432c,0x935e36,0xb9824a]
const GREEN=[0x2f5a45,0x3f7a52,0x5a9a5c,0x86bd6a]
const GOLD=[0x8a5a20,0xc2852a,0xeab13c,0xffd96a]
const PURPLE=[0x3f2c6e,0x5a3f9c,0x7b5cc4,0xa98ae6]
const RED=[0x7a2430,0xb23a30,0xdd5a36,0xf68a52]
const GLASS=[0x243a52,0x35607c,0x6fa3b5,0xc9ecec]

// Courses of shingles: one dark line under each course, a bright ridge.
const shingles=ramp=>(s,t,light)=>{
  if(t<.9)return tone(ramp,light+.45)
  const course=(t+1.1)%3
  return tone(ramp,course>2.2?light-.42:course<.8?light+.22:light)
}
const plain=ramp=>(s,t,light)=>tone(ramp,light)
// Walls: a stone footing and plaster above. A window is a dark frame,
// two panes of glass and a pale sill. A door is planked under a lintel.
const wall=(ramp,openings=[])=>(s,t,light)=>{
  for(const [from,to,low,high,kind] of openings){
    if(s<from||s>=to||t<low||t>=high)continue
    if(kind==='slit')return INK
    if(kind==='door'){
      if(high-t<1.1)return tone(STONE,light+.3)
      if(s-from<1||to-s<1)return tone(TIMBER,light-.4)
      return tone(TIMBER,light+(Math.floor((s-from)/1.5)%2?.3:.02))
    }
    if(t-low<1)return tone(STONE,light+.45)
    if(s-from<1||to-s<1||high-t<1)return tone(TIMBER,light-.35)
    if(Math.abs(s-(from+to)/2)<.5)return tone(TIMBER,light-.1)
    return tone(GLASS,light+(high-t<2.2?.7:.25))
  }
  if(t<2)return tone(STONE,light-.3)
  if(t<2.6)return tone(ramp,light-.3)
  return tone(ramp,light)
}

function hut(m){
  m.box([-10,-8,0],[10,8,11],wall(PLASTER,[[2,7,4.4,9.6,'window'],[9,14,0,8.4,'door']]))
  m.patch([-10,8,0],[20,0,0],[0,0,11],wall(PLASTER,[[3,8,4.4,9.6,'window'],[12,17,4.4,9.6,'window']]),.01)
  m.gable([-10,-8,11],[10,8],8,1.7,shingles(GREEN),wall(PLASTER,[[5.5,10.5,.8,5,'window']]))
  m.box([-6,-5.5,16.5],[-2.8,-2.3,24],plain(STONE))
  m.patch([-6.4,-5.9,24],[4,0,0],[0,4,0],plain(TIMBER),.3)
}
function house(m){
  // Two projecting gables and an open inner corner. The two roof slopes
  // have different normals so the wings stay distinct on the small cards.
  const roof=shingles(GOLD)
  const plaster=wall(PLASTER,[[4,9,0,9,'door']])
  const windows=wall(PLASTER,[[3,8,4,10,'window'],[14,19,4,10,'window']])
  m.box([-12,-12,0],[12,0,13],plaster)
  m.patch([-12,0,0],[24,0,0],[0,0,13],windows,.1)
  m.gable([-12,-12,13],[12,0],8,1.3,roof,wall(PLASTER,[[5,7,2,5,'slit']]))
  m.box([-12,-6,0],[0,12,13],wall(PLASTER,[[4,8,3,10,'window']]))
  m.patch([0,-6,0],[0,18,0],[0,0,13],wall(PLASTER,[[9,14,4,10,'window']]),.1)
  for(const sign of [-1,1])
    m.patch([-6,-6,21],[0,19.3,0],[7.3*sign,0,-9.73],roof)
  m.patch([-12,12,13],[12,0,0],[0,0,8],(s,t,light)=>{
    if(t>8-4*Math.abs(s-6)/3)return null
    return t>2&&t<5&&Math.abs(s-6)<1?INK:tone(PLASTER,light)
  })
}
function keep(m){
  const courses=(s,t,light)=>tone(STONE,light+(Math.floor(t)%4===3?-.3:0))
  m.box([-12,-8,0],[12,8,13],(s,t,light)=>courses(s,t,light),plain(STONE))
  m.patch([12,-8,0],[0,16,0],[0,0,13],wall(STONE,[[5.5,10.5,0,9,'door']]),.01)
  m.patch([-12,8,0],[24,0,0],[0,0,13],wall(STONE,[[7,8.2,5,10,'slit'],[11.4,12.6,5,10,'slit'],[15.8,17,5,10,'slit']]),.01)
  // Battlements along both visible walls.
  for(let k=-6;k<=6;k+=4){
    m.box([k-1,7,13],[k+1,8,15.6],plain(STONE))
    if(Math.abs(k)<4)m.box([11,k-1,13],[12,k+1,15.6],plain(STONE))
  }
  for(const [i,j] of [[-10,7],[10,-7],[10,7]]){
    m.box([i-3.6,j-3.6,0],[i+3.6,j+3.6,21],wall(STONE,[[3,4.2,12.5,17.5,'slit']]))
    m.patch([i-4.2,j+4.2,19.4],[8.4,0,0],[0,0,1.6],plain(STONE),.05)
    m.patch([i+4.2,j-4.2,19.4],[0,8.4,0],[0,0,1.6],plain(STONE),.05)
    m.spire([i,j,21],5,12.5,(s,t,light)=>tone(PURPLE,light+(t>.86?.3:Math.floor(t*10)%3===2?-.4:0)))
    for(let z=33;z<38.5;z+=.25)m.put(i,j,z,INK,2)
    for(let a=0;a<4.2;a+=.2)for(let b=0;b<2.6-a*.25;b+=.2)m.put(i+a*.75,j-a*.75,38.4-b-a*.15,tone(GOLD,.7-b*.22),2)
  }
}
function rotunda(m){
  m.box([-12,-12,0],[12,12,2.6],(s,t,light)=>tone(STONE,light-(t<1?.3:0)),plain(STONE))
  const colonnade=(s,t,light,la)=>{
    if(t>8.4)return tone(STONE,light+.25)
    if(t<1)return tone(STONE,light-.1)
    if(Math.abs(s-la/2)<2.4)return t>6.6?tone(STONE,light+.3):tone(TIMBER,light+(Math.abs(s-la/2)<.5?-.4:.15))
    const bay=(s+.4)%4
    return bay<1.9?tone(STONE,light+(bay<.9?.4:.05)):tone(PLASTER,light-.5)
  }
  m.box([-10,-10,2.6],[10,10,12.6],colonnade,plain(STONE))
  m.patch([-11,11,12],[22,0,0],[0,0,2],(s,t,light)=>tone(STONE,light+(t<.8?-.3:.2)),.02)
  m.patch([11,-11,12],[0,22,0],[0,0,2],(s,t,light)=>tone(STONE,light+(t<.8?-.3:.2)),.02)
  m.patch([-11,-11,14],[22,0,0],[0,22,0],plain(STONE))
  m.drum([0,0,14],8,4,(a,h,light)=>Math.floor(a*5.1)%2&&h>.9&&h<3.2?tone(GLASS,light+.5):tone(PLASTER,light+.1))
  m.dome([0,0,18],8.6,(a,b,light)=>tone(RED,light+(Math.abs((a*3.82)%1-.5)<.09&&b<1.3?-.45:0)+(b<.12?-.3:0)),1.12)
  m.drum([0,0,27.2],1.5,2.4,(a,h,light)=>tone(GOLD,light+.2))
  m.dome([0,0,29.6],1.8,(a,b,light)=>tone(GOLD,light+.3))
  for(let z=31.2;z<35;z+=.25)m.put(0,0,z,tone(GOLD,.9),2)
  for(const [i,j] of [[-10,10],[10,10],[10,-10]]){
    m.drum([i,j,14],1.8,3,(a,h,light)=>tone(STONE,light+.1))
    m.dome([i,j,17],2.3,(a,b,light)=>tone(RED,light+.1),1.25)
  }
}
function flag(m){
  // A turned post on a stone foot, a gilt knob and a swallow-tailed pennant.
  m.box([-3.2,-3.2,0],[3.2,3.2,2.2],plain(STONE))
  m.drum([0,0,2.2],2.1,1.6,(a,h,light)=>tone(STONE,light+.1))
  m.drum([0,0,3.8],1.15,31,(a,h,light)=>tone(TIMBER,light+.25+(Math.floor(h)%9===8?-.5:0)))
  m.dome([0,0,35.6],2,(a,b,light)=>tone(GOLD,light+.3),1.15)
  m.drum([0,0,34.4],1.6,1.2,(a,h,light)=>tone(GOLD,light))
  const ORANGE=[0xa8451c,0xd96a1e,0xf7922a,0xffc25a]
  for(let s=0;s<=17;s+=.2)for(let t=0;t<=10.5;t+=.2){
    const wave=Math.sin(s*.62)*1.25*(s/17),notch=s>11.5&&Math.abs(t-5.25)<(s-11.5)*.62
    if(notch)continue
    const light=.42+Math.cos(s*.62)*.34-(t>8.6?.3:0)+(t<1?.2:0)
    const band=Math.abs(t-5.25)<1.1&&s>2.2&&s<10.6
    m.put(.9+s*.8,-.9-s*.8,33.4-t+wave,band?tone(GOLD,light+.2):tone(ORANGE,light),3)
  }
}

// A crag cut from a few flat faces with a timbered adit in its front and
// a tub of ore on the rails before it.
const SLATE=[0x3d4152,0x5c6478,0x868fa0,0xb9c0c8]
const ORE=[0x8a4a1c,0xc97722,0xf5a92f,0xffe08a]
function mine(m){
  // Two peaks, each the lowest of its own sloping faces.
  const peak=(i,j,x,y,h,faces)=>Math.min(...faces.map(([a,b,c=0])=>h-c-Math.max(0,a*(i-x)+b*(j-y))))
  const rock=(i,j)=>Math.max(
    peak(i,j,-5,-6,37,[[2.5,.3],[.4,2.2],[1.5,1.5,1],[-3,0],[0,-3],[2.3,-.9]]),
    peak(i,j,5,-3,23,[[2.6,.2],[.2,1.7],[1.7,1.3,.5],[-2.4,.4],[.3,-2.6]]))
  for(let i=-13;i<=13;i+=.25)for(let j=-13;j<=13;j+=.25){
    const z=rock(i,j)
    if(z<=0)continue
    const a=(rock(i+.2,j)-z)*5,b=(rock(i,j+.2)-z)*5,size=Math.hypot(a,b,1)
    const light=lit([-a/size,-b/size,1/size])
    const crack=hash(Math.round((i-j)/3),Math.round(z/4.5),Math.round(light*4))
    const snow=z>22.5+3.4*hash(Math.round((i-j)/2.2),1,3)
    const color=snow?tone([0x9fb4cc,0xc9d8e4,0xeaf2f4,0xffffff],light+.25):tone(SLATE,light+(crack<.17?-.35:crack>.84?.28:0))
    // Steep faces need every height between two samples.
    for(let h=0;h<Math.min(z,Math.max(.25,Math.max(Math.abs(a),Math.abs(b))*.25));h+=.25)m.put(i,j,z-h,color)
  }
  // The adit stands proud of the left front so it is seen square on.
  m.box([-7,6,0],[8,12.5,14.5],(s,t,light)=>tone(TIMBER,light),plain(TIMBER))
  m.patch([-7,12.5,0],[15,0,0],[0,0,14.5],(s,t,light)=>{
    if(t>=11.2)return tone(TIMBER,light+(t>13.6?.4:Math.floor(s)%5===4?-.2:.15))
    if(s<3||s>=12)return tone(TIMBER,light+(s<1||s>=14?-.35:s<2||s>=12&&s<13?.35:0))
    return t<1?0x241a22:t>9.4?0x120d14:0x1b131b
  },.05)
  // A tub heaped with bright ore.
  m.box([-3,14,0],[5,19,1],plain(TIMBER))
  m.box([-2.6,14.4,1],[4.6,18.8,5.4],(s,t,light)=>tone(SLATE,light+(t>3.4?.35:-.05)))
  for(let a=0;a<Math.PI*2;a+=.05)for(let b=0;b<=Math.PI/2;b+=.05){
    const n=[Math.cos(a)*Math.cos(b),Math.sin(a)*Math.cos(b),Math.sin(b)]
    m.put(1+n[0]*3.7,16.6+n[1]*2.4,5.2+n[2]*3.4,tone(ORE,lit(n)+(hash(Math.round(a*3),Math.round(b*4))-.5)*.7),.1)
  }
}

const CELL=60
const s=new Sheet(CELL,CELL,6,1,[0,0])
const boxes=[]
for(const [n,build] of [flag,hut,house,keep,rotunda,mine].entries()){
  const m=new Model()
  build(m)
  m.contour()
  let low=-1e9,high=1e9,left=1e9,right=-1e9
  for(const {x,y} of m.cells.values()){
    low=Math.max(low,y);high=Math.min(high,y);left=Math.min(left,x);right=Math.max(right,x)
  }
  // Stand every marker on the same line in the middle of its cell.
  const ox=Math.floor((CELL-(right-left+1))/2)-left,oy=CELL-2-low
  s.frame(n)
  m.print(s,ox,oy)
  boxes.push([left+ox,high+oy,right-left+1,low-high+1])
}
s.save('sites')
writeFileSync('game/art/sites_atlas.gd','# Generated by artwork/plots.mjs\nextends RefCounted\n\n'+
  'const CELL := '+CELL+'\n# The painted part of each cell in texels.\nconst BOXES := ['+
  boxes.map(b=>'Rect2('+b.join(',')+')').join(',')+']\n')
