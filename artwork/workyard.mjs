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
  // Iron end straps distinguish presses and heavy workbenches.
  at(s,x,y,()=>s.fine(()=>{
    for(const d of [-1,1]){
      const u=d*(2*half-8)
      s.rect(u-3,0,7,9,0x332728)
      s.rect(u-2,1,5,7,0x52463f)
      s.line(u-2,1,u+1,1,0xa39a87)
      s.line(u-2,2,u-2,5,0x746c5d)
      s.ellipse(u,4,2,2,0x271f1a)
      s.ellipse(u,4,1,1,0xb07944)
      s.dot(u-1,3,0xf0c07c)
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
