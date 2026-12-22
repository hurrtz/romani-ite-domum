import {Stage} from './stage.mjs'
import {actor,beam,shaft,ink,wood,oak,sun,light,iron,silver,shine,round,sin,cos,ease,point,tau} from './yard.mjs'
import {table} from './shopfloor.mjs'
import {banks,cultures,staged} from './identity.mjs'

const cast=[16,2,13]
const sea=0x218b83,foam=0xa7ffc0
function seat(s){
  s.fine(()=>{
    for(const x of [-21,-4]){
      beam(s,x,2,6,21)
      s.rect(x+2,0,3,1,wood)
    }
    for(const y of [-12,-11])s.line(-20,y,-2,y,wood)
    s.line(-19,-13,-2,-13,oak)
    shaft(s,[-23,-18],[6,-18])
    s.line(-21,-20,5,-20,light)
    s.line(-22,-17,4,-17,wood)
    s.line(-22,-16,3,-16,ink)
  })
}

const glazes=[
  [0x6a242e,0xb54729,0xf78535],
  [0x243756,0x26638a,0x72edf3],
  [0x492f32,0x916238,0xebaa5d],
  [0x253447,0x297979,0x84e8b3]
]
// A ceramic dish held by the rim with the other hand. Keep the outside
// curved at village scale, even when there are only seven pixels to spare.
function serve(s,n,food){
  const [sh,mid,high]=glazes[n]
  s.ellipse(11,-19,5,2,ink)
  for(let y=0;y<8;y++){
    const r=[5,6,8,9,10,10,11,11][y]
    s.line(11-r,-19-y,11+r,-19-y,ink)
    s.line(12-r,-19-y,10+r,-19-y,sh)
    s.line(13-r,-19-y,11+round(r*.56),-19-y,mid)
    s.dot(13-r,-19-y,high)
    if(y===4||y===5)s.line(15-r,-19-y,10,-19-y,high)
  }
  s.ellipse(11,-26,11,4,ink)
  s.ellipse(11,-26,10,3,shine)
  s.ellipse(11,-26,9,2,wood)
  s.line(6,-26,16,-26,oak)
  if(food===0){
    // Pink slices of cured meat, with the pale edge of fat.
    for(let i=0;i<3;i++){
      const x=6+i*4
      s.ellipse(x,-28,3,2,wood)
      s.ellipse(x,-29,3,2,0xe68860)
      s.ellipse(x+1,-29,2,1,0xbd432d)
      s.line(x-2,-30,x,-31,shine)
    }
  }else if(food===1){
    s.ellipse(11,-28,7,3,0x68262a)
    s.ellipse(12,-29,6,3,0xb04b24)
    s.line(8,-30,12,-31,0xec9751)
    s.line(9,-27,15,-28,0xee7739)
    s.line(15,-29,19,-32,light)
    s.rect(18,-33,3,2,shine)
    for(const x of [7,11,15])s.line(x+1,-30,x,-28,wood)
  }else if(food===2){
    s.poly([[11,-29],[19,-33],[18,-29],[20,-26]],0x557486,ink)
    s.ellipse(9,-29,7,3,ink)
    s.ellipse(9,-29,6,2,0x58999c)
    s.line(5,-30,12,-30,silver);s.line(6,-28,12,-28,shine)
    s.dot(5,-29,ink);s.dot(7,-30,0xffffff)
    s.line(12,-30,14,-32,iron)
  }else if(food===3){
    s.ellipse(11,-29,8,4,wood)
    s.ellipse(11,-30,7,3,sun)
    s.line(7,-31,14,-31,light)
    for(const x of [6,10,14]){
      s.line(x,-32,x+2,-30,oak)
      s.line(x+1,-32,x+2,-31,shine)
    }
  }else s.ellipse(11,-26,8,2,sun)
  for(const x of [5,13,16])s.dot(x,-26,0x9cad34)
}

function supper(s,n,id,f,q,food){
  seat(s)
  const lift=ease(.13,.5,q)-ease(.63,.97,q)
  const lean=sin(q*tau)
  const mouth=[-1+2*round(lean),-43]
  const grip=point([1,-16],[-3,-19],lift)
  const spoon=point([11+2*lean,-28],mouth,lift)
  const bite=food===3||food===0
  actor(s,n,cast[id],f,[-4,0],{near:grip,far:[3,-10],sit:true,lean:1+lean,dip:1-lift,nod:1},()=>s.fine(()=>{
    serve(s,n,food)
    const [x,y]=spoon.map(round)
    const [u,v]=grip.map(i=>2*round(i))
    if(!bite){
      s.line(u-2,v,x,y,ink);s.line(u-2,v-1,x,y-1,silver)
      s.ellipse(x,y,3,1,iron);s.line(x-2,y-1,x+2,y-1,shine)
    }else{
      s.line(u,v,x,y,wood);s.line(u,v-1,x,y-1,sun)
    }
    if(lift<.99 && (q<.58||bite)){
      const radius=bite&&q<.6?4:2
      s.ellipse(x,y-1,radius,radius-1,food===2?silver:food===0?0xc34c31:sun)
      s.line(x-1,y-radius,x+1,y-radius,shine)
    }
    if(food!==1&&food!==2&&food!==4)return
    for(let i=0;i<2;i++){
      const v=(q*2+.55*i)%1
      const x=16+4*i+sin(v*tau)
      s.line(x,-33-9*v,x+1,-35-9*v,shine,round((1-v)*145))
    }
  }))
}

