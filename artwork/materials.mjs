import {Stage} from './stage.mjs'
import {palette,tint,rnd,reseed} from './pixels.mjs'
import {bole} from './bark.mjs'
import {vessel} from './harvest.mjs'
import {chair,pane,roll} from './trade-props.mjs'
import {ink,wood,oak,sun,light,steel,iron,silver,shine} from './yard.mjs'

// A single piece with its bottom on the ground. Keep each stack countable.
// The sequence is the order in which the construction yard takes delivery.
const s = new Stage(44,40,11,1,[22,32])
const stone=palette('383440 4b4d60 777783 9a968f c7bfaa e7d8bc ffe9be')
const cloth=palette('372539 71305a 9e3457 cd4c56 f97960 ffbd70 fff5ce')
function block(c,w,d,h,k){
  const u=w-d,v=Math.floor(w*k)
  const a=[-w,-h-v],b=[-u,-h-v-d],g=[w,-h],f=[u,-h+d]
  const lower=([x,y])=>[x,y+h-d]
  s.poly([a,f,lower(f),lower(a)],c[3],c[0])
  s.poly([f,g,lower(g),lower(f)],c[1],c[0])
  s.poly([a,b,g,f],c[4],c[0])
  s.line(a[0]+1,a[1],f[0],f[1],c[6])
  s.line(f[0]-1,f[1],f[0]-1,-1,c[4])
  s.line(f[0]+1,f[1]+1,g[0]-1,g[1]+1,c[2])
}
s.frame(0)
s.fine(()=>{
  reseed(837)
  block(stone,11,5,12,.29)
  for(let i=0;i<20;i++){
    const x=rnd(-5,5)
    s.dot(x,-12+Math.round(.27*x)+rnd(-2,1),tint(stone[4],rnd(-19,20)))
    s.dot(x,-6+Math.round(.28*x)+rnd(-1,1),tint(stone[3],rnd(-21,19)))
  }
})
s.frame(1)
s.fine(()=>bole(s,-27,-14,27,-6,6))
s.frame(2)
s.fine(()=>{
  block([ink,wood,oak,0xc57739,0xed9e45,light,shine],30,6,12,.32)
  for(let j=0;j<4;j++)s.line(-16,-20+j*2,16,-11+j*2,j%2?0xf9ba61:0xc16d38)
  s.line(25,-3,29,-7,sun)
})
s.frame(3)
s.fine(()=>{
  block([ink,iron,steel,0x899aa5,0xb4c4bf,silver,shine],16,5,12,.42)
  for(let j=0;j<2;j++)s.line(-9,-17+j,7,-10+j,0xe4eff7)
  s.line(-11,-9,4,-3,0x72808b)
})
s.frame(4)
s.fine(()=>{
  block(cloth,16,6,13,.4)
  for(let i=0;i<4;i++){
    const k=2*i
    s.line(-13,-12+k,7,-4+k*.5,i%2?cloth[2]:cloth[4])
    s.ellipse(10,-6,4-i,5-i,cloth[[0,5,2,4][i]])
  }
  for(const a of [-7,6]){
    s.line(a,-20+(a+7)*.4,a-5,-14+(a+7)*.4,ink)
    s.line(a+1,-20+(a+7)*.4,a-4,-14+(a+7)*.4,shine)
    s.line(a-4,-13+(a+7)*.4,a-4,-7+(a+7)*.4,light)
  }
})
s.frame(5);pane(s)
s.frame(6);chair(s)
s.frame(7)
s.fine(()=>{
  for(const d of [-1,1]){
    s.flip=d
    for(let i=-2;i<3;i++)s.line(-10+i,-4,8+i,-26,[ink,sun,oak,wood,ink][i+2])
    s.poly([[1,-27],[5,-32],[18,-22],[14,-17]],iron,ink)
    s.line(4,-30,16,-21,silver);s.line(5,-30,17,-21,steel)
    s.line(14,-18,17,-22,shine)
  }
  s.flip=1
  block([ink,wood,oak,0xb56733,0xea9849,light,shine],18,6,16,.21)
  for(const x of [-14,6]){
    s.line(x,-13+x*.22,x,-4+x*.22,iron)
    s.line(x+1,-13+x*.22,x+1,-4+x*.22,ink)
    s.dot(x,-11+x*.22,silver)
  }
})
s.frame(8)
s.fine(()=>{
  for(const [x,y] of [[-5,-9],[4,-6],[0,-14]]){
    s.poly([[x-12,y],[x-8,y-5],[x+11,y-1],[x+12,y+4],[x+5,y+5]],steel,ink)
    s.line(x-8,y-4,x+10,y,shine)
    s.line(x-9,y,x+10,y+4,iron)
    for(const a of [-7,6])s.ellipse(x+a,y+(a<0?-1:2),1,1,ink)
  }
  for(const x of [-6,7]){
    s.line(x,-19,x-2,-3,ink)
    s.line(x+1,-19,x-1,-3,light)
  }
})
s.frame(9);roll(s,1,-4,0xb4522e)
s.frame(10);vessel(s,0,-1,7,true)
s.save('materials')
