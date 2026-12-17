import {actor,at,cues,sheet,shaft,rivet,beam,ink,wood,oak,sun,light,iron,steel,silver,shine,round,sin,cos,ease,mix,point,tau} from './yard.mjs'
import {coals,blend} from './fire.mjs'
import {table} from './shopfloor.mjs'
import {gold,grain} from './bullion.mjs'
import {layouts} from './aprons.mjs'

const bench=layouts.mint
const frames=272
const trays=[bench.coins,bench.second]
const heart=[bench.fire[0],bench.fire[1]+4]

function hearth(s,warm,t){
  at(s,-26,0,()=>{
    s.ellipse(0,0,13,4,0x211c33,122)
    beam(s,-8,0,5,12);beam(s,3,0,5,12)
    s.fine(()=>{
      s.poly([[-20,-34],[-15,-16],[12,-16],[20,-34]],iron,ink)
      for(let i=-16;i<=15;i+=5){
        const x=round(i*.72)
        shaft(s,[i,-32],[x,-19],oak,sun)
      }
      shaft(s,[-14,-18],[14,-18],iron,steel)
      s.ellipse(0,-32,20,6,ink);s.ellipse(0,-32,18,4,steel);s.ellipse(0,-31,17,3,ink)
      for(let x=-13;x<=12;x+=5)s.ellipse(x,-31+round(sin(x*9)),3,2,warm?0xff8622:iron)
    })
  })
  if(warm)coals(s,heart,t,.54+.29*sin(t*tau*9),12)
}

function coin(s,[x,y],flat,stamped,hot=0){
  const c=gold.map((v,i)=>blend(v,[0xae3231,0xff6226,0xff9825,0xffcd48,0xffffba][i],hot))
  const a=round(2*x),b=round(2*y),r=round(4+6*flat)
  s.fine(()=>{
    s.ellipse(a,b,r,5,ink);s.ellipse(a,b-2,r,5,c[1]);s.ellipse(a,b-3,r-1,4,c[3])
    if(flat>.45)s.line(a-r+2,b-4,a-1,b-6,c[4])
    if(stamped){
      s.ellipse(a,b-3,6,3,c[2])
      s.line(a-3,b-3,a+1,b-5,c[0]);s.line(a,b-1,a+3,b-4,c[0])
      s.dot(a+2,b-4,c[4]);s.dot(a-3,b-4,shine)
      for(let x=-6;x<=6;x+=3)s.dot(a+x,b+2,c[3])
    }
  })
}

function die(s,stroke){
  const y=round(-26+stroke*8)
  const handle=[round(9+2*sin(stroke*Math.PI)),round(-29+stroke*16)]
  table(s,-4,-11,11,11)
  beam(s,-13,-10,5,25)
  shaft(s,[-14,-36],[1,-36],oak,sun)
  shaft(s,[-11,-26],[-2,-35],wood,oak)
  s.fine(()=>{
    const z=2*y
    s.rect(-23,-32,30,9,ink);s.rect(-21,-31,26,6,iron)
    s.line(-20,-31,4,-31,shine)
    shaft(s,[-8,-77],[-8,z-5],iron,silver)
    s.rect(-20,z-13,25,15,ink)
    s.rect(-18,z-11,21,10,iron);s.line(-16,z-10,-16,z-4,silver)
    s.line(-19,z-4,2,z-4,gold[1]);s.line(-19,z-2,2,z-2,gold[3])
    s.ellipse(-8,z-13,12,4,iron);s.line(-19,z-13,2,z-13,steel)
    shaft(s,[-21,-66],[handle[0]*2,handle[1]*2],iron,silver)
    rivet(s,-21,-66);rivet(s,-8,z-10)
    s.ellipse(2*handle[0],2*handle[1],5,5,ink);s.ellipse(2*handle[0],2*handle[1],4,4,oak)
    s.line(2*handle[0]-2,2*handle[1]-2,2*handle[0]+1,2*handle[1]-2,light)
  })
  return handle
}

function mint(s,n,f,t,active){
  const batch=f&&t>=.5?1:0,u=f?t*2-batch:0
  const load=ease(.038,.257,u)
  const stroke=ease(.414,.509,u)-ease(.578,.658,u)
  const rest=ease(.265,.363,u)-ease(.644,.745,u)
  const press=ease(.427,.52,u)
  const move=ease(.717,.86,u)
  const back=batch?0:ease(.862,1,u)
  const slot=trays[batch]
  const station=bench.hammer
  const place=point(heart,point(station,slot,move),load)
  place[1]-=4*sin(load*Math.PI)+5*sin(move*Math.PI)
  hearth(s,active&&f,t)
  const handle=die(s,stroke)
  table(s,26,-12,16,13)
  for(const [i,[x,y]] of trays.entries()){
    s.ellipse(x,y+1,6,2,ink);s.line(x-4,y,x+4,y,iron)
    if(i<batch)coin(s,[x,y],1,true)
  }
  if(!f)return
  if(!active){
    if(u<.23)grain(s,heart)
    else coin(s,u<.82?station:slot,press,press===1)
    return
  }
  const go=load-back
  const step=Math.min(1,move*(1-back))
  const x=round(-10+22*go+8*rest+(slot[0]-1)*step)
  const foot=[x,round(3+2*step)]
  const contact=point([x-9,-14],[place[0]+5,place[1]],.58)
  const carry=point(contact,[x-9,-14],back)
  const near=point(carry,handle,rest)
  const far=point([x-6,-18],[handle[0]+3,handle[1]-1],rest)
  const walking=[load,move,back,rest].some(v=>v>0&&v<1)
  actor(s,n,10,f,foot,{near,far,left:true,grips:2,lean:2+3*stroke,dip:1+5*stroke,nod:1,step:walking},()=>{
    if(u<.082)grain(s,place)
    else coin(s,place,press,press===1,1-ease(.15,.55,u))
    if(u<.37||u>.68&&u<.904){
      const pinch=point([place[0]+2,place[1]-1],[x-11,-15],back)
      shaft(s,near,pinch,iron,steel)
      shaft(s,far,[pinch[0],pinch[1]-2],iron,silver)
    }
  })
}
sheet('minting',frames,(s,n,f,t)=>mint(s,n,f,t,true),(s,f,t)=>mint(s,0,f,t,false))
cues('minting',frames,[['fire',.05],['hammer',.509],['coins',.86]],2)
