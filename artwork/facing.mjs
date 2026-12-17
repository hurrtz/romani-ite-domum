import {rnd, pick, tint} from './pixels.mjs'
import {shade} from './eaves.mjs'

// Paint in the elevation's local coordinates. Half-steps follow the
// projection exactly on either wall, including the oblique mortar joints.
function wall(s,at){
  const stroke=(x,y,u,v,c)=>s.stroke(...at(x,y),...at(u,v),c)
  const point=(x,y,c)=>s.speck(...at(x,y),c)
  return {stroke,point}
}

function limestone(s,at,l,h,bright,stone){
  const {stroke,point}=wall(s,at)
  const sh=stone[bright?2:1],mid=stone[bright?4:2],lit=stone[bright?6:4]
  for(let z=0,j=0;z<h;z+=4.5,j++){
    const cap=Math.min(z+4,h)
    for(let i=-l;i<l;){
      const size=i===-l&&j%2?rnd(3,5):rnd(6,10)
      const u=i+size+2>l?l:i+size
      const color=tint(mid,rnd(-13,10))
      stroke(i,z,u,z,sh)
      for(let v=z+.5;v<=cap;v+=.5){
        stroke(i,v,u,v,tint(color,v===z+.5?-18:0))
        point(i,v,tint(sh,11))
        point(i+.5,v,tint(color,15))
        point(u-.5,v,tint(color,-10))
      }
      stroke(i+1,cap,u-.5,cap,tint(lit,rnd(-23,-4)))
      const t=rnd(i+1,u-1)
      if(cap>=z+2){
        point(t,z+2,tint(color,-15))
        if(j%2)stroke(t-.5,z+1,t,z+1,tint(color,9))
        if((t+j)%3===0)point(u-1,cap,tint(color,-22))
      }
      i=u
    }
  }
}

function boards(s,at,l,h,bright){
  const {stroke,point}=wall(s,at)
  const dark=bright?0x71352c:0x432139
  for(let z=4;z<h-3;z+=4){
    const base=tint(bright?0xc88045:0x884234,rnd(-9,11))
    const grain=tint(base,-21)
    for(let v=0;v<8;v++){
      const c=v===0?dark:tint(base,[0,20,11,0,6,0,-12,-28][v])
      stroke(-l+.5,z+v/2,l-.5,z+v/2,c)
    }
    const knot=rnd(2-l,l-3)
    const dir=sign=>sign*(sign===1?l-knot-1:l+knot-1)
    for(const d of [-1,1]){
      const dx=dir(d)
      stroke(knot+d,z+1.5,knot+dx,z+2,grain)
      stroke(knot+d,z+2.5,knot+dx/2,z+2.5,tint(base,10))
    }
    stroke(knot-.5,z+2,knot+.5,z+2,dark)
    point(knot-.5,z+1.5,tint(base,32))
    for(const t of [3-l,l-3]){
      point(t,z+2,dark)
      point(t,z+2.5,tint(base,35))
    }
  }
}

function limewash(s,at,l,h,base,heritage,id,bright){
  const {stroke,point}=wall(s,at)
  const earth=heritage===1
  const tinted=heritage===0&&[0,4,5,8,10,12,16,24,33,45,57,60,61].includes(id)
  // Wide stains and hairline chips, legible at different zoom levels.
  for(let i=0;i<l*h*.06;i++){
    const t=rnd(2-l,l-4),z=rnd(6,h-3)
    const c=tint(base,pick([-14,-9,-5,9,13]))
    stroke(t-1,z,t+2,z,c)
    stroke(t,z+.5,t+2.5,z+.5,c)
    point(t+1,z+1,c)
    point(t-.5,z-.5,tint(c,-11))
  }
  if(earth){
    for(let i=-l+3;i<l-2;i+=5){
      const top=h-rnd(9,12)
      stroke(i,top,i,top-rnd(4,8),tint(base,-8))
      stroke(i+.5,top,i+.5,top-5,tint(base,8))
    }
  }
  if(tinted){
    const c=bright?0xc0613a:0x854039
    for(let j=0;j<=10;j++){
      stroke(-l,4+j*.5,l,4+j*.5,tint(c,j===10?-27:j===0?-10:0))
    }
    stroke(-l,9.5,l,9.5,tint(base,11))
    stroke(-l,10,l,10,tint(c,32))
    for(let i=2-l;i<l-2;i+=3)point(i,8,tint(c,rnd(-13,16)))
  }
  if(heritage===3){
    for(let z=6;z<9;z+=.5){
      stroke(-l,z,l,z,z===8.5?0xc78952:bright?0xb63b30:0x853331)
    }
    if(h>43)for(const d of [-1,1]) {
      const t=d*(l-5)
      stroke(t,h-6,t,h-10,0x842d2c)
      stroke(t,h-10,t-d*3,h-10,0xb85233)
    }
  }
  for(const d of [-1,1]){
    for(let i=.5;i<5;i+=.5){
      const t=d*(l-i)
      for(let z=1;z<h;z+=.5)shade(s,...at(t,z),(.32-.055*i)*(d===1?.7:1))
    }
  }
}

