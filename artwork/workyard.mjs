import {at,rivet,beam,shaft,ink,wood,oak,sun,light,iron,steel,silver,shine,round,sin,cos,tau} from './yard.mjs'

import {table} from './shopfloor.mjs'

const brass=0xcb7037

function bolt(s,x,y){
  s.ellipse(x,y,3,3,ink)
  s.ellipse(x,y-1,2,2,brass)
  s.line(x-2,y-2,x,y-3,light);s.dot(x-1,y-2,shine)
  s.line(x-1,y+1,x+1,y-2,wood)
}

function grain(s,x,y,width){
  for(let i=0;i<width-3;i+=2){
    const u=x+i,w=Math.min(width-i-2,4)
    if(i%11>3)continue
    s.line(u,y+i%3,u+w,y+(i+1)%3,i%4?wood:0xdd7337)
    if(i%8===0)s.dot(u+1,y-1,0xffb358)
  }
}

export function bench(s,x,y,half=17,height=13){
  table(s,x,y,half,height)
  at(s,x,y,()=>s.fine(()=>{
    const w=2*half
    s.line(-w+1,1,w-1,1,0x9d4c30)
    s.line(-w+1,3,w-1,3,0xdd7337)
    s.line(-w+1,7,w-1,7,0x552539)
    grain(s,-w+2,4,w*2-4)
    for(const d of [-1,1]){
      const u=d*(w-8)+1
      s.rect(u-4,2,9,7,ink);s.rect(u-3,2,7,6,iron)
      s.line(u-3,2,u+3,2,silver);s.line(u-3,3,u-3,7,steel)
      bolt(s,u,5)
      s.line(u-2,11,u-2,2*height-2,0xde7137)
      s.line(u,13,u+1,2*height-4,wood)
      s.rect(u-4,2*height-4,9,4,iron);s.line(u-4,2*height-4,u+4,2*height-4,steel)
      s.dot(u-3,2*height-3,light)
    }
  }))
}

// A cooper's tub seen from above. Draw the contents before the lip so
// the paddles, loose fibre and wet cloth can pass below the surface.
export function tub(s,x,y,water,glint,contents){
  at(s,x,y,()=>{
    s.ellipse(0,11,15,4,0x211c33,122)
    s.fine(()=>{
      s.poly([[-25,-2],[25,-2],[20,20],[13,24],[-14,24],[-20,20]],wood,ink)
      s.ellipse(0,1,25,9,ink)
      s.ellipse(0,0,24,8,sun)
      s.ellipse(0,0,21,6,wood)
      s.ellipse(0,2,20,5,water)
      s.line(-16,1,-9,-1,glint);s.line(10,4,14,3,glint)
    })
    if(contents)contents()
    s.fine(()=>{
      for(let i=0;i<48;i++){
        const a=i/47*Math.PI
        const u=round(cos(a)*24),v=round(sin(a)*8)
        const z=round(u*.84)
        s.line(u,v,z,v+15,ink)
        s.line(u,v+1,z,v+14,i<13?wood:i%5===1?sun:oak)
        if(i%5===0)s.line(u,v+2,z,v+14,wood)
        s.dot(u,v,light);s.dot(u,v+1,sun)
        for(const h of [3,11]){
          const xx=u+round((z-u)*h/15)
          s.rect(xx,v+h,1,3,ink)
          s.dot(xx,v+h+1,i<11?iron:i<32?steel:silver)
          if(i%8===0)s.dot(xx,v+h,shine)
        }
      }
    })
  })
}

export function winch(s,x,y,angle,r=8){
  at(s,x,y,()=>{
    s.ellipse(0,0,r,r,ink)
    s.ellipse(0,0,r-1,r-1,sun)
    s.ellipse(0,0,r-2,r-2,wood)
    for(let i=0;i<4;i++){
      const a=angle+i*tau/4
      s.line(0,0,cos(a)*(r-1),sin(a)*(r-1),light)
    }
    rivet(s,0,0)
    shaft(s,[0,0],[cos(angle)*r,sin(angle)*r],iron,steel)
    s.ellipse(cos(angle)*r,sin(angle)*r,2,2,ink)
    s.dot(cos(angle)*r,sin(angle)*r,sun)
  })
}

// The paper mill and printer both use a wooden screw and platen.
export function press(s,x,y,drop,turn,bed){
  at(s,x,y,()=>{
    for(const d of [-1,1])beam(s,d*11-2,11,5,40)
    s.rect(-14,0,29,6,ink);s.rect(-13,1,27,3,oak);s.line(-12,1,12,1,light)
    s.line(-10,3,-4,3,wood);s.line(3,3,8,3,wood)
    for(const u of [-11,11])rivet(s,u,2)
    if(bed)bed()
    const base=round(-13+drop*10)
    s.rect(-3,-34,7,base+34,ink)
    for(let v=-33;v<base-1;v+=3){
      const offset=turn%3
      s.line(-2,v+2+offset,2,v+offset,iron)
      s.line(-2,v+1+offset,2,v-1+offset,silver)
    }
    s.rect(-10,base-4,21,5,ink);s.rect(-9,base-3,19,3,oak)
    s.line(-8,base-3,8,base-3,sun);s.line(-9,base-1,9,base-1,steel)
    for(const u of [-7,6])s.dot(u,base-2,light)
    s.rect(-15,-29,31,7,ink);s.rect(-14,-28,29,5,oak)
    s.rect(-13,-28,27,2,sun);s.line(-13,-28,12,-28,light)
    for(const u of [-11,11])rivet(s,u,-25)
    s.rect(-4,-30,9,9,iron);s.rect(-3,-29,7,7,steel)
    s.fine(()=>{
      for(const d of [-1,1]){
        const u=d*22+1
        s.rect(u-4,-46,9,4,wood);s.line(u-4,-42,u-4,-12,0xe58741)
        s.line(u-2,-30,u-2,-9,sun);s.line(u+1,-28,u,-12,wood)
        s.rect(u-5,16,11,5,ink);s.rect(u-4,16,9,3,iron);s.line(u-4,16,u+4,16,steel)
        bolt(s,u,-50);bolt(s,u,5)
        s.line(d*9,-53,d*18,-53,0xe58540)
        s.dot(u+1,-40,light)
      }
      grain(s,-17,-51,35);grain(s,-17,5,34)
      grain(s,-14,base*2-4,28)
      s.rect(-8,-60,18,18,ink);s.rect(-7,-59,16,16,iron)
      s.line(-6,-58,7,-58,silver);s.line(-7,-59,-7,-45,steel)
      s.rect(-5,-56,12,11,steel)
      s.line(-5,-56,6,-56,0xc0ad98);s.line(-5,-55,-5,-46,silver)
      s.line(6,-55,6,-46,0x775569)
      bolt(s,1,-50)
      for(const p of [-5,6]){
        s.dot(p,-57,shine);s.dot(p,-45,light)
      }
      s.line(-5,-66,-5,-61,steel);s.line(-4,-66,4,-66,light)
      s.line(-4,-65,3,-65,oak)
    })
  })
}
