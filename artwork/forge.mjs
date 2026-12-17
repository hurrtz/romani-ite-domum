import {actor,at,rivet,shaft,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,mix} from './yard.mjs'
import {hot,blend} from './fire.mjs'

export function stake(s){
  at(s,4,0,()=>s.fine(()=>{
    s.ellipse(0,1,20,6,0x211c33,103)
    s.ellipse(0,0,12,4,ink)
    s.rect(-12,-12,25,13,ink)
    for(let i=-11;i<=11;i++){
      const top=(Math.abs(i*11)%7)<2
      s.line(i,-12,i,round(2-Math.abs(i)*.27),i%5===0?wood:i>4?oak:top?light:sun)
    }
    s.line(-12,-4,12,-4,ink);s.line(-11,-5,9,-5,steel)
    s.ellipse(0,-12,12,3,wood);s.ellipse(0,-13,11,2,oak)
    // The bright upper face is a working surface. A thin waist
    // separates the steel from the oak stump and its iron band.
    s.poly([[-13,-14],[-7,-18],[-7,-22],[-13,-24],[-14,-30],[23,-30],
      [19,-26],[8,-22],[5,-22],[5,-18],[11,-14],[10,-12],[-12,-12]],iron,ink)
    s.poly([[-14,-30],[-9,-33],[17,-33],[23,-30],[14,-28],[-12,-28]],silver,ink)
    s.line(-10,-30,18,-30,shine)
    s.line(-11,-27,10,-27,steel);s.line(16,-27,21,-29,silver)
    s.line(-11,-26,-5,-23,silver);s.line(-5,-23,-5,-19,steel)
    s.line(-8,-15,6,-15,steel);s.line(-10,-14,0,-14,silver)
    s.dot(-8,-31,iron);s.dot(-7,-31,ink)
    s.line(-3,-25,0,-24,steel)
  }))
}

export function trough(s){
  at(s,23,1,()=>s.fine(()=>{
    s.ellipse(1,1,17,5,0x211c33,103)
    s.poly([[-14,-13],[-12,-1],[-6,2],[9,1],[13,-1],[15,-14]],wood,ink)
    for(let i=-11;i<13;i++){
      const y=round(.9-Math.abs(i)*.19)
      s.line(i,-10,i,y,i%4===0?wood:i>3?oak:sun)
    }
    s.line(-12,-4,12,-4,iron);s.line(-11,-5,-2,-5,silver)
    s.ellipse(0,-12,15,4,ink);s.ellipse(0,-12,13,3,oak)
    s.ellipse(0,-12,12,2,0x296084);s.line(-10,-11,8,-11,0x61baca)
    s.line(-7,-12,-2,-12,0xb7eae3)
  }))
}

export function pump(s,n,f,t,hole){
  const turn=f?(.5-.5*cos(t*tau*12)):0
  const squeeze=turn*.88+.12
  const handle=[-33,round(-21+squeeze*8)]
  const machine=()=>{
    s.fine(()=>{
      const [x,y]=hole.map(v=>round(2*v))
      const top=handle[1]*2
      s.ellipse(-54,-3,14,4,0x211c33,103)
      shaft(s,[-46,-31],[x,y+3],iron,steel)
      s.line(-44,-32,x,y+2,shine)
      for(const a of [-61,-49]){
        s.rect(a-2,-20,5,17,ink);s.line(a,-19,a,-6,sun)
      }
      shaft(s,[-60,-6],[-48,-18],wood,oak)
      shaft(s,[-59,-19],[-49,-5],oak,sun)
      shaft(s,[-64,-3],[-45,-3],wood,oak)
      rivet(s,-54,-12)
      s.poly([[-63,top+1],[-54,top+1],[-40,-32],[-42,-26],[-57,-21],[-64,-22]],wood,ink)
      for(let j=0;j<3;j++){
        const fold=round(mix(top+2,-23,j/3))
        s.line(-61,fold,-55,fold,oak);s.line(-55,fold,-42,-32+j*2,j===0?light:sun)
      }
      shaft(s,[-64,-22],[-43,-27],oak,sun)
      shaft(s,[-43,-32],[-68,top],oak,light)
      rivet(s,-43,-31);rivet(s,-58,-22)
    })
  }
  if(!f){machine();return}
  actor(s,n,6,f,[-44,-2],{near:handle,far:[-35,handle[1]-1],dip:round(squeeze*4),lean:1+3*squeeze,nod:1,grips:2},machine)
}

