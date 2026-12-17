import {bole} from './bark.mjs'
import {Stage} from './stage.mjs'
import {chair,cask,pane,hod} from './trade-props.mjs'
import {at,ink,wood,oak,sun,light,iron,steel,shine,round} from './yard.mjs'

// Turn the pole under the same pair of hands. Project the lashings along
// its length while gravity keeps the chair, pane and hod upright.
const turns=32, loads=10
const s=new Stage(72,68,loads,turns,[36,34])
function draw(type,angle){
  const u=Math.cos(angle),v=Math.sin(angle)
  // Half-pixels in the local frame of the load.
  const point=(x,y)=>[round(u*x-v*y),round(v*x+u*y)]
  const line=(x,y,a,b,c)=>s.line(...point(x,y),...point(a,b),c)
  const dot=(x,y,c)=>s.dot(...point(x,y),c)
  function plank(y){
    for(const [j,c] of [ink,shine,light,0xf5c15f,sun,0xc67332,wood,ink].entries()){
      line(-42,y+j,42,y+j,c)
    }
    line(-41,y+1,-41,y+6,oak)
    line(42,y+1,42,y+6,wood)
    line(40,y,45,y-3,ink)
    line(43,y+1,43,y+6,oak)
    line(44,y,44,y+5,wood)
    line(45,y-3,45,y+4,ink)
    line(43,y+1,44,y,light)
    line(42,y+6,45,y+4,ink)
    for(const x of [-35,-13,15,28]){
      line(x,y+3,x+5,y+3,0xe49242)
      dot(x+1,y+4,0xc26c35)
    }
  }
  if(type===0){
    s.fine(()=>bole(s,...point(-47,0),...point(47,0),9,true))
    return
  }
  if(type===1){
    s.fine(()=>{
      // Two timbers with their top face and a pair of green straps.
      for(let y=-10;y<=-7;y++)line(-42-y-7,y,42-y-7,y,y===-10?ink:0xe7983e)
      plank(-7)
      plank(1)
      line(-42,-7,-39,-10,ink)
      line(-39,-9,37,-9,shine)
      for(const x of [-32,31]){
        for(const [j,c] of [ink,0x29716d,0x89e2bd,0x144757,0x40999b,0x207176,ink].entries()){
          line(x+j,-10,x+j-2,-7,c)
          line(x+j-2,-7,x+j-2,8,c)
        }
        line(x-1,2,x+3,2,ink)
        dot(x+1,1,shine)
        dot(x,3,steel)
      }
    })
    return
  }
  function ropes(){
    for(const side of [-1,1]){
      const [x,y]=point(side*19,0)
      for(let j=-1;j<3;j++)s.line(x+j,y,side*11+j,12,[ink,sun,light,wood][j+1])
    }
  }
  s.fine(ropes)
  if(type>=4 && type<9){
    at(s,0,7,()=>{
      if(type===4)chair(s)
      else if(type===5)cask(s)
      else if(type===6)pane(s)
      else hod(s,type===8)
    })
  }else{
    const tint=type===9?[0x17363a,0x126453,0x39ac7e,0xb6f490]:type===2?[iron,0x8c8580,0xbfb5a2,0xf5dfb9]:[0x4c2b37,0x8e473a,0xd66c3a,0xefa963]
    s.poly([[-8,0],[8,0],[6,7],[2,9],[-5,8]],0x895032,ink)
    s.poly([[-8,1],[-4,-7],[5,-5],[7,0],[4,5],[-4,6]],tint[1],tint[0])
    s.poly([[-7,1],[-3,-6],[5,-5],[5,-2],[-1,1]],tint[2])
    s.line(-6,-1,-3,-5,tint[3])
    s.line(1,4,4,3,tint[0])
    s.dot(0,2,tint[3])
    s.fine(()=>{
      s.line(-13,0,-7,-13,tint[3])
      for(let i=0;i<20;i++){
        const a=round(10*Math.sin(i*1.1))
        const b=-2-((i*3)%8)+round(a*.13)
        s.dot(a,b,i%2?tint[1]:tint[3])
        if(type===3&&i%3===0)s.dot(a+1,b+1,shine)
        if(type===9&&i%3===0)s.line(a,b,a+2,b+1,i%2?0xffab5d:0xc46b41)
      }
      s.line(-9,14,3,16,sun)
      s.line(-9,13,4,15,wood)
    })
  }
  s.fine(()=>{
    for(const [j,color] of [ink,light,sun,0xbd6e34,oak,wood,ink].entries()){
      line(-46,j-3,46,j-3,color)
    }
    for(const x of [-46,46]){
      s.ellipse(...point(x,0),2,3,ink)
      s.ellipse(...point(x,0),1,2,sun)
    }
    for(const x of [-19,19]){
      for(const [j,c] of [ink,light,oak,wood,sun,ink].entries())line(x+j,-4,x-4+j,4,c)
      dot(x,2,shine)
      dot(x+2,1,wood)
    }
  })
}
for(let turn=0;turn<turns;turn++){
  for(let type=0;type<loads;type++){
    s.frame(loads*turn+type)
    draw(type,turn*Math.PI/turns)
    s.rim(0xffdb82,85)
  }
}
s.save('freight')
