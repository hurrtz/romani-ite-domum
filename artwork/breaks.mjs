import {Stage,worker,grip,poses,complexion} from './stage.mjs'
import {resident} from './identity.mjs'
import {posture} from './posture.mjs'
import {ink,wood,oak,sun,light,shine,point,mix,ease,round,sin,cos,tau} from './yard.mjs'

// Props follow the actual hand at the finer grid used for faces.
const s=new Stage(48,52,16,12*4*4,[24,44])
const roles=[1,0,3,2,4,5,12,13,14,15,16,17]
const flax=0xdfbd72,paper=0xffeaac,sea=0x2a8589
const smooth=(t,a,b,c,d)=>ease(a,b,t)*(1-ease(c,d,t))
const pix=([x,y])=>[round(x*2),round(y*2)]
const hand=[-2,-15],other=[6,-14]
function pose(n,id,f,near,far,lean=0,dip=0,nod=0){
  worker(s,n,id,0,poses.idle,f%8,false,{near,far,lean,dip,nod,raised:true})
}

// A stoneware bottle. Anchor the neck at the thumb and swing its weight up.
function water(n,id,f){
  const high=smooth(f,1,6,10,14),tilt=smooth(f,4,7,10,12)
  const lean=-1.25*tilt, gulp=f===9?1:0
  const theta=mix(.04,1.99,tilt)+gulp*.15
  const far=point(other,[6,-18],smooth(f,0,3,12,15))
  let near=point(hand,[6,-28],high)
  // Match the lip, including the small differences of height and head tilt.
  const reach=posture(resident(n,id),0,poses.idle,f%8,{near,far,lean,dip:0,nod:-.8*tilt,raised:true})
  const [tx,ty]=reach.head
  near=point(near,[(tx+4+5*sin(theta))/2,(ty+4+5*cos(theta))/2],tilt)
  pose(n,id,f,near,far,lean,0,-.8*tilt)
  if(f===0||f===15)return
  const [x,y]=pix(near)
  s.fine(()=>{
    const a=sin(theta),b=cos(theta)
    const p=(u,v)=>[x+u*b+v*a,y-u*a+v*b]
    const path=(q,c)=>s.poly(q.map(pt=>p(...pt)),c,ink)
    const line=(i,j,k,l,c)=>s.line(...p(i,j),...p(k,l),c)
    path([[-2,-5],[2,-5],[2,1],[5,4],[4,10],[2,12],[-3,12],[-5,9],[-5,4],[-2,1]],0xad4f2e)
    for(let i=-3;i<=3;i++)line(i,4,i,9,i<0?0xc97139:0xe7984d)
    line(-3,6,3,6,sea);line(-3,7,3,7,0x53c6c2)
    line(2,3,3,6,light);line(2,9,1,10,sun)
    line(-3,-4,3,-4,ink);line(-2,-5,2,-5,shine)
    if(f<4||f>12)line(-1,-6,1,-6,oak)
  })
  grip(s,near,complexion(n,id))
}

// Trace a route across an unfurling sheet. The stylus meets its last stop.
function paperRoute(n,id,f){
  const up=smooth(f,1,4,11,14),open=smooth(f,2,5,11,13)
  const visit=ease(4,10,f),tilt=smooth(f,3,6,10,14)
  const x=round(8+6*up),y=round(-32-8*up)
  const w=round(4+open*10)
  const near=point(hand,[(x-w+2)*.5,(y+2)*.5],up)
  const far=point(other,[(x+w-1)*.5,(y-1)*.5],up)
  pose(n,id,f,near,far,up,.5*up,tilt)
  if(f===0||f===15)return
  s.fine(()=>{
    const corners=[[x-w-2,y-6],[x+w-2,y-10],[x+w+2,y+4],[x-w+2,y+8]]
    s.poly(corners,paper,ink)
    s.line(x-w+1,y+7,x+w+1,y+3,flax)
    s.line(x-w-1,y-5,x+w-2,y-9,0xfffcde)
    if(w>7){
      for(const [u,v] of [[-6,3],[5,-5],[-3,-4]]){
        s.line(x+u-2,y+v+1,x+u,y+v-1,0x98a664)
        s.line(x+u,y+v-1,x+u+2,y+v+1,0xb6a762)
      }
      for(let i=-w+3;i<w-3;i++) {
        const step=y-round(.1*i+1.6*sin(i*.36))-1
        s.dot(x+i,step-1,sea)
        s.dot(x+i,step,0x83a766)
        if((i+9)%4===0)s.dot(x+i,step+2,oak)
      }
      const u=x+round((w-3)*(2*visit-1)),v=y-round(.1*(u-x)+1.6*sin((u-x)*.36))+1
      s.ellipse(u,v,1,1,0xcb3132)
      s.line(...pix(far),u,v,wood);s.line(x+w,y-2,u,v-1,sun)
      s.dot(u,v,ink)
    }
    for(const dir of [-1,1]){
      const a=x+dir*w,b=y-8-2*dir
      s.line(a-1,b,a+2,b+14,oak)
      s.line(a-2,b,a+1,b+14,light)
    }
  })
  grip(s,far,complexion(n,id),false)
  grip(s,near,complexion(n,id))
}

function watch(n,id,f){
  const look=smooth(f,1,5,10,14),head=look*sin(f*tau/15)
  const lean=.9*look
  const near=point(hand,[4+head,-33+look*.5],look)
  const far=point(other,[4,-18],smooth(f,0,3,12,15))
  pose(n,id,f,near,far,lean,0,head*.7)
  if(look>.7){
    const [x,y]=pix(near)
    const skin=complexion(n,id)
    s.fine(()=>{
      s.line(x-2,y,x+6,y-1,ink)
      s.line(x-1,y-1,x+6,y-2,skin[2])
      s.line(x+2,y-2,x+4,y-2,skin[3])
    })
  }
}

// Take off a linen cloth, wipe the brow and shoulder, tuck it away.
function cloth(n,id,f){
  const up=smooth(f,1,5,9,14),sweep=sin((f-5)*1.5)
  const brush=smooth(f,4,6,9,11)
  const near=point(hand,[2+2*sweep*brush,-30+2*brush],up)
  pose(n,id,f,near,other,1.5*brush,brush,.75*up)
  if(f<1||f>=15)return
  const [x,y]=pix(near),tail=round(3*cos(f*.85))
  s.fine(()=>{
    s.poly([[x-4,y-6],[x+5,y-4],[x+1,y+4],[x-3+tail,y+10],[x-7+tail,y+7],[x-4,y]],0xe4c089,ink)
    s.line(x-3,y-5,x+3,y-4,shine);s.line(x-2,y-4,x+2,y-3,0xffedb5)
    s.line(x-4,y+2,x-6+tail,y+6,paper);s.line(x-6+tail,y+5,x-3+tail,y+7,sea)
  })
  grip(s,near,complexion(n,id))
}

for(let n=0;n<4;n++)for(const [slot,id] of roles.entries()){
  for(const [act,gesture] of [water,paperRoute,watch,cloth].entries())for(let f=0;f<16;f++){
    s.frame(((n*12+slot)*4+act)*16+f)
    gesture(n,id,f)
    s.rim(0xffdf8f,101)
  }
}
s.save('breaks',['','_saffron','_fjord','_jade'])
