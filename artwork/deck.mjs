import {worker,poses,complexion,grip} from './stage.mjs'
import {at as place,round,sin,cos,tau,point} from './yard.mjs'

const ink=0x291e32,tar=0x4c2632,shade=0x68302e,cedar=0x95422b
const oak=0xbe6031,sun=0xf2913c,gold=0xffce68,light=0xfff1ac
const rope=0xd79c59,canvas=0xffdf96
const pix=([x,y])=>[round(x*2),round(y*2)]
const down=([x,y],dy)=>[x,y+dy]

// Material coordinates follow the same projected deck as the planking.
function cord(s,a,b,c=rope){
  s.line(...pix(down(a,.5)),...pix(down(b,.5)),tar)
  s.line(...pix(a),...pix(b),c)
}

function coil(s,p){
  place(s,...p,()=>s.fine(()=>{
    s.ellipse(0,0,13,6,tar)
    for(let i=0;i<4;i++){
      const x=-i,y=-i+1
      s.ellipse(x,y,11-i,5,rope);s.ellipse(x,y,9-i,4,shade)
      s.line(x-6,y-4,x+2,y-5,light);s.line(x-9,y,x-5,y+3,gold)
    }
    s.ellipse(-3,-2,4,2,ink)
    s.line(-1,-6,9,-1,sun);s.line(9,-1,15,-3,gold)
  }))
}

function grating(s,at,size,h){
  const u=-.13*size,d=7
  const p=(a,b,z=0)=>at(u+a,b,h+z+1)
  s.fine(()=>{
    for(const [z,c] of [[0,ink],[1,cedar],[1.5,tar]]){
      s.poly([p(-d,-d,z),p(d,-d,z),p(d,d,z),p(-d,d,z)].map(pix),c)
    }
    for(let j=-d;j<=d;j+=2){
      s.line(...pix(p(-d,j,2)),...pix(p(d,j,2)),oak)
      s.line(...pix(p(j,-d,2)),...pix(p(j,d,2)),sun)
    }
    for(const i of [-d,d]){
      cord(s,p(-d,i,2),p(d,i,2),gold)
      cord(s,p(i,-d,2),p(i,d,2),i<0?light:oak)
    }
  })
}

function bundle(s,at){
  // Spare canvas lashed to the foredeck.
  const [x,y]=at
  place(s,x,y,()=>s.fine(()=>{
    for(let i=0;i<3;i++){
      const u=-9+i*7,v=-5-(i%2)*2
      s.rect(u-4,v-4,9,10,ink)
      s.ellipse(u,v-3,4,4,ink);s.ellipse(u,v-3,3,3,canvas)
      s.rect(u-3,v-3,7,8,canvas)
      s.line(u+3,v-4,u+3,v+4,oak)
      s.line(u-2,v-5,u-2,v+2,light)
      s.line(u-3,v+2,u+3,v,rope)
    }
    s.line(-14,-4,9,-7,tar);s.line(-14,-3,9,-6,oak)
    s.line(-6,-12,-6,0,shade);s.line(1,-11,1,1,shade)
    s.dot(-5,-5,gold)
  }))
}

export function fittings(s,at,size,h,large){
  grating(s,at,size,h)
  coil(s,at(-size*.32,7,h+2))
  if(large)bundle(s,at(size*.39,-5,h+2))
  // A pair of bollards stand proud of the foredeck.
  for(let i=0;i<2;i++){
    const [x,y]=at(size*.78,-3+i*5,h+8)
    s.rect(x-1,y-4,4,8,ink);s.rect(x,y-3,2,6,oak)
    s.line(x,y-3,x,y+1,sun);s.line(x-1,y-4,x+1,y-4,gold)
  }
}

export function sailor(s,culture,id,at,sheer,size,u,v,frame,rigger,twoMasts=false){
  const p=at(u,v,sheer(u)+1)
  const [x,y]=[round(p[0]),round(p[1])+1]
  const beat=frame*tau/8
  const sway=round(sin(beat)),pull=round(2.4*sin(beat))
  if(!rigger){
    // A hand over the eyes and a second one on the rail.
    const look=id===3
    const action=look?{near:[4,-31+sway],far:[7,-14],lean:1,dip:0,nod:sway,raised:true}:null
    place(s,x,y,()=>worker(s,culture,id,0,poses.idle,frame,false,action))
    return
  }
  const left=u>0
  const dir=left?-1:1
  const near=[6-pull,-17-pull],far=[9,-23-pull]
  const loc=([a,b])=>[x+a*dir,y+b]
  const high=at((twoMasts?.12:.19)*size,0,sheer(u)+size*1.25)
  const end=at(.06*size,6,sheer(u)+3)
  s.fine(()=>cord(s,high,loc(far),gold))
  place(s,x,y,()=>worker(s,culture,id,Number(left),poses.stir,frame,false,{
    near,far,lean:2-sway,dip:1-sway,nod:sway,raised:true
  }))
  const low=loc(near),bight=point(low,end,.65)
  bight[1]+=3+sway
  s.fine(()=>{
    cord(s,loc(far),low,light)
    cord(s,low,bight,gold);cord(s,bight,end,gold)
  })
  const skin=complexion(culture,id)
  grip(s,low,skin)
  grip(s,loc(far),skin,false)
}

