import {appendFileSync} from 'node:fs'
import {actor,at,beam,sheet,shaft,rivet,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,ease,mix,point} from './yard.mjs'
import {bench} from './workyard.mjs'

const brass=0xffac29,teal=0x187577,velvet=0xa1262b,red=0xe04a2d,paper=0xffebaf
const blind=[]
// The actual delivery icons sit on two shelves behind the striped blind.
// Register its bottom edge per frame so it can occlude any real order.
function casework(s,f,t){
  // Empty or waiting for the next order, both ends of a shift share
  // the same open counter. Draw the shade for inspection, then lower
  // it fully to pack the sale. Raise it when the lot has been cleared.
  const show=1-.47*(ease(.018,.1,t)-ease(.1,.226,t))-ease(.551,.727,t)+ease(.807,.974,t)
  const sill=-9-round(29*show)
  blind[f]=Math.min(-8,sill+1)
  bench(s,-1,-8,28,10)
  s.fine(()=>{
    s.rect(-56,-80,73,66,ink)
    for(let i=0;i<8;i++){
      const x=-55+9*i
      s.rect(x,-78,8,62,i%2?0x512d33:0x603333)
      s.line(x+3,-73,x+3,-64,wood)
    }
    for(const y of [-47,-17]){
      s.rect(-55,y,69,4,ink);s.line(-54,y,14,y,light);s.line(-54,y+1,14,y+1,oak)
    }
    for(const x of [-57,12]){
      s.rect(x,-82,6,69,ink);s.rect(x+1,-81,4,67,oak)
      s.line(x+1,-79,x+1,-17,sun)
      for(const y of [-71,-57,-36,-22])s.dot(x+2,y,light)
    }
    if(sill>-38){
      for(let x=-52;x<=12;x++){
        const edge=(x+52)%8,r=Math.floor((x+52)/8)
        const dark=r%2
        const base=dark?red:paper
        s.line(x,-79,x,sill*2,edge<1?dark?velvet:0xd9a25f:base)
        if(edge===2)s.line(x,-78,x,sill*2,dark?0xf56b3c:0xfff6d2)
      }
      for(let i=0;i<4;i++){
        const u=-46+i*16
        s.dot(u,sill*2-3,oak);s.dot(u+1,sill*2-4,light)
      }
    }
    s.rect(-59,sill*2-2,77,5,ink);s.line(-57,sill*2,16,sill*2,brass)
    s.line(-57,sill*2-1,16,sill*2-1,light)
    s.rect(-60,-84,81,6,ink);s.line(-59,-83,19,-83,sun)
    s.line(-56,-81,17,-81,oak)
    for(const x of [-59,18]){
      s.ellipse(x,-81,4,4,ink);s.ellipse(x,-81,3,3,brass)
      s.dot(x,-81,wood);s.dot(x+1,-82,shine)
    }
    s.line(-60,-80,-60,2*sill,light)
  })
  // A corner hitch stands beside the counting desk.
  s.ellipse(39,0,6,2,ink,97);beam(s,37,0,5,17)
  s.ellipse(38,-13,3,3,ink);s.ellipse(38,-13,2,2,sun);s.dot(38,-13,shine)
}

function ledger(s,t){
  at(s,18,-10,()=>s.fine(()=>{
    s.poly([[-17,1],[-13,-18],[9,-19],[14,2]],0x481e2a,ink)
    s.poly([[-14,-1],[-11,-16],[7,-17],[11,-1]],paper,wood)
    s.line(-2,-17,0,-1,sun)
    for(let i=0;i<4;i++){
      s.line(-11,-13+i*3,-5,-13+i*3,i%2?wood:velvet)
      if(t>.175+i*.087)s.line(1,-13+i*3,3+round(3*ease(.192+i*.087,.225+i*.087,t)),-13+i*3,iron)
    }
    if(t>.56){
      s.ellipse(6,-6,4,4,velvet);s.ellipse(5,-7,3,3,red);s.dot(4,-8,shine)
      s.line(4,-5,6,-6,brass)
    }
    s.ellipse(14,-13,4,4,ink);s.ellipse(13,-15,3,2,teal);s.dot(12,-16,shine)
  }))
}

