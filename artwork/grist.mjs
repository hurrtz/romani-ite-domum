import {actor,at,sheet,shaft,rivet,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,ease,point} from './yard.mjs'
import {bench} from './workyard.mjs'

const meal=0xfff8d7, wheat=0xffba24, sand=0xe6b670

// A small open pair of millstones. A wooden shoe from the left feeds
// the eye of the runner. Four turns of that stone per batch.
function stones(s,t){
  s.ellipse(-4,3,18,4,0x211c33,122)
  bench(s,-4,-9,12,12)
  bench(s,-22,-12,6,13)
  at(s,-4,-11,()=>s.fine(()=>{
    s.rect(-22,-7,45,11,ink)
    for(const h of [2,-6]){
      s.ellipse(0,h,22,6,ink)
      s.ellipse(0,h-2,21,5,iron)
      s.ellipse(-2,h-3,18,5,steel)
      s.rect(-21,h-7,43,6,iron)
      s.rect(-20,h-7,27,6,steel)
      s.ellipse(0,h-7,22,6,ink)
      s.ellipse(0,h-7,21,5,silver)
      for(let j=0;j<12;j++){
        const a=t*tau*(h<0?4:0)+j*tau/12
        const x=round(cos(a)*20),y=round(sin(a)*5)+h-7
        if(h<0)s.line(cos(a+.38)*8,sin(a+.38)*2+h-7,x,y,j%3?steel:iron)
        if(sin(a)>0){
          s.line(x,y+2,x+1,y+5,iron)
          if(x<0)s.line(x-1,y+2,x,y+5,silver)
        }
      }
    }
    s.ellipse(0,-13,6,2,ink)
    s.rect(-2,-24,5,12,ink);s.rect(-1,-23,2,10,steel)
    s.line(-1,-23,-1,-17,shine)
    s.line(-30,-8,-30,-44,ink)
    s.rect(-29,-44,5,29,wood);s.line(-29,-44,-29,-14,sun)
    s.poly([[-33,-44],[5,-44],[1,-28],[-9,-28],[-21,-30]],oak,ink)
    s.poly([[-33,-44],[-21,-49],[9,-49],[5,-44]],wood,ink)
    s.line(-32,-43,3,-43,light)
    s.line(-28,-39,2,-39,wood)
    s.line(-28,-38,2,-38,sun)
    s.line(-13,-42,-10,-31,wood);s.line(-12,-42,-9,-31,sun)
    s.rect(-11,-32,13,4,ink);s.line(-9,-31,1,-31,sun)
    // Flour chute on the outward edge of the casing.
    s.poly([[8,-4],[17,-6],[29,-2],[18,1]],wood,ink)
    s.line(9,-3,18,0,light);s.line(16,-5,28,-1,sun)
    for(let i=0;i<32;i++)s.dot((i*23)%40-19,4+(i*7)%4,i%4?steel:iron)
  }))
}

function bag(s,x,y,t){
  const full=ease(.275,.747,t),knot=ease(.741,.827,t)
  const w=round(8+5*full),neck=round(8-5*knot)
  at(s,x,y,()=>s.fine(()=>{
    s.poly([[-neck,-9],[neck,-9],[w,-2],[w-1,8],[w-6,11],[4-w,11],[-w,7],[-w,-2]],0x95513a,ink)
    s.ellipse(-1,1,w-2,9,sand);s.ellipse(-4,0,w-6,7,0xfed48a)
    s.line(2-w,0,4-w,-7,light)
    s.line(w-3,1,w-5,8,oak)
    if(full>.46)s.ellipse(-2,3,5,3,meal)
    s.ellipse(0,-9,neck+1,3,ink)
    s.ellipse(0,-10,neck,2,full>.8?meal:wood)
    if(knot>0){
      s.poly([[-6,-15],[6,-15],[2,-9],[-2,-9]],light,wood)
      s.line(-5,-15,3,-15,meal)
      s.rect(-4,-10,10,3,wood);s.line(-3,-10,4,-10,sun)
      s.line(4,-9,7,-4,wood)
    }
  }))
}

