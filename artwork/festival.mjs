import {appendFileSync} from 'node:fs'
import {actor,at,rivet,sheet,shaft,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,ease,mix,point} from './yard.mjs'
import {flecks} from './shopfloor.mjs'
import {bench} from './workyard.mjs'
import {hearth} from './hotplate.mjs'
import {apple} from './harvest.mjs'
import {crests} from './heraldry.mjs'

const cream=0xfffaeb,crust=0xe58628,red=0xac2330

function tart(s,x,y,t){
  at(s,x,y,()=>s.fine(()=>{
    s.ellipse(0,-3,19,10,ink)
    s.ellipse(0,-4,18,9,wood)
    for(let i=-16;i<=15;i+=3){
      const h=round(Math.sqrt(1-(i/17)**2)*7)
      s.line(i,h-7,i,h-3,crust);s.line(i+1,h-7,i+1,h-3,sun)
    }
    s.ellipse(0,-7,19,9,wood)
    s.ellipse(0,-8,18,8,t<.81?light:crust)
    s.ellipse(0,-8,15,7,red)
    for(let u=-14;u<=14;u++)for(let v=-6;v<=6;v++){
      if(u*u/210+v*v/45>=1)continue
      const a=(u+31+v*2)%10,b=(u+31-v*2)%10
      const highlighted=a===1||b===1
      if(a<4||b<4)s.dot(u,v-8,highlighted?shine:t<.8?light:sun)
    }
    for(let i=-16;i<=16;i+=4){
      const h=round(Math.sqrt(1-(i/18)**2)*7)
      s.line(i,-8-h,i+1,-9-h,shine);s.dot(i,h-8,light)
    }
  }))
  if(t>.79)for(let i=0;i<3;i++){
    const u=(t*4+.37*i)%1
    const a=round(x-4+4*i+2*sin(12*u))
    const b=round(y-9-u*12)
    s.line(a,b,a+1,b-3,cream,round((1-u)*219))
  }
}

function whisk(s,x,y,angle){
  at(s,x,y,()=>{
    const u=round(cos(angle)*3)
    shaft(s,[0,-6],[u,3])
    s.fine(()=>{
      for(const d of [-1,1]){
        s.line(2*u,6,2*u+5*d,10,ink)
        s.line(2*u+5*d,10,2*u+2*d,17,steel)
        s.line(2*u+4*d,11,2*u+d,16,silver)
      }
    })
  })
}

function bowl(s,x,y,far){
  at(s,x,y,()=>s.fine(()=>{
    if(far){
      s.ellipse(0,-8,19,8,ink)
      s.ellipse(0,-9,17,7,0xf5c584)
      s.ellipse(0,-9,15,5,0xffe6bc)
      s.line(-11,-9,-5,-11,cream)
      return
    }
    s.poly([[-19,-10],[-12,-5],[2,-3],[18,-9],[13,1],[9,4],[-12,4]],0x235264,ink)
    s.poly([[-17,-7],[-12,-4],[-3,-2],[-1,3],[-10,2]],0x4587a1)
    s.line(-16,-6,-5,-3,0xbae9dd);s.line(-5,-3,12,-4,silver)
    s.line(-10,1,11,0,light);s.dot(-12,-4,cream)
  }))
}

