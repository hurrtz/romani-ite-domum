import {FaunaGrid,hoof} from './fauna-grid.mjs'
import {palette} from './pixels.mjs'
import {tau,sin,cos,ease,mix,round,point} from './yard.mjs'

const s=new FaunaGrid(80,72,16,15,[40,62])
const ink=0x392c28,black=0x1d1714,blush=0xca7860,cream=0xffe6ae,white=0xfff8d3
const coats=[
  palette('382925 574030 795138 a96f41 bf8952 e4b676'),
  palette('473123 6d4029 935330 bc7945 d59659 efc085'),
  palette('372d2b 57453d 735844 997553 c69863 e1c18b')
]
const pts=(x,y,a=0)=>(u,v)=>[x+cos(a)*u-sin(a)*v,y+sin(a)*u+cos(a)*v]
function segment(a,b,r,fill,edge=ink){
  const n=Math.ceil(Math.hypot(a[0]-b[0],a[1]-b[1]))||1
  for(let i=0;i<=n;i++)s.ellipse(...point(a,b,i/n),r+.5,r+.5,edge)
  for(let i=0;i<=n;i++)s.ellipse(...point(a,b,i/n),Math.max(.5,r),Math.max(.5,r),fill)
}

// The root travels (64, ±32) in 4 × 16 frames at 3/4 scale. The
// standing foot cancels that displacement until push-off at frame 10.
function deerLeg(coat,x,y,t,walk,running,front,near,slope){
  const phase=(t+(near?0:.5)+(front?.75:0))%1
  const swing=Math.max(0,(phase*16-10)/6)
  const gallop=tau*(t+(near?.08:0)+(front?.42:0))
  const lift=walk?sin(swing*Math.PI):running?Math.max(0,-sin(gallop-.4)):0
  const stride=walk?(5-16*phase+16*ease(0,1,swing))/.75:
    running?cos(gallop)*11:(near?1.5:-2.5)*(front?1:-1)
  const floor=(near?0:-2)+(walk?stride*slope:0)
  const tip=[x+stride+(front?1:-1),floor-lift*(running?7:4)-(running?Math.max(0,-y-20):0)]
  const thigh=[x+stride*.17+(front?-1:2),y+5-lift]
  const joint=[x+stride*.46+(front?-.5:-3)+lift*(front?4:1),mix(y,tip[1],.54)-lift]
  const pad=[tip[0]-(front?0:1)+lift,tip[1]-2]
  const shade=near?coat[2]:coat[0]
  segment([x,y],thigh,front?2:2.5,shade)
  segment(thigh,joint,front?.9:1.2,shade)
  segment(joint,pad,.45,near?coat[3]:coat[1])
  if(near){
    segment([x,y-1],thigh,front?1.75:2,coat[3],coat[2])
    s.line(x-1,y-2,thigh[0]-1,thigh[1],coat[4])
    s.line(...thigh,...joint,coat[3])
    s.line(...joint,...pad,coat[4]);s.dot(...pad,cream)
  }
  s.line(...pad,...tip,ink)
  hoof(s,...tip,near)
}

function antlers(p,offset,near){
  const stem=[[offset,-3],[offset-3,-7],[offset-7,-11],[offset-8,-15],[offset-6.5,-19]]
  const tines=[[[offset-3,-7],[offset-1,-11]],[[offset-7,-11],[offset-4,-15.5]],[[offset-8,-14],[offset-11,-16],[offset-11.5,-18]]]
  for(const branch of [stem,...tines]){
    for(let i=1;i<branch.length;i++){
      const a=p(...branch[i-1]),b=p(...branch[i])
      const w=branch===stem?1.5-i*.25:.65, edge=near?0x492b1c:0x493027
      s.poly([[a[0]-w,a[1]],[a[0]+w,a[1]],b,[b[0]-w*.5,b[1]]],near?0xce9353:0x875032,edge)
      s.line(...a,...b,near?0xecbd7b:0x9d6943)
      if(i===branch.length-1)s.dot(...b,cream)
    }
  }
}

