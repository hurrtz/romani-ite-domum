import {palette,tint} from './pixels.mjs'
import {face,pier,spire,parapet,moulding} from './lookouts.mjs'

const ink=0x291e2b
const oak=palette('341d2b 472131 652731 813632 9d4929 bd6830 ec9d48 ffd481')
const iron=palette('241c2a 3e3044 5f4b51 86766c b49574 e9d1a0')
const copper=palette('40212a 793527 9a4f30 bb6a33 dca035 ffc747 fff49e')
const {round,abs,max,sqrt,sin,cos}=Math

function block(s,x,y,tone,bright,length=5){
  const level=bright?4:2
  s.rect(x,y,length,4,tone[1])
  s.rect(x+.5,y+.5,length-1,3,tone[level])
  s.stroke(x+.5,y+.5,x+length-.5,y+.5,tone[level+1])
  s.stroke(x+.5,y+1,x+.5,y+2,tone[level+1])
  s.speck(x+length-1,y+3,tone[1])
}

export function curtain(s,x,y,dir,n,h,stone){
  const bright=dir===1
  const p=(u,v)=>[x+u,y+.5*u*dir-v]
  const line=(u,v,r,t,c)=>s.stroke(...p(u,v),...p(r,t),c)
  const l=n*6
  for(let j=0;j<h*2;j++){
    const row=Math.floor(j/8)
    const z=j/2
    for(let i=0;i<l*2;i++){
      const u=i/2
      const meridian=i+row%2*8
      const k=meridian%16
      const jagged=sin(row*41+Math.floor(meridian/16)*44)*11+sin(u*.72+z*2.7)*3
      let level=bright?4:3
      if(j%8===0||k===0)level-=2
      else if(k===1||j%8===7)level++
      if(z>h-6)level--
      if(!i||!j)level=0
      s.speck(...p(u,z),tint(stone[level],jagged))
    }
  }
  for(const z of [1,h-6,h-2]){
    for(let i=0;i<5;i++)line(0,z+i*.5,l,z+i*.5,stone[[0,2,3,5,1][i]])
  }
  for(let i=0;i<n;i++){
    const u=i*6
    const light=bright?6:4
    if(i%2===0){
      const ps=[[u,h-2],[u+5,h-2],[u+5,h+5],[u,h+5]]
      s.poly(ps.map(a=>p(...a)),stone[bright?4:2],stone[0])
      line(u,h+4.5,u+5,h+4.5,stone[light])
      line(u+.5,h,u+.5,h+4,stone[light])
      line(u+4,h,u+4,h+4,stone[1])
      line(u+2,h,u+2,h+2,stone[2])
    }
    const [a,b]=p(u+2,h-7)
    s.rect(a-1,b,2,4,stone[1])
    s.stroke(a-.5,b,a-.5,b+3,stone[4])
    if(i%2){
      line(u+2.5,h-14,u+2.5,6,stone[1])
      line(u+3,h-14,u+3,6,ink)
      line(u+3.5,h-14,u+3.5,6,stone[bright?5:3])
      line(u+2,5,u+4,5,stone[light])
    }
  }
}

function pennon(s,x,y,banner,metal){
  const b=y+17
  s.line(x-6,y-1,x+6,y-1,ink)
  s.stroke(x-6,y-1.5,x+6,y-1.5,metal[5])
  for(let i=-5;i<=5;i+=.5){
    const v=b-abs(i)*.78
    const tone=abs(i)===5?0:i===4?1:i< -3?5:i<0?4:i<2?3:2
    s.stroke(x+i,y,x+i,v,banner[tone])
    s.speck(x+i,v,banner[0]);s.speck(x+i,v-.5,metal[4])
  }
  for(const i of [-4,4]){
    s.rect(x+i-1,y-2,2,2,metal[2])
    s.stroke(x+i-1,y-2,x+i-1,y,metal[5])
  }
  s.poly([[x,y+3],[x+3.5,y+7],[x,y+12],[x-3.5,y+7]],metal[4],metal[1])
  s.stroke(x-2.5,y+7,x,y+4,metal[6])
  s.ellipse(x,y+7,1,1.5,banner[1])
  s.speck(x-.5,y+6.5,banner[5])
}

