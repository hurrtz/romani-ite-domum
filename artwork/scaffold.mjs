import {climbing} from './climbing.mjs'
import {Masonry} from './masonry.mjs'
import {palette,pick,rnd,reseed} from './pixels.mjs'
import {fittings} from './framing.mjs'
import {writeFileSync} from 'node:fs'

const s=new Masonry(176,184,8,3,[88,132])
const {beam,lash,cable,pulley,brick}=fittings(s)
const [ink,bark,oak,fir,honey,light,rope] = palette('322535 603135 985234 d47b3a eba750 ffcd75 fce3a2')
const earth = palette('523338 693c33 8c5033 a26339 b77d40 c59451 d3a763 e5bd77')
const stone = palette('4a3c48 68606a 8b7b76 a9957e d6c2a2 ecd2af')
const widths=[38,46,54], levels=[30,45,65]
const rise=5, lean=8, heel=12

function ground(w,d){
  s.ellipse(6,5,w+11,d+6,0x263531,80)
  s.poly([[-w-4,2],[0,-d-2],[w+7,2],[0,d+5]],earth[3],earth[1])
  for(let i=0;i<w*15;i++){
    const x=rnd(-w-12,w+12),y=rnd(-d-3,d+9)
    if(Math.abs(x)+2*Math.abs(y-2)<w+rnd(2,13)){
      const range=rnd(1,4)
      s.stroke(x,y,x+range,y+.5,pick(earth),rnd(160,235))
      if(i%8===0)s.speck(x,y-.5,pick(stone))
    }
  }
  for(const a of [-1,1])for(const b of [-1,1]){
    cable(a*w,-7,0,b*d-7)
    for(let i=1;i<5;i++){
      const x=a*i*w*.2,y=b*(d-i*d*.2)
      s.stroke(x-1,y,x+1,y+a*b,earth[5])
    }
  }
  for(const [x,y] of [[-w,0],[0,-d],[w,0],[0,d]]){
    beam([x,y+1],[x,y-11],4)
    lash(x,y-7,2)
  }
  // Architect's easel. The actual commission sets the symbol.
  beam([-12,-d+3],[-12,-d-27],4)
  s.rect(-24,-d-31,25,24,ink)
  for(let i=0;i<4;i++){
    const x=-23+i*6
    s.rect(x,-d-30,5,22,i%2?fir:oak)
    s.stroke(x,-d-30,x,-d-9,honey)
  }
  s.rect(-22,-d-29,21,20,0xffd69a)
  s.stroke(-22,-d-29,-2,-d-29,rope)
  s.stroke(-2,-d-28,-2,-d-10,0xcf873f)
  for(const x of [-21,-3])for(const y of [-28,-10]){
    s.ellipse(x,y-d,.5,.5,bark);s.speck(x,y-d-.5,rope)
  }
}

function back(w,h,d){
  for(const side of [-1,1]){
    for(let i=0;i<4;i++)brick(side*(i+1)*w/5,-d+(i+1)*d/5)
    beam([side*w,0],[side*w,-h],4)
    beam([0,-d-h+5],[side*w,-h+5])
    beam([0,-d-1],[side*w,-h+5],3)
    beam([side*w,0],[0,-d-h+5],3)
    lash(side*w,-h+5)
    if(h>40)beam([0,-d-h/2],[side*w,-h/2],3)
  }
  beam([0,-d],[0,-d-h],5)
  lash(0,-d-h+5)
}

function deck(w,h,side){
  const u=w-6,y=heel-h
  const p=(a,b)=>[side*a,b]
  const x=w-16,z=w+2
  beam(p(x,13),p(z,y),3)
  beam(p(z,4),p(x,y),3)
  for(const a of [x,z]){
    const v=a===z?6:14
    brick(side*a,v)
    beam(p(a,v),p(a,y-15),4)
    lash(side*a,v-4)
  }
  for(let i=y-9;i<=2;i+=20){
    beam(p(z,i-4),p(x,i+4),3)
    lash(z*side,i-4)
    lash(x*side,i+4)
  }
  // A projecting deck with individual end grain and dovetailed rails.
  for(let i=0;i<4;i++){
    const a=side*(u-6.5+i*4.5)
    s.exposed=true
    s.poly([[a-2,y],[a+2,y],[a+2-side*4,y-8],[a-2-side*4,y-8]],i%2?0xc38651:0xdfa457,bark)
    s.exposed=false
    s.stroke(a-1,y-.5,a-1-side*3.5,y-7.5,light)
    s.rect(a-2,y,4,3,ink)
    s.line(a-1.5,y+.5,a+1,y+.5,oak)
    s.stroke(a-2,y,a+1.5,y,light)
    s.speck(a,y+1,bark)
  }
}