function deer(kind,state,f,slope=.5) {
  const coat=coats[kind],stag=kind===0,walk=state===2,run=state===3
  const t=f/16,beat=sin(t*tau),rise=sin(tau*t*2)
  const low=state===1?ease(0,.35,t)-ease(.72,1,t):0
  const b=-19+(stag?-1:0)+round(run?-5*beat:walk?-.72*rise:.48*beat)
  const h=b+(run?round(3*cos(t*tau)):0)
  const r=b-(run?round(3*cos(t*tau)):0)
  const back=pts(-10,r)
  const shadow=run?18+round(beat*3):15
  s.ellipse(-1,0,shadow,3,0x23182e,run?52:80)
  s.ellipse(-1,0,shadow-4,2,0x23182e,65)
  for(const front of [true,false])deerLeg(coat,front?8:-11,front?h:r,t,walk,run,front,false,slope)
  const tail=run?-5:round(Math.max(0,beat)*2)
  s.poly([back(-3,-3),back(-9,tail-2),back(-8,tail),back(-5,3),back(-2,3)],cream,ink)
  s.line(...back(-5,-1),...back(-8,tail-1),coat[3])
  s.poly([back(-6,-2),back(-4,-6),back(0,-7),[1,b-5],[7,h-6],[11,h-2],[12,h+3],[9,h+7],[4,h+7],back(5,5),back(-2,6),back(-6,3)],coat[1],ink)
  s.poly([back(-5,-2),back(-4,-5),back(0,-6),[1,b-4],[6,h-5],[9,h+1],[6,h+5],[0,b+4],back(1,3),back(-5,3)],coat[3])
  s.poly([back(-4,-5),back(0,-6),[1,b-4],[7,h-5],[3,h-2],back(0,-3)],coat[4])
  s.line(...back(-4,-5),...back(0,-6),coat[5])
  s.poly([back(1,2),[2,b+3],[8,h+5],[5,h+6],[0,b+5],back(1,4)],coat[5])
  s.line(...back(3,4),2,b+5,cream)
  for(const front of [false,true])deerLeg(coat,front?8:-11,front?h:r,t,walk,run,front,true,slope)
  s.ellipse(-10,r-1,5,4,coat[3])
  s.poly([back(-5,-2),back(-4,-4),back(0,-5),back(3,-3),back(1,-2),back(-3,1),back(-4,3)],coat[4])
  s.line(...back(-5,-2),...back(-5,2),cream)
  s.line(...back(-4,0),...back(-4,3),coat[5])
  if(!stag)for(const [u,v] of [[1,-3],[3.5,-2],[6,-2.5],[8.5,-2],[11,-1.5],[2,-.5],[5,0],[8,0],[1,1.5]]){
    const [x,y]=back(u,v+(h-r)*u/17)
    s.line(x,y,x+.5,y,coat[5])
  }
  const up=run?7:11+(stag?1:0)
  const head=[round(mix(run?18:13,19,low)+4*sin(low*Math.PI)),round(mix(h-up+beat,-8+.5*rise,low))]
  const p=pts(...head,low*.84+.055*beat+(run?-.18:0))
  const tilt=f>=10&&f<13?2:0
  const neck=pts(6,h-1,Math.atan2(head[1]-h+1,head[0]-6))
  const length=Math.hypot(head[0]-6,head[1]-h+1)
  s.poly([neck(-2,-5),neck(5,-5),neck(length,-3),neck(length,3),neck(2,5),neck(-2,4)],coat[2],ink)
  s.poly([neck(-2,-4),neck(5,-4),neck(length,-2),neck(length,1),neck(0,3)],coat[3])
  s.line(...neck(2,-4),...neck(length,-2),coat[5])
  s.line(...neck(6,2),...neck(length,2),cream)
  s.line(...neck(5,1),...neck(length,1),coat[4])
  s.ellipse(6,h-1,5,4,coat[3])
  s.line(4,h-4,9,h-3,coat[4]);s.line(3,h+1,5,h+2,coat[2])
  s.line(7,h+2,9,h+1,coat[4]);s.dot(7,h-4,coat[5])
  if(stag){
    s.poly([neck(1,1),neck(length,-1),neck(length,2),neck(5,4),neck(3,5),neck(2,4),neck(-1,5)],coat[1])
    s.line(...neck(length-4,2),...neck(length,2),coat[5])
    s.line(...neck(1,2),...neck(length-2,0),coat[2])
  }
  if(stag){antlers(p,4,false);antlers(p,-1,true)}
  for(const side of [1,-1]){
    s.poly([p(side,-2),p(7*side,-8+tilt),p(7*side,-4+tilt),p(3*side,-1)],coat[5],ink)
    s.poly([p(2*side,-3),p(6.5*side,-7+tilt),p(5.5*side,-4+tilt),p(3*side,-2)],blush,coat[1])
    s.line(...p(3*side,-3),...p(5*side,-5+tilt),0xf3a37a)
  }
  s.poly([p(-4,0),p(-2,-4),p(2,-4),p(5,-1),p(9,1.5),p(8,3.5),p(2,4),p(-3,2)],coat[3],ink)
  s.line(...p(-2,-3),...p(2,-3),coat[5])
  s.line(...p(1,3),...p(7,3),cream);s.line(...p(2,2),...p(5,2),coat[4])
  s.line(...p(-2,-1),...p(-1,1),coat[2])
  s.line(...p(1,-2),...p(4,0),cream)
  s.line(...p(.5,-1.5),...p(3,-.25),black)
  if(f!==12){
    s.ellipse(...p(2,-.5),1,1,black)
    s.dot(...p(2,0),0x926137);s.dot(...p(1.5,-1),white)
  }
  s.ellipse(...p(8,2),1.25,1,black)
  s.line(...p(7,.5),...p(8.5,1.5),0xab8b78)
  s.line(...p(4.5,2.5),...p(7.5,3),coat[1])
  s.line(...p(4,3.5),...p(7,3.5),cream)
  for(let j=0;j<5;j++)s.line(...p(.5-j*.5,1.5),...p(-.5-j*.5,2.5),j%2?coat[2]:coat[4])
}

