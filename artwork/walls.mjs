import {actor,ink,wood,oak,sun,light,steel,shine,round,sin,cos,ease,point} from './yard.mjs'

const surface=[ink,light,sun,0xd37836,oak,wood,ink]

// Draw the grain along the timber. Keep the two knots at the same
// fraction of the length while its projected endpoints turn in space.
function timber(s,a,b,wide=false){
  const [x,y]=a.map(v=>round(2*v)),[u,v]=b.map(v=>round(2*v))
  const dx=u-x,dy=v-y
  const hor=Math.abs(dx)>Math.abs(dy)
  const p=(t,d)=>[round(x+dx*t)+(hor?0:d),round(y+dy*t)+(hor?d:0)]
  s.fine(()=>{
    const tones=wide?surface:[ink,sun,oak,wood,ink]
    for(const [i,c] of tones.entries()){
      const d=i-(tones.length-1)/2
      s.line(...p(0,d),...p(1,d),c)
    }
    for(const start of [.22,.67]){
      s.line(...p(start,0),...p(start+.08,0),wood)
      s.dot(...p(start,-1),light)
    }
  })
}

function peg(s,[x,y]){
  x=round(x*2);y=round(y*2)
  s.fine(()=>{
    s.ellipse(x,y,1.5,1.5,ink)
    s.dot(x,y,steel)
    s.dot(x-1,y-1,shine)
  })
}

export function carpenters(s,n,side,f){
  // First turn about the sill. Once upright, both partners take its
  // weight, pivot towards the corner, set it down and walk back.
  const raising=ease(13,40,f)*Math.PI/2
  const turn=ease(48,72,f)
  const lift=ease(41,49,f)-ease(70,76,f)
  const yaw=turn*side*Math.PI/4
  const cx=14*side*turn
  const cy=-4-2*turn-lift*2.7
  const foot=x=>[cx+x*cos(yaw),cy-x*.5*sin(yaw)]
  const top=x=>{
    const [u,v]=foot(x)
    return [u+1.5*cos(raising),v-23*sin(raising)+8*cos(raising)]
  }
  const sill=f===95
  if(f>1){
    for(const x of [-17,0,17])timber(s,foot(x),top(x))
    for(const sign of [-1,1])timber(s,foot(sign*15),top(sign*2))
    timber(s,foot(-19),foot(19),true)
    timber(s,top(-19),top(19),true)
    for(const x of [-17,0,17])for(const end of [foot,top])peg(s,end(x))
  }
  if(sill)return
  const kneel=ease(3,14,f)*cos(raising)
  const grip=ease(2,14,f)-ease(76,82,f)
  const back=ease(81,94,f)
  for(const sign of [-1,1]){
    const end=foot(sign*19)
    const home=[sign*26,9]
    const working=[end[0]+sign*(6+1.5*turn),end[1]+8+3*cos(raising)+lift*2.7]
    const [x,y]=point(home,working,ease(0,12,f)-back).map(round)
    const near=point([x-sign*4,y-13],top(sign*17),grip)
    const far=point([x-sign*7,y-14],top(sign*12),grip)
    const step=f>45&&f<75||f>81&&f<94
    actor(s,n,sign>0?1:6,f,[x,y],{
      near,far,lean:1+3.4*grip,dip:5*kneel+lift,nod:kneel,left:sign>0,
      grips:grip>.5?2:0,step
    },()=>{})
  }
}
