import {ink,wood,oak,sun,light,iron,steel,silver,shine,round,rivet} from './yard.mjs'

// Shared outlines between finished work at the bench and stock in transit.
// The origin is at the floor underneath the centre of each piece.
export function chair(s,stage=3){
  for(const x of [-8,3]){
    s.rect(x,-22,4,20,ink);s.rect(x+1,-21,2,18,oak)
    s.line(x+1,-21,x+1,-4,light)
    s.line(x+1,-7,x+2,-7,wood)
  }
  if(stage===0)return
  for(const y of [-20,-15]){
    s.rect(-7,y,13,4,ink);s.rect(-6,y+1,11,2,oak)
    s.line(-6,y+1,4,y+1,sun)
    s.dot(-6,y+1,shine);s.dot(4,y+1,shine)
  }
  if(stage<2)return
  for(const x of [-4,7]){
    s.rect(x,-7,4,8,ink);s.rect(x+1,-6,2,6,oak)
    s.line(x+1,-6,x+1,-2,light)
  }
  s.poly([[-8,-10],[5,-10],[10,-7],[10,-5],[-4,-5],[-8,-8]],wood,ink)
  s.poly([[-7,-9],[5,-9],[9,-7],[-3,-7]],sun)
  s.line(-3,-8,3,-8,light);s.line(-2,-6,9,-6,oak)
  if(stage===3){
    s.line(-6,-18,4,-18,0x378684);s.dot(-1,-18,shine)
    s.dot(-2,-6,silver);s.dot(8,-6,silver)
  }
}

export function cask(s,hoops=2,lid=true){
  // Belly, individual staves and iron hoops.
  for(let i=-16;i<=-2;i++){
    const width=7+round(1.3*Math.sin((16+i)*Math.PI/14))
    for(let x=-width;x<=width;x++){
      const y=i+round(2*(1-(x/width)**2))
      const strap=(hoops>0&&i>=-6&&i<=-5)||(hoops>1&&i>=-13&&i<=-12)
      const col=[ink,wood,oak,sun,light,shine]
      const tint=[ink,iron,steel,silver,silver,shine]
      let shade=x<-5?2:x<-3?4:x<0?3:x<5?2:1
      if(!strap&&x%3===0)shade--
      if(strap&&i%2===0)shade++
      s.dot(x,y,Math.abs(x)===width||i===-2?ink:(strap?tint:col)[shade])
    }
  }
  s.ellipse(0,-16,7,3,ink);s.ellipse(0,-16,6,2,light)
  s.ellipse(0,-16,5,1,lid?sun:wood)
  if(lid){
    s.line(-4,-17,0,-15,oak);s.line(0,-17,4,-15,oak)
    s.dot(2,-16,wood)
  }
}

export function pane(s){
  const pine=0x143746,sea=0x238696,glass=0x68d9d4,white=0xe1ffff
  s.poly([[-10,-19],[9,-13],[9,1],[-10,-5]],pine,ink)
  s.poly([[-9,-17],[8,-12],[8,-1],[-9,-6]],sea)
  s.poly([[-8,-16],[7,-12],[7,-3],[-8,-7]],glass)
  for(const x of [-8,-1]){
    s.line(x,-9,x+5,-14,white)
    s.line(x+1,-8,x+6,-13,0x95f6e2)
  }
  s.line(-8,-15,7,-11,0xc0fff2);s.line(-8,-16,6,-12,0x66c2d2)
  for(const i of [0,1]){
    const x=i?8:-10,y=i?-12:-18
    s.rect(x-1,y,3,13,wood)
    s.line(x,y,x,y+11,sun)
    rivet(s,x,y+2)
  }
  for(const y of [-18,-6]){
    s.line(-10,y,9,y+6,ink);s.line(-10,y-1,9,y+5,light)
  }
}

export function hod(s,sand){
  s.poly([[-10,-9],[10,-9],[7,-1],[0,1],[-7,-1]],oak,ink)
  for(let i=-7;i<=7;i+=3)s.line(i,-8,i*.8,-2,wood)
  s.line(-7,-4,7,-4,sun);s.line(-6,-3,6,-3,light)
  s.ellipse(0,-9,10,3,ink);s.ellipse(0,-9,9,2,light)
  const [a,b,c]=sand?[0xd38e45,0xf9cb72,0xffefd0]:[0xad3f2a,0xe56f39,0xffb664]
  s.poly([[-8,-9],[-6,-12],[-3,-12],[1,-15],[6,-12],[8,-9],[3,-8],[-4,-8]],a,wood)
  s.poly([[-7,-10],[-3,-11],[1,-14],[4,-12],[2,-10],[-3,-9]],b)
  s.line(-3,-11,0,-13,c);s.dot(-5,-10,c);s.dot(3,-9,b)
}

// Salted shoulder. The binding is wound from the thick end.
export function cured(s,wrap=4){
  s.ellipse(6,-2,2,2,ink);s.dot(7,-2,shine)
  s.ellipse(8,-5,2,2,ink);s.dot(8,-6,shine)
  s.line(4,-4,7,-4,light)
  s.poly([[-8,-7],[-4,-11],[0,-11],[5,-7],[6,-4],[4,-1],[-5,0],[-8,-3]],0xa3332c,ink)
  s.ellipse(-4,-6,4,4,0xffc583)
  s.ellipse(-4,-6,3,3,0xd94737)
  s.ellipse(-5,-6,1,1,0xff9673);s.dot(-3,-8,shine)
  s.line(0,-9,4,-6,0xff9958);s.line(-4,-2,2,-3,0x732f37)
  for(let i=0;i<wrap;i++){
    s.line(-6+3*i,-10+i%3,-3+3*i,-1-i%2,wood)
    s.line(-6+3*i,-9+i%3,-4+3*i,-2-i%2,shine)
  }
}
