import {Sheet, palette} from './pixels.mjs'
import {pennant} from './heraldry.mjs'

const s=new Sheet(96,96,8,4,[28,86])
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

for(let n=0;n<4;n++)for(let f=0;f<8;f++){
  s.frame(n*8+f)
  pole(n)
  pennant(s,n,f)
  for(const y of [-62,-42]){
    s.line(-3,y,6,y,ink);s.line(-2,y-1,5,y-1,gold);s.dot(-1,y-1,shine)
  }
}
s.save('flags')
