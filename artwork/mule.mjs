import {palette} from './pixels.mjs'

// The halter, stride and pack are shared between the stables and working roads.
const {PI,round,sin,cos}=Math
const [ink,black,shade,bay,rust,dun,fawn,cream,sun]=palette('29202a 3a2931 503633 694840 86604a a37956 bf9668 e3c9a1 fff0cd')
const [night,strap,sea,wave,foam]=palette('182238 164659 1e787f 48b2ac a0f0ca')
const [bronze,brass,gold]=palette('895128 de8730 ffd369')
const [wine,red,lacquer]=palette('732036 bb2c2d ff6844')
const hooves=[0x342739,0x443746,0x78545a,0xb18778]
const add=([x,y],u,v)=>[x+u,y+v]
const reach=(x,y)=>[round(x),round(y)]
const mid=(a,b,t)=>a.map((v,i)=>v+(b[i]-v)*t)
const shift=(list,x,y)=>list.map(p=>add(p,x,y))

export function mule(s,dir,frame,saddled=true){
  let harness
  const fitted=dir>=4,rear=dir%4>=2,up=rear?-1:1
  const rest=frame>=8,feed=frame>=16,f=frame%8,time=f*PI/4
  const lift=rest?0:-round(sin(time*2)*2)
  const brush=round(sin(time-.35)*(rest?5:3))
  const bow=feed?[0,.24,.63,.94,1,.9,.57,.17][f]:0
  s.flip=dir%2?-1:1
  const oval=(p,w,h,c)=>s.ellipse(...p,w,h,c)
  const stripe=(a,b,c)=>s.line(...a,...b,c)
  const poly=(ps,c,b=c)=>s.poly(ps,c,b)
  const line=(x,y,u,v,c)=>s.line(x,y,u,v,c)
  const mark=(x,y,c)=>s.dot(x,y,c)
  const spine=(x,y)=>[x,y+lift+round(.21*x*up)]
  const route=ps=>ps.map(p=>spine(...p))
  const leather=(a,b,c=bay)=>{
    const dx=Math.abs(a[0]-b[0])<Math.abs(a[1]-b[1])?1:0,dy=dx?0:1
    stripe(add(a,-dx,-dy),add(b,-dx,-dy),ink)
    stripe(add(a,dx,dy),add(b,dx,dy),black)
    stripe(a,b,c)
  }
  const link=([x,y],side=2)=>{
    s.ellipse(x,y,side+1,side+1,ink)
    s.ellipse(x,y,side,side,brass)
    s.ellipse(x,y,side-1,side-1,black)
    line(x-1,y-side,x,y-side,sun);mark(x-side,y,gold)
  }
  s.ellipse(3,0,39,8,0x162c36,54)
  s.ellipse(-2,1,25,5,0x2b1d2b,67)
  s.ellipse(21,3,14,4,0x2b1d2b,43)
  // Stagger the four contacts. The front knee folds forward, the hock
  // folds back and the fetlock gives a little at the moment of contact.
  function leg(front,near){
    const base=front?14:-18,d=near?-1:1
    const x=base+d*up*4
    const phase=(f+(front?0:2)+(near?0:4))%8
    const offset=rest?(front?1:-1)*d*2:[12,6,0,-6,-12,-9,0,9][phase]
    const rise=rest?0:[0,0,0,0,0,5,8,4][phase]
    const foot=reach(x+offset,(near?0:-8)+round((x*.23+offset*.5)*up)-rise)
    const hip=add(spine(x,-28),0,near?2:-4)
    const wrist=reach(foot[0]-1+rise*.14,foot[1]-5)
    const knee=add(mid(hip,wrist,.48),front?rise*.86+2:-rise*.48-3,-1)
    const elbow=add(mid(hip,knee,.43),front?-1:4,-1)
    if(!rise)s.ellipse(foot[0],foot[1]+1,6,2,ink,117)
    for(const [a,b,size] of [[hip,elbow,4],[elbow,knee,3],[knee,wrist,2],[wrist,foot,2]]){
      for(let j=-size;j<=size;j++){
        const c=Math.abs(j)===size?ink:(near?(j>0?bay:j<0?dun:rust):(j>0?black:shade))
        stripe(add(a,j,0),add(b,j,0),c)
      }
    }
    oval(knee,3,3,near?shade:black)
    stripe(add(knee,-2,-2),add(knee,-1,1),near?fawn:bay)
    oval(wrist,2,3,near?cream:rust)
    let [u,v]=foot
    poly(shift([[-3,-4],[2,-4],[5,-1],[4,0],[-3,0]],u,v),hooves[near?1:0],ink)
    line(u-2,v-3,u+1,v-3,hooves[near?3:2]);mark(u+2,v-2,hooves[2])
    if(near){
      stripe(add(elbow,-1,2),add(knee,-1,-3),rust)
      if(!front)stripe(add(hip,1,3),elbow,dun)
    }
  }

  function tail(){
    const a=spine(-25,-36),b=spine(-32,-26)
    const end=spine(-33+brush,-12)
    for(let i=-3;i<=3;i++){
      const c=[ink,black,shade,bay,shade,ink,ink][i+3]
      stripe(add(a,i,-1),add(b,i,0),c)
      stripe(add(b,i,0),add(end,i,1),c)
      stripe(add(end,i,-1),add(end,i*1.6-1,4+i%3),i===-2?rust:c)
    }
    stripe(add(a,-2,-1),add(b,-2,-2),dun)
  }
  function trunk(){
    const ovalAt=(x,y,w,h,c)=>oval(spine(x,y),w,h,c)
    ovalAt(-14,-32,16,15,ink);ovalAt(11,-31,15,16,ink)
    ovalAt(-2,-30,25,16,ink)
    ovalAt(-14,-32,15,14,bay);ovalAt(11,-31,14,15,shade)
    ovalAt(-1,-30,24,15,bay)
    ovalAt(-11,-34,17,11,rust);ovalAt(6,-35,17,10,rust)
    ovalAt(-16,-37,11,7,dun);ovalAt(11,-38,10,5,dun)
    ovalAt(-19,-38,6,4,fawn)
    stripe(spine(-25,-40),spine(-21,-43),cream)
    stripe(spine(-21,-43),spine(-16,-44),cream)
    // Two changes of grain along the winter coat, laid on the ribs
    // before the saddle and straps. Marks lean into the stride.
    for(let j=0;j<30;j++){
      const x=-23+(j*13)%41,y=-38+(j*7)%17
      const a=spine(x,y)
      stripe(a,add(a,x<0?-2:1,1),y<-35?fawn:y<-29?dun:rust)
    }
    for(let x=-15;x<=11;x++){
      const y=-15-round((x+1)**2/43)
      const p=spine(x,y)
      stripe(p,add(p,0,-3),dun);mark(...p,fawn)
      if(x%6<3)mark(...add(p,1,-4),rust)
    }
  }

  function head(){
    const nod=round((rest?1.5:2)*cos(time*(rest?1:2)))
    const x=round(27+6*bow),y=round(-52+nod+12*bow)
    const skull=spine(x,y)
    const xy=(u,v)=>add(skull,u,v)
    const trace=(a,b,c)=>stripe(xy(...a),xy(...b),c)
    const paint=(list,c,edge=c)=>poly(list.map(p=>xy(...p)),c,edge)
    // Flatten the slope of the neck as the head reaches for a treat.
    const nape=xy(-9,-5)
    const throat=xy(-1,8)
    poly([spine(7,-35),nape,xy(3,-2),throat,spine(23,-25),spine(14,-22)],rust,ink)
    poly([spine(11,-38),nape,xy(-4,1),spine(18,-30)],dun)
    poly([xy(-5,5),throat,spine(23,-25),spine(19,-23)],bay)
    for(let j=0;j<7;j++){
      const a=mid(spine(9,-41),nape,(j+1)/7)
      const b=mid(spine(6,-39),nape,j/7)
      poly([b,add(a,-4,-4-j%2),a,add(a,1,2)],j%2?shade:black,ink)
      if(j%2)stripe(add(a,-3,-3),add(a,-1,0),bay)
    }
    for(const i of [1,-1]){
      const twitch=rest?round(2*cos(time+i*1.1)):i===-1&&f===5?-2:0
      const outside=i===1
      const u=outside?1:-6,v=outside?-5:-7
      const ear=outside?4+twitch:round(-7-4*bow+twitch)
      const len=rest?17-(f===3&&outside?4:0):16
      const knot=[u,v],tip=[u+ear,v-len]
      paint([[u-2,v+2],[u-3+ear*.5,v-len*.55],[tip[0]-1,tip[1]+3],tip,[tip[0]+2,tip[1]+1],[u+ear*.5+3,v-len*.61],[u+3,v+1]],bay,ink)
      trace([tip[0],tip[1]+3],knot,dun)
      trace([tip[0]-1,tip[1]+5],[u,v-1],rear?shade:0xac6454)
      trace([tip[0],tip[1]+2],[tip[0]+2,tip[1]+5],fawn)
    }
    const a=xy(2,-7),muzzle=xy(round(13-bow),round(9+3*bow))
    oval(skull,11,11,ink);oval(skull,10,10,rust)
    oval(xy(-3,-1),6,8,dun)
    poly([a,xy(7,-6),add(muzzle,6,-3),add(muzzle,1,5),xy(-2,10)],dun,ink)
    poly([xy(-3,4),xy(6,-5),add(muzzle,4,-3),add(muzzle,-4,3),xy(0,7)],rust)
    trace([4,-6],[8,-3],cream)
    stripe(xy(8,-3),add(muzzle,4,-2),fawn)
    if(!rear){
      trace([3,-5],[6,-3],sun)
      stripe(xy(6,-3),add(muzzle,1,-3),cream)
      const eye=xy(1,-2)
      oval(eye,4,3,bay);oval(eye,3,2,ink)
      if(!rest||f!==5){
        stripe(add(eye,-2,-2),add(eye,1,-2),cream)
        oval(eye,2,2,black)
        mark(...eye,0xfffcdd);mark(...add(eye,1,1),ink)
      }else stripe(add(eye,-2,1),add(eye,2,0),rust)
    }else{
      oval(xy(-3,-1),8,8,bay)
      stripe(xy(-3,-8),xy(1,-6),rust)
      if(f!==5)mark(...xy(7,-4),ink)
    }
    const chin=add(muzzle,-2,1+(rest?f%2:0))
    oval(chin,7,5,ink);oval(chin,6,4,dun)
    oval(muzzle,8,5,ink);oval(muzzle,7,4,cream)
    stripe(add(muzzle,-3,-3),add(muzzle,2,-4),sun)
    stripe(add(muzzle,-4,2),add(muzzle,3,2),fawn)
    oval(add(muzzle,4,-1),2,1,shade);mark(...add(muzzle,5,0),bay)
    stripe(add(muzzle,0,3),add(muzzle,5,2),shade)
    const ring=xy(0,8)
    leather(xy(-6,-8),ring,sea)
    stripe(xy(-6,-6),xy(-4,1),foam)
    leather(ring,add(muzzle,-4,0),strap)
    leather(add(muzzle,1,-6),add(muzzle,-5,4),sea)
    stripe(add(muzzle,-1,-5),add(muzzle,-4,1),wave)
    link(ring)
    const save=([a,b])=>[a*s.flip/2,b/2]
    harness={ring:save(ring),nose:save(add(muzzle,4,1))}
  }

  function tack(){
    const pad=fitted?[wine,red,lacquer,gold]:[night,strap,sea,wave]
    const patch=(list,c,b=c)=>poly(route(list),c,b)
    const bar=(x,y,u,v,c)=>stripe(spine(x,y),spine(u,v),c)
    // Quilted pad, folded hem, straps and a worn saddle bag.
    patch([[-19,-43],[-15,-47],[4,-47],[10,-43],[10,-21],[-16,-19]],pad[1],ink)
    patch([[-16,-44],[7,-44],[7,-23],[-15,-22]],pad[2],pad[0])
    for(let i=0;i<5;i++){
      bar(-15+i*4,-36,-13+i*4,-30,pad[0])
      bar(-15+i*4,-34,-13+i*4,-29,pad[3])
    }
    for(let x=-15;x<10;x+=3){
      bar(x,-24,x+1,-22,pad[3]);mark(...spine(x,-23),cream)
      const l=2+Math.abs(x)%3
      bar(x,-20,x,-20+l,pad[0]);bar(x+1,-20,x+1,-21+l,pad[3])
    }
    leather(spine(-14,-42),spine(-17,-18),rust)
    leather(spine(5,-41),spine(7,-14),dun)
    bar(-14,-46,5,-46,pad[3])
    // Arched wooden pack saddle with two raised ends.
    patch([[-15,-44],[-15,-50],[-10,-49],[-7,-46],[3,-46],[6,-50],[9,-49],[9,-44]],bay,ink)
    bar(-14,-49,-11,-48,cream);bar(-11,-48,-8,-45,dun)
    bar(-9,-45,6,-45,fawn);bar(6,-49,8,-49,cream)
    if(fitted){
      leather(spine(-13,-42),spine(-27,-39),bronze)
      leather(spine(-26,-39),spine(-25,-26),dun)
      leather(spine(8,-38),spine(16,-22),red)
      bar(9,-38,17,-23,gold)
      leather(spine(17,-23),spine(22,-29),red)
      link(spine(16,-23),3)
    }
    const bag=(y,c)=>patch([[-13,y-8],[2,y-8],[5,y-6],[4,y+1],[1,y+4],[-11,y+4],[-15,y+1],[-16,y-5]],c,ink)
    bag(-29,shade);bag(-31,bay)
    bar(-14,-34,3,-34,black);bar(-13,-36,2,-36,cream)
    bar(-13,-35,1,-35,dun);bar(-14,-33,1,-33,rust)
    bar(-12,-31,-10,-29,dun);bar(-10,-29,1,-29,rust)
    for(const x of [-11,0]){
      bar(x,-38,x,-27,ink);bar(x+1,-37,x+1,-28,shade)
      s.rect(...spine(x-1,-32),4,3,ink)
      bar(x,-32,x+1,-32,brass);bar(x,-31,x+1,-31,gold)
    }
    for(let j=0;j<4;j++)mark(...spine(-8+j*2,-28),fawn)
  }

  leg(false,false);leg(true,false)
  if(rear)head();else tail()
  trunk()
  leg(false,true);leg(true,true)
  oval(spine(-17,-28),7,8,rust)
  oval(spine(-20,-31),5,7,dun)
  if(rear)tail();else head()
  if(Array.isArray(saddled)){
    // The keeper can lift the complete pack from the stand onto the
    // animal. Offsets are measured in the same units as the tether.
    const pivot=s.pivot
    s.pivot=add(pivot,round(2*saddled[0]),round(2*saddled[1]))
    tack()
    s.pivot=pivot
  }else if(saddled)tack()
  return harness
}
