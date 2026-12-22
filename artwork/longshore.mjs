import {Stage} from './stage.mjs'
import {actor,beam,rivet,shaft,round,tau,cos,sin,point,ease,
  ink,wood,oak,sun,light,iron,steel,silver,shine} from './yard.mjs'
import {banks,cultures,staged} from './identity.mjs'

const brass=0xeaa247, amber=0x9e442a, cord=0xc58b50, navy=0x24303f
const fine=([x,y])=>[round(x*2),round(y*2)]
const zero=[0,0]

// A capstan wheel can be seen behind the cranking hand. The guide
// passes over a second roller to the cable drawn in the scene.
function winch(s,n,f,active){
  const turn=f/16*tau
  beam(s,7,0,4,19)
  beam(s,15,-2,4,19)
  shaft(s,[9,-10],[17,-3])
  s.fine(()=>{
    s.rect(16,-40,19,18,ink)
    for(let i=0;i<14;i++){
      const u=i+19
      s.line(u,-37,u,-24,[cord,sun,wood][i%3])
      s.line(u,-32,u,-29,[light,light,oak][i%3])
    }
    const ends=[[34,-31],[17,-29]]
    for(const [x,y] of ends){
      s.ellipse(x,y,7,17,navy)
      s.ellipse(x-1,y-1,5,14,iron)
      for(let j=0;j<8;j++){
        const a=tau*j/8+turn
        const u=x+round(5*cos(a)),v=y+round(12*sin(a))
        s.line(x,y,u,v,j%2?steel:brass)
        s.dot(u,v,silver)
      }
      s.ellipse(x,y,4,4,navy);s.ellipse(x-1,y-1,2,2,sun)
    }
    s.line(35,-32,37,-44,ink)
    s.line(36,-31,38,-44,light)
    s.rect(32,-46,10,5,ink);s.rect(33,-45,8,2,brass)
  })
  const pin=[9,-15]
  const near=[round(9+5*cos(turn)),round(-15+6*sin(turn))]
  const crank=()=>{
    shaft(s,pin,near,iron,steel)
    rivet(s,...pin);rivet(s,...near)
  }
  if(active)actor(s,n,14,f,zero,{
    near,far:[11,-19],lean:1+sin(turn),dip:1+sin(turn),nod:cos(turn),grips:1
  },crank)
  else crank()
}

function trestle(s,x){
  for(const u of [x-7,x+4]){
    shaft(s,[u-1,0],[u+2,-11])
    shaft(s,[u+4,-1],[u+2,-10],wood,oak)
    rivet(s,u+1,-7)
  }
  shaft(s,[x-9,-10],[x+8,-10])
  s.fine(()=>{
    s.rect(x*2-19,-29,36,9,ink)
    for(const [j,c] of [[-28,sun],[-27,light],[-26,cord],[-25,oak],[-24,amber],[-23,wood]]){
      s.line(x*2-17,j,x*2+15,j,c)
    }
    for(const i of [-14,-8,8,13])s.dot(x*2+i,-25,light)
    s.rect(x*2+8,-29,3,7,ink)
    s.line(x*2+9,-27,x*2+9,-23,steel)
    s.dot(x*2+9,-26,shine)
  })
}

function maul(s,n,f,active){
  const p=f/16
  const down=ease(.31,.5625,p)-ease(.68,.985,p)
  const angle=(down-1)*1.81
  const near=[round(7+1*down),round(-24+7*down)]
  const along=[cos(angle),sin(angle)]
  const head=[near[0]+8*along[0],near[1]+8*along[1]]
  const far=[13,-16]
  trestle(s,14)
  s.rect(15,-17,3,4,ink);s.line(16,-16,16,-14,light)
  if(!active)return
  actor(s,n,10,f,zero,{near,far,lean:3*down,dip:2*down,nod:down,grips:2},()=>{
    const [x,y]=head
    const move=(u,v)=>fine([x+along[0]*u-along[1]*v,y+along[1]*u+along[0]*v])
    s.fine(()=>{
      const body=(a,b,c,d,fill,edge=fill)=>s.poly([move(a,b),move(c,b),move(c,d),move(a,d)],fill,edge)
      body(-11,-1,0,1,oak,ink)
      s.line(...move(-10,0),...move(-1,0),light)
      body(-2.5,-4,2.5,3,sun,ink)
      body(-2,-3,1.5,2,amber)
      body(-2,-2.5,-.5,1.5,brass)
      for(const i of [-3.5,2.5]){
        s.line(...move(-2,i),...move(2,i),iron)
        s.line(...move(-1.5,i),...move(1,i),silver)
      }
      s.dot(...move(-1,0),shine)
    })
    if(f>=9&&f<13){
      for(const d of [1,-1]){
        const u=16+d*(3+f-9),v=-16-(f-9)*(13-f)
        s.line(u,v,u+d,v-1,light)
      }
    }
  })
}