export function turret(s,{x,h,stone,heritage,grand,banner,sea,flag,window}){
  const shape=[0,4,8,0][heritage]
  const top=heritage===1?10:12
  const high=h+17
  pier(s,{x,y:5,r:14,h:high,top,shape,stone,bands:null,wood:heritage===2})
  for(const z of [1,h-5,h+7,h+14]){
    moulding(s,x,5-z,round(14.5-z/high*(14-top)),shape,stone,[null,2,4,5,6,2])
  }
  pier(s,{x,y:9-high,r:15,h:16,top:15,shape,stone,bands:null})
  moulding(s,x,9-high,15.5,shape,stone,[null,2,4,5,6,2])
  for(let j=-1;j<2;j++){
    const u=x+j*8, v=round(-h-13+face(j*8,15,shape))
    s.ellipse(u,v-1,2.5,2.5,stone[1])
    s.rect(u-2,v-2,4,7,stone[1])
    s.rect(u-1,v-2,2,6,ink)
    s.illuminated(()=>{
      s.stroke(u,v-2,u,v+3,0xffb837)
      s.stroke(u-.5,v-1,u-.5,v+2,0xffffb9)
    })
    s.stroke(u-2,v+4,u+2,v+4,stone[5])
    window(u,v)
  }
  moulding(s,x,-h-16,16,shape,stone,[null,2,4,5,6,2])
  if(heritage===1){
    parapet(s,x,-h-23,17,4,stone,banner)
    for(const y of [5-h,17-h,29-h])for(let i=-8;i<9;i+=5){
      s.rect(x+i-1,y-2,3,3,ink);s.dot(x+i-1,y-2,0xebae63)
    }
  }else{
    spire(s,x,-h-21,18,grand?23:15,banner,shape,['tiles','','shake','sweep'][heritage])
    if(heritage===3)spire(s,x,8-h,18,14,sea,8,'sweep')
  }
  if(grand){
    const base=heritage===1?-h-33:-h-42
    s.rect(x,base,2,heritage===1?4:6,ink);s.line(x,base,x,base+3,oak[6])
    flag(x,base,banner)
  }
  if(grand||heritage===0)pennon(s,x,5-h,banner,copper)
}

function leaf(s,r,top){
  for(let i=-r+1;i<=r-1;i+=.5){
    const n=(round(2*abs(i))+2)%7
    const high=23-top(i)
    for(let v=high;v<=20;v+=.5){
      const c=abs(i)<.6||v===high?ink:tint(oak[[1,5,4,4,3,3,2][n]],sin(.41*v+i)*6)
      const shadow=v-high<5?23:0
      s.speck(i,v,tint(c,-shadow))
    }
  }
  for(const d of [-1,1]){
    for(const v of [-1.5,13.5]){
      for(let j=0;j<6;j++){
        s.stroke(d,v+j*.5,d*(r-1),v+j*.5,iron[[0,4,3,1,2,0][j]])
      }
      for(const i of [3,6,9]){
        s.ellipse(d*i,v+1,1,1,iron[0]);s.speck(d*i,v+.5,copper[6]);s.speck(d*i,v+1,copper[4])
      }
    }
    const a=4*d
    s.rect(a-1.5,4,3,6,iron[0]);s.ellipse(a,6.5,2,2,iron[2])
    s.ellipse(a,8,2,2.5,copper[1])
    s.ellipse(a-.5,7.5,1.5,2,copper[5])
    s.ellipse(a-.5,7.5,1,1.5,iron[1])
    s.speck(a-1,6,copper[6])
  }
}