function ladder(w,h,side){
  const x=i=>side*(w+2-lean*i/h)
  for(const d of [-6,6]){
    beam([x(-3)+d,heel+3],[x(h)+d,heel-h],3)
    beam([x(h)+d,heel-h],[x(h)+d,heel-h-16],3)
    lash(x(h)+d,heel-h-13,1.5)
  }
  for(let j=0;j<=h;j+=rise){
    const u=x(j),v=heel-j
    beam([u-6,v+1],[u+6,v+1],2.5)
    for(const a of [-6,6]){
      s.speck(u+a,v+1,bark)
      s.speck(u+a-.5,v+.5,rope)
    }
  }
}

function rig(w,h){
  const x=w+9,y=-h-13
  brick(x,6);brick(x+6,3)
  beam([x,6],[x,y-13],6)
  beam([x,y+10],[x-24,y-12],4)
  beam([x+1,y],[x-33,y-16],5)
  beam([x,y-1],[x+10,y+6],4)
  cable(x+10,y+4,x+10,y+18)
  brick(x+10,y+21)
  brick(x+10,y+17)
  lash(x,y);lash(x,y+9)
  cable(x-33,y-21,x,y-5)
  cable(x+4,y,x+4,-10)
  pulley(x-33,y-16);pulley(x,y)
  s.ellipse(x,-10,5,5,ink)
  s.ellipse(x,-10,4,4,oak)
  s.ellipse(x,-10,1,1,light)
}

function cradle(){
  for(const dir of [-1,1])cable(dir*10,-3,0,-18)
  s.rect(-12,-5,24,6,ink)
  for(let j=0;j<6;j++){
    const x=-11+j*4
    s.rect(x,-4,3,4,j%2?oak:bark)
    s.stroke(x,-4,x,-1,fir)
  }
  s.line(-11,-5,11,-5,light)
  s.line(-11,-2,11,-2,fir)
  for(const x of [-10,10]){
    s.stroke(x,-5,x,-.5,ink);s.stroke(x+.5,-5,x+.5,-.5,stone[3])
    s.speck(x,-3,rope)
  }
  lash(0,-17,1.5)
}

for(const [row,w] of widths.entries()){
  const d=w/2,h=levels[row],i=row*8
  reseed(319+row)
  s.frame(i);ground(w,d)
  s.frame(i+1);back(w,h,d)
  s.frame(i+2);deck(w,h,-1);deck(w,h,1)
  s.frame(i+3);rig(w,h)
  s.frame(i+4);cradle()
  s.frame(i+5)
  for(const side of [-1,1]){
    for(let j=0;j<w/8;j++){
      brick(j*side*8,d-j*4)
      if(j>2&&row)brick((j-.5)*side*8,d-j*4-2)
    }
  }
  s.frame(i+6);ladder(w,h,-1)
  s.frame(i+7);ladder(w,h,1)
}
s.winter('scaffold',2)
s.save('scaffold')
// A pair of rafters pivots around its tie beam. Project every joint
// from its true height as it swings up, including the two knee braces.
const pitches=21
const roof=new Masonry(112,84,pitches,3,[41,58])
const joints=fittings(roof)
const peaks=[]
for(const [row,w] of widths.entries()){
  const reach=w*.45,height=w*.62
  for(let i=0;i<pitches;i++){
    roof.frame(row*pitches+i)
    reseed(642+row)
    const angle=(.03+.47*i/(pitches-1))*Math.PI
    const point=(across,up)=>{
      const x=reach*across,z=height*up
      const run=z*Math.cos(angle)*.76
      return [x+run,(run-x)*.5-z*Math.sin(angle)]
    }
    const peak=point(0,1)
    peaks.push('Vector2('+peak.map(n=>n.toFixed(2)).join(',')+')')
    joints.beam(point(-1,0),point(1,0))
    joints.beam(point(0,0),peak,3)
    for(const side of [1,-1]){
      joints.beam(point(side*.45,.55),point(0,.1),2.5)
      joints.beam(point(side*1.08,-.08),peak,3.5)
      joints.lash(...point(side*.97,.02),1.6)
    }
    joints.lash(...peak,2)
    roof.ellipse(...point(0,0),1,1,ink)
    roof.speck(-.5,-.5,rope)
  }
}
roof.winter('trusses',2)
roof.save('trusses')
climbing(levels,rise,lean)
writeFileSync('game/art/scaffold_layout.gd','# Generated by artwork/scaffold.mjs\nextends RefCounted\n\n'+
  'const WIDTHS := ['+widths+']\nconst LEVELS := ['+levels+']\nconst STEP := '+rise+'\nconst LEAN := '+lean+'\nconst HEEL := '+heel+'\n'+
  'const PITCHES := '+pitches+'\nconst PEAKS := ['+peaks+']\n')