function saw(s,n,f,active){
  trestle(s,13)
  if(!active)return
  const wave=sin(f*tau/16), cut=round(wave*5)
  const near=[7+cut,-16+round(wave*2)]
  const far=[14,-15]
  actor(s,n,8,f,zero,{near,far,lean:2*wave+1,dip:1+wave,nod:wave,grips:2},()=>{
    const p=(u,v)=>fine([near[0]+u,near[1]+v+u*.36])
    s.fine(()=>{
      // Steel teeth stay in the same kerf as the handle moves.
      s.poly([p(0,0),p(14,0),p(14,2),p(0,2)],steel,ink)
      s.line(...p(1,1),...p(13,1),silver)
      for(let j=0;j<14;j+=2)s.line(...p(j,1),...p(j+1,2),ink)
      for(const u of [0,14]){
        for(let i=-1;i<=1;i+=.5)s.line(...p(u+i,1),...p(u+i,-8),Math.abs(i)==1?ink:i<0?sun:wood)
      }
      s.line(...p(0,-7),...p(14,-7),ink)
      s.line(...p(0,-6.5),...p(14,-6.5),light)
      s.line(...p(0,-5),...p(14,-5),oak)
      s.line(...p(0,-4),...p(14,-4),ink)
      s.line(...p(6,-6),...p(8,-9),ink)
      s.line(22,-29,22,-23,wood)
      for(let j=0;j<12;j++){
        const x=22+round(((11*j+f)%9-4)*.7),v=(j*3+f)%18
        s.dot(x,-20+v,j%3?oak:light)
      }
    })
  })
}

// Keep the top and the bight of the rope fixed for the moving guy line.
// One hand reaches up for the next length while its partner takes the load.
function haul(s,n,f,role){
  const beat=f*tau/16
  const hand=shift=>{
    const a=beat+shift
    return [round(9+3*cos(a)-1.5*Math.max(sin(a),0)),round(-20-5*cos(a))]
  }
  const near=hand(0),far=hand(Math.PI)
  actor(s,n,role,f,zero,{near,far,lean:1+2*cos(beat),dip:1+cos(beat*2),nod:cos(beat),grips:2},()=>{
    const pieces=[[13,-27],near,far,[5,-11],[5,-5],[9,-1]]
    pieces.sort((a,b)=>a[1]-b[1])
    s.fine(()=>{
      for(let i=0;i<pieces.length-1;i++){
        const a=fine(pieces[i]),b=fine(pieces[i+1])
        s.line(...a,...b,ink)
        s.line(a[0]+1,a[1],b[0]+1,b[1],light)
      }
      for(let i=0;i<3;i++){
        s.ellipse(20,-2-i*2,8,3,ink)
        s.ellipse(20,-2-i*2,7,2,cord)
        s.ellipse(20,-2-i*2,5,1,wood)
      }
    })
  })
}

const people=new Stage(80,64,16,6*cultures,[40,49])
for(let slot=0;slot<cultures;slot++)for(let row=0;row<6;row++)for(let f=0;f<16;f++){
  const n=staged(slot)
  people.trade='docker'
  people.frame((slot*6+row)*16+f)
  if(row<3)[winch,maul,saw][row](people,n,f,true)
  else haul(people,n,f,[1,10,8][row-3])
}
people.save('riggers',banks)

