// The menu looks across a tidal sound at daybreak. The inner 720 × 450
// rectangle is always in view. Leave one clear pixel outside each layer.
import { Sheet, reseed, rnd, random, pick, palette } from './pixels.mjs'

export const W=1120,H=528,sunX=611,sunY=200,sea=248
export const clamp=x=>Math.min(1,Math.max(0,x))
export function mix(left,right,f){
  f=clamp(f)
  const c=n=>Math.round(((left>>n)&255)*(1-f)+((right>>n)&255)*f)
  return c(16)*65536+c(8)*256+c(0)
}
export class Panorama extends Sheet {
  constructor(){super(W+2,H+2,1,1,[1,1])}
  dot(x,y,c,a=255){
    if(x>=-.49&&x<W-.5&&y>=-.49&&y<H-.5) super.dot(x,y,c,a)
  }
  colour(x,y){
    return this.data.readUIntBE((Math.round(y)+1)*this.stride+(Math.round(x)+1)*4+1,3)
  }
}

function ramp(stops,y){
  let i=1
  while(i<stops.length-1 && y>stops[i][0])i++
  const [a,c]=stops[i-1],[b,d]=stops[i]
  return mix(c,d,(y-a)/(b-a))
}
function sky(s){
  const stops=[[0,0x243b69],[48,0x4e729e],[94,0x79aebe],[142,0xf6a57d],[186,0xffc674],[211,0xffde86],[sea,0xff9a70]]
  for(let y=0;y<sea;y++){
    const c=ramp(stops,Math.round(y/3)*3)
    for(let x=0;x<W;x++){
      const d=Math.hypot((x-sunX)*.62,y-sunY)
      const glow=Math.exp(-d*d/7500)
      const rim=clamp((Math.abs(x-sunX)-114)/345)*.37
      const mist=mix(c,0x676198,rim)
      const light=mix(mist,0xfff78f,Math.floor(glow*32)/32)
      s.dot(x,y,mix(light,0xfffbca,.64*Math.exp(-d*d/1500)))
    }
  }
  // High brushstrokes of warm colour cut through the cool air above the bay.
  for(let i=0;i<120;i++){
    const x=rnd(0,W),y=rnd(67,205)
    const w=rnd(14,86),h=rnd(2,5)
    let c=s.colour(x%W,y)
    for(let j=0;j<h;j++){
      const a=x+rnd(-14,14)
      s.line(a,y+j,a+w-rnd(0,20),y+j,mix(c,y<110?0xa9d1da:0xffdea1,.11))
    }
  }
  for(let i=0;i<79;i++){
    const x=rnd(8,W-8),y=rnd(4,86)
    s.dot(x,y,mix(s.colour(x,y),0xfffbc3,random()*.85))
  }
  function star(x,y){
    s.line(x-2,y,x+2,y,0xdedbc8)
    s.line(x,y-3,x,y+3,0xf0f0d7)
    s.dot(x,y,0xfffebf)
  }
  star(675,83);star(426,49);star(768,37)
  // Tiny steps on the halo and a warm lower limb of the disk.
  for(let y=-36;y<=36;y++)for(let x=-36;x<=36;x++){
    let d=Math.hypot(x,y)
    if(d>36)continue
    let c=y<7?0xffffef:y<15?0xfffddd:0xfff4b4
    s.dot(sunX+x,sunY+y,mix(s.colour(sunX+x,sunY+y),c,d<25?1:(36-d)*.035))
  }
}

