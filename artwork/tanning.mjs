import {actor,beam,rivet,shaft,sheet,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,ease,mix} from './yard.mjs'

const water=0x65c6ca,flax=0xfcc170,russet=0xb4522e,deep=0x773633
const tub=-27,centre=12

function bath(s,foam){
  s.ellipse(tub,1,16,4,0x211c33,122)
  s.ellipse(tub,-3,14,5,ink);s.rect(tub-14,-10,29,8,ink)
  for(let i=-13;i<14;i++){
    const foot=round(-2-.017*i*i)
    const col=i%4===0?wood:i<-4?sun:i%3===0?oak:0xbc6c31
    s.line(tub+i,-9,tub+i,foot,col)
    s.dot(tub+i,foot,wood);s.dot(tub+i,foot-2,i<2?steel:iron)
  }
  s.ellipse(tub,-10,14,5,ink);s.ellipse(tub,-10,13,4,light)
  s.ellipse(tub,-10,12,3,wood);s.ellipse(tub,-9,11,2,0x447f8d)
  s.line(tub-8,-10,tub-2,-10,water)
  if(foam)s.ellipse(tub,-10,9,2,water)
}

function rack(s){
  s.ellipse(centre,1,26,4,0x211c33,98)
  for(const x of [centre-20,centre+19]){
    shaft(s,[x,-18],[x+5,0])
    beam(s,x-2,2,5,42)
    s.line(x-1,-3,x+1,-3,sun)
    s.line(x-1,-37,x-1,-33,light)
  }
  for(const y of [-36,-5]){
    shaft(s,[centre-23,y],[centre+23,y])
    s.line(centre-18,y,centre+18,y,sun)
    for(const x of [centre-20,centre+19]){
      for(let j=0;j<4;j++)s.line(x-2+j,y-2,x-1+j,y+1,j%2?oak:light)
      rivet(s,x,y)
    }
  }
}

function roll(s,x,y,col,wet=false){
  const edge=wet?0xbc8050:0x9c4827
  s.rect(x-7,y-4,15,9,ink)
  s.rect(x-6,y-3,13,7,col)
  s.line(x-6,y-3,x+6,y-3,wet?shine:light)
  s.line(x-5,y+2,x+6,y+2,edge)
  s.line(x-5,y+3,x+6,y+3,deep)
  s.ellipse(x-6,y,3,4,ink);s.ellipse(x-6,y,2,3,edge)
  s.ellipse(x-6,y,1,2,light);s.dot(x-6,y,wood)
  if(!wet){
    s.line(x+2,y-3,x+2,y+3,flax)
    s.line(x+3,y-3,x+3,y+3,shine);s.dot(x+2,y,deep)
  }
}

function dip(s,n,f,t){
  const enter=ease(0,.067,t),lift=ease(.128,.25,t)
  const soak=enter*(1-lift)
  const bob=sin(t*tau*14)
  const x=round(-49+enter*9+lift*35),y=round(-6+11*enter+lift*5)
  const a=round(mix(-42,tub,enter)+lift*39)
  const b=round(mix(y-15,-11+2*bob,soak)-4*lift)
  actor(s,n,8,f,[x,y],{near:[a-6,b+1],far:[a+3,b-2],lean:soak*4+lift*2,dip:soak*3,nod:1,step:enter<1||lift>0,grips:2},()=>{
    roll(s,a,b,flax,true)
    s.line(a+2,b-2,a+6,b+1,deep);s.dot(a-2,b,wood)
    if(enter>.85&&lift<.2){
      s.line(tub-10,-9,tub+10,-9,water);s.line(tub-9,-8,tub+9,-8,0x408490)
      s.line(tub-7,-7,tub+7,-7,light)
      for(let i=0;i<8;i++){
        const u=(f/7+i*.22)%1
        const dx=round(tub+(i%2===0?-1:1)*u*10),dy=round(-10-8*sin(u*3.14))
        s.line(dx,dy,dx+1,dy,i%3?water:0xc2ffff)
      }
    }
  })
}