function pulley(s){
  s.fine(()=>{
    s.rect(-6,-9,12,18,ink)
    s.ellipse(0,-1,7,10,ink)
    s.ellipse(-1,-2,5,8,amber)
    s.ellipse(0,-2,4,6,brass)
    s.ellipse(0,-2,3,4,wood)
    s.line(-5,-6,3,-8,light)
    s.line(4,-5,4,3,wood)
    rivet(s,0,-2)
    s.ellipse(1,8,5,4,ink);s.ellipse(1,8,3,2,steel)
    s.dot(-2,6,silver)
  })
}

function chest(s){
  s.fine(()=>{
    s.rect(-16,-11,32,24,ink)
    s.poly([[-16,-11],[-12,-15],[12,-15],[15,-11]],sun,ink)
    s.line(-12,-13,11,-13,light)
    for(let i=0;i<4;i++){
      const v=-10+5*i
      s.rect(-14,v,28,5,wood)
      s.rect(-14,v,28,4,i%2?oak:amber)
      s.line(-13,v+1,12,v+1,cord)
    }
    for(const a of [-14,10]){
      s.rect(a,-10,5,21,ink)
      s.rect(a+1,-9,3,20,iron)
      s.line(a+2,-9,a+2,10,steel)
      for(const v of [-8,1,7])s.dot(a+2,v,silver)
    }
    s.line(-14,-10,14,-10,light)
    s.line(-13,10,14,10,sun)
    s.line(-13,11,14,11,wood)
    s.ellipse(0,0,10,9,ink)
    s.ellipse(0,0,9,8,0x522f2b)
  })
}

function trolley(s,f){
  s.ellipse(0,0,14,3,ink,117)
  s.fine(()=>{
    s.rect(-24,-15,49,11,ink)
    s.rect(-23,-14,47,3,oak)
    s.rect(-23,-10,47,4,wood)
    s.line(-21,-14,21,-14,light)
    for(const x of [-23,-4,4,22])rivet(s,x,-10)
    for(const x of [-14,14]){
      const y=-5
      s.ellipse(x,y,7,7,ink);s.ellipse(x,y,6,6,iron)
      s.ellipse(x,y,5,5,wood)
      for(let j=0;j<4;j++){
        const a=tau*(j/4+f/32)
        s.line(x,y,x+5*cos(a),y+5*sin(a),sun)
      }
      rivet(s,x,y)
      s.line(x-4,-10,x,-11,steel)
    }
  })
}

function load(s,type){
  s.fine(()=>{
    for(const z of [-1,1]){
      const v=z*5,y=v-4
      if(type===0){
        s.rect(-29,y,56,10,ink)
        s.rect(-28,y+1,55,7,wood)
        s.line(-26,y+1,22,y+1,sun)
        s.line(-26,y+4,23,y+4,oak)
        s.ellipse(25,y+5,4,5,ink);s.ellipse(25,y+4,3,4,light)
        s.ellipse(25,y+4,2,3,oak);s.dot(25,y+4,sun)
      }else if(type===1){
        s.rect(-29,y,55,10,ink)
        for(let i=0;i<2;i++){
          s.rect(-28,y+1+i*5,53,3,oak)
          s.rect(-26,y+2+i*5,51,2,brass)
          s.line(-26,y+1+i*5,-13,y+1+i*5,light)
          s.line(20,y+1+i*5,25,y+1+i*5,shine)
        }
      }else{
        s.rect(-20,y,36,11,ink)
        s.rect(-19,y+1,35,8,light)
        s.line(-18,y+3,16,y+3,shine)
        s.line(-18,y+8,15,y+8,cord)
        s.ellipse(15,y+5,4,5,ink);s.ellipse(15,y+4,3,4,shine)
        s.ellipse(15,y+5,2,3,cord);s.dot(14,y+3,light)
      }
    }
    for(const x of [-12,9]){
      s.rect(x,-10,4,21,ink)
      for(let y=-9;y<=9;y+=3){
        s.line(x+1,y,x+2,y+2,cord)
        s.dot(x+1,y+1,light)
      }
    }
  })
}

// The same hardware stays on the jetty during a crew change.
const parts=new Stage(80,64,8,2,[40,49])
for(let i=0;i<16;i++){
  parts.frame(i)
  if(i<3)[winch,maul,saw][i](parts,0,0,false)
  else if(i===3)pulley(parts)
  else if(i===4)chest(parts)
  else if(i<8)load(parts,i-5)
  else trolley(parts,i-8)
}
parts.save('dockgear')