function pastry(s,n,f,t){
  hearth(s,19,1,t>=.46&&t<.948?t:-1)
  bench(s,-10,-11,17,13)
  apple(s,-2,-15)
  if(t<.385)apple(s,-5,-18,true)
  if(!f){bowl(s,-15,-14,true);bowl(s,-15,-14,false);return}
  const angle=t*tau*17
  const stir=1-ease(.189,.278,t),cut=ease(.235,.466,t)
  const slide=ease(.516,.653,t)-ease(.812,.964,t)
  const x=round(-14+6*cut+26*slide)
  const y=round(-14-4*slide-4*sin(slide*Math.PI))
  const arm=point([x-3+4*stir*cos(angle),-19-stir*6+stir*2*sin(angle)],[x-13,y-1],ease(.469,.544,t))
  const hand=t>.251&&t<.495?[x-7+2*cos(angle),-22+5*cos(angle)]:arm
  const foot=round(x-15-9*ease(.492,.619,t))
  const grip=[round(x-3-4*ease(.46,.559,t)),y-3]
  if(t<.396)bowl(s,-14,-14,true)
  if(t<.48&&t>.221)apple(s,x+1,-16)
  actor(s,n,21,f,[foot,2],{near:hand,far:grip,lean:3,dip:1+sin(angle)*stir,grips:2,nod:1,step:slide>.01&&slide<.99},()=>{
    if(t<.252){
      whisk(s,...hand,angle)
      if(t<.22)flecks(s,6,[-13,-18],t*9,8,6,[cream,shine,light])
    }else if(t<.512){
      const [u,v]=hand
      shaft(s,[u-4,v],[u+2,v])
      s.poly([[u+2,v-1],[u+9,v],[u+11,v+1],[u+3,v+4]],silver,ink)
      s.line(u+4,v+3,u+10,v+1,cream)
      for(let i=0;i<cut*6;i++){
        const a=x-3+i*1.6
        s.line(a,-18,a+2,-15,red);s.dot(a+1,-17,shine)
      }
    }else{
      shaft(s,[x-19,y-1],[x-6,y-1])
      s.ellipse(x,y,11,4,ink);s.ellipse(x,y,10,3,oak)
      s.line(x-6,y+2,x+4,y+2,light)
      tart(s,x,y,t)
    }
    if(t<.396)bowl(s,-14,-14,false)
  })
}
sheet('tarts',128,pastry)
// The steward sets out the three goods chosen for this particular fair.
// Record the hand and table positions for the renderer in the same pass.
const pieces=[]
const cloth=[0xc43725,0x4343a2,0x227e86,0xc6202e]
const trim=[0xffbb60,0xe68839,0x80e0ce,0xffbc53]

function garland(s,n,f,t){
  const tone=cloth[n],edge=trim[n]
  s.fine(()=>{
    for(const d of [-1,1]){
      s.rect(d*48-3,-89,7,90,ink)
      s.rect(d*48-2,-88,5,85,wood)
      s.line(d*48-2,-85,d*48-2,-7,sun)
      s.ellipse(d*48,-88,4,5,ink);s.ellipse(d*48,-89,3,4,sun)
      s.dot(d*48-1,-91,cream)
    }
    const y=x=>round(-84+14*cos(x*Math.PI/96))
    for(let i=-48;i<48;i++){
      s.line(i,y(i),i+1,y(i+1),ink)
      s.line(i,y(i)+1,i+1,y(i+1)+1,light)
    }
    for(let i=-3;i<=3;i++){
      const u=i*13,v=y(u),drift=f?sin(t*tau*5+i)*2:0
      if(i){
        s.poly([[u-6,v+1],[u+6,v+1],[u+drift+1,v+14]],i%2?tone:edge,ink)
        s.line(u-4,v+2,u+drift+1,v+12,i%2?edge:shine)
        s.dot(u,v+5,cream)
      }else{
        s.ellipse(0,v+9,10,10,ink)
        s.ellipse(0,v+9,9,9,edge);s.ellipse(0,v+9,8,8,tone)
        for(let a=0;a<11;a++)for(let b=0;b<11;b++)if(crests[n][a][b]==='#')s.dot(b-5,v+4+a,shine)
      }
    }
  })
}

function lute(s,x,y,t){
  at(s,x,y,()=>s.fine(()=>{
    const reach=round(4*sin(t*16*tau))
    s.ellipse(2,1,16,19,ink)
    s.ellipse(2,1,14,17,wood);s.ellipse(1,1,13,16,oak)
    s.line(6,-14,12,-9,light)
    s.ellipse(-1,0,13,17,ink);s.ellipse(-1,0,12,16,light);s.ellipse(-1,0,11,15,sun)
    s.ellipse(-2,0,10,13,0xe9a64a)
    s.poly([[-1,-6],[-33,-20+reach],[-36,-13+reach],[-3,4]],wood,ink)
    s.line(-1,-5,-33,-19+reach,sun)
    s.ellipse(-5,-1,6,6,oak);s.ellipse(-5,-1,5,5,ink)
    s.ellipse(-5,-1,4,4,wood)
    s.line(-8,-2,-2,0,light);s.line(-4,-4,-6,2,sun)
    s.line(4,9,8,-2,ink);s.line(5,9,9,-2,wood)
    for(let i=-1;i<=1;i++)s.line(5,3+i*2,-34,-16+reach+i*2,i?light:cream)
    for(let i=0;i<3;i++){
      const u=-37+i*3,v=reach-17+i
      s.line(u,v+3,u+1,v-3,ink)
      s.dot(u+1,v-4,cream);s.dot(u,v+4,sun)
    }
    s.line(-5,-14,1,-15,shine);s.dot(-8,-10,cream)
  }))
}

