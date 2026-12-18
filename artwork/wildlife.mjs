import {FaunaGrid,hoof} from './fauna-grid.mjs'
import {palette} from './pixels.mjs'
import {tau,sin,cos,ease,mix,round,point} from './yard.mjs'

const s=new FaunaGrid(80,72,16,12,[40,62])
const ink=0x36231c,black=0x1d1714,blush=0xca7860,cream=0xffe6ae,white=0xfff8d3
const coats=[
  palette('41251b 663523 90512e b26e39 d28e4c f5c57f'),
  palette('522d1d 804022 a8592b cd783d de974f fbd082'),
  palette('402c24 5e412f 845e41 b08051 cda269 f3d692')
]
const pts=(x,y,a=0)=>(u,v)=>[x+cos(a)*u-sin(a)*v,y+sin(a)*u+cos(a)*v]
function segment(a,b,r,fill,edge=ink){
  const n=Math.ceil(Math.hypot(a[0]-b[0],a[1]-b[1]))||1
  for(let i=0;i<=n;i++)s.ellipse(...point(a,b,i/n),r+.5,r+.5,edge)
  for(let i=0;i<=n;i++)s.ellipse(...point(a,b,i/n),Math.max(.5,r),Math.max(.5,r),fill)
}

function deerLeg(coat,x,y,t,walk,running,front,near){
  // Pastern and hock change angles separately as the foot lifts.
  const beat=walk?t+(near?0:.5)+(front?.23:0):running?t+(near?.08:0)+(front?.42:0):0
  const lift=walk?Math.max(0,-sin(beat*tau)):running?Math.max(0,-sin(beat*tau-.4)):0
  const stride=walk?cos(beat*tau)*5:running?cos(beat*tau)*11:(near?2:-4)*(front?1:-1)
  const tip=[round(x+stride+(front?1:-1)),(near?0:-2)-round(lift*(running?7:4))-(running?Math.max(0,round(-y-20)):0)]
  const thigh=[x+(front?-1:2),y+5]
  const joint=[round(x+stride*.42+(front?-.5:-2)+lift*(front?3:2)),round((tip[1]+y)*.5)]
  const pad=[tip[0]-(front?0:1),tip[1]-2]
  const shade=near?coat[2]:coat[0]
  segment([x,y],thigh,2,shade)
  segment(thigh,joint,1,shade)
  segment(joint,pad,0,near?coat[4]:coat[2])
  s.line(...joint,...pad,near?coat[4]:coat[1])
  s.line(joint[0]-1,joint[1],pad[0]-1,pad[1],near?coat[1]:ink)
  if(near){
    s.line(x-1,y-2,thigh[0]-1,thigh[1],coat[4])
    s.line(...thigh,...joint,coat[3]);s.dot(joint[0],joint[1]-1,coat[5])
    s.dot(pad[0],pad[1]-1,cream)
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

function deer(kind,state,f) {
  const coat=coats[kind],stag=kind===0,walk=state===2,run=state===3
  const t=f/16,beat=sin(t*tau),rise=sin(tau*t*2)
  const low=state===1?ease(0,.35,t)-ease(.72,1,t):0
  const b=-18+(stag?-1:0)+round(run?-5*beat:walk?rise:.48*beat)
  const h=b+(run?round(3*cos(t*tau)):0)
  const r=b-(run?round(3*cos(t*tau)):0)
  const back=pts(-10,r)
  const shadow=run?18+round(beat*3):15
  s.ellipse(-1,0,shadow,3,0x23182e,run?52:80)
  s.ellipse(-1,0,shadow-4,2,0x23182e,65)
  for(const front of [true,false])deerLeg(coat,front?7:-10,front?h:r,t,walk,run,front,false)
  const tail=run?-5:round(2*beat)
  s.poly([back(-3,-3),back(-9,tail-2),back(-8,tail),back(-5,3),back(-2,3)],cream,ink)
  s.line(...back(-5,-1),...back(-8,tail-1),coat[3])
  s.poly([back(-6,-2),back(-4,-6),back(0,-7),[1,b-5],[7,h-6],[10,h-2],[10,h+4],[6,h+7],[1,b+6],back(5,5),back(-2,6),back(-5,3)],coat[1],ink)
  s.poly([back(-5,-2),back(-4,-5),back(0,-6),[1,b-4],[6,h-5],[8,h+1],[6,h+5],[0,b+4],back(1,3),back(-5,3)],coat[3])
  s.line(...back(-4,-5),...back(0,-6),coat[5]);s.line(...back(0,-6),2,b-4,coat[4])
  s.line(-11,r-2,1,b-2,coat[4])
  s.line(-13,r+1,-2,b+3,coat[2])
  s.line(...back(-5,-2),...back(-5,2),cream)
  s.line(...back(4,4),2,b+5,cream);s.line(0,b+4,5,h+5,coat[5])
  for(const front of [false,true])deerLeg(coat,front?7:-11,front?h:r,t,walk,run,front,true)
  s.ellipse(-10,r-1,4,4,coat[3]);s.line(-13,r,-13,r-2,coat[5])
  s.line(-12,r-4,-8,r-3,coat[4]);s.line(-8,r-1,-9,r+2,coat[4])
  // Comb short tufts away from the backbone, following the pitch of
  // the shoulders. The hind has pale paired spots and a buff belly.
  for(let i=0;i<53;i++){
    const u=((i*43)%157)*.1-3,v=((i*37)%77)*.1-4
    const [x,y]=back(u,v+(h-r)*u/17)
    const light=v<-2?5:v>2?2:4
    s.line(x,y,x-.5-(i%3)*.5,y+.5,coat[i%4?light:light-1],175)
  }
  for(const [u,v] of [[1,-3],[3.5,-2],[6,-2.5],[8.5,-2],[10.5,-1.5],[2,-.5],[5,0],[7,1],[9,.5],[1,1.5]]){
    const [x,y]=back(u,v+(h-r)*u/17)
    s.ellipse(x,y,stag?.35:.5,.5,stag?coat[4]:cream)
    s.dot(x+.5,y+.5,stag?coat[2]:coat[5])
  }
  s.line(...back(-5,-1.5),...back(-4,3),cream)
  s.line(...back(-4.5,-2),...back(-3,1),coat[5])
  for(let j=0;j<12;j++){
    const x=-6+j*.92,y=b+4+sin(j*.24)+(h-r)*x/17
    s.line(x,y,x-.75,y+.75,j%2?coat[5]:cream)
  }
  const up=run?7:11+(stag?1:0)
  const head=[round(mix(run?18:13,19,low)+4*sin(low*Math.PI)),round(mix(h-up+beat,-7+rise,low))]
  const p=pts(...head,low*.78+.11*beat+(run?-.18:0))
  const tilt=round(cos(t*tau))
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
  for(let j=2;j<length-1;j++){
    const v=-4+2*j/length
    s.line(...neck(j,v),...neck(j-1,v+2.5),j%3?coat[4]:coat[5])
    if(stag)s.line(...neck(j,2),...neck(j-1,3.8-j*.07),j%3?coat[1]:coat[2])
  }
  if(stag){antlers(p,4,false);antlers(p,-1,true)}
  for(const side of [1,-1]){
    s.poly([p(side,-2),p(7*side,-8+tilt),p(7*side,-4+tilt),p(3*side,-1)],coat[5],ink)
    s.poly([p(2*side,-3),p(6.5*side,-7+tilt),p(5.5*side,-4+tilt),p(3*side,-2)],blush,coat[1])
    s.line(...p(3*side,-3),...p(5*side,-5+tilt),0xf3a37a)
  }
  s.poly([p(-4,0),p(-2,-4),p(2,-4),p(5,-1),p(9,2),p(8,4),p(1,4),p(-3,2)],coat[3],ink)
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

function hare(state,f){
  const coat=coats[2],jump=state>=2,run=state===3
  const t=f/16,reach=jump?sin(Math.PI*t):0
  const lift=round(reach*(run?7:4)),ground=-5-lift
  const low=state===1?ease(0,.35,t)-ease(.77,1,t):0
  const back=pts(-3,ground),tilt=round(cos(tau*t))
  const p=pts(5+3*reach,ground-4+low*5,low*.68)
  s.ellipse(0,0,9-lift*.3,2,0x23182e,120-lift*8)
  for(const near of [false,true]){
    const limb=near?coat[3]:coat[1]
    const end=round((run?7:5)*reach)+(near?1:0)
    const foot=-lift+(near?0:-1)
    if(!near){
      s.ellipse(...back(-5,-1),3,3,ink)
      s.ellipse(...back(-6,-1),2,2,cream)
      s.ellipse(...back(-7,-2),1,1,white)
      s.ellipse(0,ground,6+round(reach),4,ink)
      s.ellipse(0,ground,5.5+round(reach),3.5,coat[3])
      s.line(-4,ground+3,4,ground+3,cream)
      s.ellipse(4+reach,ground-.75,3.75,3.5,coat[2])
    }
    const a=pts(3,foot-1-end/3)
    const step=near?0:-2
    segment([3,ground],a(end+step,0),0,limb)
    s.line(...a(end+step,0),...a(end+step+2,0),cream)
    const heel=back(-end-1,4-end*.4)
    segment(back(0,1),heel,1,limb)
    segment(heel,back(3-end,4-end*.4),0,near?cream:limb)
    if(near){
      s.ellipse(...back(0,-1),5,5,ink);s.ellipse(...back(0,-1),4,4,limb)
      s.line(...back(-3,-3),...back(0,-5),coat[5])
      s.line(...back(-3,-2),...back(0,-3),coat[4])
      s.line(...back(1,2),...back(3,1),coat[2]);s.dot(...back(1,-2),cream)
    }
  }
  for(let i=0;i<23;i++){
    const x=-6+i*31%93/10,y=-3.75+i*7%53/10
    s.line(...back(x+3,y),...back(x+2,y+1),coat[i%2?4:2])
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
  for(const dy of [-1,0,1])s.line(...p(4,1),...p(8.5,dy*1.5+1),0xefdbaf,184)
  s.dot(...p(5.5,.5),blush)
  s.line(...p(3,2),...p(4,2.5),coat[1])
}
for(let kind=0;kind<3;kind++)for(let gait=0;gait<4;gait++)for(let f=0;f<16;f++){
  s.frame(kind*64+gait*16+f)
  if(kind===2)hare(gait,f)
  else deer(kind,gait,f)
  s.rim(0xffedb5,118)
}
s.save('wildlife')
