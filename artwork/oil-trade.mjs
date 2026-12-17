import {actor,at,rivet,sheet,shaft,beam,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,ease,mix,point} from './yard.mjs'
import {carry} from './shopfloor.mjs'
import {hod} from './trade-props.mjs'
import {vessel} from './harvest.mjs'
const olive=[0x263531,0x366636,0x7d9835,0xc0c43a,0xffe379]
const sand=[0xbc7340,0xfecc77,0xfff0cc]

function sieve(s,x,y,t){
  at(s,x,y,()=>{
    s.poly([[-13,-4],[9,-4],[13,1],[-9,1]],iron,ink)
    for(let i=0;i<8;i++)s.line(i*3-12,-3,i*3-9,1,steel)
    s.line(-11,-1,10,-1,wood)
    shaft(s,[-10,1],[14,1])
    shaft(s,[-13,-4],[-10,0])
    for(let i=0;i<t*22;i++)s.dot(i*11%18-10,-2+i%3,sand[i%3])
  })
}

function digging(s,n,f,t){
  // The sieve rocks above a wooden basket. The second worker steadies it
  // while each loaded spade tips over the left side of the screen.
  s.ellipse(-14,4,16,5,0x483035,115)
  for(let i=0;i<10;i++){
    s.ellipse(-14+i*.2,1-i,13-i,round((13-i)*.3),sand[Math.floor(i/4)])
    s.dot(-15+round(sin(i)*4),-i,sand[2])
  }
  if(!f)return
  if(t>.85){
    carry(s,n,f,t,6,10,.85,1,s=>hod(s,true))
    return
  }
  const u=t/.85*7%1
  const down=ease(.01,.21,u)-ease(.33,.56,u)
  const tip=ease(.27,.58,u)-ease(.71,1,u)
  const shake=sin(t*tau*18)
  const rise=ease(.804,.85,t)
  const sway=round(shake*2+rise*17),level=round(-18+shake-2*rise)
  const basketY=round(4-rise*15)
  at(s,0,basketY,()=>{
    if(t>.64)hod(s,true)
    else{
      s.poly([[-10,-9],[10,-9],[7,-1],[0,1],[-7,-1]],oak,ink)
      for(let i=-7;i<=7;i+=3)s.line(i,-8,i*.8,-2,wood)
      s.line(-7,-4,7,-4,sun);s.line(-6,-3,6,-3,light)
      s.ellipse(0,-9,10,3,ink);s.ellipse(0,-9,9,2,light)
      s.ellipse(0,-9,8,1,wood)
      if(t>.16)s.ellipse(0,round(-8-5*t),round(t*13),round(t*3),sand[1])
    }
  })
  const holding=rise===0
  const a=holding?[sway+12,level+1]:[9,-16]
  actor(s,n,10,f,[22-round(rise*4),1],{near:a,far:[9,level-2],lean:3+shake,dip:1+shake,nod:1,left:true},()=>{
    if(!holding)return
    sieve(s,sway,level,1-u)
    if(t>.06&&u>.05)for(let i=0;i<21;i++){
      const v=(i*.84+t*5)%1
      s.dot(sway+sin(i*4)*6,level+2+v*9,sand[i%3])
    }
  })
  const x=round(-31+6*tip*(1-rise)+13*rise)
  const near=[x+3,round(-20+11*down-2*tip)]
  const end=[round(-17+tip*12),round(-11+9*down-12*tip)]
  const angle=Math.atan2(end[1]-near[1],end[0]-near[0])
  const p=(a,b)=>[end[0]+a*cos(angle)-b*sin(angle),end[1]+a*sin(angle)+b*cos(angle)]
  actor(s,n,6,f,[x,4],{near,far:point(near,end,.47),lean:1+4*down+tip,dip:5*down,nod:1,grips:2,step:tip>0&&tip<1},()=>{
    shaft(s,point(near,end,-.21),end,sun,light)
    s.poly([p(-5,-4),p(0,-4),p(2,-2),p(2,2),p(0,4),p(-5,4)],steel,ink)
    s.line(...p(-5,2),...p(1,2),silver)
    if(u>.13&&u<.645){
      s.ellipse(end[0]-2,end[1]-3,5,2,sand[0])
      s.ellipse(end[0]-2,end[1]-4,3,1,sand[1])
      s.dot(end[0]-3,end[1]-5,sand[2])
    }
    if(u>.5&&u<.78)for(let i=0;i<22;i++){
      const d=ease(.5+.003*i,.72,u)
      const sx=-9+d*(6+i%4),sy=mix(-25,level-1,d)-sin(d*3.14)*(6+i%5)
      s.line(sx,sy,sx+1,sy,sand[i%3])
    }
  })
}

