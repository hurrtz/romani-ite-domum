import {tint} from './pixels.mjs'
import {at,ink,wood,oak,sun,light,iron,steel,silver,shine,round,rivet} from './yard.mjs'
const linen=0xfff9e9

// Shared outlines between finished work at the bench and stock in transit.
// The origin is at the floor underneath the centre of each piece.
export function roll(s,x,y,col,wet=false){
  const flax=0xfcc170,deep=0x773633
  const edge=wet?0xbc8050:0x9c4827
  s.rect(x-7,y-4,15,9,ink)
  s.rect(x-6,y-3,13,7,col)
  s.line(x-6,y-3,x+6,y-3,wet?shine:light)
  s.line(x-5,y+2,x+6,y+2,edge)
  s.line(x-5,y+3,x+6,y+3,deep)
  s.ellipse(x-6,y,3,4,ink);s.ellipse(x-6,y,2,3,edge)
  s.ellipse(x-6,y,1,2,light);s.dot(x-6,y,wood)
  if(!wet){
    s.line(x+2,y-3,x+2,y+3,flax)
    s.line(x+3,y-3,x+3,y+3,shine);s.dot(x+2,y,deep)
  }
}

export function chair(s,stage=3){
  for(const x of [-8,3]){
    s.rect(x,-22,4,20,ink);s.rect(x+1,-21,2,18,oak)
    s.line(x+1,-21,x+1,-4,light)
    s.line(x+1,-7,x+2,-7,wood)
  }
  s.fine(()=>{
    for(const x of [-16,6]){
      s.line(x+3,-41,x+3,-6,0xc9793d)
      s.line(x+5,-39,x+5,-27,wood)
      s.ellipse(x+3,-43,3,2,ink)
      s.ellipse(x+3,-44,2,1,light)
    }
  })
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
    s.fine(()=>{
      for(const x of [-12,8]){
        for(const y of [-37,-27]){
          s.ellipse(x,y,2,2,ink);s.dot(x,y,sun);s.dot(x-1,y-1,light)
        }
      }
      for(const d of [-1,1]){
        s.line(-2,-37,-2+5*d,-34,0x68c6aa)
        s.line(-2,-35,-2+3*d,-37,0x318687)
      }
      s.line(-7,-17,0,-13,wood)
      s.line(4,-17,11,-13,wood)
      s.line(5,-16,11,-13,0xffcb72)
      s.line(-4,-13,18,-13,light)
      for(const x of [-6,16])s.line(x,-10,x,-2,0xdf9141)
    })
  }
}

export function cask(s,hoops=2,lid=true){
  s.fine(()=>{
    const staves=[ink,wood,0x864032,oak,0xbd6e33,sun,light,shine]
    for(let i=-32;i<=-4;i++){
      const width=14+round(2.5*Math.sin((32+i)*Math.PI/28))
      for(let x=-width;x<=width;x++){
        const d=x/width
        const y=i+round(4*Math.sqrt(1-d*d))
        const j=hoops>0&&i>=-12&&i<=-9?i+12:hoops>1&&i>=-26&&i<=-23?i+26:-1
        const metals=[ink,iron,steel,0xada5a0,silver,0xe9ddd2,shine,0xfff9c2]
        let shade=d<-.87?2:d<-.66?5:d<-.45?6:d<-.2?5:d<.22?4:d<.55?3:2
        let color
        if(j>=0){
          color=j===3?ink:metals[shade+(j===0?1:j===1?-1:0)]
          if(j===1&&[7,-3,-12].includes(x))color=ink
          if(j===2&&[7,-3,-12].includes(x))color=silver
        }else{
          const edge=round(Math.asin(d)*12)
          if(edge%5===0)shade-=2
          if(edge%5===1)shade++
          color=staves[shade]
        }
        s.dot(x,y,Math.abs(x)===width||i===-4?ink:color)
      }
    }
    s.ellipse(0,-32,14,6,ink);s.ellipse(0,-32,13,5,light)
    s.ellipse(0,-32,12,4,wood)
    if(lid){
      s.ellipse(0,-31,11,3,sun)
      for(const x of [-7,-2,3])s.line(x-1,-33,x+4,-29,oak)
      s.ellipse(6,-32,2,1,wood);s.dot(6,-32,light)
    }
    s.line(-9,-36,-3,-37,shine)
  })
}

export function pane(s){
  s.fine(()=>{
    // Two packing battens and a cross brace hold a handblown pane apart
    // from the sling. Paint the reflection in the plane of the glass.
    const c=[0x12323e,0x154457,0x1d7081,0x38afa9,0x63d5c9,0x91f2d6,0xe9fff2]
    for(let x=-20;x<=18;x++){
      const dy=round((x+20)*.32)
      for(let v=0;v<=27;v++){
        const u=(x+v+35)%24
        let k=u===0||u===1?6:u===2||u===8?5:v>17?3:4
        if(x< -16||v<4||x>15||v>23)k=2
        if(v===0||v===27)k=0
        s.dot(x,-38+dy+v,tint(c[k],-round(v*.4)))
      }
    }
    for(const x of [-20,16]){
      const y=x===16?-26:-38
      s.rect(x-1,y,5,27,ink)
      s.line(x,y,x,y+26,sun);s.line(x+1,y,x+1,y+25,oak)
      rivet(s,x+1,y+4)
    }
    for(const y of [-38,-14]){
      for(let i=0;i<5;i++)s.line(-21,y+i,18,y+12+i,[ink,light,oak,wood,ink][i])
      s.dot(-17,y+2,shine);s.dot(15,y+13,shine)
    }
  })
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
  s.fine(()=>{
    for(let i=0;i<33;i++){
      const x=round(13*Math.sin(i*1.1))
      const y=-18-round((1-Math.abs(x)/15)*(i*3%11))
      s.dot(x,y,i%3?tint(a,12):c)
    }
    for(let j=0;j<4;j++){
      const y=-13+j*3
      for(let x=-14+j;x<=14-j;x++)
        s.dot(x,y+round(2*(1-x*x/240)),(x+j)%5===0?wood:sun)
    }
    s.line(-11,-3,3,0,ink)
  })
}

// A joint of beef with a rim of fat, its bone and up to four strings.
export function joint(s,[x,y],ties=0,loop=false){
  at(s,x,y,()=>s.fine(()=>{
    if(loop){
      s.line(-3,-12,0,-18,wood);s.line(0,-18,3,-11,linen)
      s.dot(0,-18,shine)
    }
    s.ellipse(9,-4,3,2,ink);s.ellipse(9,-4,2,1,linen);s.dot(10,-5,shine)
    s.poly([[-10,-6],[-6,-12],[2,-13],[8,-9],[8,-3],[4,0],[-6,0]],0xa92f2c,ink)
    s.line(-6,-11,2,-12,0xffe6c4);s.line(3,-12,7,-9,0xffe6c4);s.line(-9,-6,-6,-11,0xf3c7a0)
    s.ellipse(-3,-6,4,3,0xd6493c);s.line(-5,-7,-1,-8,0xff9c80)
    s.line(1,-4,5,-6,0xe9705a);s.line(-4,-2,3,-2,0x7d2430)
    for(let i=0;i<ties;i++){
      s.line(-7+4*i,-11-i%2,-6+4*i,-1,wood)
      s.dot(-7+4*i,-10,linen);s.dot(-6+4*i,-6,shine);s.dot(-6+4*i,-3,linen)
    }
  }))
}
