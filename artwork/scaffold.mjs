import {Sheet, palette, pick, rnd, reseed} from './pixels.mjs'

// A staked plot, rear frame, front braces, hoist and builder's cradle.
// Keep the hoist independent so an actual load can travel on its rope.
const s = new Sheet(176,184,6,3,[88,132])
const [ink,bark,oak,fir,light,rope,brass] = palette('322535 603135 985234 d47b3a ffcd75 fce3a2 e89632')
const earth = palette('614031 895035 a86a3b b48140 d7a156 d3a763 e5bd77')
const stone = palette('4a3c48 68606a 8b7b76 a9957e d6c2a2 ecd2af')
function beam(a,b,w=4){
  const [x,y]=a,[u,v]=b
  const side=Math.abs(u-x)<Math.abs(v-y)?[1,0]:[0,1]
  for(let i=0;i<w;i++){
    const d=i-Math.floor(w/2), col=i===0||i===w-1?ink:i===1?light:i===2?oak:bark
    s.line(x+d*side[0],y+d*side[1],u+d*side[0],v+d*side[1],col)
  }
}
function lash(x,y){
  s.rect(x-3,y-2,7,5,bark)
  for(const z of [-1,1])s.line(x-2,y+z+1,x+2,y+z-1,rope)
  s.dot(x+2,y+2,brass)
}
function pulley(x,y){
  s.ellipse(x,y,5,5,ink);s.ellipse(x,y,4,4,oak)
  s.ellipse(x,y,3,3,brass);s.ellipse(x,y,2,2,bark)
  s.dot(x,y,light);s.line(x-3,y-2,x-1,y-3,rope)
}
function brick(x,y){
  s.poly([[x-5,y-2],[x,y-4],[x+5,y-2],[x+5,y+2],[x,y+4],[x-5,y+2]],stone[rnd(2,3)],stone[0])
  s.poly([[x-4,y-2],[x,y-4],[x+4,y-2],[x,y]],stone[rnd(4,5)])
  s.line(x-4,y,x-1,y+1,stone[4]);s.line(x+1,y+1,x+4,y,stone[1])
}
for(const [row,[w,h]] of [[36,32],[44,46],[48,68]].entries()){
  const d=w/2, level=h-6
  reseed(319+row)
  s.frame(row*6)
  s.ellipse(6,6,w+10,d+4,0x263531,74)
  s.poly([[-w-4,2],[0,-d-2],[w+7,2],[0,d+5]],earth[2],earth[1])
  for(let i=0;i<w*7;i++){
    const x=rnd(-w-12,w+12),y=rnd(-d-3,d+9)
    if(Math.abs(x)+2*Math.abs(y-2)<w+rnd(2,13)){
      s.line(x,y,x+rnd(1,4),y,pick(earth),rnd(160,235))
      if(i%8===0)s.dot(x,y-1,pick(stone))
    }
  }
  for(const side of [-1,1]){
    for(const dir of [-1,1]){
      s.line(side*w,-6,0,dir*d-6,ink);s.line(side*w,-7,0,dir*d-7,rope)
      for(let j=1;j<5;j++){
        const x=side*j*w*.2,y=dir*(d-j*d*.2)
        s.line(x-1,y,x+1,y+side*dir,earth[5])
      }
    }
  }
  for(const [x,y] of [[-w,0],[0,-d],[w,0],[0,d]]){
    beam([x,y-10],[x,y+1],5);lash(x,y-7)
    s.line(x-1,y-10,x+1,y-10,rope)
  }
  for(let i=0;i<5;i++)brick(-w+4+i*8,1+i*4)
  // Low plan board on the rear corner. Its icon comes from the actual order.
  beam([-12,-d+3],[-12,-d-27],5)
  s.rect(-24,-d-31,25,24,ink);s.rect(-23,-d-30,23,22,oak)
  s.rect(-22,-d-29,21,20,0xffd69a)
  s.line(-22,-d-30,-2,-d-30,rope)
  for(const x of [-21,-3])for(const y of [-28,-10])s.dot(x,y-d,bark)
  s.frame(row*6+1)
  for(const side of [-1,1]){
    for(let i=0;i<4;i++)brick(side*(i+1)*w/5,-d+(i+1)*d/5)
    beam([side*w,0],[side*w,-h],5)
    beam([0,-d-h+5],[side*w,-h+5])
    beam([0,-d-1],[side*w,-h+5])
    beam([side*w,0],[0,-d-h+5])
    lash(side*w,-h+5)
    if(row>0)beam([0,-d-h/2],[side*w,-h/2])
  }
  beam([0,-d],[0,-d-h],5);lash(0,-d-h+5)
  s.frame(row*6+2)
  // Each platform projects towards the camera a little.
  for(const side of [-1,1]){
    const ax=side*w, bx=side*(w-17)
    for(const x of [ax,bx]){
      const y=(w-Math.abs(x))*.5
      beam([x,y+1],[x,y-h],5)
      s.line(x-1,y-h,x+1,y-h,rope)
    }
    beam([ax,-3],[bx,9-level],3)
    for(let i=0;i<=level-12;i+=18){
      beam([ax,-level+i],[bx,9-level+i],5)
      for(const [x,y] of [[ax,0],[bx,9]])lash(x,y-level+i)
    }
  }
  // Ladder against the near side.
  for(const j of [0,8])beam([-w+j+11,16],[-w+j+4,-level-1],3)
  for(let j=1;j<level+15;j+=5){
    const x=-w+11-7*j/(level+16)
    s.line(x,16-j,x+8,16-j,bark);s.line(x,15-j,x+8,15-j,light)
  }
  s.frame(row*6+3)
  beam([w+4,-h-24],[w+4,4],6)
  beam([w+4,-h-6],[w-20,-h-18],4)
  beam([w+5,-h-12],[w-23,-h-27],5)
  beam([w+4,-h-16],[w+11,-h-6],4)
  s.line(w+11,-h-9,w+11,-h+12,bark)
  s.rect(w+7,-h+10,9,10,ink);s.rect(w+8,-h+11,7,8,stone[2])
  s.line(w+8,-h+11,w+14,-h+11,stone[5])
  lash(w+4,-h-13);lash(w+4,-h-6)
  pulley(w-23,-h-27);pulley(w+4,-h-12)
  s.line(w-23,-h-32,w+4,-h-17,rope)
  s.line(w+8,-h-12,w+8,-10,bark);s.line(w+9,-h-12,w+9,-10,rope)
  pulley(w+5,-10);s.line(w+4,-11,w+12,-14,ink);s.dot(w+12,-13,light)
  s.frame(row*6+4)
  for(const dir of [-1,1]){
    s.line(dir*10,-3,0,-18,ink);s.line(dir*9,-3,0,-17,rope)
  }
  s.rect(-11,-5,23,6,ink)
  for(let i=-9;i<11;i+=4)s.rect(i,-4,3,4,oak)
  s.line(-10,-5,10,-5,light);s.line(-10,-2,10,-2,fir)
  lash(0,-17)
  s.frame(row*6+5)
  for(const side of [-1,1]){
    for(let i=0;i<w/8;i++){
      brick(i*side*8,d-i*4)
      if(i>2&&row)brick((i-0.5)*side*8,d-i*4-2)
    }
  }
}
s.save('scaffold')
