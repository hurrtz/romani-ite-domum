import {actor,at,sheet,shaft,ink,wood,oak,sun,light,shine,tau,round,sin,cos,ease,mix,point} from './yard.mjs'
import {bench} from './workyard.mjs'
import {baking} from './shoreline.mjs'

// The fire is part of the masonry. The frame is registered against
// the measured oven mouth of each house instead of the centre of its lot.
const flour=0xfff0cc,crust=0xe28528
function loaf(s,x,y,t,golden=false,inside=0){
  const press=t<.21?round(2*cos(t*tau*17)):0
  at(s,x,y,()=>s.fine(()=>{
    const w=8+press-round(2*inside),h=5-press-round(inside)
    s.ellipse(0,-4,w,h,ink)
    s.ellipse(0,-4,w-1,h-1,golden?0x9c461e:0xd19c63)
    s.ellipse(0,-5,w-2,h-2,golden?crust:flour)
    s.line(-w+4,-h-1,2,-h-2,golden?light:0xfffffb)
    if(golden||t>.18)for(const d of [-3,1])s.line(d,-4,d+3,-8,golden?shine:0xcfa665)
  }))
  if(golden&&inside<.85){
    const u=(t*8+x*.05+5)%1
    const a=round(x+sin(7*u)*2),b=round(y-5-u*10)
    s.line(a,b,a+1,b-2,0xfffcf4,round(182*(1-u)))
  }
}

function fire(s,t,mouth){
  at(s,...mouth,()=>s.fine(()=>{
    s.ellipse(0,0,9,7,0xf54718,128)
    s.ellipse(0,1,7,5,0xff8122)
    for(let i=-5;i<=5;i++){
      const h=round(4+3*sin(t*tau*10+i*.74)+sin(i*2-t*234))
      s.line(i,2,i,Math.max(-5,2-h),i%2?0xffdc4f:0xffae33)
      s.dot(i,2,0xffeb9c)
    }
  }))
}

function bakery(s,n,f,t){
  bench(s,2,-10,12,11)
  s.fine(()=>{
    for(let i=0;i<34;i++)s.dot((i*37)%43-17,-23-(i*7)%4,flour)
  })
  if(!f)return
  // Two loaves per sack. Push one in, bring the empty blade back for
  // the other. At the end take out both, in the reverse order.
  const strokes=[ease(.183,.308,t),ease(.317,.421,t),ease(.428,.55,t),
    ease(.55,.588,t),ease(.59,.626,t),ease(.633,.755,t),ease(.76,.858,t),ease(.861,.978,t)]
  const stroke=strokes.reduce((a,b,i)=>a+b*(i%2?-1:1)*(i===3||i===4?.36:1),0)
  const moving=ease(.133,.182,t)-ease(.967,.999,t)
  const reach=round(13*strokes.reduce((a,b)=>a+b,0))
  const inner=t>=.312&&t<.859
  const rest=[inner?6:-3,-13]
  const mouth=baking[n].slot
  const seat=point(rest,mouth,stroke)
  seat[1]+=2*stroke-3*sin(Math.PI*stroke)
  const foot=[round(17-24*stroke+rest[0]*(1-stroke)*moving*.55),round(6+3*moving)]
  const bounce=sin(t*tau*17)
  const elbow=[foot[0]-7,foot[1]-15]
  const ratio=5/Math.max(7,elbow[0]-seat[0])
  const near=point([6+2*bounce,-14+2*bounce],elbow,moving)
  const far=point([1+bounce,-14+bounce],point(elbow,seat,ratio),moving)
  const tail=point(elbow,seat,-6/Math.max(7,elbow[0]-seat[0]))
  if(t>.28&&t<.89)fire(s,t,mouth)
  const blade=9-round(stroke*4)
  if(moving>0){
    at(s,...seat,()=>s.fine(()=>{
      const x=2*blade
      s.poly([[-x,-2],[-x+5,-6],[x,-6],[x+2,-1],[x,1],[-x+4,3]],oak,ink)
      s.line(-x+5,-3,x,-5,light);s.line(-x+6,0,x-3,-2,sun)
    }))
  }
  for(const other of [false,true]){
    const hidden=other?t>=.552&&t<.63:t>=.312&&t<.859
    if(hidden)continue
    const [x,y]=other===inner?seat:[other?6:-3,-13]
    loaf(s,x,y,t,t>.6,other===inner?stroke:0)
  }
  actor(s,n,21,reach,foot,{near,far,left:true,grips:2,step:stroke>0&&stroke<1,
    lean:2+moving*2,nod:2,dip:1+(t<.17?bounce:0)},()=>{
    if(moving>0)s.fine(()=>{
      const extended=[seat[0]+4,seat[1]]
      const last=point(extended,tail,moving)
      shaft(s,extended.map(v=>round(2*v)),last.map(v=>round(2*v)))
    })
  })
}

sheet('baking',176,bakery)
