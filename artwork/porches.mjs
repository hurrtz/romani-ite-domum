import {Sheet} from './pixels.mjs'
import {actor,beam,shaft,ink,wood,oak,sun,light,iron,silver,shine,round,sin,cos,ease,mix,point,tau} from './yard.mjs'
import {table} from './shopfloor.mjs'

const cast=[16,2,13]
const sea=0x218b83,foam=0xa7ffc0
function seat(s){
  for(const x of [-10,-2])beam(s,x,1,4,10)
  shaft(s,[-10,-9],[3,-9])
}

function supper(s,n,id,f,q){
  seat(s)
  const lift=ease(.14,.46,q)-ease(.63,.98,q)
  const lean=sin(q*tau)
  const spoon=point([6,-14],[2,-22],lift)
  const grip=point([1,-17],[7,-20],lift)
  actor(s,n,cast[id],f,[-4,0],{near:grip,far:[3,-10],sit:true,lean:1+lean,dip:1-lift,nod:1},()=>{
    s.ellipse(6,-11,6,3,ink)
    s.ellipse(6,-12,6,3,sea);s.line(1,-11,10,-11,foam)
    s.ellipse(6,-14,7,2,ink);s.ellipse(6,-14,6,1,light)
    for(let i=0;i<4;i++)s.dot(i*2+2,-14,i%2?oak:shine)
    s.line(...grip,...spoon,ink)
    s.line(grip[0],grip[1]-1,spoon[0],spoon[1]-1,light)
    s.line(spoon[0]-1,spoon[1]-1,spoon[0]+1,spoon[1]-1,shine)
    for(let i=0;i<2;i++){
      const v=(q*2+.55*i)%1
      const x=9+2*i+sin(v*tau)
      s.line(x,-16-5*v,x+1,-17-5*v,shine,round((1-v)*145))
    }
  })
}

function book(s,n,id,f,q){
  seat(s)
  const flip=ease(.22,.6,q)
  const h=round(-16+sin(q*tau))
  const edge=[round(12-11*flip),h-4-round(4*sin(flip*Math.PI))]
  const hand=point([-1,h+1],edge,.72*sin(flip*Math.PI))
  actor(s,n,cast[id],f,[-4,0],{near:hand,far:[10,h],sit:true,lean:1,dip:1,nod:1},()=>{
    for(const d of [-1,1]){
      const x=5+d*7
      s.poly([[5,h-2],[x,h-5],[x+1,h+2],[6,h+5]],wood,ink)
      s.line(6,h+3,x,h+1,oak)
      s.line(5,h-2,x,h-5,shine);s.line(5,h-1,x,h-4,light)
      s.dot(x,h,light)
    }
    if(flip>0&&flip<1){
      s.poly([[5,h-2],edge,[edge[0],edge[1]+4],[5,h+2]],shine,light)
    }
  })
}

function yarn(s,n,id,f,q){
  seat(s)
  const pull=cos(q*tau*2)
  const hand=[round(-2+pull*2),round(-17+sin(q*tau*2)*2)]
  actor(s,n,cast[id],f,[-4,0],{near:hand,far:[9,-16+pull],sit:true,lean:1,dip:1,nod:1,grips:2},()=>{
    for(let i=0;i<11;i++){
      const col=[sea,sea,foam,sea,0x14445c,light][i%6]
      s.line(0,-14+i,9,-14+i,ink);s.line(1,-14+i,8,-14+i,col)
    }
    s.line(...hand,7,-21,iron);s.line(hand[0],hand[1]-1,7,-22,silver)
    s.line(10,-16+pull,0,-21-pull,ink);s.line(10,-17+pull,0,-22-pull,shine)
    s.line(4,-20,1,-14,foam)
    s.line(8,-13,15,-3,foam)
    s.ellipse(14,-2,4,3,ink);s.ellipse(14,-2,3,2,sea);s.line(12,-2,15,-4,foam)
  })
}

function tally(s,n,f,q){
  table(s,7,-12,13,14)
  const stroke=sin(q*tau*4)
  const pen=[round(3+q*7),round(-16+stroke)]
  const grip=[round(pen[0]-5+stroke),pen[1]-4]
  actor(s,n,15,f,[-8,2],{near:grip,far:[2,-14],lean:3+sin(q*tau),dip:2,nod:2},()=>{
    s.poly([[-1,-17],[9,-17],[14,-14],[4,-14]],shine,ink)
    s.line(2,-16,10,-16,light);s.line(4,-15,pen[0],-15,iron)
    s.line(...pen,grip[0]-2,grip[1]-5,ink)
    s.line(...pen,grip[0]-1,grip[1]-5,sun)
    s.line(grip[0]-3,grip[1]-7,grip[0],grip[1]-3,silver)
    s.line(grip[0]-2,grip[1]-7,grip[0]+1,grip[1]-3,shine)
    s.rect(14,-19,5,5,ink);s.line(15,-18,17,-18,sea);s.dot(15,-17,foam)
  })
}

const s=new Sheet(64,56,16,80,[32,46])
for(let n=0;n<4;n++)for(let row=0;row<10;row++)for(let f=0;f<32;f++){
  s.frame((n*10+row)*32+f)
  if(row===9)tally(s,n,f,f/32)
  else [supper,book,yarn][Math.floor(row/3)](s,n,row%3,f,f/32)
  s.rim(0xffdf8f,101)
}
s.save('porches')
