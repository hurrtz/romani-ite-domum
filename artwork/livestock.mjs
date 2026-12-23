import {Stage} from './stage.mjs'
import {actor,at,ink,wood,oak,sun,light,iron,steel,silver,shine,round,sin,cos,ease,mix} from './yard.mjs'
import {banks,cultures,staged} from './identity.mjs'

const blue=0x187cac,aqua=0x51d4ec,foam=0xebffff
export const oats=0xf5b451,flax=0xfcc170
export const straw=0xce7d34

// The two bays of the manger have separate lips. Use a second pass for
// the front rail so a lowered muzzle sits inside the trough.
export function trough(s,x,y,grain,water,front=false){
  at(s,x,y,()=>s.fine(()=>{
    const plank=[
      [-25,-9],[19,-9],[26,-4],[26,1],[-20,1],[-26,-5]
    ]
    if(!front){
      s.ellipse(0,14,30,7,ink,78)
      s.poly(plank,0xb66433,ink)
      s.line(-24,-8,19,-8,light);s.line(19,-8,24,-4,sun)
      for(const dx of [-18,3]){
        const v=dx<0?grain:water
        s.poly([[dx-4,-6],[dx+11,-6],[dx+16,-1],[dx,-1]],ink)
        if(v<=0)continue
        const base=dx<0?oats:blue
        const h=round(-1-4*v)
        s.poly([[dx-2,h],[dx+10,h],[dx+14,-1],[dx,-1]],base)
        if(dx<0){
          for(let i=0;i<16;i++){
            const u=dx+(i*17)%11,j=round(h-sin(i*2.7)*v*3)
            s.line(u,j,u+1,-1,i%3?oats:straw);s.dot(u,j,shine)
          }
        }else{
          s.line(dx+1,h,dx+9,h,aqua);s.line(dx+4,h+1,dx+7,h+1,foam)
        }
      }
      return
    }
    for(const a of [-17,20]){
      s.rect(a-3,4,7,16,ink);s.rect(a-2,5,4,14,wood)
      s.line(a-1,8,a-1,17,oak)
    }
    s.poly([[-25,-6],[-20,-1],[-18,13],[-24,7]],wood,ink)
    s.poly([[-20,-1],[26,-1],[23,13],[-17,13]],oak,ink)
    for(const v of [0,6]){
      s.line(-19,v,25,v,wood);s.line(-19,v+1,24,v+1,v?sun:light)
      for(let j=0;j<5;j++)s.line(-17+j*7,v+4-j%2,-13+j*7,v+4,0xc45e29)
    }
    for(const u of [-15,21]){
      s.rect(u-1,0,4,13,iron);s.line(u-1,1,u-1,12,steel)
      s.dot(u,2,silver);s.dot(u,9,silver)
    }
  }))
}