export function gateway(s,{grand,stone,banner,heritage,window}){
  const y=grand?-26:-20,r=12
  const arch=t=>round(2*sqrt(max(0,(r-1)**2-t*t)))*.5
  const cap=t=>25+arch(t)
  s.rect(-16,y,33,23-y,stone[1])
  s.rect(-15,y,31,22-y,stone[3])
  for(let i=-r-2;i<=r+2;i+=.5){
    const v=23-cap(i)
    const index=round(Math.atan2(arch(i),i)*4)
    s.stroke(i,v-4,i,v,stone[index%2?4:3])
    s.stroke(i,v-4,i,v-3,stone[5])
    s.stroke(i,v,i,22,ink)
  }
  for(let i=0;i<13;i++){
    const a=Math.PI*i/12
    s.stroke(11*cos(a),-2-11*sin(a),15*cos(a),-2-15*sin(a),stone[1])
  }
  // An overhanging stone lintel and three teeth catch light above the arch.
  for(let i=-12;i<=12;i+=6)block(s,i-3,y-1,stone,i<0,6)
  for(const a of [-11,0,11]){
    block(s,a-2.5,y-4,stone,a<=0,5)
    s.stroke(a-2.5,y-3.5,a+2.5,y-3.5,stone[6])
    s.stroke(a-1,y-.5,a+1,y-.5,stone[1])
  }
  s.stroke(-16,y+1.5,16,y+1.5,stone[5])
  s.stroke(-16,y+2,16,y+2,stone[1])
  if(s.rear){
    s.rect(-13,y+3,27,19-y,stone[1])
    for(let n=0,v=y+3.5;v<22;n++,v+=4.5){
      for(let u=-14-(n%2)*4;u<13;u+=8)block(s,u,v,stone,u<0,8)
    }
    for(const x of [-6,6]){
      s.rect(x-1,-9,3,14,stone[1])
      s.stroke(x,-8,x,4,ink)
      s.stroke(x+2,-9,x+2,4,stone[5])
      s.stroke(x-2,5,x+2,5,stone[6])
    }
    for(const j of [9,15,20]){
      s.rect(-15,j,31,2,stone[2])
      s.stroke(-15,j,15,j,stone[5])
    }
  }else{
    leaf(s,r,cap)
    s.entrances.register(s,(t,z)=>[t,23-z],r,cap,heritage,grand?37:36)
  }
  for(const dir of [-1,1]){
    const x=dir*14
    s.rect(x-2.5,y,5,22-y,ink)
    for(let j=y+2;j<=18;j+=4.5)block(s,x-2,j,stone,dir<0,4)
    for(const j of [16,-7,y])block(s,x-3,j,stone,dir<0,6)
    const b=grand?-3:-9
    s.line(x,b+3,x,b+6,ink)
    s.ellipse(x,b,3,4,iron[0])
    s.illuminated(()=>{
      s.ellipse(x,b,2,3,0xf8933e);s.ellipse(x-.5,b,1.5,2,0xffdf77)
      s.stroke(x-1,b-2,x-1,b+1,0xfffcb3)
    })
    s.stroke(x,b-3,x,b+3,iron[1])
    s.line(x-2,b-4,x+2,b-4,iron[1])
    s.stroke(x-1.5,b-4.5,x+1,b-4.5,copper[4])
    window(x-1,b)
  }
  if(!s.rear)for(let j=0;j<3;j++){
    const n=14+j
    s.line(-n,21+2*j,n,21+2*j,stone[1])
    s.stroke(-n,20+2*j,n,20+2*j,stone[5])
    s.stroke(-n,20.5+2*j,n,20.5+2*j,stone[4])
    for(let x=-n+5;x<n;x+=9)s.stroke(x,20+j*2,x,21+j*2,stone[2])
  }
  // Glazed arms over the keystone.
  s.poly([[-3,-17],[3,-17],[2,-11],[-2,-11]],stone[4],stone[1])
  s.stroke(-1.5,-16.5,-1,-12,stone[6])
  if(grand){
    s.ellipse(0,-21,4,5,copper[1]);s.ellipse(0,-21,3.5,4,copper[5])
    s.ellipse(0,-21,2.5,3,banner[3])
    s.stroke(-1,-21,1,-21,copper[5]);s.stroke(0,-23,0,-19,copper[5])
  }
}

export function landing(s,x,y,stone){
  s.rect(x-5,y-10,10,9,0x552d33)
  for(let j=0;j<4;j++){
    const a=x-5-j*.5,v=y-3-j*2
    s.stroke(a,v,x+3,v,stone[2]);s.stroke(a,v-1,x+3,v-1,stone[4])
  }
  for(let i=-4;i<=4;i+=2)s.stroke(x+i,y-20,x+i,y-10,0x4e2f30)
  s.stroke(x-5,y-10,x+6,y-10,stone[1])
  s.stroke(x-5,y-11,x+6,y-11,stone[3])
  s.ellipse(x-2,y-17,1.5,2,ink)
  s.stroke(x-2,y-18,x-2,y-16,copper[5])
  s.speck(x-2,y-17,copper[6])
}
