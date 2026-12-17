import {actor,at,rivet,sheet,shaft,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,ease,mix,point} from './yard.mjs'
import {table,toolstroke,tap,flecks,carry} from './shopfloor.mjs'
import {pane} from './trade-props.mjs'

const hot=[0xab3030,0xff6820,0xffbc2c,0xffff8c]
const cool=[0x20617b,0x28a8b8,0x6cebe1,0xf2ffff]

function furnace(s,x,y,t){
  at(s,x,y,()=>{
    s.ellipse(2,0,18,4,0x211c33,103)
    s.rect(-13,-22,27,23,ink);s.ellipse(0,-22,13,11,ink)
    for(let j=0;j<8;j++){
      const w=j<6?12:j===6?10:7,h=-4*(j+1)
      for(let i=-w;i<=w;i++){
        const a=i+20+4*(j%2)
        const top=i<-6?0xffc079:i<6?0xd7754d:0x9e4341
        s.line(i,h,i,h+3,(a%8)?wood:ink)
        if(a%8){
          s.dot(i,h,top);s.line(i,h+1,i,h+2,i<-7?0xc15a34:i<5?0x9d3e2e:0x6a2f2c)
        }
      }
    }
    s.ellipse(0,-21,9,8,ink);s.rect(-9,-21,19,7,ink)
    s.ellipse(0,-21,7,6,0x20182d);s.rect(-7,-21,15,6,0x20182d)
    if(t>=0&&t<.62){
      for(let i=-7;i<=7;i++){
        const q=t*113+i*18
        const reach=round((7-Math.abs(i))*(.98+.43*sin(q)+.19*cos(i*11+t*91)))
        s.line(i,-15,i,-16-reach,hot[0])
        s.line(i,-15,i,-16-reach*.7,hot[1])
        s.line(i,-15,i,-16-reach*.4,hot[2])
        if(Math.abs(i)<4)s.dot(i,-17,hot[3])
      }
      s.ellipse(0,-18,6,2,hot[2])
      s.line(-5,-19,4,-19,hot[3])
    }
    s.rect(-13,-15,27,4,ink);s.rect(-12,-14,25,2,iron);s.line(-12,-14,8,-14,steel)
    s.rect(-14,-3,29,4,ink);s.line(-12,-2,13,-2,steel)
  })
}

function glass(s,n,f,t){
  furnace(s,16,-4,t)
  table(s,0,-10,14,12)
  if(!f)return
  if(t>.85){
    carry(s,n,f,t,22,9,.85,1,pane)
    return
  }
  const reach=ease(.01,.13,t)-ease(.18,.37,t)
  const set=ease(.405,.565,t)
  const q=t*tau*6
  const raise=ease(.56,.74,t)
  const tool=ease(.33,.51,t)
  const heat=ease(.46,.79,t)
  const size=ease(.16,.43,t)
  const x=round(14*reach-2-2*set)
  const y=round(-23-reach*2+set*6+(1-set)*sin(q))
  // The glassblower's lips stay on the pipe. Both palms roll around its
  // axis and the glazier steadies the hot end on a second rod.
  const worker=round(-30+14*reach+set*10)
  const mate=round(33-tool*13)
  const a=round(15-7*raise)
  const track=round(-25+4*tool-2*raise)
  actor(s,n,9,f,[mate,0],{near:[a+7,track],far:[a+4,track-2],lean:3,dip:2+sin(q+.7),nod:1,left:true,grips:2,step:t>.32&&t<.5},()=>{
    if(t<.67){
      const tip=point([13,-22],[x+5,y+4],tool)
      shaft(s,[a+8,track-1],tip,iron,silver)
      s.line(tip[0]-1,tip[1],tip[0]+4,tip[1],shine)
    }else{
      shaft(s,[a+6,track],[9,-14],iron,silver)
    }
  })
  const away=ease(.5,.62,t)
  const press=ease(.61,.68,t)-ease(.725,.79,t)
  const wrist=point([worker+9,-25+sin(q)],[worker+10+press*5,-17],away)
  const off=point([worker+16,-25-sin(q)],[worker+13,-20],away)
  actor(s,n,22,f,[worker,4],{near:wrist,far:off,lean:2+press*2,dip:1+3*away,nod:1,step:reach>0&&reach<1||set>0&&set<1,grips:2},()=>{
    if(t<.6){
      const end=[x-2-19*away,y-2*away]
      const mouth=[worker+6,-26+away*10]
      for(let i=0;i<3;i++)s.line(mouth[0],mouth[1]+i,end[0],end[1]+i,[ink,silver,iron][i])
    }else if(t<.74){
      shaft(s,wrist,[-4+press*7,-15],iron,silver)
      s.line(-6+press*7,-14,press*7,-14,shine)
    }
    if(t<.115)return
    if(t>=.74){
      at(s,0,-11,()=>pane(s))
      return
    }
    const p=hot.map((c,i)=>blend(c,cool[i],heat))
    if(t<.57){
      const rx=round(3+5*size),ry=round(3+3*size)
      s.ellipse(x,y,rx+1,ry+1,ink);s.ellipse(x,y,rx,ry,p[0])
      s.ellipse(x,y-1,rx-1,ry-1,p[1]);s.ellipse(x-1,y-2,rx-2,ry-2,p[2])
      s.line(x-2,y-ry+1,x+1,y-ry+1,p[3])
      s.dot(x+round(rx*.7*cos(q)),y+1,p[3])
    }else{
      const k=ease(.57,.74,t)
      const u=round(-18-k*11),v=round(-14-k*10)
      s.poly([[-10,u],[8,v],[9,-11],[-9,-16]],p[1],ink)
      s.poly([[-8,u+1],[7,v+1],[7,-13],[-8,-17]],p[2],p[0])
      s.line(-7,-18,0,u+4,p[3]);s.line(-8,u+1,7,v+1,p[3])
    }
  })
}
function blend(c,d,t){
  const channel=i=>round(mix(c>>i&255,d>>i&255,t))
  return channel(16)*65536+channel(8)*256+channel(0)
}