function book(s,n,id,f,q){
  seat(s)
  const flip=ease(.17,.62,q)
  const h=round(-31+sin(q*tau))
  const edge=[round(23-25*flip),h-9-round(11*sin(flip*Math.PI))]
  const hand=point([-1,h/2+1],[(edge[0]-3)/2,(edge[1]+6)/2],.59*sin(flip*Math.PI))
  actor(s,n,cast[id],f,[-4,0],{near:hand,far:[9,h/2],sit:true,lean:1,dip:1,nod:1},()=>s.fine(()=>{
    for(const d of [-1,1]){
      const x=10+d*14
      s.poly([[10,h-3],[x,h-10],[x+2,h+5],[12,h+11]],wood,ink)
      s.line(11,h+9,x+2,h+3,sun)
      s.line(11,h+7,x+2,h+1,oak)
      s.line(10,h-3,x,h-10,shine)
      s.line(10,h-2,x,h-9,light)
      s.line(10,h-1,x,h-8,0xfff9d3)
      s.line(11,h+1,x,h-6,ink)
      for(let j=0;j<2;j++)s.line(10+5*d,h+1+j*2,10+10*d,h-2+j*2,sun)
    }
    s.line(11,h+2,12,h+10,wood)
    s.line(10,h+2,11,h+10,ink)
    if(flip>0&&flip<1){
      s.poly([[10,h-3],edge,[edge[0]+1,edge[1]+8],[10,h]],shine,light)
      const [x,y]=edge
      for(const i of [1,3,5])s.line(x+Math.sign(10-x),y+i+1,round((x+10)/2),round((h+y)/2)+i-1,oak)
    }
  }))
}

function yarn(s,n,id,f,q){
  seat(s)
  const pull=cos(q*tau*2)
  const hand=[round(-2+pull*2),round(-17+sin(q*tau*2)*2)]
  const far=[9,round(-16+pull)]
  actor(s,n,cast[id],f,[-4,0],{near:hand,far,sit:true,lean:1,dip:1,nod:1,grips:2},()=>s.fine(()=>{
    const [sh,mid,high]=glazes[(n+3)%4]
    const hem=round(2*pull)
    for(let i=0;i<22;i++){
      const y=i-29,x=round(sin(q*tau+i*.07))
      const col=[mid,mid,high,mid,sh,mid,light,shine,mid,mid,mid][i%11]
      s.line(x,y,18,y+hem,ink)
      s.line(x+1,y,17,y+hem,col)
      for(let k=3;k<18;k+=4){
        s.dot(k+x,y+round(k/18*hem),i%2?sh:mid)
      }
    }
    for(let j=0;j<2;j++){
      const [x,y]=(j?far:hand).map(i=>2*i)
      const u=j?0:14,v=-42+j*hem
      s.line(x,y,u,v,ink);s.line(x,y-1,u,v-1,j?shine:silver)
      s.ellipse(x,y,1,1,sun)
    }
    s.line(8,-38,2,-28,high)
    s.line(16,-26,20,-13,high);s.line(20,-13,30,-5,high)
    s.ellipse(29,-5,7,6,ink);s.ellipse(29,-5,6,5,sh)
    s.ellipse(28,-6,5,4,mid)
    for(let i=-1;i<2;i++)s.line(24,-6+i*2,30,-9+i*2,high)
    s.line(28,-10,33,-5,sh)
  }))
}

function tally(s,n,f,q){
  s.fine(()=>table(s,14,-24,26,28))
  const stroke=sin(q*tau*4)
  const pen=[round(4+q*12),round(-31+stroke)]
  const grip=[round(pen[0]/2-5+stroke),round(pen[1]/2-4)]
  actor(s,n,15,f,[-8,2],{near:grip,far:[2,-14],lean:3+sin(q*tau),dip:2,nod:2},()=>s.fine(()=>{
    s.poly([[-4,-33],[18,-33],[27,-26],[4,-26]],0xf8e2ad,ink)
    s.line(1,-32,17,-32,shine)
    s.line(7,-28,22,-28,light)
    s.line(4,-31,pen[0],-31,iron)
    for(let i=0;i<4;i++)s.line(i*4+7,-29,i*4+9,-29,wood)
    const [u,v]=grip.map(i=>2*i)
    s.line(...pen,u-4,v-10,ink);s.line(pen[0],pen[1]-1,u-3,v-10,sun)
    s.poly([[u-1,v-4],[u-7,v-9],[u-8,v-16],[u-2,v-12],[u,v-7]],silver,iron)
    s.line(u-8,v-16,u-1,v-4,shine)
    s.ellipse(33,-31,5,3,ink)
    s.rect(28,-36,11,6,ink);s.rect(29,-35,9,5,0x243756);s.ellipse(33,-36,5,2,ink)
    s.ellipse(33,-36,4,1,sea);s.line(31,-35,33,-35,foam);s.line(30,-34,30,-33,foam)
    s.line(32,-36,35,-36,ink)
  }))
}

const rows=22
const s=new Stage(64,56,16,rows*2*cultures,[32,46])
for(let slot=0;slot<cultures;slot++)for(let row=0;row<rows;row++)for(let f=0;f<32;f++){
  const n=staged(slot)
  s.frame((slot*rows+row)*32+f)
  if(row===rows-1)tally(s,n,f,f/32)
  else if(row<15)supper(s,n,row%3,f,f/32,Math.floor(row/3))
  else (row<18?book:yarn)(s,n,row%3,f,f/32)
}
s.save('porches',banks)
