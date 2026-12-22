import {Stage} from './stage.mjs'
import {actor,beam,rivet,shaft,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos} from './yard.mjs'
import {cultures,staged} from './identity.mjs'

const s=new Stage(80,64,16,6*cultures,[40,49])
const teal=0x218687,sky=0x78dfd7
function bellows(n,f){
  const u=f*tau/16
  const head=-14+round(cos(u)*4),x=11
  const a=[x,head],b=[x+5,head+1]
  actor(s,n,6,f,[0,0],{near:a,far:b,lean:3,dip:2+2*cos(u),nod:1,grips:1},()=>{
    s.poly([[x,head],[26,-10],[34,-8],[27,-7],[x,-6]],0x88392d,ink)
    for(let i=12;i<25;i+=3)s.line(i,head+(-9-head)*(i-12)/14,i+1,-7,sun)
    shaft(s,[10,-6],[27,-8],oak,light)
    shaft(s,a,[26,-10],oak,light)
    shaft(s,[28,-9],[35,-8],iron,steel)
    beam(s,12,0,4,7)
  })
}

function spin(n,f){
  const t=f*tau/16
  const cx=17,cy=-11
  for(const z of [-8,8])shaft(s,[cx,cy],[cx+z,0])
  for(const [r,c] of [[10,ink],[9,sun],[8,wood],[7,iron]])s.ellipse(cx,cy,r,r,c)
  for(let i=0;i<6;i++){
    const a=t+i*tau/6
    const x=cx+8*cos(a),y=cy+8*sin(a)
    s.line(cx,cy,x,y,oak);s.line(cx,cy-1,x,y-1,light)
    s.dot(x,y,shine)
  }
  rivet(s,cx,cy)
  const bob=[cx+round(cos(t)*5),cy+round(sin(t)*5)]
  const strand=[x(7,2),-21+round(sin(t)*2)]
  function x(v,d){return v+round(cos(t)*d)}
  actor(s,n,16,f,[6,2],{near:strand,far:bob,lean:2+cos(t),dip:1+sin(t),nod:1,grips:1},()=>{
    s.line(cx,cy,...strand,shine)
    s.ellipse(...strand,4,3,0xecc285);s.ellipse(strand[0]-1,strand[1]-1,3,2,0xffffcf)
    s.line(...bob,cx,cy,sun)
  })
}

function weigh(n,f){
  const t=f*tau/16
  const grab=[9,-23+round(cos(t)*1.5)]
  actor(s,n,15,f,[0,0],{near:[4,-11],far:grab,lean:1,dip:sin(t),nod:0,grips:1},()=>{
    const [x,y]=grab
    const tilt=round(cos(t)*2)
    shaft(s,[x-9,y+tilt+3],[x+9,y-tilt+3],sun,light)
    s.line(x,y,x,y+3,shine)
    for(const dir of [-1,1]){
      const xx=x+dir*9,yy=y-dir*tilt+3
      for(const d of [-1,1])s.line(xx,yy,xx+4*d,yy+9,light)
      s.ellipse(xx,yy+9,5,2,ink);s.ellipse(xx,yy+9,4,1,sun)
      if(dir===1){
        s.ellipse(xx,yy+7,2,2,steel);s.dot(xx-1,yy+6,silver)
      }else{
        s.line(xx-2,yy+7,xx+2,yy+7,light)
        s.line(xx-1,yy+6,xx+1,yy+6,shine)
      }
    }
  })
}

function serve(n,f){
  const u=f*tau/16,h=-17-round(sin(u)),x=10
  actor(s,n,9,f,[0,0],{near:[6,h+1],far:[14,h+1],lean:1,step:true,dip:round(cos(u)),grips:2},()=>{
    shaft(s,[2,h],[19,h],sun,light)
    for(const a of [x-3,x+5]){
      s.rect(a-3,h-9,7,8,ink)
      s.rect(a-2,h-8,5,6,sun);s.line(a-1,h-8,a-1,h-3,light)
      s.line(a-2,h-4,a+2,h-4,steel)
      s.ellipse(a,h-9,3,2,0xffdc92);s.ellipse(a-1,h-10,2,1,shine)
      s.dot(a+2,h-10,shine)
    }
  })
}

function rope(n,f){
  const a=f*tau/16
  const hands=[5+round(cos(a)*4),-12+round(sin(a)*4)]
  const hook=[21,-34]
  beam(s,19,1,5,39)
  shaft(s,[9,-35],[26,-35])
  s.ellipse(...hook,4,4,wood);s.ellipse(...hook,3,3,steel);rivet(s,...hook)
  const y=-15+round(sin(a)*5)
  s.line(25,-34,25,y,shine)
  s.rect(20,y,12,9,ink);s.rect(21,y+1,10,7,teal);s.line(21,y+1,30,y+1,sky)
  s.line(22,y,29,y+7,light)
  actor(s,n,14,f,[0,0],{near:hands,far:[11,-19+round(sin(a)*2)],lean:cos(a),dip:sin(a),grips:2},(_,b)=>{
    s.line(...hands,...b,light)
    s.line(...b,17,-34,shine)
    s.line(hands[0],hands[1],1,-3,light)
    for(let j=0;j<3;j++){
      s.ellipse(6+j,-3+j,6,2,sun)
      s.line(1+j,-4+j,8+j,-4+j,shine)
    }
  })
}

function kitchen(n,f){
  const t=f*tau/16
  const base=-10
  for(const xx of [7,24])beam(s,xx,0,5,11)
  s.rect(4,-11,28,5,ink);s.rect(5,-10,26,3,oak);s.line(5,-10,30,-10,light)
  const a=[8,-20+round(4*sin(t))]
  actor(s,n,9,f,[0,0],{near:a,far:[15,-14],lean:2,dip:1+sin(t),nod:1,grips:1},()=>{
    for(let j=0;j<4;j++){
      const x=17+j*3
      s.ellipse(x,-13,3,2,0xa53325);s.ellipse(x,-14,2,1,0xe94e29);s.dot(x-1,-14,light)
    }
    s.ellipse(26,-15,4,4,0xeaa83a);s.ellipse(26,-14,3,2,shine)
    s.ellipse(16,-12,6,2,steel)
    shaft(s,a,[14,base-3],wood,sun)
    s.line(11,-12,19,-12,sky)
    s.dot(17,-13,silver)
  })
}

// The second pair of hands in a smithy, a weaving shed, a market, an inn, a harbour and a kitchen.
const trades=['smith','weaver','merchant','host','docker','baker']
for(let slot=0;slot<cultures;slot++)for(const [id,job] of [bellows,spin,weigh,serve,rope,kitchen].entries()){
  for(let f=0;f<16;f++){
    s.frame((slot*6+id)*16+f)
    s.trade=trades[id]
    job(staged(slot),f)
  }
}
s.save('helpers')
