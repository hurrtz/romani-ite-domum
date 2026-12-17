import {palette,tint,rnd} from './pixels.mjs'
import {shade} from './eaves.mjs'

const brick=palette('392937 63343a 8f4439 b65b3c df8351 f2ad69 ffda91')
const earth=palette('3d2937 632e32 8d4131 b75c36 db7f41 ee9e59 ffc477')
const ash=palette('302736 4c383c 6f4a43 9d7050 c99663 e1b274 fadc99')
const ceramic=palette('312137 542d3e 843743 b64a37 cf6946 f1894a fbc773')
const copper=palette('242234 303143 33515b 467576 67a592 a4d4ae e1e4b7')
const pale=palette('392637 6a4543 966052 b17f62 d5a573 f2ce8b fff3bf')
const ink=brick[0]

function baseShadow(s,x,y,h){
  const reach=Math.min(h*.62,19)
  for(let i=-6;i<=reach+5;i+=.5){
    const t=Math.max(0,i)/reach
    for(let j=-5;j<=6;j+=.5){
      const u=x+i*s.flip,v=y+j+t*2.7
      const col=Math.round(u*2)*s.flip+s.pivot[0], row=Math.round(v*2)+s.pivot[1]
      // Chimneys drawn first belong behind a roof, so only existing
      // exposed tiles or a terrace under a later stack receive a shadow.
      if(col<0||col>=s.w||row<0||row>=s.h)continue
      if(!s.layer[(s.y+row)*s.width+s.x+col])continue
      const edge=Math.abs(j)+Math.abs(i-reach)*.06+Math.max(0,i-reach)*.44
      const distance=Math.hypot(i,j)
      if(distance<7)shade(s,u,v,.89-distance*.06)
      else if(edge<4.2)shade(s,u,v,(edge<3.6?.66:.29)*(1-t*.27))
    }
  }
}

export function chimneyPot(s,heritage,x,y,h){
  const tone=[brick,earth,ash,ceramic][heritage]
  const collar=[pale,brick,copper,copper][heritage]
  const v=y-h
  const side=(d,i,z)=>[x+d*i,y-z+2.5-i*.5]
  baseShadow(s,x,y,h)
  for(const d of [-1,1]){
    const bright=d*s.flip<0
    const face=bright?4:2
    const mark=(a,r,b,t,c)=>s.stroke(...side(d,a,r),...side(d,b,t),c)
    const fill=(a,r,b,t,c)=>s.poly([side(d,a,r),side(d,b,r),side(d,b,t),side(d,a,t)],c,c)
    fill(0,0,5,h,tone[face])
    for(let z=0;z<h;z+=3.5){
      // Alternating header and stretcher, then a narrow mortar joint.
      const cut=(z%7===0)===(d===1)?1.65:3.5
      const top=Math.min(h,z+3.5)
      const c=tint(tone[face],rnd(-16,15))
      fill(.5,z,cut,top,c)
      fill(cut,z,4.5,top,tint(tone[face],rnd(-9,12)))
      mark(cut,z,cut,top,tone[face-1])
      mark(.5,z,5,z,tone[face-1])
      mark(.5,top-.5,cut-.5,top-.5,tone[face+1])
      mark(cut+.5,top-1,4,top-1,tint(c,16))
      if(z%7===0)mark(1,z+1,2,z+1,tint(c,-10))
    }
    mark(5,0,5,h,ink)
    mark(.5,0,.5,h,bright?tone[6]:tone[1])
    mark(4.5,1,4.5,h-2,bright?tone[5]:tone[2])
    for(const z of [0,h-4]){
      const colors=collar
      const high=bright?5:3
      fill(0,z,5.5,z+2,colors[high-1])
      mark(0,z,5.5,z,ink)
      mark(0,z+1.5,5.5,z+1.5,colors[high])
      mark(0,z+2,5.5,z+2,colors[high+1])
      mark(5.5,z,5.5,z+2,ink)
      mark(.5,z+1,1.5,z+1,colors[high-2])
    }
    if(h>40){
      for(const depth of [h-10,h-13]){
        mark(0,depth,5,depth,tone[face-1])
        mark(0,depth-.5,5,depth-.5,tone[face+2])
      }
    }
  }
  // Fire-blackened throat and a projecting lip, in the same position as
  // the smoke socket even wherever later walls can cover part of the flue.
  s.ellipse(x,v+1,6,2.5,ink)
  for(let u=-5.5;u<=5.5;u+=.5){
    const top=v+2*Math.sqrt(1-(u/5.5)**2)
    const f=u*s.flip<.5?4:2
    s.stroke(x+u,top-2,x+u,top+.5,tone[f])
    s.speck(x+u,top+.5,tone[f-1])
    if(u*s.flip<0)s.speck(x+u,top,tone[f+1])
  }
  s.ellipse(x,v-.5,6,2.5,ink)
  s.ellipse(x,v-1,5.5,2,tone[4])
  s.ellipse(x,v-1,5,1.5,collar[6])
  s.ellipse(x,v-1,4,1,ink)
  s.stroke(x-2,v-1.5,x+2,v-1.5,0x231e2b)
  s.speck(x-s.flip*4,v,0xfffcbe)
}