function stretch(s,open,dry){
  // The cut edge retains its shape as it is stretched between four ties.
  const key=(a,b)=>[centre+round(a*mix(.52,1,open)),round(-9+open*(b+9))]
  const edge=[[-14,-31],[-10,-32],[-7,-29],[6,-29],[10,-32],[14,-31],
    [11,-26],[13,-22],[11,-16],[15,-11],[13,-8],[6,-11],[3,-9],[-5,-9],[-8,-11],[-13,-8],
    [-14,-11],[-11,-16],[-13,-21],[-11,-25]]
  if(open>.7){
    for(const i of [0,5,9,15,7,18]){
      const [x,y]=key(...edge[i])
      const target=[x<centre?centre-19:centre+19,y<-26?-34:y<-14?y:-5]
      s.line(x,y,...target,wood)
      s.line(x,y-1,target[0],target[1]-1,light)
    }
  }
  s.poly(edge.map(p=>key(...p)),0xc86936,ink)
  if(open>.28){
    for(let i=-11;i<12;i++){
      const left=Math.abs(i)>8
      const top=-29+(left?3:1),bottom=-11-(left?2:0)
      const reach=round(mix(top,bottom,dry))
      if(dry<.99){
        s.line(...key(i,reach),...key(i,bottom),left?0xdd9856:0xf6c783)
        if((i+15)%7===0)s.dot(...key(i,bottom-1),0x935232)
      }
      if(dry>.08)s.line(...key(i,top),...key(i,reach),left?russet:(i%4?0xcd6936:0xd77932))
    }
    for(const [x,y,r] of [[-5,-24,3],[0,-25,2],[6,-21,2],[-7,-15,2],[6,-13,1]]){
      if(dry<(y+28)/18)s.ellipse(...key(x,y),r,round(open*r),deep)
    }
    s.line(...key(-9,-25),...key(-9,-16),dry>.65?sun:light)
    s.line(...key(4,-11),...key(10,-12),oak)
  }
  if(open>.96){
    for(const [x,y] of [[-12,-30],[12,-30],[12,-10],[-12,-10]]){
      s.ellipse(...key(x,y),1,1,wood);s.dot(...key(x,y),shine)
    }
  }else if(open<.36)roll(s,centre,-9,dry>.65?russet:flax,dry<.65)
}

function work(s,n,f,t,right,open,dry){
  const pos=right?1:-1
  const side=centre+pos*10
  const role=right?12:8
  const x=round(centre+pos*(18+open*3)),y=round(7-open*5)
  const handY=round(-8-20*open)
  if(t<.366||t>.796){
    const lower=t>.796
    const a=round(side-pos*3)
    const b=round(handY+(!lower&&right?5:0))
    actor(s,n,role,f,[x,y],{near:[a+pos*4,b+3],far:[a-pos*1,b],left:right,lean:3,dip:round(3*(1-open)),nod:1})
    return
  }
  // Alternate strokes from opposite sides, moving down one row per pass.
  const beat=(t-.366)*tau*15.8+(right?.38:0)
  const swing=cos(beat)
  const a=round(side-pos*(3+swing*3)),b=round(-27+18*dry+sin(beat)*1.6)
  const near=[a+pos*4,b-1],far=[a-pos*3,b]
  actor(s,n,role,f,[x,y],{near,far,left:right,lean:3+swing*1.6,dip:4*dry+sin(beat),nod:1,grips:2},()=>{
    shaft(s,near,far,wood,sun)
    s.line(a-3,b+1,a+3,b+1,ink);s.line(a-3,b+2,a+3,b+2,iron)
    s.line(a-3,b+1,a+2,b+1,silver);s.dot(a+2,b+1,shine)
    for(let i=0;i<5;i++){
      const u=(f/7+i*.22)%1
      s.dot(a+pos*(i-u*4),b+3+u*5,i%2?light:flax)
    }
  })
}

function assistant(s,n,f,t){
  const approach=ease(.03,.24,t)
  const x=round(44-13*approach),y=round(-7+13*approach)
  const grip=[x-6,y-12+round(sin(t*tau*7))]
  actor(s,n,12,f,[x,y],{near:grip,far:[x-12,y-17],left:true,lean:2,step:approach<1,grips:1},()=>{
    for(let i=1;i<4;i++)s.ellipse(grip[0]-i,grip[1]+1,3,5,i%2?wood:light)
    s.ellipse(grip[0]-2,grip[1]+1,2,3,ink)
    s.line(grip[0]-3,grip[1]-2,centre+19,-30,light)
  })
}

function finish(s,n,f,t,right){
  const handover=ease(.884,.927,t),leave=ease(.927,1,t)
  const d=right?1:-1
  const x=round(centre+d*(16+3*handover+14*leave)),y=round(7+3*handover-15*leave)
  const a=round(centre+d*(5+6*handover+15*leave)),b=round(mix(right?-13:-7,y-14,handover))
  actor(s,n,right?12:8,f,[x,y],{near:[a+d*4,b+2],far:[a-d*4,b+1],step:leave>0,left:right,lean:3-2*leave,dip:2-2*leave,grips:1},()=>{
    roll(s,a,b,russet)
  })
}

function tan(s,n,f,t){
  rack(s)
  bath(s,t>.06&&t<.22)
  if(!f)return
  const open=ease(.256,.36,t)-ease(.8,.886,t)
  const dry=ease(.372,.79,t)
  if(t>=.25&&t<.884)stretch(s,open,dry)
  if(t<.25){
    assistant(s,n,f,t)
    dip(s,n,f,t)
  }else if(t<.884){
    work(s,n,f,t,false,open,dry)
    work(s,n,f,t,true,open,dry)
  }else{
    finish(s,n,f,t,false)
    finish(s,n,f,t,true)
  }
}

sheet('tanning',128,tan)