function grind(s,n,f,t){
  stones(s,f?t:0)
  if(!f){
    shaft(s,[-15,-16],[-20,-13],iron,steel)
    rivet(s,-15,-16)
    return
  }
  const pouring=ease(.06,.182,t)-ease(.416,.54,t)
  const scoop=point([-22,-16],[-16,-30],pouring)
  const shaking=sin(t*tau*9)
  scoop[1]+=shaking*pouring*.9
  const bar=ease(.515,.59,t)-ease(.88,.968,t)
  const hand=[-20,-13+3*shaking*bar]
  const near=point([scoop[0]-5,scoop[1]+3],hand,bar)
  const far=point([scoop[0]-1,scoop[1]+3],[-17,-19],bar)
  actor(s,n,5,f,[-34+5*pouring+6*bar,1-3*pouring],{near,far,lean:2+3*pouring,nod:1+bar,dip:1+shaking*bar,grips:2},()=>{
    at(s,...scoop,()=>s.fine(()=>{
      const angle=pouring*.68
      const p=(u,v)=>[cos(angle)*u-sin(angle)*v,sin(angle)*u+cos(angle)*v]
      s.poly([p(-13,-6),p(12,-6),p(9,6),p(-10,6)],oak,ink)
      s.line(...p(-12,-4),...p(11,-4),light)
      s.line(...p(-11,1),...p(9,1),wood)
      s.line(...p(-11,2),...p(9,2),sun)
      if(t<.42){
        const h=round(6*(1-ease(.15,.43,t)))
        for(let i=-9;i<11;i++)s.line(...p(i,-6),...p(i,-6-h*(1-i*i*.008)),i%3?wheat:light)
      }
    }))
    shaft(s,[-15,-16],hand,iron,steel)
    rivet(s,-15,-16)
  })
  s.fine(()=>{
    if(t>.126&&t<.438)for(let i=0;i<16;i++){
      const u=(t*14+i/16)%1
      s.rect(-21+i%6+round(3*u),-55+round(9*u),2,2,i%5?wheat:shine)
    }
    if(t>.188&&t<.62)for(let i=0;i<8;i++){
      const u=(t*16+i/8)%1
      s.rect(-14+i%4,-49+round(u*13),2,2,i%3?wheat:sun)
    }
  })
  // Hold the sack under the chute, cinch the neck and carry it away.
  const inbound=ease(.015,.248,t),outbound=ease(.895,.99,t)
  const travel=inbound-outbound
  const lift=ease(.788,.824,t),turn=ease(.816,.9,t)
  const knot=ease(.722,.76,t)-ease(.8,.844,t)
  const step=round(5*(inbound+outbound))
  const bounce=sin(step*tau/4)*Math.sin(travel*Math.PI)
  const sack=[32-21*travel+24*turn, -12+10*travel-9*lift*travel+bounce+2*sin(turn*Math.PI)]
  const feet=[44-20*travel,3+travel]
  const grip=[sack[0]+(5-3*knot)*(1-2*turn),sack[1]-4]
  const support=[sack[0]-(1-2*turn)+2*knot,sack[1]-5-2*knot]
  actor(s,n,12,step,feet,{near:grip,far:support,left:turn<.5,grips:2,step:travel>0&&travel<1,
    dip:travel*(1-lift)*6+1,nod:1+2*knot,lean:3+2*travel},()=>{
    bag(s,...sack,t)
    if(t>=.269&&t<.732)s.fine(()=>{
      for(let i=0;i<23;i++){
        const u=(t*13+i/23)%1
        const x=round(18+u*5)+i%4-2
        s.rect(x,-23+round(u*u*10),2,2,i%4?meal:sand)
        if(i%3===0)s.dot(x+round(9*sin(i+u*2)),round(-17-u*13),meal,162)
      }
    })
  })
}

sheet('grinding',144,grind)
