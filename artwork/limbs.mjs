import {dyes} from './identity.mjs'
import {palette} from './pixels.mjs'

const ink=0x291e2c
const hide=palette('341d2b 542630 8c4028 bd6634 f6ae59')
const hose=palette('302036 472f40 654557 8c686c c7987c')
const canvas=palette('4b2930 874a36 bc7953 e5ad73 ffde9c')
const lerp=(a,b,t)=>Math.round(a+(b-a)*t)
function joint([x,y],[u,v],t){return [lerp(x,u,t),lerp(y,v,t)]}

// Sweep tapering round profiles along a limb. Keep lights on the upper
// plane even if a wrist rises above an elbow or the character turns.
function limb(s,a,b,start,end,ramp,near){
  const n=Math.max(Math.abs(a[0]-b[0]),Math.abs(a[1]-b[1]),1)
  const base=near?2:1
  const side=Math.abs(a[0]-b[0])>Math.abs(a[1]-b[1])
  for(let layer=0;layer<=2;layer++)for(let i=0;i<=n;i++){
    const [x,y]=joint(a,b,i/n)
    const r=lerp(start,end,i/n)-layer
    if(r>0)s.ellipse(x,y,r,r,layer===0?ink:ramp[base-2+layer])
    else if(r===0)s.dot(x,y,ramp[base])
  }
  const ridge=(d,t)=>d.map((x,j)=>x-(j===Number(side)?t:0))
  const p=ridge(a,start-2),q=ridge(b,end-2)
  s.line(...p,...q,ramp[base+1])
  if(near&&start>=3)s.line(...p,...joint(p,q,.28),ramp[4])
}

function shoe(s,{x,y,toe},near,bare){
  const [sh,dark,mid,high,lit]=hide,up=near?high:mid
  const tip=y+toe
  s.poly([[x-3,y-6],[x+2,y-6],[x+4,tip-4],[x+6,tip-3],[x+7,tip-1],
    [x+5,tip],[x, y],[x-3,y-1]],near?mid:dark,ink)
  s.line(x-2,y-5,x-2,y-2,up)
  s.line(x-1,y-2,x+5,tip-1,sh)
  s.line(x+2,tip-3,x+5,tip-2,up)
  s.dot(x+3,tip-3,near?lit:high)
  s.line(x-3,y-6,x+2,y-6,sh)
  s.line(x-2,y-5,x+1,y-5,up)
  s.dot(x-1,y-5,near?lit:high)
  if(bare){
    s.line(x,y-5,x+3,tip-2,dark)
    s.dot(x+1,y-4,up)
  }
}

export function leg(s,person,pose,near){
  const {guard,nation,skin}=person
  const {start,knee,end}=pose
  const [x,y]=knee
  const bare=nation===0&&!guard
  const trousers=nation===3?dyes[9]:nation===1?canvas:hose
  limb(s,start,knee,5,4,trousers,near)
  limb(s,[x,y+1],end,3,3,bare?skin:hide,near)
  s.ellipse(x,y,3,2,trousers[near?2:1])
  s.line(x-2,y-1,x+1,y-2,trousers[near?3:2])
  s.line(x-1,y+1,x+2,y,trousers[near?1:0])
  if(!bare){
    const [u,v]=joint(knee,end,.35)
    s.line(u-3,v-1,u+2,v-2,hide[0])
    s.line(u-2,v,u+2,v-1,hide[near?3:2])
    s.dot(u-2,v,hide[near?4:3])
  }
  shoe(s,pose,near,bare)
}

export function fist(s,arm,skin,near){
  const {hand:[x,y],elbow:[u,v]}=arm
  const [dark,mid,high]=skin.slice(near?1:0)
  const thumb=x>u?-1:1,up=y<v?1:-1
  s.ellipse(x,y,3,3,ink)
  s.rect(x-2,y-2,5,5,dark)
  s.rect(x-2,y-2,4,4,mid)
  s.line(x-2,y-2,x+1,y-2,high)
  s.line(x+thumb*2,y+up,x+thumb*3,y,dark)
  s.dot(x+thumb*2,y,high)
  s.dot(x,y+1,dark)
  s.dot(x+1,y-1,high)
}

export function arm(s,person,pose,near){
  const {c,guard,trim,nation,worker,skin}=person
  const {start,elbow,hand}=pose
  const [x,y]=start
  const coat=guard?dyes[9]:c
  const long=nation!==0&&!worker
  const front=long?coat:skin
  limb(s,start,elbow,4,4,coat,near)
  // Layer the turned sleeve over a bare elbow or continue to the cuff.
  const [u,v]=joint(start,elbow,.8)
  const [hx,hy]=joint(elbow,hand,.77)
  limb(s,elbow,hand,long?4:3,2,front,near)
  s.ellipse(...elbow,2,2,front[near?2:1])
  if(long){
    s.line(hx-2,hy,hx+1,hy-1,trim[near?3:2])
    s.dot(hx-2,hy-1,trim[near?4:3])
  }else{
    s.ellipse(u,v,3,2,coat[near?2:1])
    s.line(u-3,v+1,u+2,v+1,coat[0])
    s.line(u-2,v,u+2,v,trim[near?3:2])
    s.dot(u-2,v,trim[near?4:3])
  }
  s.ellipse(x,y,3,3,coat[near?2:1])
  s.line(x-3,y,x-1,y-2,coat[near?4:3])
  s.line(x,y-2,x+2,y-1,coat[near?3:2])
  s.line(x,y+3,x+2,y+1,coat[near?1:0])
  s.dot(x-2,y+2,coat[near?3:2])
  fist(s,pose,skin,near)
}
