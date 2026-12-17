import {at,ink,wood,oak,sun,light,iron,steel,silver,shine,round,sin,cos,tau,ease} from './yard.mjs'

const brass=0xed8d39,gleam=0xffefa4,amber=0xe6921e,cream=0xffffd6

export function mug(s,x,y,fill){
  s.ellipse(x+4,y-4,2,3,ink);s.ellipse(x+4,y-4,1,2,light)
  s.rect(x-4,y-8,8,9,ink);s.rect(x-3,y-7,6,7,oak)
  s.line(x-2,y-6,x-2,y-1,sun);s.line(x-1,y-5,x-1,y-1,brass)
  s.line(x-3,y-2,x+2,y-2,steel);s.dot(x-2,y-2,shine)
  s.line(x-3,y-7,x+2,y-7,silver)
  if(fill>.14){
    s.ellipse(x,y-7,3,1,amber)
    if(fill>.66){
      s.ellipse(x-1,y-8,3,2,gleam);s.ellipse(x+2,y-8,2,1,cream)
      s.line(x-3,y-8,x-3,y-5,cream);s.dot(x+1,y-10,cream)
    }
  }
}

// Cider comes in a green glazed flask with the orchard's apple label.
export function cider(s,x,y,open=false){
  at(s,x,y,()=>s.fine(()=>{
    s.ellipse(0,-1,10,3,ink,96)
    s.poly([[-10,-2],[-10,-16],[-5,-21],[-5,-28],[5,-28],[5,-21],[10,-16],[10,-2],[7,0],[-7,0]],0x194336,ink)
    s.poly([[-9,-4],[-9,-16],[-4,-20],[-4,-26],[1,-26],[1,-2],[-5,-2]],0x347142)
    s.line(-6,-17,-3,-20,0xa9d454);s.line(-6,-16,-6,-5,0xa9d454)
    s.line(-4,-21,-4,-26,0x97ba41)
    s.rect(-6,-29,13,5,ink);s.rect(-5,-28,11,2,0x73a744)
    s.line(-4,-28,-1,-28,shine)
    if(!open){
      s.rect(-4,-33,9,5,ink);s.rect(-3,-32,7,3,oak);s.line(-3,-32,3,-32,sun)
    }
    s.rect(-10,-15,21,11,ink);s.rect(-9,-14,19,9,light)
    s.rect(-7,-14,13,8,shine)
    s.ellipse(-2,-10,3,3,0xe04428);s.ellipse(1,-10,3,3,0xc22321)
    s.line(0,-12,2,-14,0x226844);s.dot(-3,-12,cream)
    s.dot(-8,-16,cream);s.line(-6,-4,-4,-3,0xa9d454)
  }))
}

// A red earthenware dish with apple, cheese, green herbs and the
// kitchen's white rim. Keep the spoon in the stew until it is lifted.
export function meal(s,x,y,hot=0,spoon=true){
  at(s,x,y,()=>s.fine(()=>{
    s.ellipse(0,0,14,3,ink,107)
    s.poly([[-15,-8],[15,-8],[11,-2],[6,0],[-6,0],[-11,-2]],0xb94028,ink)
    s.line(-9,-2,-2,-1,sun)
    s.ellipse(0,-8,15,7,ink);s.ellipse(0,-8,14,6,0xffcf84)
    s.ellipse(-1,-8,13,5,cream);s.ellipse(0,-9,11,4,0xa84124)
    s.ellipse(0,-8,10,3,0xef8023)
    if(spoon){
      s.line(5,-9,13,-21,ink);s.line(6,-9,14,-21,oak);s.line(7,-9,15,-21,ink)
      s.ellipse(14,-21,2,3,ink);s.ellipse(14,-21,1,2,sun)
    }
    for(const [x,y,c] of [[-8,-10,light],[-6,-9,0x859d24],[-3,-7,cream],[-1,-10,0xfedf35],[2,-9,0xdf3029],[6,-8,light],[5,-11,0x91b333]]){
      s.rect(x-1,y-1,4,3,c);s.dot(x,y-1,cream)
    }
    if(hot>0)for(let i=0;i<2;i++){
      const v=hot*19+i*2.7
      for(let j=0;j<12;j++){
        const a=round(-5+i*8+1.6*sin(j*.47-v))
        s.rect(a,-15-j,2,1,cream,round((.95-j/14)*162*(.88+.12*sin(v))))
      }
    }
  }))
}
