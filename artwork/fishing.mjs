import {worker,poses,grip,complexion} from './stage.mjs'
import {at as place,point,ease,round,cos,sin,tau} from './yard.mjs'

const ink=0x291e32, gold=0xffd26f, light=0xfff8ca, dark=0x442335
const cedar=0x93492b,oak=0xd77b3f, hemp=0xc9804f
const twice=([x,y])=>[round(x*2),round(y*2)]

function line(s,a,b,c,alpha=255){
  s.fine(()=>s.line(...twice(a),...twice(b),c,alpha))
}
function offset([x,y],dy){return [x,y+dy]}

function bench(s,at){
  // The aft legs and the short thwart are behind the fisher's knees.
  for(const d of [-1,1]){
    const a=at(-13,d*6,7),b=at(-13,d*6,17)
    for(let i=0;i<3;i++)s.line(a[0]+i,a[1],b[0]+i,b[1],[ink,oak,dark][i])
  }
  for(const [i,c] of [ink,cedar,oak,gold,dark].entries()){
    const z=15+i*.74
    s.poly([at(-16,-7,z),at(-10,-7,z),at(-10,7,z),at(-16,7,z)],c)
  }
  s.line(...at(-15,6,18),...at(-11,6,18),gold)
}

function shoal(s,x,y,t){
  place(s,x,y,()=>s.fine(()=>{
    const rise=round(4*sin(t*2.7))
    s.poly([[-1,-1],[3,0],[4,6],[1,12],[2,18+rise],[-2,15],[-7,16+rise],[-3,11],[-5,4]],0x235671,ink)
    s.ellipse(-1,5,4,5,ink);s.ellipse(-1,5,3,4,0x357486)
    s.line(-3,4,-2,9,0x64ced1);s.line(-2,3,-1,7,0xc0fbdd)
    s.line(0,4,1,1,light);s.dot(1,3,ink)
    s.line(1,6,4,9,0xff9451);s.line(-2,11,-4,14,0x6dccd7)
    s.dot(-2,6,light)
  }))
}

function reel(s,origin,near,angle,landing,at,culture,f){
  const down=at(10,0,0)[1]>0
  const p=[origin[0]+near[0],origin[1]+near[1]]
  const rod=(u)=>[p[0]+u*cos(angle),p[1]-u*sin(angle)+Math.pow(u/39,2)*4.5]
  const tip=rod(39)
  for(let i=-5;i<39;i++){
    const a=rod(i),b=rod(i+1)
    for(const [dy,c] of [[.5,dark],[0,i<10?cedar:hemp],[-.5,i<10?oak:gold]]){
      if(i>21&&dy<0)continue
      line(s,offset(a,dy),offset(b,dy),c)
    }
    if(i===2||i===15||i===32)s.dot(...a,light)
  }
  const bob=point(down?[24,15]:[39,-2],at(13,2,23),landing)
  bob[1]-=sin(Math.PI*landing)*21
  const mid=point(tip,bob,.53)
  mid[0]+=.9*cos(f*tau/8)
  line(s,tip,mid,light,246);line(s,mid,bob,light,246)
  if(landing>0)shoal(s,...bob,f)
  else{
    s.ellipse(...bob,2,1,ink)
    s.dot(...bob,0xfc6435);s.dot(bob[0],bob[1]-1,light)
  }
  const skin=complexion(culture,1)
  grip(s,rod(5),skin,false)
  grip(s,p,skin)
}

// The two halves of one cast use sixteen poses. Pull the rod back as
// the float rises, then turn the wrists towards the onboard basket.
export function skiff(s,culture,type,at,frame){
  const f=type===8?frame+8:frame
  bench(s,at)
  if(!type)return
  const origin=at(-14,2,7).map(round)
  const cast=type===2||type===8
  const out=ease(0,3,f),pull=ease(9,13,f),land=ease(10,15,f)
  const heave=pull-ease(13,16,f)
  const beat=frame*tau/8
  const angle=.29+(1-out)*.72+.65*heave+.03*cos(beat)
  const near=cast?[round(4+3*out-3*heave),round(-15-6*heave+sin(beat))]:[-4,-13+round(sin(beat))]
  const far=cast?[near[0]+round(cos(angle)*5),near[1]-round(sin(angle)*5)]:[7,-18+round(cos(beat))]
  const lean=cast?2*out-4*heave:sin(beat)*.6
  const [x,y]=origin
  const tiller=at(-31,5,16)
  const start=[x+near[0],y+near[1]]
  const end=[x+far[0],y+far[1]]
  if(!cast)line(s,end,at(7,0,34),light)
  place(s,x,y,()=>worker(s,culture,1,0,poses.stir,frame,false,{
    sit:true,near,far,lean:round(lean),dip:cast?round(-heave):0,nod:0,raised:true
  }))
  // Cast over the near side, over the gunwale and in front of the sail.
  if(cast)return ()=>reel(s,origin,near,angle,land,at,culture,f)
  for(let i=0;i<4;i++)line(s,offset(tiller,i*.5),offset(start,i*.5),[gold,oak,cedar,ink][i])
  line(s,end,at(1,6,13),hemp)
  grip(s,start,complexion(culture,1))
  grip(s,end,complexion(culture,1),false)
}

export function hamper(s,at){
  const [x,y]=at(13,2,9)
  place(s,x,y,()=>{
    s.poly([[-7,-6],[7,-6],[5,0],[-5,0]],cedar,ink)
    s.ellipse(0,-6,7,3,ink);s.ellipse(0,-6,6,2,gold)
    s.ellipse(0,-6,5,1,dark)
    for(let i=-4;i<=4;i+=2)s.line(i,-3,i,-1,i%4?oak:gold)
    s.line(-4,-2,5,-2,hemp)
  })
}