function pay(s,x,y,t){
  at(s,x,y,()=>s.fine(()=>{
    s.ellipse(0,0,9,3,ink,101)
    for(let i=0;i<3;i++){
      const x=i*7-8,y=-i%2*4-1
      const count=round(ease(.708+i*.05,.796+i*.05,t)*(4-i))
      for(let j=0;j<count;j++){
        const v=y-4*j
        s.ellipse(x,v,5,3,ink);s.ellipse(x,v-1,4,2,oak)
        s.ellipse(x,v-2,4,2,brass);s.line(x-2,v-3,x+1,v-3,shine)
        s.line(x+2,v-2,x+3,v-1,sun)
      }
    }
  }))
}

function calm(s,f,t){
  casework(s,f,t);ledger(s,t)
  if(t>.71)pay(s,12,-11,t)
}

function sell(s,n,f,t){
  calm(s,f,t)
  if(!f)return
  const inwards=ease(.006,.069,t),out=ease(.893,1,t)
  const x=round(-44+8*inwards-7*out),y=round(-4+8*inwards-7*out)
  const bringing=1-.47*(ease(.018,.1,t)-ease(.1,.226,t)),closing=ease(.55,.727,t)-ease(.807,.974,t)
  const pull=bringing-closing
  const wave=ease(.284,.366,t)-ease(.465,.541,t)
  const hand=[x+7+3*wave,-26+14*pull-9*wave+sin(t*tau*9)]
  const low=[x+8,-11+2*sin(7*tau*t)]
  actor(s,n,1,round(16+x/3),[x,y],{near:hand,far:low,step:inwards<1||out>0,lean:2*pull,dip:1+3*pull,grips:2},()=>{
    s.fine(()=>{
      s.line(-61,-80,2*hand[0],2*hand[1],ink)
      s.line(-60,-80,2*hand[0]+1,2*hand[1],light)
      s.line(2*hand[0],2*hand[1],2*low[0],2*low[1],wood)
      s.line(2*hand[0]+1,2*hand[1],2*low[0]+1,2*low[1],light)
      s.ellipse(2*low[0],2*low[1]+4,4,4,ink)
      s.ellipse(2*low[0],2*low[1]+3,3,3,brass)
    })
  })
  const land=ease(0,.122,t)
  const sealing=ease(.478,.516,t)-ease(.634,.696,t)
  const stamp=ease(.508,.554,t)-ease(.576,.638,t)
  const money=ease(.676,.755,t)
  const px=round(34-6*land-4*money+4*out),py=round(-5+9*land-6*out)
  const u=tau*(t-.183)*11.5
  const wrist=[px-6+2*sin(u),round(py-20-3*cos(u)-6*sealing+8*stamp+5*money)]
  const rest=[px-10,py-13]
  actor(s,n,15,round(18+px*.5),[px,py],{near:wrist,far:rest,left:true,grips:1,lean:2+stamp,dip:1.6+stamp*3,step:land<1||out>0},()=>{
    if(t<.485){
      const nib=[18+sin(u),-16+Math.min(4,Math.max(0,(t-.167)*12))]
      s.fine(()=>{
        const x=round(wrist[0]*2),y=round(wrist[1]*2)
        s.line(2*nib[0],2*nib[1],x+10,y-19,ink)
        s.line(2*nib[0]+1,2*nib[1],x+11,y-19,sun)
        s.poly([[x+2,y-5],[x+3,y-17],[x+15,y-24],[x+11,y-12]],0xf8ebb3,wood)
        s.line(x+4,y-8,x+13,y-22,light)
      })
    }else if(t<.68){
      shaft(s,wrist,[wrist[0]-1,wrist[1]+4])
      s.rect(wrist[0]-4,wrist[1]+4,7,3,ink);s.line(wrist[0]-3,wrist[1]+5,wrist[0]+1,wrist[1]+5,sun)
    }else{
      const coin=[wrist[0]-3,wrist[1]+2]
      s.ellipse(...coin,3,2,ink);s.ellipse(...coin,2,1,brass);s.dot(coin[0]-1,coin[1]-1,shine)
    }
  })
}
sheet('checking',144,sell,calm)
appendFileSync('game/art/checking_atlas.gd','\nconst BLIND := ['+blind.join(',')+']\n')