function cloud(s,x,y,w,h,near=false){
  const heading=x<sunX?1:-1
  const p=near?palette('78688e 996f93 c57982 e48a82 fba172 ffc379 ffe0a2'):palette('bc889c d98791 f29580 fbb570 ffc17a fdd88f ffeeb3')
  const cover=(dx,dy,r,l)=>{
    const a=dx*heading+x,b=y+dy
    const radius=Math.max(2,Math.round(r)), ry=Math.max(2,Math.round(r*.66))
    s.ellipse(a+heading*2,b-2,radius,ry,p[l+2])
    s.ellipse(a,b,radius+1,ry,p[l])
    s.ellipse(a-heading*3,b+Math.round(.25*ry),radius-1,ry-1,p[Math.max(0,l-1)])
    for(let i=0;i<r;i++){
      const q=rnd(-6,13)*.11
      const u=Math.cos(q)*radius,v=Math.sin(q)*ry
      const k=rnd(1,4)
      s.ellipse(a+heading*u,b-v,k,Math.min(3,k),p[Math.min(6,l+1+rnd(0,1))])
    }
  }
  const ruffs=[]
  for(let i=-1;i<=1;i+=.066){
    const high=Math.pow(Math.max(0,1-Math.abs(i)),.7)
    const z=high*h*(.56+.95*random()+.21*Math.sin(i*9.41))+2
    ruffs.push([i*w,-z*.47,Math.min(.64*z+2,w*.24),Math.min(4,Math.round(1.7+i+random()))])
  }
  ruffs.sort((a,b)=>a[1]-b[1])
  for(const entry of ruffs)cover(...entry)
  for(let j=0;j<7;j++){
    const left=x-w+rnd(-17,10)+j*4
    s.line(left,y+j,x+w+rnd(-8,22)-j*5,y+j,p[j<4?1:j-2])
  }
  for(let i=0;i<w*.57;i++){
    const a=x+rnd(-w,w),b=y+rnd(-8,13),size=rnd(2,18)
    s.line(a,b,a+size,b,p[b>=y+6?rnd(3,5):rnd(1,2)])
  }
}
function ridge(s,points,c,face,wood,sharp=1){
  // Broken ridgelines and sunward rock faces in successively cooler values.
  const path=[]
  for(let i=1;i<points.length;i++){
    const [x0,y0]=points[i-1],[x1,y1]=points[i]
    for(let x=x0;x<=x1;x++){
      const base=y0+(y1-y0)*(x-x0)/(x1-x0)
      const z=3*Math.sin(x*.19)+1.4*Math.cos(x*.38)+Math.sin(x*.89)+rnd(-1,1)
      path[x]=Math.round(base+z*sharp)
      const mist=mix(c,0xfba475,.45*Math.exp(-Math.abs(x-sunX)/94))
      s.line(x,path[x],x,sea,mist)
    }
  }
  for(let x=2;x<W-2;x++){
    const dir=x<sunX?1:-1
    const depth=path[x+dir*2]-path[x-dir*2]
    const z=Math.min(sea-path[x],Math.round(depth*1.2)+rnd(-4,1))
    if((dir===1 ? x<sunX-57 : x>sunX+57)&&z>0&&path[x]<sea-3){
      const a=mix(face,0xffc17f,.53*Math.exp(-Math.abs(x-sunX)/80))
      s.line(x,path[x],x+dir*Math.round(z*.16),path[x]+z,a)
    }
    if(wood&&x%2===1&&path[x]<sea&&random()<.86){
      let h=rnd(1,3)
      const y=path[x]
      s.line(x,y-h,x,y+1,c)
      if(h>=4)s.line(x-1,y-1,x+1,y-1,c)
    }
  }
  for(let i=0;i<196;i++){
    const x=rnd(0,W-1),y=sea-rnd(1,12)
    if(y<path[x]+1)continue
    const width=rnd(4,43)
    let edge=x+1
    while(edge<x+width && path[edge]<y-1)edge++
    s.line(x,y,edge-1,y,mix(c,face,.2))
  }
}
function water(s){
  const stops=[[sea,0xffae6c],[258,0xef8d77],[283,0x876284],[326,0x36557b],[417,0x184056],[H,0x101e3a]]
  for(let y=sea;y<H;y++){
    const c=ramp(stops,y)
    const z=(y-sea)/(H-sea)
    for(let x=0;x<W;x++){
      const d=Math.abs(x-sunX)
      const shade=mix(c,0x165278,Math.min(.86,d*.0023))
      const trail=Math.exp(-Math.pow(d/(54+170*z),2))*.65*(1-z)
      s.dot(x,y,mix(shade,0xffb16b,Math.floor(trail*26)/26))
    }
  }
  // Long ripples in the foreground break into short horizontal sparks.
  for(let i=0;i<13500;i++){
    const y=sea+Math.floor(random()**1.42*(H-sea)),x=rnd(0,W-1)
    const z=(y-sea)/(H-sea),w=rnd(1,7+z*27)
    const d=Math.abs(x-sunX)
    const c=s.colour(x,y)
    const peak=pick([0xffae69,0xebab88,0xedd1ae,0xffe185])
    const land=mix(peak,0x8dd3ca,clamp((d-61)/176))
    const colour=random()<.6?mix(c,0x112847,random()*.36):mix(c,land,random()*.36)
    s.line(x,y,x+w,y,colour)
    if(random()<z*.3)s.line(x+3,y+1,x+w+4,y+1,colour)
  }
  for(let i=0;i<920;i++){
    const y=Math.floor(sea+random()**1.7*222)
    const z=(y-sea)/224
    const r=(random()-.5)*(45+148*z)
    const x=sunX+r*(.26+2.6*random()),w=rnd(1,7+z*18)
    const c=pick([0xffffc6,0xffeb9b,0xffc06d,0xff9559])
    const strength=clamp(1.37-.007*Math.abs(x-sunX)-z*.89)
    s.line(x-w,y,x+w,y,mix(s.colour(x,y),c,strength))
  }
}
export function backdrop(){
  reseed(813622)
  const s=new Panorama()
  sky(s)
  cloud(s,712,174,90,31)
  cloud(s,410,158,138,30)
  cloud(s,537,190,57,20)
  cloud(s,981,150,106,38)
  cloud(s,548,216,39,9)
  cloud(s,666,212,29,7)
  cloud(s,343,94,152,71,true)
  cloud(s,946,90,160,52,true)
  cloud(s,214,129,111,85,true)
  cloud(s,83,176,160,69,true)
  ridge(s,[[0,125],[310,131],[395,206],[433,163],[464,201],[506,183],[560,225],[597,235],[644,229],[675,207],[690,219],[726,180],[764,196],[804,148],[844,159],[878,114],[990,182],[W,127]],0xb66e81,0xf9b171,false)
  ridge(s,[[0,165],[367,205],[462,191],[509,225],[536,218],[608,256],[640,246],[718,214],[741,217],[774,194],[856,208],[916,157],[W,180]],0x895981,0xd8807c,true,.85)
  ridge(s,[[0,148],[400,185],[466,211],[511,221],[585,252],[648,255],[709,233],[768,239],[820,186],[880,192],[919,170],[W,191]],0x504973,0x9b627e,true,.6)
  // Light hangs in the valley beyond the mouth of the harbour.
  for(let y=sea-53;y<sea;y++)for(let x=0;x<W;x++){
    const f=clamp((y-(sea-53))/44)*Math.exp(-((x-sunX)**2)/4132)
    s.dot(x,y,mix(s.colour(x,y),0xffce73,.8*f*f))
  }
  water(s)
  return s
}