export function facing(s,{at,len:l,height:h,bright,heritage,id,skin,course,stone,open}){
  if(!open&&!stone){
    if(heritage===2)boards(s,at,l,h,bright)
    else limewash(s,at,l,h,skin,heritage,id,bright)
  }
  limestone(s,at,l,stone&&!open?h-2:4.5,bright,course)
}

// Moulded capitals, shallow grooves and a short cast shadow on one side.
export function pilaster(s,at,t,top,l,stone,bright){
  const {stroke,point}=wall(s,at)
  if(t+4<l){
    for(let z=2;z<top-2;z+=.5){
      for(let k=0;k<4;k++)shade(s,...at(t+2+k*.5,z),.38-k*.07)
    }
  }
  const tone=[2,4,6,5,4,5,4,3,2]
  for(let i=-2;i<=2;i+=.5){
    const value=tone[(i+2)*2]-(bright?0:1)
    stroke(t+i,2,t+i,top-1,stone[value])
  }
  for(const z of [1,top-4]){
    for(let j=0;j<8;j++){
      const w=j<3||j>5?3:2.5
      const color=stone[Math.max(0,[1,3,5,2,5,4,6,2][j]-(bright?0:1))]
      stroke(t-w,z+j*.5,t+w,z+j*.5,color)
      point(t-w+.5,z+j*.5,tint(color,22))
      point(t+w,z+j*.5,tint(color,-29))
    }
  }
  for(let z=9;z<top-6;z+=9){
    stroke(t-1.5,z,t+1.5,z,stone[bright?4:3])
    stroke(t-2,z+.5,t-1,z+.5,stone[bright?6:4])
  }
}

// Trained flowering vines on some domestic walls. Keep one jamb clear
// of foliage and of the path taken by the opening door.
export function honeysuckle(s,at,len,h,id,heritage){
  if(len<17||![1,4,5,7,8,10,21,31,33,39,45,46,48,57,60].includes(id))return
  const side=[1,4,5,31,33,48,60].includes(id)?1:-1
  const x=(len-(len<20?3:5))*side
  const leaves=[0x213633,0x293d2d,0x38582d,0x52742c,0x81963a,0xcac748]
  const flowers=[[0xc93b2d,0xfc7255,0xffd675],[0xa92b41,0xe44c86,0xffb49e],
    [0x7d497c,0xcf799e,0xffcbab],[0xb32e36,0xfb4744,0xff9967]][heritage]
  const top=Math.max(15,Math.round(h*(.5+id%4*.11)))
  const climber=j=>Math.round(x+Math.sin(j*.29+id)*1.5)
  for(let j=2;j<=top;j++){
    const [u,v]=at(climber(j),j)
    s.line(u+.5,v,u+1,v+1,0x61362c)
    s.stroke(u,v,u,v+1,0xc67c39)
  }
  for(let i=0;i<top*2;i++){
    const z=rnd(1,top*2)/2+1
    const u=climber(z)+rnd(-2,2)
    if(Math.abs(u)<11||Math.abs(u)>len+2)continue
    const [a,b]=at(u,z)
    const d=rnd(0,1)*2-1,w=rnd(2,5)*.5
    shade(s,a+2,b+1,.78)
    shade(s,a+2,b+2,.84)
    s.ellipse(a,b,w*.61,1.4,leaves[0])
    s.stroke(a-w*.5,b+1,a+d*w,b-1,leaves[2])
    s.line(a,b,a+w*d*.7,b-1,leaves[rnd(2,4)])
    s.stroke(a-.5,b-.5,a+d*w*.6,b-1.5,leaves[rnd(4,5)])
    if(z>6&&rnd(1,6)===1){
      s.ellipse(a,b,1,1,flowers[0])
      s.line(a-.5,b,a+.5,b-1,flowers[1])
      s.speck(a,b-.5,flowers[2])
    }
  }
}
