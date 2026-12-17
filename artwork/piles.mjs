import {bole} from './bark.mjs'
import {Sheet,palette} from './pixels.mjs'

const oak=palette('281e2a 46252b 65302c 85392c a75731 c5793d ebb35e ffdf85')
const steel=palette('2b2030 554053 81707a b8aaa1 ffe7be')
const {sqrt,round,sin,abs}=Math

// Place small finished objects onto a larger elevation at native density.
// All their opaque pixels can hide a lamp, a pennant or part of a doorway.
function stamp(s,object,x,y){
  for(let j=0;j<object.h;j++)for(let i=0;i<object.w;i++){
    const p=(j+object.y)*object.stride+1+(object.x+i)*4
    if(object.data[p+3])s.speck(x+(i-object.pivot[0])/2,y+(j-object.pivot[1])/2,
      object.data.readUIntBE(p,3),object.data[p+3])
  }
}

function cooper(){
  const s=new Sheet(32,38,1,1,[16,30])
  for(let v=0;v<=20;v++){
    const width=round(8+1.6*sin(v*.16))
    const band=v>=3&&v<=5||v>=15&&v<=17
    for(let i=-width;i<=width;i++){
      const n=i/width
      const y=round(3.4*sqrt(1-n*n))-v
      const value=n<-.84?4:n<-.65?6:n<-.43?5:n<-.04?4:n<.34?3:2
      let c=oak[value-(round(n*12)%5===0?1:0)]
      if(band)c=[oak[0],oak[2],steel[n<-.63?4:n<-.1?3:n<.6?2:1]][v%3]
      if(abs(i)===width||!v)c=oak[0]
      s.line(i,y-1,i,y,c)
    }
  }
  s.ellipse(0,-20,9,4,oak[0])
  s.ellipse(0,-20,8,3,oak[6])
  s.ellipse(0,-20,7,2,oak[2])
  s.ellipse(0,-19,6,1,oak[4])
  for(const i of [-4,0,4])s.line(i-1,-21,i+2,-19,oak[5])
  s.dot(-4,-18,oak[7])
  return s
}

const vessel=cooper()
const firewood=new Sheet(80,56,1,1,[10,32])
for(let i=0;i<3;i++)for(let j=0;j<3-i;j++){
  const a=j*12+i*6,b=j*6-i*8
  bole(firewood,a,b,a+28,b-14,6)
}

export function fittings(s){
  const barrel=(x,y)=>stamp(s,vessel,x,y)
  const logs=(x,y)=>stamp(s,firewood,x,y)
  function fence(x,y,n,dir=1){
    const c=(i,z)=>[x+i,y+dir*i*.5-z]
    for(const z of [3,8]){
      const colors=[oak[0],oak[1],oak[3],oak[5],oak[6]]
      for(let j=0;j<colors.length;j++){
        s.stroke(...c(0,z+j*.5),...c(n*7,z+j*.5),colors[j])
      }
      for(let i=2;i<n*7;i+=6)s.stroke(...c(i,z+.5),...c(i+1,z+.5),oak[2])
    }
    for(let i=0;i<=n;i++){
      const h=12+(i===0||i===n?1:.5*(i%2))
      const [u,v]=c(i*7,0)
      for(let j=0;j<7;j++){
        const color=[0,5,6,4,3,2,0][j]
        s.stroke(u-1.5+j*.5,v-h,u-1.5+j*.5,v,oak[color])
      }
      s.stroke(u-1.5,v-h,u,v-h-1,oak[1]);s.stroke(u,v-h-1,u+1.5,v-h,oak[1])
      s.stroke(u-1,v-h,u,v-h-.5,oak[7])
      s.stroke(u-1.5,v,u+1.5,v,oak[0])
      for(const z of [4,9]){
        s.speck(u,v-z,oak[0]);s.speck(u-.5,v-z-.5,steel[4])
      }
    }
  }
  function rack(x,y){
    for(let i of [1,21]){
      const v=y-.5*i,u=x+i
      for(let j=0;j<7;j++){
        const c=oak[[0,2,3,4,4,6,7][j]]
        s.stroke(u-3,v-1-j*.5,u+16,v+8.5-j*.5,c)
      }
      for(const d of [-3,16]){
        s.rect(u+d-1,v+d*.5-7,2,7,oak[0])
        s.stroke(u+d-.5,v+d*.5-6,u+d-.5,v+d*.5-2,oak[5])
        s.stroke(u+d-.5,v+d*.5-7,u+d+.5,v+d*.5-7,oak[7])
      }
    }
  }
  return {fence,barrel,logs,rack}
}
