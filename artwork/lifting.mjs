import {Sheet} from './pixels.mjs'
import {citizen,poses} from './figure.mjs'
import {ink,wood,oak,sun,light,iron,steel,shine,round} from './yard.mjs'

const lifters=new Sheet(48,48,48,48,[24,43])
const roles=[1,0,3,2,4,5,12,13,14,15,16,17]
for(let n=0;n<4;n++)for(const [i,role] of roles.entries()){
  for(let d=0;d<4;d++)for(let f=0;f<12;f++){
    lifters.frame((n*12+i)*48+d*12+f)
    const walk=f<8,drop=walk?([2,6].includes(f)?-1:0):2*(f-7)
    const grip=drop-15,side=d>=2?-1:1
    citizen(lifters,n,role,d,walk?poses.walk:poses.idle,f%8,false,{
      near:[-2,grip+1-side],far:[5,grip+side*2],lean:1+round(drop*.4),dip:drop,nod:0,raised:true
    })
    lifters.rim(0xffdf8f,101)
  }
}
lifters.save('lifters')

// The same stocks in transit across a downhill road or lashed to a saddle.
// Flip horizontally for the other slope. Feet, cargo and palms share a rise.
const s=new Sheet(72,52,4,2,[36,27])
function draw(type,onAnimal){
  const half=(onAnimal?16:type===0?26:21)
  const step=x=>round(x*(onAnimal?.21:.50))
  const line=(dy,c,a=-half,b=half)=>s.line(a,step(a)+dy,b,step(b)+dy,c)
  function strap(x,h){
    const y=step(x)
    s.line(x+1,y-h,x-2,y+h,ink)
    s.line(x+2,y-h+1,x-1,y+h,0xb77237)
    s.line(x+2,y-h+1,x,y,0xffdf83)
    s.line(x+3,y-h+2,x,y+h,wood)
    s.dot(x-1,y+1,shine)
  }
  if(type===0){
    // Full round trunk, lighter vertical split, growth rings, tied ends.
    for(const [j,col] of [ink,sun,0xc96d30,0x82372a,0xb05d2c,oak,0x79312c,wood,wood,ink].entries())line(j-5,col)
    for(let i=-half+1;i<=half-4;i+=5){
      const y=step(i)
      s.line(i,y-4,i+3,y-2,light)
      s.line(i+1,y,i+3,y+1,wood);s.dot(i+2,y+2,0xa34b2c)
    }
    const a=step(half)
    s.ellipse(half,a,4,5,ink);s.ellipse(half,a,3,4,light)
    s.ellipse(half,a,2,3,oak);s.ellipse(half,a,1,2,sun)
    s.dot(half,a,wood);s.dot(half-2,a-2,shine)
    strap(-half+5,4);strap(half-9,4)
  }else if(type===1){
    for(const z of [-3,1]){
      line(z-2,ink)
      line(z-1,shine);line(z,light);line(z+1,0xdf8334);line(z+2,wood)
      const y=step(half)
      s.line(half-1,y+z-2,half+3,y+z-4,ink)
      s.rect(half,y+z-2,4,4,wood)
      s.line(half,y+z-1,half+2,y+z-2,sun)
      line(z,0xec922e,-5,4)
    }
    strap(-half+6,5);strap(half-6,5)
  }else{
    // A wide sling or a pair of tied panniers under a wooden crossbar.
    const tint=type===2?[iron,0x8c8580,0xbfb5a2,0xf5dfb9]:[0x4c2b37,0x8e473a,0xd66c3a,0xefa963]
    for(const x of (onAnimal?[-6,5]:[0])){
      const k=step(x)+1
      s.poly([[x-8,k-1],[x+8,k-1],[x+6,k+6],[x+2,k+8],[x-5,k+7]],0x895032,ink)
      s.poly([[x-8,k],[x-4,k-8],[x+5,k-6],[x+7,k-1],[x+4,k+4],[x-4,k+5]],tint[1],tint[0])
      s.poly([[x-7,k],[x-3,k-7],[x+4,k-6],[x+5,k-3],[x-1,k]],tint[2])
      s.line(x-6,k-2,x-3,k-6,tint[3]);s.line(x+1,k+3,x+4,k+2,tint[0])
      s.dot(x,k+1,tint[3])
      for(const d of [-1,1]){
        s.line(x+d*5,k+6,x+d*9,step(x+d*9),wood)
        s.line(x+d*4,k+6,x+d*8,step(x+d*8),light)
      }
    }
    line(-2,ink);line(-1,light);line(0,sun);line(1,wood);line(2,ink)
    if(onAnimal)strap(0,4)
    else {strap(-8,3);strap(7,3)}
  }
}
for(let i=0;i<8;i++){
  s.frame(i)
  draw(i%4,i>=4)
  s.rim(0xffdb82,85)
}
s.save('freight')
