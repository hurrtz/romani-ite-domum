// Joinery on the same fine grid as the eaves and sill. The bottom of
// each post sits below the rail, with a tenon and an iron pin at the top.
import {tint} from './pixels.mjs'

const timber=[
  [0x301c18,0x56301f,0x825132,0xbc8453,0xecc88a,0x973b25],
  [0x2d1f20,0x5e3428,0x9c5b33,0xcb8d54,0xf5cc91,0x35558a],
  [0x231e21,0x43281f,0x6b4026,0x9c6440,0xd4a367,0x49705c],
  [0x341e1c,0x5a2320,0x893c26,0xbb6f40,0xe4b470,0x287576]
]
export function woods(shore){return timber[shore]}

export function pin(s,x,y){
  s.ellipse(x,y,2,2,0x372825)
  s.ellipse(x,y-1,1,1,0x837467)
  s.dot(x-1,y-2,0xdedbc3)
}

export function plank(s,p,x,y,u,v,thick=7,depth=4){
  const [ink,shade,end,face,sun]=p
  s.poly([[x,y],[u,v],[u,v+thick],[x,y+thick]],end,ink)
  s.line(x+1,y+1,u-1,v+1,face)
  s.line(x+1,y+thick-1,u-1,v+thick-1,shade)
  if(depth){
    s.poly([[x,y],[x-depth,y-depth/2],[u-depth,v-depth/2],[u,v]],face,ink)
    s.line(x,y-1,u-2,v-1,sun)
    s.poly([[x-depth,y-depth/2],[x,y],[x,y+thick],[x-depth,y+thick-depth/2]],shade,ink)
  }
  for(let i=3;i<u-x-5;i+=9){
    const a=3+((i*71)%Math.max(thick-4,1)),b=Math.round(y+(v-y)*i/(u-x))
    s.line(x+i,b+a,x+i+4,b+a+(v>y?1:0),tint(end,i%2?14:-22))
  }
}

export function post(s,p,x,y,h,w=8){
  const [ink,shade,end,face,sun]=p
  s.rect(x,y-h,w,h,ink)
  s.rect(x+1,y-h+1,w-2,h-2,shade)
  s.rect(x+2,y-h+1,w-5,h-3,end)
  s.line(x+1,y-h+1,x+1,y-4,face)
  s.line(x+1,y-h+1,x+w-2,y-h+1,sun)
  for(let i=4;i<h-8;i+=11)s.line(x+3,y-h+i,x+3,y-h+i+5,shade)
  s.rect(x,y-5,w,4,0x3c3028)
  s.line(x+1,y-5,x+w-3,y-5,0xa18a6b)
  s.dot(x+2,y-3,0xb5a98b)
}

export function brace(s,p,x,y,u,v){
  for(let i=-3;i<=3;i++)
    s.line(x,y+i,u,v+i,[p[0],p[3],p[2],p[2],p[2],p[1],p[0]][i+3])
}
