import {woods,plank,post,brace,pin} from './timber-frame.mjs'
import {tint} from './pixels.mjs'

// The sawyers' trestles, log and frame saw, on the fine grid (two pixels to a
// world unit). Depth runs from the upper left to the lower right.
const {round,sin,PI}=Math
const metal=[0x302929,0x62584f,0x938e7d,0xcac7ad]
const slope=x=>-.06*x
const noise=(a,b=0)=>{const n=sin(a*127.1+b*311.7)*43758.5453;return n-Math.floor(n)}
const DUST=[0xa9713a,0xc98f4c,0xe0b06a,0xf3d394,0xffe9b8]

const SEATS=[-22,21]
// A leg as thick as an arm, lit from the left.
function leg(s,p,x,y,u,v){
  for(let i=-2;i<=3;i++)s.line(x+i,y,u+i,v,[p[0],p[4],p[3],p[2],p[1],p[0]][i+2])
}
function bearer(s,p,x,y,from,to){
  for(let i=from;i<=to;i++)for(let d=0;d<9;d++)s.dot(x+i,y+round(i/2)+d,[p[0],p[4],p[3],p[3],p[2],p[2],p[1],p[1],p[0]][d])
}
export function trestles(s,n,part){
  // Two feet of a trestle stand behind, two before the log that lies between.
  if(part==='back'){
    s.stand(-1,5,13)
    for(const seat of SEATS){s.stand(seat-6,2,4);s.stand(seat+6,7,5)}
  }
  s.fine(()=>{
    const p=woods(n)
    for(const seat of SEATS){
      const x=2*seat,y=round(2*(-19.5+slope(seat)))
      if(part==='back'){
        s.poly([[x-26,8],[x-6,-2],[x+30,8],[x+10,19]],0x251810,0x251810,82)
        leg(s,p,x-8,y-1,x-17,3);leg(s,p,x-6,y-1,x+3,0)
        for(let i=-4;i<4;i++)s.line(x-13,-13+i,x+1,-14+i,[p[0],p[4],p[3],p[2],p[2],p[1],p[1],p[0]][i+4])
        bearer(s,p,x,y,-13,14)
      }else{
        leg(s,p,x+8,y+11,x,15);leg(s,p,x+11,y+11,x+21,13)
        for(let i=-4;i<4;i++)s.line(x+3,2+i,x+18,1+i,[p[0],p[4],p[3],p[2],p[2],p[1],p[1],p[0]][i+4])
        bearer(s,p,x,y,5,14)
        pin(s,x+10,y+12);pin(s,x+5,3);pin(s,x+16,2)
      }
    }
  })
}

// Two steps by the left trestle: nobody jumps onto a log.
export function steps(s,n){
  s.stand(-42,5,11)
  s.fine(()=>{
    const p=woods(n)
    s.poly([[-108,11],[-96,4],[-60,4],[-66,14]],0x251810,0x251810,82)
    for(const [x,h,w] of [[-88,34,17],[-104,17,17]]){
      post(s,p,x,9,h-3,5);post(s,p,x+w-5,9,h-3,5)
      plank(s,p,x-1,9-h,x+w,9-h,5,7)
    }
  })
}

// Chips and dust under the bench. `share` is how much of this log's dust has
// fallen, from the end of the log to the place of the cut.
export function heap(s,share,from,to){
  s.fine(()=>{
    for(let i=0;i<150;i++){
      const u=noise(i,1)*2-1,x=round(u*56+4*sin(i)),y=round(9+(noise(i,2)-.5)*(17-9*Math.abs(u))-.06*x)
      s.line(x,y,x+i%3,y,DUST[i%5],i%4?150:215)
    }
    for(let x=2*round(from)-7;x<=2*to+9;x++){
      const end=Math.min(1,(x-2*from+7)/12,(2*to+9-x)/12)
      const h=round((5+2.6*noise(Math.floor(x/3),5)+1.2*noise(x,6))*share*Math.max(0,end))
      for(let j=0;j<h;j++){
        const y=round(11-.06*x)-j
        s.dot(x,y,DUST[Math.min(4,Math.max(0,round(j*4/Math.max(1,h-1)-noise(x,j)*1.3)))])
      }
    }
  })
}

// Dust runs out under the log while the teeth bite and falls faster and
// faster. Each grain keeps its own way, so nothing flickers in place.
export function dust(s,f,x,bite){
  s.fine(()=>{
    const top=-37,floor=round(10-.12*x)
    for(let i=0;i<110;i++){
      const age=((f*.1+noise(i,3))%1+1)%1*.62
      const born=f-age*10
      // Grains start only on the way down, which takes five pictures of twelve.
      const u=((born-68)%12+12)%12
      if(u>6||born<69)continue
      const y=round(top+10*age+150*age*age)
      if(y>=floor)continue
      const px=round(2*x+(noise(i,4)-.5)*5+(noise(i,7)-.62)*22*age)
      const c=DUST[1+Math.floor(noise(i,8)*4)]
      s.dot(px,y,c)
      if(i%2===0)s.dot(px,y-1,tint(c,-14),200)
      if(i%5===0)s.dot(px+1,y,c,220)
    }
    // A light haze where it lands, and a few flecks thrown up by the teeth.
    for(let i=0;i<9;i++){
      const a=((f*.07+i/9)%1+1)%1
      s.dot(round(2*x+(noise(i,9)-.5)*26*(.4+a)),round(floor-1-7*a*noise(i,10)),DUST[3],round(120*(1-a)))
    }
    if(bite>.15&&bite<.95)for(let i=0;i<4;i++)
      s.dot(round(2*x+2+noise(f,i)*6),round(-60-4*noise(i,f)),DUST[4],210)
  })
}