export function strap(s,[a,b],glow=0,formed=1){
  const c=[iron,steel,silver,shine].map((p,i)=>blend(p,hot[i],glow))
  s.fine(()=>{
    const x=round(2*a),y=round(2*b),w=round(6+6*formed)
    s.poly([[x-w-1,y],[x-w+2,y-5],[x+w-1,y-5],[x+w+1,y-1],[x+w,y+1],[x-w+1,y+1]],c[0],ink)
    s.line(x-w+1,y-2,x+w,y-2,c[1]);s.line(x-w+2,y-4,x+w-2,y-4,c[2])
    s.line(x-w+2,y-3,x-1,y-3,c[3]);s.line(x+3,y,x+w-1,y,c[1])
    if(formed>.66)for(const d of [-1,1]){
      const u=x+d*(w-4)
      s.ellipse(u,y-2,1,1,ink);s.dot(u-1,y-3,c[3])
    }
  })
}

export function steam(s,when){
  if(when<0||when>.18)return
  s.fine(()=>{
    for(let j=0;j<9;j++){
      const t=when/.18-j*.032
      if(t<0||t>1)continue
      const x=46+round(sin(t*7+j)*5+j%3*5-6),y=-11-round(t*(22+(j%4)*4))
      s.line(x,y,x+2,y-5,0xb0f2ff,round(210*(1-t)))
      s.dot(x+1,y-2,0xfffeea,round(190*(1-t)))
    }
  })
}

export function hammer(s,hand,tip,contact){
  s.fine(()=>{
    const a=hand.map(v=>round(v*2)),[x,y]=tip.map(v=>round(v*2))
    shaft(s,a,[x,y],oak,sun)
    s.poly([[x-4,y-4],[x+5,y-5],[x+5,y+2],[x-3,y+3],[x-5,y+1]],iron,ink)
    s.line(x-4,y-3,x+4,y-4,silver)
    s.line(x-4,y-1,x+3,y-2,steel);s.line(x-4,y-2,x-4,y+1,shine)
    if(contact<0||contact>.055)return
    for(let j=0;j<10;j++){
      const u=contact/.055
      const dx=round((.24+j*.075)*u*(j%2?34:-32))
      const dy=-round((.6+(j%3)*.2)*23*u*(1-u*1.14))
      s.line(x+dx,y+4+dy,x+dx+Math.sign(dx)*3,y+dy+3,hot[1+j%3],round(250*(1-u)))
    }
  })
}

export const glow=[0xb5332c,0xfa561e,0xff8622,0xffcc37,0xffffa7]
export function crucible(s,x,y,angle){
  const atPoint=(a,b)=>[a*cos(angle)-b*sin(angle),a*sin(angle)+b*cos(angle)]
  at(s,x,y,()=>s.fine(()=>{
    const pt=(a,b)=>atPoint(2*a,2*b)
    const shape=coords=>coords.map(([a,b])=>pt(a,b))
    s.poly(shape([[-9,-5],[10,-5],[6,4],[3,6],[-5,6],[-8,3]]),iron,ink)
    s.poly(shape([[-7,-3],[7,-3],[4,4],[-4,4]]),0x6a3641)
    for(let i=0;i<4;i++){
      s.line(...pt(-6+i*.5,i),...pt(3,i),glow[3-i])
    }
    s.poly(shape([[-9,-5],[-5,-7],[6,-7],[9,-4],[4,-2],[-7,-3]]),glow[2],ink)
    s.line(...pt(-7,-5),...pt(5,-5),glow[4])
    s.line(...pt(-3,-6),...pt(8,-5),glow[3])
    s.line(...pt(-8,-4),...pt(-6,2),silver)
  }))
  const [u,v]=atPoint(9,-5)
  return [x+u,y+v]
}

// Cross both jaws at the pivot. Make one grip follow the working end
// and let the other hand steady the tool back at the heel.
export function tongs(s,near,far,tip){
  s.fine(()=>{
    const [u,v]=tip.map(x=>round(2*x)),pin=[round(.67*u+.33*near[0]*2),round(.67*v+.33*near[1]*2)]
    for(const [i,p] of [near,far].entries()){
      shaft(s,p.map(x=>round(2*x)),pin,iron,steel)
      shaft(s,pin,[u,v+(i?4:-4)],iron,silver)
      s.line(u,v+(i?4:-4),u-3,v+(i?3:-3),steel)
    }
    rivet(s,...pin)
  })
}
