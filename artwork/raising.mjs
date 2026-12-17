import {actor,at,rivet,shaft,sheet,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,ease,mix,point} from './yard.mjs'

const soil=0x66332b,dirt=0xa0522b,clay=0xcc823e
function scoop(s,n,f){
  const u=f/16
  const down=ease(.03,.35,u),lift=ease(.4,.60,u),cast=ease(.56,.73,u)
  const reset=ease(.72,1,u)
  const bend=down-lift,reach=cast-reset
  const a=[round(2+bend*3+reach*3),round(-21+10*bend+3*reach)]
  const tip=[round(14+reach*10),round(-8+10*bend-6*reach)]
  const b=point(a,tip,.45)
  const angle=Math.atan2(tip[1]-a[1],tip[0]-a[0])
  const p=(u,v)=>[round(tip[0]+u*cos(angle)-v*sin(angle)),round(tip[1]+u*sin(angle)+v*cos(angle))]
  actor(s,n,6,f,[0,0],{near:a,far:b,lean:3*bend+3*reach,dip:5*bend,nod:bend,step:f>11,grips:2},a=>{
    shaft(s,point(a,tip,-.22),tip,sun,light)
    s.poly([p(-5,-3),p(-1,-3),p(1,-2),p(1,2),p(-1,3),p(-5,3)],steel,ink)
    s.line(...p(-4,1),...p(0,1),silver)
    s.line(...p(-3,-2),...p(0,-2),shine)
    if(u>=.3&&u<.65){
      s.ellipse(tip[0]-2,tip[1]-2,4,2,soil)
      s.ellipse(tip[0]-2,tip[1]-3,3,1,dirt)
      s.line(tip[0]-2,tip[1]-4,tip[0],tip[1]-4,clay)
    }
    if(u>=.58){
      for(let j=0;j<12;j++){
        const d=ease(.58+j*.004,.97,u)
        const x=round(17+(4+j*.83)*d+j%3)
        const y=round(mix(-12,1,d)-sin(d*3.14)*(3+j*.37))
        s.line(x,y,x+1,y,j%3?soil:sun);s.dot(x,y+1,dirt)
      }
    }
  })
}

function plank(s,a,b){
  const [x,y]=a,[u,v]=b
  s.poly([[x,y-3],[u,v-3],[u,v+2],[x,y+2]],oak,ink)
  s.line(x+1,y-2,u-1,v-2,light);s.line(x+1,y-1,u-1,v-1,sun)
  s.line(x+5,y,u-5,v,0xc96a32)
  for(const z of [x+3,u-3])rivet(s,z,z===x+3?y:v)
}

function carpenters(s,n,f){
  // The frame turns around its bottom sill. Its top edge follows both
  // pairs of hands as the studs rise from the ground in front of them.
  const u=f/47
  const grasp=ease(.04,.19,u)-ease(.75,.89,u)
  const angle=ease(.14,.74,u)*tau*.25
  const cx=round(3*cos(angle))
  const y=round(-4-23*sin(angle)+8*cos(angle))
  const top=(x)=>[x+cx,y]
  const foot=(x)=>[x,-4]
  const size=19
  const build=()=>{
    plank(s,foot(-size),foot(size))
    for(const a of [-16,0,16])shaft(s,foot(a),top(a))
    shaft(s,foot(-13),top(-3),oak,sun);shaft(s,foot(12),top(3),oak,sun)
    plank(s,top(-size),top(size))
  }
  build()
  for(const right of [false,true]){
    const sign=right?1:-1
    const px=round(sign*(30-5*grasp))
    const py=round(4+3*cos(angle))
    const a=point([px-sign*4,py-11],top(sign*17),grasp)
    const b=point([px-sign*7,py-13],top(sign*12),grasp)
    actor(s,n,right?1:6,f,[px,py],{near:a,far:b,lean:1+3*grasp,dip:round(cos(angle)*6*grasp),nod:cos(angle),left:right,grips:2,step:u<.1||u>.87},()=>{})
  }
  if(f>34){
    const shift=round((u-.72)*30)
    for(const x of [-16,16])for(let i=0;i<Math.min(3,shift);i++){
      s.line(x-2+i,y-2,x+i,y+3,wood)
      s.line(x-1+i,y-2,x+1+i,y+3,light)
    }
  }
}

function crank(s,n,f){
  // Axle at (-10,-15). Keep the wrist attached through an entire turn.
  const angle=f*tau/16
  const r=[-10+round(cos(angle)*5),-15+round(sin(angle)*5)]
  actor(s,n,13,f,[0,0],{near:r,far:[-9,-14],left:true,lean:1-cos(angle),dip:sin(angle),grips:1},()=>{
    s.ellipse(-10,-15,6,6,ink);s.ellipse(-10,-15,5,5,sun);s.ellipse(-10,-15,4,4,wood)
    for(let i=0;i<3;i++)s.line(-10,-15,-10+4*cos(angle+i*tau/3),-15+4*sin(angle+i*tau/3),light)
    shaft(s,[-10,-15],r,iron,silver)
    rivet(s,-10,-15)
  })
}

function mason(s,n,f){
  const a=ease(0,5,f),b=ease(5,12,f),lean=sin(f*tau/16)
  const x=round(-7-5*a),y=round(-8-9*a+10*b)
  const r=[x-4,y],l=[x+4,y]
  actor(s,n,7,f,[0,0],{near:l,far:r,left:true,lean:2+lean,dip:3-2*lean,grips:2},()=>{
    s.poly([[x-6,y-3],[x+2,y-6],[x+6,y-3],[x+6,y+2],[x-3,y+4],[x-6,y+2]],0x907c75,ink)
    s.poly([[x-5,y-3],[x+2,y-5],[x+5,y-3],[x-1,y]],0xe6c590)
    s.line(x-4,y-2,x-1,y,shine)
  })
}

function receiving(s,n,f){
  // Lean over the lip and draw the slung parcel across the deck with
  // both hands. The final pose releases it and returns to a safe stance.
  const forward=ease(0,8,f)-ease(24,31,f)
  const bring=ease(13,24,f)
  const arc=sin(Math.PI*bring)
  const x=-12+8*bring,y=-10-3*arc
  const a=point([-4,-16],[x+2,y+1],forward)
  const b=point([-7,-15],[x-3,y-1],forward)
  actor(s,n,4,f,[0,0],{near:a,far:b,lean:(4-3*bring)*forward,dip:5*forward-2*arc,
    nod:forward,left:true,grips:2},()=>{})
}

function draw(s,n,f){
  if(f<32)at(s,0,0,()=>scoop(s,n,f%16),f>=16)
  else if(f<80)carpenters(s,n,f-32)
  else if(f<96)crank(s,n,f-80)
  else if(f<112)at(s,0,0,()=>mason(s,n,f-96),true)
  else receiving(s,n,f-112)
}

sheet('raising',144,draw)
