import {actor,at,cues,sheet,shaft,ink,wood,oak,sun,light,iron,steel,silver,shine,round,sin,cos,ease,mix,point,tau} from './yard.mjs'
import {coals,blend} from './fire.mjs'
import {layouts} from './aprons.mjs'
import {origins} from './metals.mjs'

const bench=layouts.kiln
const frames=288
const pits=origins.kiln.map(p=>p.map((v,i)=>v-bench.at[i]))

function woodpile(s,[x,y],size=1){
  s.fine(()=>{
    const a=round(2*x),b=round(2*y),w=round(14*size)
    for(const [dx,dy] of [[0,-3],[3,1],[1,-10]]){
      const u=a+dx,v=b+dy
      s.rect(u-w-1,v-4,2*w+1,9,ink)
      for(let j=0;j<7;j++){
        s.line(u-w,v-3+j,u+w,v-3+j,[sun,light,sun,oak,oak,wood,wood][j])
        if(j===2||j===4)s.line(u-w+1,v-3+j,u,v-3+j,j===2?oak:wood)
      }
      s.ellipse(u+w,v,4,4,ink);s.ellipse(u+w,v,3,3,light)
      s.ellipse(u+w,v,2,2,sun);s.dot(u+w,v,oak)
    }
  })
}

function creel(s,[x,y]){
  at(s,x,y,()=>s.fine(()=>{
    s.ellipse(0,12,16,5,0x211c33,122)
    s.poly([[-14,0],[14,0],[11,12],[0,15],[-11,12]],iron,ink)
    for(let i=-11;i<12;i++){
      const lo=round(13-Math.abs(i)*.27)
      s.line(i,2,i,lo,i%4===0?wood:i>3?oak:i<0?sun:oak)
      s.dot(i,lo-4,i%4===0?sun:wood)
      s.dot(i,lo-3,i%4===0?oak:light)
    }
    s.ellipse(0,0,14,4,ink);s.ellipse(0,-1,13,3,light)
    s.ellipse(0,0,12,3,wood);s.ellipse(0,-1,11,2,ink)
  }))
}

function briquettes(s,[x,y],temp=0){
  s.fine(()=>{
    for(const [i,j] of [[-5,-3],[1,-6],[5,-3],[-1,-1]]){
      const a=round(x*2)+i,b=round(y*2)+j
      s.poly([[a-4,b-2],[a-1,b-5],[a+3,b-3],[a+4,b],[a+1,b+2],[a-4,b+1]],0x26202e,0x191428)
      s.line(a-3,b-2,a,b-3,blend(0x687187,0xff8421,temp))
      s.line(a-1,b-1,a+2,b-2,blend(0x444457,0x8c3132,temp))
    }
  })
}

function rake(s,head,tail){
  s.fine(()=>{
    const [x,y]=head.map(v=>round(2*v))
    shaft(s,[x,y],tail.map(v=>round(2*v)),wood,sun)
    shaft(s,[x-4,y-2],[x+5,y+2],iron,steel)
    for(let j=-1;j<2;j++){
      const u=x+j*4,v=y+j*2
      s.line(u,v,u+1,v+6,ink);s.line(u+1,v,u+2,v+5,silver)
    }
  })
}

const baskets=Array.from({length:3},(_,i)=>[bench.sift[0]+16*i,bench.sift[1]+3*i])
const thrusts=[.28,.35,.42,.49]

function yard(s,n,f,t,active){
  const hole=pits[n]
  const warm=ease(.17,.24,t)-ease(.48,.8,t)
  // The kiln mouth is painted into the masonry. All loose wood
  // disappears into this opening before the first rake stroke.
  if(active&&f)coals(s,hole,t,.34+.61*warm,5)
  if(!active||!f){
    rake(s,[-20,-5],[3,-22])
    if(f&&t<.17)woodpile(s,[8,-1])
  }else if(t<.217){
    const lift=ease(.005,.04,t)
    const walk=ease(.025,.149,t),feed=ease(.134,.197,t)
    const x=round(22-24*walk)
    const y=round(4-3*walk)
    const post=point([x-9,y-14],[hole[0]+9,hole[1]],feed)
    const pos=point([12,-3],post,lift)
    const near=[x-6-4*feed,y-9-6*lift]
    const far=[x-11-2*feed,near[1]-1]
    actor(s,n,6,f,[x,y],{near,far,left:true,grips:2,lean:3,dip:5-3*lift,step:walk>0&&walk<1},()=>{
      if(feed<1)woodpile(s,point(pos,hole,feed),1-feed)
    })
  }else{
    const draw=thrusts.reduce((p,k)=>p+ease(k-.033,k,t)-ease(k,k+.033,t),0)
    const batch=Math.min(2,Math.floor(Math.max(0,(t-.52)/.16)))
    const u=(t-.52-batch*.16)/.16
    const load=ease(.1,.6,u)
    const release=ease(.66,.98,u)
    const travel=load-release
    const basket=baskets[batch]
    const x=round(-2+draw*3+(basket[0]+17)*travel)
    const y=round(1+(2*batch-1)*travel)
    const turn=ease(.216,.255,t)
    const work=point([hole[0]+4*draw,hole[1]+2*draw],[basket[0],basket[1]-4],travel)
    const head=point([-20,-5],work,turn)
    head[1]-=4*sin(load*Math.PI)+6*sin(release*Math.PI)
    const near=[x-5-3*draw,y-18+3*draw+travel*5]
    const diff=Math.max(4,near[0]-head[0])
    const far=point(near,head,6/diff)
    const tail=point(near,head,-6/diff)
    actor(s,n,6,f,[x,y],{near,far,left:true,step:travel>0&&travel<1,
      lean:1+3*draw+2*travel,dip:1+4*draw+4*travel,nod:1,grips:2},()=>{
      rake(s,head,tail)
      if(u>.07&&u<.68)briquettes(s,point(head,basket,ease(.56,.68,u)),1-load)
    })
  }
  for(const [i,pos] of baskets.entries()){
    creel(s,pos)
    if(t>=.52+.16*(i+.68))briquettes(s,pos)
  }
}

sheet('charcoal',frames,(s,n,f,t)=>yard(s,n,f,t,true),(s,f,t)=>yard(s,0,f,t,false))
cues('charcoal',frames,[['planks',.02],['fire',.187],...thrusts.map(t=>['rake',t]),['fire',.535],
  ...baskets.map((_,i)=>['sift',.52+.16*(i+.68)])])