function fruit(s,x,y){
  s.ellipse(x,y,2,2,ink);s.ellipse(x,y,1,1,olive[2])
  s.dot(x-1,y-1,olive[4]);s.dot(x+1,y+1,olive[1])
}
function basket(s,x,y,fill){
  at(s,x,y,()=>{
    s.poly([[-10,-9],[10,-9],[7,0],[-6,0]],wood,ink)
    for(let j=0;j<3;j++){
      const r=8-j
      s.line(-r,-7+j*3,r,-7+j*3,sun)
      for(let x=-r;x<=r;x+=3)s.dot(x,-6+j*3,light)
    }
    s.ellipse(0,-9,10,3,ink);s.ellipse(0,-9,9,2,oak)
    for(let i=0;i<11*fill;i++)fruit(s,(i*7%13)-6,-9-round(i*.5))
  })
}
function gathering(s,n,f,t){
  const u=t*tau*8
  const tug=ease(.21,.26,t)-ease(.67,.75,t)
  const bend=round(4*sin(u)*tug)
  const b=[-6+bend,-32+round(1.5*sin(u)*tug)]
  shaft(s,[14,-20],b,wood,oak)
  for(let i=0;i<34;i++){
    const x=b[0]-10+i*7%22,y=b[1]-2-round(6*sin(i*7))-i%3
    s.ellipse(x,y,3,2,olive[0]);s.ellipse(x,y-1,2,1,olive[i%2+1])
    s.line(x-2,y-2,x+1,y-3,olive[i%2+2])
  }
  for(let j=0;j<13;j++){
    const x=b[0]-4+j,y=b[1]-5+round(sin(j*2.7)*3)
    const d=j%2?1:-1
    s.line(x,y,x+d*5,y-3,olive[0]);s.line(x,y+1,x+d*5,y-2,olive[1])
    s.line(x,y,x+d*3,y-2,olive[3])
    if(j%2)s.dot(x+d*5,y-3,shine)
  }
  if(!f)return
  if(t<.2){
    const pour=ease(.005,.07,t)-ease(.148,.182,t)
    const p=[round(-17+9*pour+5*ease(.175,.2,t)),round(-14+5*pour)]
    actor(s,n,7,f,[p[0]-11,5],{near:[p[0]-5,p[1]-2],far:[p[0]+3,p[1]],lean:3,dip:1+3*pour,nod:1,step:pour>0&&pour<1,grips:2},()=>{
      vessel(s,p[0],p[1]+8,5,true)
      if(pour>.4){
        for(let i=0;i<10;i++){
          const v=(i*.128+t*4)%1,x=p[0]+3+v*10
          const y=p[1]-5+v*v*17
          s.line(x,y,x+1,y+2,i%2?0x99f4e3:0x55c5e1)
        }
      }
    })
  }else if(t<.75){
    const approach=ease(.2,.252,t),release=ease(.69,.75,t)
    const grip=point(point([-16,-16],[-9,-20],approach),b,tug)
    const wrist=point(grip,[-12,-14],release)
    const pos=point([-23,5],[-16+round(2*sin(u)),1],approach*(1-release))
    actor(s,n,7,f,pos,{near:wrist,far:[wrist[0]+3,wrist[1]+2],lean:2+sin(u),dip:cos(u),nod:-1,step:approach<1||release>0,grips:2},()=>{
      if(release<.72)shaft(s,[wrist[0]+1,wrist[1]-3],[2+bend,-22],wood,sun)
    })
  }
  const gather=ease(.72,.86,t)
  const move=ease(.86,1,t)
  const x=round(21*move),h=round(-11+gather*7-move*9)
  const left=round(-13+gather*9)
  const a=[left+x,h-3],z=[round(12-7*gather)+x,h-1]
  if(t>=.75){
    actor(s,n,7,f,[x+left-10,6],{near:a,far:[a[0]+3,h-5],lean:3,dip:4-2*move,nod:1,step:true})
  }
  const held=point([25,-15],z,ease(0,.22,t))
  actor(s,n,4,f,[round(35-13*ease(0,.22,t)-4*gather)+x,4],{near:held,far:[held[0]-3,held[1]-3],left:true,lean:3,dip:1+2*gather,nod:1,step:t<.24||t>.8},()=>{
    if(t<.16)return
    if(t<.86){
      const shape=[a,[0,h+8],z,[4,h+1]]
      s.poly(shape,0x1d6773,ink)
      for(let i=0;i<9;i++){
        s.line(...point(a,z,i/8),...point([0,h+8],z,i/8),0x6bb8b5)
        s.line(...point(a,z,i/8),...point(a,[0,h+8],i/8),light)
      }
      shaft(s,a,z,0x238897,0x94e3d1)
    }else basket(s,x,h,1)
  })
  if(t<.86)for(let j=0;j<12;j++){
    const start=.23+.036*j,v=ease(start,start+.116,t)
    const from=[b[0]+j%5*2,b[1]-j%4-2]
    const end=[round(sin(j*2)*6*(1-gather)),h+3-j%6]
    const p=point(from,end,v)
    fruit(s,p[0]+sin(v*3.14)*4,p[1]-3*sin(v*3.14))
  }
}