const BARK=[0x2b1a18,0x4a2d22,0x7d5235,0xa67748,0xb98a56,0xa87a4b,0x93663d,0x835735,0x74492e,0x693f2a,0x5f3826,0x553122,0x4b2b20,0x43261d,0x3b211b,0x33201b,0x2b1a18]
export function log(s,x,y,length){
  s.fine(()=>{
    const start=2*x,finish=2*(x+length)
    for(let u=start;u<=finish;u++)for(let j=0;j<BARK.length;j++){
      // Long furrows that wander a little, a few knots, no wavy stripes.
      const lane=j+round(1.2*sin(u*.05+j)),run=Math.floor((u+13*lane)/(9+lane%4*3))
      const furrow=noise(run,lane)<.23?-26:noise(run,lane+40)>.82?15:0
      const v=2*y+j-9+round(slope(u/2)*2)
      s.dot(u,v,j&&j<BARK.length-1?tint(BARK[j],furrow+round(5*noise(u,j))-3):BARK[j])
    }
    for(const [kx,kj] of [[start+34,8],[start+79,5]]){
      const v=2*y+kj-9+round(slope(kx/2)*2)
      s.ellipse(kx,v,3,2,0x4a2d22);s.dot(kx,v,0xb98a56)
    }
    grain(s,start,2*y-1+round(slope(x)*2))
  })
}

function grain(s,x,y){
  for(const [r,c] of [[8,0x2b1a18],[7,0x7d5235],[6,0xe6bd7e],[5,0xd2a062],[4,0xecc88a],[3,0xcf9b5c],[2,0xe6bd7e],[1,0xa87042]])
    s.ellipse(x,y,round(r*.62),r,c)
  s.line(x,y-5,x+1,y-2,0xb07a45)
}

// The open cut along the top of the log, with fresh wood on both sides.
export function kerf(s,x,y,end){
  s.fine(()=>{
    for(let u=2*x;u<=2*end;u++){
      const v=2*y-8+round(slope(u/2)*2)
      s.dot(u,v,0xf3d394);s.dot(u,v+1,0x2b1a18);s.dot(u,v+2,u%5?0xe0b06a:0xc98f4c)
    }
  })
}

// The halves lie apart on the trestles, the sawn faces up.
export function halves(s,x,y,length,open){
  s.fine(()=>{
    const p=[0x4a2a1b,0x8a5a30,0xc08548,0xeabd74,0xffe3a4]
    const board=(dx,dy)=>{
      const a=2*x+dx,b=a+2*length
      const at=u=>2*y+dy+round(slope(u/2)*2)
      for(let u=a;u<=b;u++){
        for(let j=0;j<6;j++)s.dot(u,at(u)+j-6,j===0?p[0]:j===1?p[4]:tint(p[3],noise(Math.floor((u+j*31)/11),j)<.3?-20:round(6*noise(u,j))))
        for(let j=0;j<4;j++)s.dot(u,at(u)+j,j===3?p[0]:tint(BARK[4+3*j],-6))
      }
      for(let j=-6;j<4;j++){s.dot(a,at(a)+j,p[0]);s.dot(b,at(b)+j,p[0])}
      for(let j=-4;j<2;j++)s.dot(a+1,at(a)+j,p[2])
    }
    const d=round(6*open)
    board(-d,-1-round(3*open))
    board(d,3+round(3*open))
  })
}

// The saw stands across the log: one stile behind it, one in front, the blade
// in the middle, held by a bar above and one below. x,y is the upper bar.
export function saw(s,n,x,y,part){
  s.fine(()=>{
    const p=woods(n),u=2*x,v=2*y,h=72
    const stile=(dx,dy)=>{
      const a=u+dx,b=v+dy
      s.rect(a-2,b,4,h,p[0]);s.rect(a-1,b+1,2,h-2,p[2]);s.line(a-1,b+1,a-1,b+h-3,p[4])
    }
    const bar=dy=>{
      for(let d=0;d<5;d++)s.line(u-13,v+dy-6+d,u+13,v+dy+6+d,[p[0],p[4],p[3],p[2],p[0]][d])
      pin(s,u,v+dy+2)
    }
    const blade=(from,to)=>{
      s.rect(u-3,v+from,6,to-from,metal[0]);s.rect(u-2,v+from,4,to-from,metal[2])
      s.line(u+1,v+from,u+1,v+to-1,metal[1]);s.line(u-1,v+from,u-1,v+to-1,metal[3])
      for(let d=from+2;d<to-1;d+=4){s.dot(u-4,v+d,metal[3]);s.dot(u-4,v+d+1,metal[0])}
    }
    if(part==='back'||part==='all'){stile(-11,-4);blade(4,h)}
    if(part==='front'||part==='all'){
      if(part==='front')blade(4,-57-v)
      stile(11,7);bar(0)
    }
    if(part==='foot'||part==='all')bar(h)
  })
}
