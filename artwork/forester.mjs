import {palette} from './pixels.mjs'
import {Stage,worker,grip,complexion,poses} from './stage.mjs'
import {actor,shaft,ink,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,ease,mix,point} from './yard.mjs'
import {cultures,look} from './identity.mjs'

const s=new Stage(80,64,16,8*cultures,[40,49])
const soil=0x5c3427, earth=0x9b5931, copper=0xd5773e, job=7
const leaf=palette('173328 1e4a31 2c7531 54a63a a3d837 f0fa7e')

function sapling(x,y,breeze=0,wrapped=true,surface=s){
  const s=surface
  if(wrapped){
    s.ellipse(x,y,5,4,ink);s.ellipse(x,y-1,4,3,soil)
    s.line(x-4,y,x+2,y+2,sun);s.line(x-3,y-2,x+4,y+1,light)
    s.line(x+3,y-3,x-1,y+2,oak)
  }
  s.line(x,y-3,x+breeze,y-17,ink)
  s.line(x+1,y-4,x+breeze+1,y-15,sun)
  for(let i=0;i<5;i++){
    const u=x+breeze,v=y-6-i*2
    const d=i%2?-1:1
    s.line(u,v,u+4*d,v-3,leaf[1])
    s.ellipse(u+4*d,v-3,3,2,leaf[0])
    s.line(u+2*d,v-2,u+6*d,v-4,leaf[3])
    s.line(u+2*d,v-3,u+6*d,v-5,leaf[4])
    s.dot(u+4*d,v-5,leaf[5])
  }
}

function walk(n,dir,f) {
  const sway=round(sin(f*tau/8))
  s.ellipse(0,0,9,2,0x291e34,115)
  const [x,y]=worker(s,n,job,dir,poses.laden,f)
  // Place the ball of soil between both hands. On the way up the
  // slope only the branches rise above the gardener's shoulders.
  sapling(dir>=6?0:x+2,y+2,sway)
  if([2,3,7].includes(dir))worker(s,n,job,dir,poses.laden,f)
  else grip(s,[x,y],complexion(n,job))
}

function dig(n,f) {
  const u=f/16
  const down=ease(.03,.38,u),lift=ease(.45,.7,u),toss=ease(.6,.79,u)
  const bend=down-lift,reach=toss-ease(.78,1,u)
  const a=[round(2+bend*3+reach*3),round(-21+9*bend+3*reach)]
  const tip=[round(12+reach*9),round(-9+10*bend-6*reach)]
  const b=point(a,tip,.45)
  const angle=Math.atan2(tip[1]-a[1],tip[0]-a[0])
  const p=(u,v)=>[round(tip[0]+u*cos(angle)-v*sin(angle)),round(tip[1]+u*sin(angle)+v*cos(angle))]
  sapling(-10,-2,1)
  actor(s,n,job,f,[0,0],{near:a,far:b,lean:4*bend+2*reach,dip:5*bend,nod:bend,grips:2},a=>{
    shaft(s,point(a,tip,-.22),tip,sun,light)
    s.poly([p(-5,-3),p(-1,-3),p(1,0),p(-1,3),p(-5,3)],steel,ink)
    s.line(...p(-4,1),...p(0,1),silver);s.line(...p(-3,-2),...p(0,0),shine)
    if(u>=.3&&u<.72){
      s.ellipse(tip[0]-1,tip[1]-2,4,2,soil)
      s.ellipse(tip[0]-1,tip[1]-3,3,1,earth)
    }
    if(u>=.61){
      for(let j=0;j<9;j++){
        const d=ease(.62+j*.003,.97,u)
        const x=round(17+(3+j*.77)*d+j%3)
        const y=round(mix(-12,-1,d)-sin(d*3.14)*(3+j*.25))
        s.line(x,y,x+1,y,j%3?soil:sun);s.dot(x,y+1,earth)
      }
    }
  })
}

function plant(n,f) {
  const u=f/23, carry=ease(0,.65,u), level=ease(.45,.82,u)
  const x=round(mix(-10,13,carry)), y=round(-2-sin(carry*Math.PI)*11)
  const near=point([x-3,y-3],[10,-5],level),far=point([x+2,y-6],[13,-8],level)
  const lean=mix(-4,6,carry),dip=7-5*sin(Math.PI*carry)
  actor(s,n,job,f,[0,0],{near,far,lean,dip,nod:1,grips:2},()=>{
    sapling(x,y,round(-cos(carry*Math.PI)),u<.72)
    s.ellipse(14,0,6,2,soil)
    for(let i=0;i<7;i++){
      const d=(i%2?.8:-1)*(2+i*.64)
      const u1=round(13+d*(2-level))
      s.line(u1,-2+i%3,u1+1,-2+i%3,i%2?oak:earth)
    }
  })
}

function pour(n,f) {
  const u=f/23
  const t=ease(.03,.38,u)-ease(.72,1,u)
  const x=round(7+t*2),y=round(-9-t*8)
  const a=t*.94-.1
  const p=(u,v)=>[round(x+u*cos(a)-v*sin(a)),round(y+u*sin(a)+v*cos(a))]
  const near=p(-3,-3),far=p(2,-4)
  actor(s,n,job,f,[0,0],{near,far,lean:2+t,dip:5-t*4,nod:1,grips:2},()=>{
    s.poly([p(-5,-4),p(4,-4),p(4,4),p(-4,4)],copper,ink)
    for(let j=0;j<3;j++)s.line(...p(-3+j,-2),...p(-3+j,3),[oak,sun,light][j])
    s.line(...p(-4,-3),...p(3,-3),shine)
    shaft(s,p(3,2),p(9,-3),iron,silver)
    const [sx,sy]=p(9,-3)
    s.ellipse(sx,sy,2,2,iron);s.ellipse(sx,sy,1,1,silver)
    if(u>.3&&u<.9){
      for(let j=0;j<5;j++){
        const d=(f*.13+j*.2)%1
        const dx=mix(sx,14+j%4,d),dy=mix(sy,-1,d*d)
        s.line(dx,dy,dx-1,dy+2,0x4697b9)
        s.dot(dx,dy+1,0x98eee9)
      }
    }
  })
}

for(let slot=0;slot<cultures;slot++)for(let f=0;f<128;f++){
  const n=look(slot)
  s.frame(slot*128+f)
  if(f<32)walk(n,Math.floor(f/8),f%8)
  else if(f<48)dig(n,f-32)
  else if(f<72)plant(n,f-48)
  else if(f<96)pour(n,f-72)
  else walk(n,4+Math.floor((f-96)/8),f%8)
  s.rim(0xffdf8f,128)
}
s.save('forester')

const bed=new Stage(28,32,2,1,[14,25])
bed.folk=true           // the size it has in the forester's hands
for(let i=0;i<2;i++){
  bed.frame(i)
  bed.ellipse(0,0,7,2,soil)
  sapling(0,-1,1,!i,bed)
  bed.rim(0xffdf8f,128)
}
bed.save('held_sapling')