function cup(s,x,y){
  at(s,x,y,()=>s.fine(()=>{
    s.rect(-2,-4,5,13,ink);s.line(0,-4,0,8,light)
    s.ellipse(0,8,6,2,ink);s.line(-4,7,4,7,light)
    s.poly([[-8,-15],[8,-15],[6,-4],[0,-1],[-5,-4]],sun,ink)
    s.line(-4,-13,-3,-5,shine);s.line(4,-11,3,-4,oak)
    s.ellipse(0,-15,8,3,ink);s.ellipse(0,-15,7,2,light)
    s.ellipse(0,-15,6,1,red)
  }))
}

function recital(s,n,f,t){
  garland(s,n,f,t)
  bench(s,-2,-9,16,12)
  s.fine(()=>{
    s.poly([[-31,-23],[20,-23],[23,-15],[23,-1],[-26,-1],[-26,-14]],cloth[n],ink)
    s.line(-24,-3,21,-3,trim[n]);s.line(-25,-15,22,-15,light)
    for(let i=-23;i<=18;i+=6){
      s.line(i,-12,i+3,-8,trim[n])
      s.line(i+3,-8,i+6,-12,light)
      s.dot(i,-1,shine)
    }
  })
  if(!f){if(!n)pieces.push('[]');return}
  const music=ease(.068,.164,t)
  const neck=sin(t*tau*16)
  const beat=cos(t*tau*32)
  const rock=round(1.7*neck)
  const play=[20+rock,-13+round(beat)]
  const chords=t<.138?5*sin(t*tau*10):round(2*neck)
  const fingers=[play[0]-14+chords,play[1]-7+neck*2]
  const picking=[play[0]-2+neck,play[1]+(2+2*music)*beat]
  actor(s,n,15,f,[21+rock,3],{near:picking,far:fingers,left:true,grips:2,lean:2+neck,dip:1+sin(t*tau*8),nod:beat},()=>{
    lute(s,...play,t)
  })
  const bow=ease(.02,.11,t)-ease(.155,.247,t)
  const hello=[-17+round(3*sin(t*tau*10)),-23+7*bow]
  const serve=Math.min(3,Math.max(0,(t-.28)*3/.412))
  const i=Math.min(2,Math.floor(serve))
  const place=serve-i
  const bring=ease(.09,.655,place)
  const back=ease(.658,.998,place)
  const carry=-13+21*bring-10*i*bring
  const x=round(carry+back*(-13-carry)),y=round(-13-4*sin(bring*Math.PI)-4*back)
  const receive=ease(.211,.297,t)
  const toast=ease(.686,.813,t)-ease(.915,.993,t)
  const swing=ease(.673,.727,t)
  const hand=point(point(hello,[x-4,y],receive),[-12+4*toast,-15-12*toast],swing)
  const list=[]
  for(let j=0;j<3;j++){
    if(serve<j+.086)continue
    const moving=j===i&&place<.668
    list.push('Vector2('+(moving?x:8-j*10)+','+(moving?y-5:-17)+')')
  }
  if(!n)pieces.push('['+list.join(',')+']')
  const foot=round(-20+((carry+13)*(1-back)-2)*receive*(1-swing)-toast*2)
  actor(s,n,3,f,[foot,4],{near:hand,far:[hand[0]+3,hand[1]-2],lean:1+bow*4+receive,dip:1+4*bow-toast*3,nod:bow*2-toast,grips:1,step:receive>0&&swing<1},()=>{
    if(swing>.1)cup(s,hand[0]+1,hand[1]-1)
    else if(receive>.6){
      s.ellipse(x,y-1,6,1,ink);s.line(x-4,y-2,x+4,y-2,shine)
    }
  })
}
sheet('recital',224,recital)
appendFileSync('game/art/recital_atlas.gd','\nconst PLACES := [\n\t'+pieces.join(',\n\t')+'\n]\n')