// A raised gunwale, scarf joints and the worn strip at the waterline.
// Each strip is laid along the hull curve and remains coherent on both headings.
export function boards(s,plank,edge,size,h,rail,small,bare){
  const steps=h+rail
  s.fine(()=>{
    const paint=(a,b,c)=>s.line(...pix(a),...pix(b),c)
    for(let i=1;i<=h-3;i+=4){
      const cut=i/steps
      for(let j=-size+2;j<size-2;j++){
        const a=plank(j,cut),b=plank(j+1,cut)
        paint(a,b,i===1?0x562b35:shade)
        if((j+7*i+size)%18<8)
          paint(down(a,-.5),down(b,-.5),i===1?0x926752:oak)
        if((j+4*i+size)%23===2){
          paint(a,plank(j+1,(i+3)/steps),tar)
          s.dot(...pix(plank(j+2,(i+1)/steps)),i>1?sun:0xa76a45)
        }
      }
    }
    for(let j=-size+4;j<size-4;j+=small?8:12){
      const a=edge(j,1,rail)
      paint(a,down(a,-1),tar)
      s.dot(...pix(down(a,-1)),bare?sun:gold)
    }
    if(small)return
    for(const span of [[-.85,-.54],[.43,.79]]){
      for(let j=0;j<=8;j++){
        const p=edge(size*(span[0]+j*(span[1]-span[0])/8),1,rail+.5)
        const top=down(p,-3)
        if(!(j%2))cord(s,p,top,oak)
        if(j){
          const q=edge(size*(span[0]+(j-1)*(span[1]-span[0])/8),1,rail+3.5)
          cord(s,top,q,gold)
        }
      }
    }
  })
}

// Draw the selvage after the coloured panels. Every stitch uses material
// coordinates so the seam follows the wind, including the edges of a fan.
export function seams(s,tx,w,h,top,variant,colours,linen){
  const triangle=variant===1, fan=variant===3, striped=variant===2
  const panel=(u,t)=>{
    if(fan||striped&&Math.floor(u*7)%2===0||triangle&&u>.72)return colours
    if(!triangle&&!striped&&top&&u>.82)return colours
    return linen
  }
  s.fine(()=>{
    const trace=(u,t,p,q,c)=>s.line(...pix(tx(u,t)),...pix(tx(p,q)),c)
    const ribs=striped?7:Math.max(3,round(w/10))
    for(let i=1;i<ribs;i++){
      const u=i/ribs
      for(let j=2;j<h-3;j++){
        const t=j/h
        if(triangle&&t<.14||fan&&j%6<2)continue
        const base=panel(u,t)
        if((j+2*i)%6<4)trace(u,t,u,t+.67/h,base[striped?3:4])
        if((j+i)%7<2)trace(u+.6/w,t,u+.6/w,t+.5/h,base[6])
      }
    }
    for(let i=1;i<w-1;i++){
      const u=i/w,v=(i+1)/w
      const hem=fan?colours[2]:panel(u,.96)[2]
      trace(u,.985,v,.985,hem)
      if(i%3)trace(u,.95,v,.95,fan?gold:panel(u,.92)[6])
      if(i%5===3)trace(u,.016,v,.016,light)
    }
    for(const dir of [0,1]){
      const [x,y]=pix(tx(dir,1))
      s.ellipse(x,y,3,3,tar);s.ellipse(x,y,2,2,sun)
      s.dot(x-1,y-1,light);s.dot(x,y,ink)
    }
  })
}

export function carving(s,x,y,d,small,colours){
  const rise=small?12:19
  place(s,x,y-rise,()=>s.fine(()=>{
    const path=(a,c,b=c)=>s.poly(a.map(([u,v])=>[u*d,v]),c,b)
    const stripe=(a,b,u,v,c)=>s.line(d*a,b,d*u,v,c)
    path([[-5,12],[-10,9],[-6,8],[-12,3],[-5,3],[-10,-4],[0,-1],[5,7]],colours[3],ink)
    stripe(-7,1,-1,6,colours[6])
    stripe(-5,7,0,10,colours[5])
    path([[-5,11],[-3,1],[1,-3],[7,0],[11,4],[17,4],[19,8],[17,11],[6,10],[2,16]],sun,ink)
    path([[-2,5],[0,1],[5,0],[11,6],[17,5],[17,8],[9,8],[4,7],[1,11]],gold)
    stripe(5,2,10,5,light);stripe(13,5,17,5,light)
    stripe(0,5,5,4,tar);stripe(1,6,3,6,ink)
    stripe(1,5,2,5,light)
    stripe(13,7,15,7,shade);stripe(7,9,13,9,shade)
    stripe(-3,12,0,8,light)
    stripe(3,10,1,16,cedar)
    stripe(2,14,-3,rise*2-3,oak)
    for(let i=0;i<rise-9;i+=3)stripe(-4,15+i*2,0,13+i*2,i%2?gold:shade)
  }))
}
