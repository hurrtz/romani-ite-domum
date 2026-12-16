// Shelf lining for the treasurer's cabinet at logical UI scale.
import { Sheet, reseed, rnd, tint, palette } from './pixels.mjs'

const s = new Sheet(192, 154, 3, 1, [96,77])
const wood = palette('241b24 3c2226 59322c 784735 9f6644 cd8d58')
const metal = palette('563421 8e542d c29144 ebc46e ffe7a4')
const bays = [0x173034,0x1b4051,0x284a43]
for(let i=0;i<3;i++) {
  s.frame(i)
  reseed(45)
  const wall=bays[i]
  for(let y=-74;y<73;y++){
    const a=92-Math.max(0,Math.abs(y)-70)
    for(let x=-a;x<=a;x++){
      const radius=Math.sqrt(x*x+(y+4)*(y+4))
      const light=Math.floor((1-radius/99)*6)*3
      const value=light+rnd(-2,2)-Math.max(0,Math.max(Math.abs(x)-76,-55-y))*1.4
      s.dot(x,y,tint(wall,value))
    }
  }
  for(let n=0;n<40;n++){
    const a=Math.PI*n/20,c=tint(wall,11)
    const ring=r=>[Math.cos(a)*r,Math.sin(a)*r-4]
    const point=ring(46)
    s.line(...point,...ring(n%5===0?62:n%2?54:58),c)
    if(n%5===0)s.ellipse(...ring(62),2,2,c)
  }
  for(let x=-91;x<=91;x++){
    for(let y=53;y<74;y++){
      const plank=[0,1,2,2,1,2,3,3,2,3,4,4,2,2,4,5,2,1,2,2,0][y-53]
      s.dot(x,y,tint(wood[plank],rnd(-7,7)+Math.sin(x*.04)*8))
    }
  }
  s.ellipse(0,59,61,6,0x211c28,180)
  s.ellipse(0,57,51,4,0x161624)
  s.rect(-37,51,75,7,wood[0])
  s.ellipse(0,51,38,5,wood[1])
  s.ellipse(0,52,36,4,metal[1])
  s.ellipse(0,51,32,3,0x1b2425)
  s.line(-29,57,29,57,metal[2])
  s.line(-12,57,12,57,metal[4])
  for(const d of [-1,1]){
    s.flip=d
    for(let j=0;j<7;j++){
      const c=wood[[0,2,5,4,3,2,0][j]]
      s.line(j-92,-69,j-92,72,c)
      s.line(-86,-74+j,0,-74+j,c)
      s.line(-92+j,-69,-86,-74+j,c)
    }
    for(const dy of [-1,1]){
      const x=-88, y=dy*68
      s.poly([[x,y],[x+13,y],[x+4,y-dy*5],[x,y-dy*13]],metal[2],wood[0])
      s.line(x+1,y-dy,x+9,y-dy,metal[4])
      s.ellipse(x+3,y-dy*3,2,2,metal[0])
      s.dot(x+3,y-dy*4,metal[4])
    }
  }
}
s.save('cabinet')
