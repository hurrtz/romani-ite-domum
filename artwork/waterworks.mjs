import {actor,sheet,ink,wood,oak,sun,light,steel,silver,shine,tau,round,sin,cos,ease,mix,point} from './yard.mjs'
import {drawWells} from './waterfront.mjs'
import {SMALL} from './scale.mjs'

const blue=0x187cac,aqua=0x51d4ec,foam=0xebffff
function cord(s,a,b){
  const [x,y]=a.map(v=>2*v),[u,v]=b.map(v=>2*v)
  const dx=Math.abs(u-x)<Math.abs(v-y)?1:0,dy=1-dx
  s.line(x+dx,y+dy,u+dx,v+dy,ink)
  s.line(x-dx,y-dy,u-dx,v-dy,wood)
  s.line(x,y,u,v,light)
}

// A stave bucket pivots around its bail. Brush the water line over the
// part still below the surface until the last of the wood clears the rim.
function pail(s,[x,y],angle,wet,edge){
  const c=cos(angle),d=sin(angle)
  const p=(u,v)=>[2*x+c*u-d*v,Math.min(edge,2*y+c*v+d*u)]
  const line=(u,v,a,b,col)=>s.line(...p(u,v),...p(a,b),col)
  const ring=(v,col)=>{
    line(-8,v,-3,v+2,col);line(-3,v+2,4,v+2,col);line(4,v+2,8,v,col)
  }
  s.poly([p(-9,-5),p(9,-5),p(7,6),p(3,8),p(-4,8),p(-7,6)],oak,ink)
  for(const a of [-6,-2,2,6]){
    line(a,-5,a*.81,6,wood);line(a-1,-5,a*.81-1,5,a>1?oak:sun)
  }
  for(const v of [-2,3]){
    ring(v+1,ink);ring(v,steel);line(-6,v,-2,v+1,silver)
  }
  s.poly([p(-9,-5),p(-3,-8),p(5,-8),p(9,-5),p(4,-2),p(-4,-2)],ink)
  s.poly([p(-7,-5),p(-3,-7),p(4,-7),p(7,-5),p(4,-4),p(-3,-4)],wet?blue:wood)
  line(-7,-4,-2,-3,light);line(-2,-3,5,-3,sun)
  if(wet)line(-4,-6,3,-6,aqua)
  return [p(7,-5).map(v=>v*.5),p(-8,-3).map(v=>v*.5),p(8,-3).map(v=>v*.5)]
}

function splash(s,from,where,u){
  const [x,y]=from.map(v=>2*v),[a,b]=where.map(v=>2*v)
  const start=ease(.77,.83,u),end=ease(.58,.65,u)
  for(let i=round(start*22);i<round(end*22);i++){
    const t=i/22,streak=(i-round(u*180))%6===0
    const px=mix(x,a,1-(1-t)**2),py=mix(y,b,t*t)
    s.rect(round(px)-2,round(py),4,2,blue)
    s.line(px-1,py,px+1,py,streak?foam:aqua)
  }
  if(end===1&&start<1){
    s.ellipse(a,b,6,2,blue)
    for(let i=0;i<8;i++){
      const t=(u*12+i*.38)%1
      s.dot(a+(i%2?-1:1)*t*(4+i),b-18*t*(1-t)-(i%3),i%3?aqua:foam)
    }
  }
}

function water(s,n,f,t){
  const well=drawWells[n]
  // Face the trough. The actor and both ropes reflect with the building.
  const trough=[Math.abs(well.trough[0]),well.trough[1]-12]
  // The scene shrinks with the worker about the trough. Project the fixed
  // crossbeam and waterline back into that plane before tying the cord.
  const wheel=[trough[0]*(1-1/SMALL),trough[1]+(well.pulley[1]-well.trough[1])/SMALL]
  const waterline=round(2*(trough[1]+(-14.5-well.trough[1])/SMALL))
  const centre=round(2*wheel[0])
  const u=f?3*t%1:0
  const lift=ease(.08,.38,u)-ease(.84,.995,u)
  const swing=ease(.29,.55,u)-ease(.78,.96,u)
  const turn=ease(.47,.64,u)-ease(.73,.82,u)
  const carry=point([wheel[0],waterline/2+4-10*lift],[trough[0]-6,trough[1]-11],swing)
  carry[0]+=sin(lift*Math.PI)*1.5
  const hook=[carry[0]-turn*2,carry[1]-6]
  const low=1-lift
  const reach=sin(u*tau*2.7)*(1-swing)
  const near=point([28,-11+4*reach],[25+4*turn,-14+5*turn],swing)
  const far=point([24,-17+3*reach],[21+2*turn,-16+6*turn],swing)
  const foot=[36-2*swing,5+2*swing]
  const draw=()=>s.fine(()=>{
    cord(s,[wheel[0]-1.5,wheel[1]],hook)
    // A guide rope tied low on the left stave lifts the base.
    const tip=[carry[0]-3*cos(turn*1.12)-2*sin(turn*1.12),carry[1]-3*sin(turn*1.12)+2*cos(turn*1.12)]
    if(f)cord(s,[tip[0],Math.min(-27+45*swing,tip[1])],near)
    const [rim,l,r]=pail(s,carry,turn*1.12,u<.68||u>.96,waterline+(5-waterline)*swing)
    for(const point of [l,r]){
      s.line(2*point[0]+1,2*point[1],2*hook[0]+1,2*hook[1],ink)
      s.line(2*point[0],2*point[1],2*hook[0],2*hook[1],silver)
    }
    if(f){
      cord(s,[wheel[0]+1.5,wheel[1]],far)
      if(u>.58&&u<.83)splash(s,rim,trough,u)
    }else{
      cord(s,[wheel[0]+1.5,wheel[1]],[9,-29])
      s.line(18,-58,20,-55,light)
    }
    if(low>0){
      const base=waterline
      s.ellipse(centre,base,10,round(low*2),0x226a88,216)
      s.line(centre-8,base,centre-4,base+1,aqua)
      s.line(centre+4,base+1,centre+9,base,foam)
      if(f){
        const r=round(11+4*low)
        for(let i=0;i<17;i++)s.dot(centre+r*cos(i*.37),base+4*sin(i*.37),i%5===1?foam:aqua,180)
      }
    }
    const a=lift*5+turn*3,y=2*wheel[1]
    s.ellipse(centre,y,3,3,ink)
    s.line(centre-3*cos(a),y-3*sin(a),centre+3*cos(a),y+3*sin(a),steel)
    s.dot(centre,y,shine)
  })
  if(f)actor(s,n,3,f,foot,{near,far,grips:2,lean:2+2*swing,nod:1+swing,left:true,dip:1+reach},draw)
  else draw()
}

sheet('drawing',224,water,null,false,18)