// A travelling filler for either the grain sack or a stave pail.
// One hand supports the bottom. The other rolls the rim towards
// the trough. Flow starts at the rotated lip.
export function fill(s,n,role,step,feet,goal,t,water,travel){
  const [x,y]=feet
  const lift=ease(.08,.38,t)-ease(.72,.99,t)
  const tilt=ease(.28,.47,t)-ease(.66,.88,t)
  const j=-1.52*tilt
  const [u,v]=[x-8-4*lift,y-11-13*lift]
  const pin=(a,b)=>[u+cos(j)*a-sin(j)*b,v+sin(j)*a+cos(j)*b]
  actor(s,n,role,step,[x,y],{near:pin(1,4),far:pin(-4,-2),left:true,lean:3*lift,step:travel,dip:2*tilt,nod:1,grips:2},()=>s.fine(()=>{
    const p=(a,b)=>pin(a,b).map(c=>round(c*2))
    if(t>.34&&t<.81){
      const lip=p(-4,-6),q=goal.map(c=>c*2)
      const start=ease(.69,.81,t),end=ease(.34,.48,t)
      for(let i=round(start*22);i<round(end*22);i++){
        const w=i/22,a=round(mix(lip[0],q[0],1-(1-w)**2)),b=round(mix(lip[1],q[1],w*w))
        if(water)s.rect(a-1,b,3,2,i%5?blue:aqua)
        s.dot(a+((i+step)%3)-1,b,water?foam:i%3?oats:shine)
        if(end===1&&i%3===0){
          const d=(t*8+i/21)%1
          s.dot(q[0]+sin(i*3.1)*d*10,q[1]-sin(d*Math.PI)*6,water?aqua:oats)
        }
      }
    }
    if(water){
      s.poly([p(-5,-5),p(5,-5),p(4,6),p(-4,6)],oak,ink)
      for(const i of [-4,-2,0,2,4])s.line(...p(i,-4),...p(i*.8,5),i%4?wood:sun)
      for(const a of [-4,3]){
        s.line(...p(-4,a),...p(4,a),iron);s.line(...p(-4,a-1),...p(4,a-1),silver)
      }
      s.poly([p(-5,-5),p(-2,-7),p(4,-7),p(5,-5),p(1,-4)],t<.65?aqua:wood,ink)
    }else{
      s.poly([p(-3,-7),p(3,-7),p(2,-4),p(5,2),p(5,5),p(2,7),p(-3,7),p(-5,5),p(-4,-2),p(-2,-4)],0xde9d45,ink)
      s.line(...p(-2,-3),...p(-4,3),light);s.line(...p(-3,5),...p(3,5),straw)
      s.line(...p(-3,-4),...p(3,-4),wood);s.line(...p(-3,-5),...p(2,-5),shine)
      for(let i=0;i<3;i++)s.line(...p(-2+i*2,-2+i%2),...p(-2+i*2,2),i%2?light:straw)
    }
  }))
}

export function curry(s,n,role,frame,xy,phase,left,walk,reach){
  const d=left?-1:1,amount=ease(0,.15,reach)-ease(.86,1,reach)
  const [x,y]=xy,sweep=cos(phase)*amount
  const near=[x+d*(6+3*amount+4.5*sweep),y-14-9*amount-3*sin(phase)*amount]
  const far=[x+d*(8+2*amount),y-12-4*amount]
  // The back goes along with every stroke of the brush.
  actor(s,n,role,frame,xy,{near,far,left,step:walk,boots:walk?null:[[-4,.5,0],[3.5,-1,0]],lean:2*amount+1.4*sweep,dip:1+.8*sin(phase)*amount,nod:amount},()=>{
    at(s,...near,()=>{
      s.fine(()=>{
        for(let i=-6;i<=6;i+=2)s.line(i,-6,i+d*2,-2,i%3?flax:straw)
        s.rect(-7,-3,15,5,ink);s.rect(-6,-2,13,3,oak);s.line(-6,-2,6,-2,sun)
        s.ellipse(1,2,5,3,iron);s.ellipse(1,3,3,2,wood)
      })
    })
    // Dust and loose hair sink from the coat.
    if(amount>.6)s.fine(()=>{for(let i=0;i<7;i++){const u=((phase/(4*Math.PI)+i*.37)%1+1)%1;s.dot(2*x+d*(12+(i*5)%13)-d*4*u,2*y-44+30*u*u+(i*7)%5,i%2?0xcdb28e:0x9c8468,round(210*(1-u)))}})
  })
}

// Resting stock can move their heads and tails even between orders.
// Give an unattended yard a single short loop per animal and culture.
export function resting(name,count,regional,draw){
  const nations=regional?cultures:1
  const s=new Stage(128,72,16,count*nations/16,[64,53])
  for(let n=0;n<nations;n++)for(let f=0;f<count;f++){
    s.frame(n*count+f)
    draw(s,staged(n),f,f/count)
  }
  s.save(name,regional?banks:[''])
}