function mill(s,x,h,phase,turn){
  at(s,x,h,()=>{
    s.ellipse(0,0,15,4,0x1e1a31,128)
    for(let y=-1;y>=-10;y--)s.ellipse(0,y,14,4,y===-1?ink:y%4?iron:steel)
    s.ellipse(0,-11,15,5,ink);s.ellipse(0,-11,14,4,silver)
    s.ellipse(0,-11,12,3,phase>.21?olive[1]:iron)
    if(phase>.21&&phase<.56)for(let j=0;j<5;j++)fruit(s,-7+3*j,-12+sin(phase*tau*4+j))
    if(phase>.35||phase<0){
      const y=round(-14+3*turn)
      for(let i=0;i<5;i++)s.ellipse(0,y-i,12,3,i===0?ink:steel)
      s.ellipse(0,y-4,12,3,ink);s.ellipse(0,y-4,11,2,silver)
      for(let d of [0,2.1,4.2])s.line(0,y-4,10*cos(d+phase*tau*6),y-4+sin(d+phase*tau*6)*2,steel)
      beam(s,-2,y-2,6,12)
      if(phase<0)shaft(s,[-22,y-9],[22,y-9])
    }
  })
}

function pressing(s,n,f,t){
  const turn=ease(.35,.76,t)
  mill(s,0,4,t,turn)
  const q=turn*tau*3.5
  const pos=round(4*cos(q))
  if(!f)return
  const setup=ease(.04,.26,t)
  if(t<.35){
    const a=round(-23+setup*13),h=round(-9-setup*7)
    actor(s,n,9,f,[a-15,4],{near:[a-6,h-4],far:[a+1,h-6],step:setup<1,lean:2,dip:1,nod:1,grips:2},()=>{
      basket(s,a,h,1-ease(.19,.35,t))
      if(t>.15)for(let j=0;j<7;j++){
        const d=ease(.145+.011*j,.27+.015*j,t)
        fruit(s,mix(a,6-j,d),mix(h-11,-9,d)-sin(d*3.14)*5)
      }
    })
    const p=[33-setup*13,-8+setup*9]
    actor(s,n,15,f,[p[0]+12,3],{near:[p[0]+6,p[1]-8],far:[p[0]-3,p[1]-10],left:true,step:true,lean:2,dip:1+setup*3,nod:1},()=>{
      vessel(s,...p,7,true)
    })
    return
  }
  // Opposite strokes move the runner, pressing out the oil through a
  // short wooden lip. The same vessel and glaze come from the potter.
  const exit=ease(.8,.99,t)
  const left=[-20+pos,-24+turn*3+sin(q)*3]
  const right=[19+pos,-24+turn*3-sin(q)*3]
  const oil=[round(20+14*exit),round(1-10*exit)]
  const filling=ease(.62,.72,t)
  const near=point(right,[oil[0]+6,oil[1]-9],filling)
  const far=point([right[0]-3,right[1]-2],[oil[0]+1,oil[1]-13],filling)
  shaft(s,left,right);rivet(s,0,-23+turn*3)
  actor(s,n,9,f,[-30+pos,4],{near:left,far:[left[0]+4,left[1]-1],lean:3+sin(q),dip:1+sin(q),nod:1,grips:2},()=>{
    shaft(s,left,[0,-23+turn*3])
  })
  actor(s,n,15,f,[31+round(14*exit),3],{near,far,left:true,lean:3-sin(q),dip:2-sin(q)+filling,nod:1,step:exit>0,grips:2},()=>{
    vessel(s,...oil,7,true)
    if(t>.56&&t<.82){
      // Draw oil from the trough of the tall press behind the mill.
      shaft(s,[24,-30],[20,-26],oak,light)
      s.line(24,-30,20,-26,olive[4])
      for(let j=0;j<12;j++)s.dot(20+j%2,-26+(j+t*37)%11,j%2?shine:olive[4])
    }
    if(t>.82)s.ellipse(oil[0],oil[1]-17,3,2,olive[3])
  })
}
sheet('sifting',144,digging)
sheet('gathering',176,gathering)
sheet('oilpress',144,pressing)
