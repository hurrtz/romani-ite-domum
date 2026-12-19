import {Sheet, palette} from './pixels.mjs'
import {pennant,crests} from './heraldry.mjs'
import {cultures,look} from './identity.mjs'

const s=new Sheet(96,96,8,cultures,[28,86])
const [ink,shade,oak,cedar,honey,brass,gold,shine]=palette('2c1f2c 482336 723135 ac5734 ed9955 c27832 ffd766 fff2ae')
function pole(n){
  s.ellipse(6,0,19,5,ink,52);s.ellipse(1,0,13,4,ink,88)
  s.ellipse(0,-1,9,3,ink)
  s.rect(-8,-5,16,5,shade);s.ellipse(0,-5,8,3,ink)
  s.ellipse(-1,-5,7,2,cedar);s.line(-7,-5,-3,-7,honey)
  for(const x of [-6,-3,1,5])s.line(x,-4,x,-1,oak)
  s.rect(-3,-69,7,65,ink)
  for(const [i,c] of [cedar,honey,cedar,oak,shade].entries())s.line(i-2,-67,i-2,-6,c)
  for(const y of [-63,-43,-15,-9]){
    s.rect(-4,y,9,4,ink)
    s.line(-3,y+1,3,y+1,brass);s.line(-3,y+2,1,y+2,gold)
    s.dot(-2,y+1,shine);s.dot(2,y+2,cedar)
  }
  s.ellipse(0,-65,4,2,ink);s.ellipse(0,-66,4,1,brass)
  s.line(-2,-66,1,-66,shine)
  const tip=n===2?-78:-76
  s.poly([[0,tip],[4,-71],[2,-67],[-3,-67],[-4,-71]],gold,ink)
  s.line(-2,-71,-1,tip+3,shine);s.line(2,-72,1,-68,brass)
  s.dot(1,-73,shine);s.dot(0,-68,cedar)
}

for(let slot=0;slot<cultures;slot++)for(let f=0;f<8;f++){
  const n=look(slot)
  s.frame(slot*8+f)
  pole(n)
  pennant(s,n,f)
  for(const y of [-62,-42]){
    s.line(-3,y,6,y,ink);s.line(-2,y-1,5,y-1,gold);s.dot(-1,y-1,shine)
  }
}
s.save('flags')

// Boundary stones repeat the town's actual device. A low stone takes
// up half the height of a flag, even with its cap and carved footing.
const boundary=new Sheet(48,48,cultures,1,[20,38])
for(let slot=0;slot<cultures;slot++){
  const n=look(slot)
  const p=boundary.frame(slot)
  const [groove,dark,clay,warm,sun,lit]=palette([
    '593938 846050 ad8667 d3a67a efcb92 ffe4ad',
    '6c342d 963e2f be592e d8753b f49d42 ffcb67',
    '333042 4a4052 655963 8c7975 b19a84 dec59d',
    '3b3442 564958 7b6870 a98e79 d5b48d ffdfad'
  ][n])
  const [hem,dye,centre,thread]=palette([
    '842632 c1322c e3522c ffc85d',
    '29235d 4141a1 6267d3 ffd565',
    '153850 1b626b 248b8b bdf5d5',
    '772134 a42a2f d83225 ffc064'
  ][n])
  const course=(w,y,h)=>{
    p.rect(-w,y,w*2+1,h,ink)
    p.rect(-w+1,y+1,w*2-2,h-2,clay)
    p.rect(-w+1,y+1,4,h-2,sun)
    p.rect(w-4,y+1,4,h-2,dark)
    p.line(0,y+h-2,w-1,y+h-2,groove)
    p.line(-w+1,y+1,w-5,y+1,lit)
    p.line(w-3,y+1,w-1,y+1,warm)
  }
  p.ellipse(6,0,18,4,0x272239,52)
  p.ellipse(1,0,13,3,ink,96)
  course(12,-5,6)
  course(10,-10,6)
  course(10,-26,17)
  p.rect(-8,-24,17,17,groove)
  p.rect(-7,-23,15,15,hem)
  p.rect(-7,-22,13,14,dye)
  p.rect(-6,-22,10,12,centre)
  p.line(-7,-23,6,-23,thread)
  p.line(-7,-9,6,-9,thread)
  for(const [j,row] of crests[n].entries())for(let i=0;i<row.length;i++){
    if(row[i]!=='#')continue
    p.dot(i-4,j-20,hem)
    p.dot(i-5,j-21,j<5?shine:thread)
  }
  if(n===0){
    course(12,-28,5)
    p.poly([[-10,-28],[-6,-32],[7,-32],[11,-28]],warm,ink)
    p.line(-8,-29,-5,-31,lit);p.line(-5,-31,4,-31,sun)
    p.line(5,-31,9,-29,dark);p.line(-2,-30,3,-30,gold)
  }else if(n===1){
    p.poly([[-11,-24],[-8,-30],[-5,-31],[0,-35],[5,-31],[8,-30],[11,-24]],warm,groove)
    p.line(-10,-25,-7,-30,lit);p.line(-6,-30,-1,-34,sun)
    p.poly([[2,-33],[7,-30],[10,-25],[5,-25]],clay)
    for(let i=-6;i<=6;i+=3){
      p.line(i-1,-27,i,-25,shine);p.line(i,-25,i+1,-27,shine)
    }
    p.ellipse(0,-30,2,2,hem);p.dot(-1,-30,gold)
  }else if(n===2){
    p.poly([[-10,-25],[-7,-31],[0,-35],[7,-31],[10,-25]],clay,ink)
    p.line(-9,-25,-6,-30,sun);p.line(-6,-30,0,-34,lit)
    p.poly([[0,-34],[6,-30],[9,-25],[5,-25]],dark)
    p.line(-9,-24,9,-24,groove);p.line(-8,-25,7,-25,warm)
    p.line(-4,-26,0,-31,hem);p.line(0,-31,4,-26,hem)
    p.line(0,-30,0,-26,thread)
  }else{
    course(11,-27,4)
    p.poly([[-14,-30],[-8,-28],[-1,-34],[2,-34],[9,-28],[14,-30],[11,-24],[-11,-24]],0x185555,ink)
    p.line(-12,-27,12,-27,0x308b80);p.line(-10,-25,10,-25,gold)
    p.line(-8,-27,-1,-33,0x6bb897);p.line(8,-27,1,-33,0x308b80)
    for(const i of [-5,0,5])p.dot(i,-27,0x8cdbb5)
    p.ellipse(0,-34,2,2,ink);p.ellipse(0,-34,1,1,gold);p.dot(-1,-35,shine)
  }
  for(const [x,y] of [[-13,1],[-8,2],[-6,1],[9,1]]){
    p.line(x,y,x-2,y-3,0x404628)
    p.line(x,y-1,x+1,y-4,0x5d7129)
    p.dot(x+1,y-4,0xa9ad39)
  }
}
boundary.save('boundary')
