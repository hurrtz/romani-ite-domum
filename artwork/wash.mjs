import {actor,at,cues,sheet,shaft,rivet,ink,wood,oak,sun,light,iron,steel,silver,shine,round,sin,cos,ease,mix,point,tau} from './yard.mjs'
import {table} from './shopfloor.mjs'
import {layouts} from './aprons.mjs'
import {origins,springs} from './metals.mjs'
import {gold,grain} from './bullion.mjs'

const bench=layouts.pan
const frames=304
const blue=[0x173f65,0x356b89,0x459fa7,0x79d4d8,0xdafff9]
const pin=p=>p.map((v,i)=>v-bench.at[i])

function trough(s){
  at(s,-23,-10,()=>s.fine(()=>{
    s.ellipse(0,20,40,9,0x211c33,122)
    s.poly([[-37,0],[-34,18],[-28,23],[28,23],[36,17],[38,0]],wood,ink)
    for(let i=-34;i<35;i++){
      const lo=round(22-Math.max(0,Math.abs(i)-28)*.9)
      s.line(i,1,i,lo,i%6===0?wood:i>9?oak:sun)
      if(i%6===1)s.line(i,2,i,lo,light)
    }
    for(let x of [-27,22]){
      s.rect(x,0,6,23,ink);s.rect(x+1,1,4,21,iron)
      s.line(x+2,1,x+2,21,steel);rivet(s,x+2,16)
    }
    s.ellipse(0,0,39,10,ink);s.ellipse(0,-1,37,8,light)
    s.ellipse(0,0,35,7,wood);s.ellipse(0,1,34,6,blue[0])
    s.ellipse(0,2,33,5,blue[1]);s.ellipse(0,3,29,4,blue[2])
    s.line(-24,4,-18,4,blue[3]);s.line(16,3,31,2,blue[3]);s.dot(-19,3,shine)
  }))
}

function water(s,n,t){
  const high=pin(springs[n]),mouth=pin(origins.pan[n])
  const a=ease(.01,.06,t)-ease(.51,.68,t)
  if(!a)return
  const lip=mouth.map(v=>round(v*2))
  s.fine(()=>{
    for(let i=0;i<42;i++){
      const u=(t*4+i*.3247)%1
      const [x,y]=point(high,mouth,u).map(v=>round(v*2))
      const q=round(sin(i)*3)
      s.line(x+q,y,x+q-4,y+3,blue[i%4+1],round((i%2?175:113)*a))
    }
    for(let i=-5;i<=5;i++){
      const x=lip[0]+round(i*a)
      const bottom=-19+round(sin(t*79+i)*2)
      s.line(x,lip[1],x,bottom,blue[i<1?2:1],round(188*a))
      const splash=round(mix(lip[1],bottom,(t*11+i*.32+2)%1))
      s.line(x,splash,x,splash+4,blue[3+Math.abs(i)%2],round(183*a))
      const drop=round(sin(t*141+i*1.243)*5)
      s.dot(x+round(i*.6),bottom-2-Math.abs(drop),blue[4],round(194*a))
      s.dot(x+round(i*.7),bottom+drop,blue[3],round(168*a))
    }
  })
}

function sieve(s,pos,t,rinsed,tilt,glint){
  const [a,b]=pos.map(x=>round(2*x))
  s.fine(()=>{
    const p=(x,y)=>[a+x,b+y+round(x*tilt)]
    for(let i=-21;i<=21;i++){
      const height=round(8*Math.sqrt(1-(i/21)**2))
      const dy=round(tilt*i)
      s.line(a+i,b+dy-height,a+i,b+dy+height+6,ink)
      if(Math.abs(i)>19)continue
      s.line(...p(i,1-height),...p(i,height+5),i<-7?sun:i<4?oak:wood)
      s.line(...p(i,-height+1),...p(i,height),light)
      s.line(...p(i,-height+3),...p(i,height-2),i%4?wood:ink)
      s.dot(...p(i,height+3),i%5===0?light:wood)
    }
    for(let i=0;i<44;i++){
      if(i<rinsed*44)continue
      const x=round(cos(i*1.605)*15),y=round(sin(i*.819+t*12)*3)
      s.ellipse(...p(x,y),2,1,[iron,steel,oak,silver,wood][i%5])
    }
    if(t>.06&&t<.71){
      for(let i=0;i<16;i++){
        const q=(t*7+.78*i)%1
        const x=round(17*cos(i*2.7)),dy=round((8-b)*q*.48)
        s.line(...p(x,dy+5),...p(x,dy+8),blue[i%2+3],round((1-q)*192))
      }
    }
    if(glint){
      for(let i=0;i<4;i++)s.ellipse(...p(-9+5*i,i%2),3,2,gold[1+i%3])
      const r=round((1+sin(t*39))*3)
      s.line(...p(5,-r),...p(5,r),shine)
      s.line(...p(5-r,0),...p(5+r,0),shine)
    }
    shaft(s,p(18,1),p(27,0))
    shaft(s,p(9,8),p(15,9),iron,steel)
  })
}

function scene(s,n,f,t,active){
  trough(s)
  table(s,24,-11,11,11)
  const pan=bench.coins
  at(s,...pan,()=>{
    s.ellipse(0,0,9,3,ink)
    s.ellipse(0,-1,8,2,sun);s.ellipse(0,-1,6,1,wood)
  })
  const rinse=ease(.103,.641,t)
  const empty=[-16,-11]
  if(!active||!f){
    sieve(s,empty,-1,f?rinse:1,0,t>=.47&&t<.755)
    if(t>=.755)grain(s,pan)
    return
  }
  water(s,n,t)
  const q=tau*(t*13+2*rinse)
  const dip=ease(.047,.156,t)-ease(.562,.71,t)
  const stop=ease(.704,.747,t)
  const shake=sin(q)*dip
  const lift=ease(.755,.798,t)
  const cross=ease(.758,.922,t)
  const lay=ease(.917,.977,t)
  const feet=[round(2-2*dip+9*cross),round(4+2*cross)]
  const slope=.19*shake+.13*lay
  const tray=[-16+2*shake,-11-9*dip-1.6*cos(q)*dip]
  const fingers=[tray[0]+7,tray[1]+4+7*slope]
  const handle=[tray[0]+12,tray[1]+12*slope]
  const piece=point([-11,-13],pan,cross)
  piece[1]-=5*(lift-lay)
  const handover=point([feet[0]+5,feet[1]-15],[piece[0]-1,piece[1]],1-lay)
  const near=point(fingers,handover,stop)
  const far=point(handle,[feet[0]-5+11*cross,feet[1]-18],stop)
  const open=1-ease(.05,.21,t)+ease(.55,.713,t)-lift+lay
  actor(s,n,7,f,feet,{near,far,lean:3+sin(q)*dip,dip:2+4*open,nod:1,left:cross<.29,
    grips:t>.75?1:2,step:cross>0&&cross<1},()=>{
    sieve(s,tray,t,rinse,slope,t>.47&&t<.755)
    if(t>=.755)grain(s,piece)
  })
}

sheet('washing',frames,(s,n,f,t)=>scene(s,n,f,t,true),(s,f,t)=>scene(s,0,f,t,false))
cues('washing',frames,[['water',.073],['sift',.164],['sift',.274],['water',.365],['sift',.506],['sift',.616],['coins',.966]])