function hare(state,f,slope=.5){
  const coat=coats[2],jump=state>=2,run=state===3
  const t=f/16,flight=jump?Math.max(0,Math.min(1,(f-2)/11)):0
  const reach=4*flight*(1-flight),lift=reach*(run?7:4)
  const low=state===1?ease(0,.35,t)-ease(.77,1,t):0
  const pitch=jump?sin(tau*flight):0
  const back=pts(-3-1.5*reach,-6-lift+.85*pitch)
  const tilt=f===4||f===5?-1:0
  const p=pts(5+3*reach+low,-10-lift+low*6-1.5*pitch,low*.68)
  s.ellipse(0,0,9-lift*.3,2,0x23182e,120-lift*8)
  const toes=(i,front)=>{
    if(!jump)return [front?5:-1,0]
    // The forepaws land first. The long back feet come underneath,
    // take the weight, then extend behind the body at take-off.
    const u=(f+(front?4:1))%16
    const swing=Math.max(0,(u-3)/13)
    const slide=(1.5-u+16*ease(0,1,swing))*64/(48*.75)
    const travel=sin(Math.PI*swing)
    return [(front?5:-1)+slide+i,slide*slope*(1-travel)-lift-2*travel]
  }
  s.ellipse(...back(-5,-1),2.6,2.4,ink)
  s.ellipse(...back(-5,-1.5),2,1.9,cream)
  s.line(...back(-6,-2),...back(-5,-3),white)
  for(const near of [false,true]){
    const limb=near?coat[3]:coat[1]
    const shoulder=[3+2*reach,-6-lift-pitch]
    if(near){
      s.poly([back(-4,-2),back(-1,-5),back(5,-5),p(-1,-1),p(0,3),[3+reach,-2-lift],back(-2,3)],coat[2],ink)
      s.ellipse(...back(3,-1),6+reach,3.8,coat[3])
      s.line(...back(1,2),shoulder[0]+1,shoulder[1]+3,cream)
      s.line(...back(0,-4),shoulder[0],shoulder[1]-3,coat[4])
      s.ellipse(...shoulder,2.5,2.7,coat[3])
    }
    const [x,y]=toes(near?0:-1.5,true)
    const elbow=point(shoulder,[x-2,y-2],.55)
    segment(shoulder,elbow,1,limb)
    segment(elbow,[x-1,y-1],.55,limb)
    s.line(x-1,y-.5,x+1,y,near?cream:coat[2])
    const [u,v]=toes(near?0:-1.5,false)
    const heel=[u-3.5,v-1-reach]
    segment(back(0,1),heel,1,limb)
    segment(heel,[u,v-.5],.55,near?coat[5]:limb)
    if(near){
      s.ellipse(...back(0,0),4.6,4.7,coat[1])
      s.ellipse(...back(-.5,-.5),4,4.1,limb)
      s.line(...back(-3,-3),...back(0,-4),coat[5])
      s.line(...back(-3,-2),...back(0,-3),coat[4])
      s.line(...back(1,2),...back(3,1),coat[2])
    }
  }
  for(const [x,y] of [[-2,-2],[-1,0],[1,-1],[3,-3],[5,-2],[6,-3]]){
    s.line(...back(x,y),...back(x-1,y+.5),coat[4])
  }
  for(const j of [1,-1]){
    const e=round(-reach*8+tilt)
    const h=round(-11+reach*4+(j===1?0:1))
    s.poly([p(j,-2),p(3*j+e,h+1),p(3*j+e-1,h),p(3*j+e-3,h+2),p(j-2,-1)],coat[4],ink)
    s.line(...p(j-1,-3),...p(3*j+e-1,h+2),blush)
    s.line(...p(j-.5,-3),...p(3*j+e-.75,h+3),0xf1ad88)
    s.line(...p(3*j+e-1,h+.5),...p(3*j+e-2,h+2),black)
  }
  s.ellipse(...p(0,0),4,3.75,ink);s.ellipse(...p(0,-.25),3.5,3.25,coat[3])
  s.poly([p(-3,-.25),p(-1.5,3.5),p(-3,4),p(-4,2)],coat[3])
  s.line(...p(-1,-3),...p(1,-3),coat[5])
  s.ellipse(...p(3,1),3,2,ink);s.ellipse(...p(3,1),2.5,1.5,cream)
  s.line(...p(-1,0),...p(3,0),coat[4])
  s.line(...p(0,1.5),...p(3,1),coat[5])
  s.line(...p(5,0),...p(5,1),ink)
  s.line(...p(0,2),...p(-1,4),cream)
  s.line(...p(1,-1),...p(3,-1),black)
  s.line(...p(.5,-2),...p(2,-2.5),cream)
  if(f!==7){
    s.ellipse(...p(1.8,-1),1.25,1.25,black)
    s.dot(...p(2,-.5),0x804127);s.dot(...p(1.5,-1.5),white)
  }
  for(const dy of [-1,0,1])s.line(...p(4,1),...p(7,dy+1),0xefdbaf,105)
  s.dot(...p(5.5,.5),blush)
  s.line(...p(3,2),...p(4,2.5),coat[1])
}
for(let kind=0;kind<3;kind++)for(let gait=0;gait<4;gait++)for(let f=0;f<16;f++){
  s.frame(kind*64+gait*16+f)
  if(kind===2)hare(gait,f)
  else deer(kind,gait,f)
  if(gait===2){
    s.frame((12+kind)*16+f)
    if(kind===2)hare(gait,f,-.5)
    else deer(kind,gait,f,-.5)
  }
}
s.save('wildlife')
