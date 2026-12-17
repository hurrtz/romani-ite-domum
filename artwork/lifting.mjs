import {bole} from './bark.mjs'
import {Stage} from './stage.mjs'
import {Sheet} from './pixels.mjs'
import {resident} from './identity.mjs'
import {arm} from './limbs.mjs'
import {posture} from './posture.mjs'
import {citizen,poses} from './citizen.mjs'
import {pack} from './atlas.mjs'
import {chair,cask,pane,hod} from './trade-props.mjs'
import {at,ink,wood,oak,sun,light,iron,steel,shine,round} from './yard.mjs'

const lifters=new Sheet(96,96,48,48,[48,86])
const arms=new Sheet(96,96,48,48,[48,86])
const roles=[1,0,3,2,4,5,12,13,14,15,16,17]
for(let n=0;n<4;n++)for(const [i,role] of roles.entries()){
  for(let d=0;d<4;d++)for(let f=0;f<12;f++){
    lifters.frame((n*12+i)*48+d*12+f)
    const walk=f<8,drop=walk?([2,6].includes(f)?-1:0):2*(f-7)
    const grip=drop-15,side=d>=2?-1:1
    const pose=walk?poses.walk:poses.idle
    const hands={near:[-2,grip+1-side],far:[5,grip+side*2],lean:1+round(drop*.4),dip:drop,nod:0,raised:true}
    citizen(lifters,n,role,d,pose,f%8,false,hands)
    const person=resident(n,role)
    const limb=posture(person,d,pose,f%8,hands).near
    arms.frame((n*12+i)*48+d*12+f).flip=lifters.flip
    arm(arms,person,limb,true)
    lifters.rim(0xffdf8f,101)
  }
}
pack(lifters,'lifters',2)
pack(arms,'grips',2)

// The same stocks in transit across a downhill road or lashed to a saddle.
// Flip horizontally for the other slope. Feet, cargo and palms share a rise.
const s=new Stage(72,52,9,2,[36,27])
function draw(type,onAnimal){
  const half=onAnimal?16:21
  const step=x=>round(x*(onAnimal?.21:.50))
  function bar(span=half){
    const x=span*2,y=round(2*span*(onAnimal?.21:.50))
    s.fine(()=>{
      for(const [j,color] of [ink,light,sun,0xbd6e34,oak,wood,ink].entries()){
        s.line(-x,-y+j-3,x,y+j-3,color)
      }
      s.ellipse(x,y,2,3,ink)
      s.ellipse(x,y,1,2,sun)
      s.dot(x-1,y-1,shine)
    })
  }
  function strap(x,h){
    const a=2*x,b=round(a*(onAnimal?.21:.50))
    s.fine(()=>{
      for(let j=0;j<6;j++){
        s.line(a+j,b-h*2,a-4+j,b+h*2,[ink,light,oak,wood,sun,ink][j])
      }
      s.line(a,b,a+2,b-2,shine)
      s.line(a-1,b+3,a-2,b+6,wood)
    })
  }
  if(type===0){
    const u=2*half,v=2*step(half)
    s.fine(()=>bole(s,-u,-v,u,v,onAnimal?8:9,true))
  }else if(type===1){
    s.fine(()=>{
      const k=x=>round(x*(onAnimal?.21:.50))
      const a=half*2-3, b=k(a)
      // Two sawn planks. The cut ends are perpendicular to the long face.
      for(let z of [1,-7]){
        for(const [j,c] of [ink,shine,light,0xf5c15f,sun,0xc67332,wood,ink].entries()){
          s.line(-a,-b+z+j,a,b+z+j,c)
        }
        s.poly([[a,b+z],[a+6,b+z-3],[a+6,b+z+3],[a,b+z+7]],oak,ink)
        s.line(a+2,b+z,a+5,b+z-2,light)
        s.line(a+1,b+z+4,a+4,b+z+2,wood)
        s.line(-a+6,-b+3+z,a-5,b-3+z,0xf4c357)
        for(let x of [-16,5,14]){
          s.line(x,k(x)+z+3,x+4,k(x+4)+z+3,0xe49242)
          s.dot(x+1,k(x)+z+4,0xc26c35)
        }
        if(z<0){
          s.poly([[-a,-b+z],[-a+6,-b+z-3],[a+6,b+z-3],[a,b+z]],0xedb34e,ink)
          s.line(-a+3,-b+z,a+1,b+z-1,shine)
          s.line(-a+7,-b+z-2,a+3,b+z-3,light)
          s.line(-a+15,-b+z+4,a-15,b+z-10,sun)
        }
      }
      for(const x of [10-a,a-9]){
        const v=k(x)
        for(let j=-3;j<=3;j++){
          const c=[ink,0x29716d,0x89e2bd,0x144757,0x40999b,0x207176,ink][j+3]
          s.line(x+j+4,v-10,x+j,v-7,c)
          s.line(x+j,v-7,x+j-1,v+7,c)
        }
        s.ellipse(x,v+2,3,2,ink);s.dot(x-1,v+1,shine)
        s.line(x-1,v,x+1,v+2,0x87ddd3)
      }
    })
  }else if(type>=4){
    const y=onAnimal?2:7
    if(!onAnimal){
      for(const x of [-10,10]){
        s.line(x,step(x),x*.5,y+1,ink)
        s.line(x+1,step(x),x*.5+1,y+1,sun)
      }
    }
    at(s,0,y,()=>{
      if(type===4)chair(s)
      else if(type===5)cask(s)
      else if(type===6)pane(s)
      else hod(s,type===8)
    })
    if(!onAnimal){
      bar()
      strap(-8,2);strap(8,2)
    }else{
      bar(10)
      s.line(6,-6,5,2,wood);s.line(5,-6,4,2,light)
    }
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
      s.fine(()=>{
        const u=x*2,v=k*2
        s.poly([[u-13,v-2],[u-7,v-15],[u+8,v-12],[u+12,v-7],[u-2,v]],tint[2])
        for(let i=0;i<20;i++){
          const a=u+round(10*Math.sin(i*1.1))
          const b=v-4-((i*3)%8)+round((a-u)*.13)
          s.dot(a,b,i%2?tint[1]:tint[3])
          if(type===3&&i%3===0)s.line(a,b,a+1,b+2,shine)
        }
        s.line(u-8,v-14,u-3,v-13,tint[3])
        s.line(u+9,v-6,u+6,v+2,tint[0])
        s.line(u+6,v+3,u+9,v+2,tint[2])
        s.line(u-9,v+4,u-4,v+7,tint[2])
        s.line(u-9,v+12,u+3,v+14,sun)
        s.line(u-9,v+11,u+4,v+13,wood)
      })
      for(const d of [-1,1]){
        s.line(x+d*5,k+6,x+d*9,step(x+d*9),wood)
        s.line(x+d*4,k+6,x+d*8,step(x+d*8),light)
      }
    }
    bar()
    if(onAnimal)strap(0,4)
    else {strap(-8,3);strap(7,3)}
  }
}
for(let i=0;i<18;i++){
  s.frame(i)
  draw(i%9,i>=9)
  s.rim(0xffdb82,85)
}
s.save('freight')