function block(s){
  s.ellipse(1,2,18,4,0x211c33,120)
  s.ellipse(0,0,11,3,ink)
  s.rect(-11,-9,23,10,ink)
  for(let i=-10;i<=10;i++)s.line(i,-9,i,1-(Math.abs(i)>8),i%4?i<-2?sun:oak:wood)
  s.line(-10,-3,10,-3,ink);s.line(-10,-4,10,-4,steel)
  s.poly([[-11,-8],[-6,-11],[-6,-13],[-12,-15],[-12,-19],[16,-19],[13,-16],[7,-14],[4,-14],[4,-11],[10,-9],[10,-8]],iron,ink)
  s.line(-10,-18,14,-18,silver);s.line(-11,-17,8,-17,steel);s.line(-10,-16,-4,-14,steel)
  s.line(-7,-9,8,-9,steel);rivet(s,-3,-12)
}

function strap(s,x,y,glow,len){
  const p=hot.map((c,i)=>blend([iron,steel,silver,shine][i],c,glow))
  s.rect(x,y-4,len,5,ink);s.rect(x+1,y-3,len-2,3,p[0])
  s.line(x+1,y-3,x+len-2,y-3,p[2]);s.line(x+1,y-2,x+len-2,y-2,p[1])
  for(const a of [x+2,x+len-4]){
    s.dot(a,y-2,ink);s.dot(a+1,y-1,p[3])
  }
}

function ironmonger(s,n,f,t){
  furnace(s,13,-5,t*.68)
  const breathe=sin(t*tau*9)
  const y=round(-21+breathe*5)
  const hand=[27,y]
  if(f)actor(s,n,6,f,[35,-1],{near:hand,far:[28,-21],left:true,dip:breathe*2+2,lean:2+sin(t*tau*3),nod:1},()=>{
    s.poly([[18,-20],[23,y-2],[29,y-1],[29,-14],[23,-13],[18,-17]],wood,ink)
    for(let j=0;j<3;j++)s.line(20,-19+j,28,mix(y,-14,j*.5),j?oak:light)
    shaft(s,[19,-22],hand)
  })
  block(s)
  if(!f)return
  const batch=Math.min(2,Math.floor(t*3))
  const u=t*3-batch
  const begin=ease(.0,.18,u)
  const finish=ease(.58,.765,u)
  const back=batch<2?ease(.77,1,u):0
  const glow=1-ease(.18,.765,u)
  const walk=1-begin-finish+back*2
  const x=round(-17+walk*14),p=round(4+Math.abs(walk)*3)
  const plate=round(7-13*begin-20*finish)
  const h=round(-23+4*begin+13*finish)
  const len=round(10+ease(.18,.58,u)*7)
  const m=toolstroke([-3,h-2],u*9)
  const hitting=u>.16&&u<.60
  const tong=[plate-6+back*32,h-2-back*15]
  const lift=round(m.down*2)
  actor(s,n,22,f,[x,p],{near:hitting?m.wrist:[x-3,p-15],far:tong,lean:hitting?2+lift:2,dip:hitting?lift:(finish-back)*6,nod:1,grips:2,step:walk!==0},()=>{
    shaft(s,tong,[tong[0]+9,tong[1]],iron,steel)
    strap(s,plate,h,glow,len)
    if(hitting){
      tap(s,m,true)
      if(m.down>.8)flecks(s,6,m.head,u*9,16,12,[light,hot[1],shine])
    }
  })
  for(let j=0;j<batch;j++)strap(s,-32+j,-1-j*3,0,17)
}
sheet('molten',160,glass)
sheet('fittings',144,ironmonger)
