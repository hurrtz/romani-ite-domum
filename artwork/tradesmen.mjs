import {Stage,worker,grip,poses,complexion} from './stage.mjs'
import {shaft,rivet,ink,wood,oak,sun,light,iron,steel,silver,shine,round,sin,cos,tau} from './yard.mjs'
import {banks,cultures,staged} from './identity.mjs'

const s=new Stage(64,58,16,6*4*cultures,[32,49])
const roles=[6,1,10,4,13,7]
s.trade='builder'

// Suspended from the near hand. Turn the whole head of each tool
// around that point, so the blade, teeth and highlights stay together.
function equipment(id,[x,y],swing){
  const angle=swing+(id===6?.69:id===1?.37:id===13?.01:-.23)
  const p=(u,v)=>[round(x*2+cos(angle)*u+sin(angle)*v),round(y*2+cos(angle)*v-sin(angle)*u)]
  const path=(q,c)=>s.poly(q.map(pt=>p(...pt)),c,ink)
  const line=(i,j,k,l,c)=>s.line(...p(i,j),...p(k,l),c)
  const handle=(a,b)=>shaft(s,p(0,a),p(0,b),oak,light)
  switch(id){
    case 6:
      handle(-19,14)
      line(-4,-18,4,-18,ink);line(-3,-19,3,-19,sun)
      path([[-6,12],[6,12],[6,19],[3,22],[-2,22],[-6,20]],steel)
      line(-4,20,3,21,silver);line(4,13,4,19,shine)
      line(0,12,0,18,iron);line(1,13,1,17,silver)
      break
    case 1:
      path([[-6,-4],[4,-6],[5,4],[-5,5]],oak)
      line(-5,-3,3,-5,light);line(-4,3,3,2,sun)
      path([[-5,5],[5,3],[2,22],[-2,23]],steel)
      line(3,5,1,21,silver);line(-3,6,2,5,iron)
      for(let j=7;j<23;j+=3){
        const i=round(j*.14)-6
        line(i,j,i-1,j+1,ink);line(i,j+1,i+1,j+1,shine)
      }
      break
    case 10:
      handle(-7,12)
      path([[-9,9],[-6,7],[7,7],[10,9],[10,16],[-8,16]],oak)
      line(-7,9,8,9,light);line(-6,11,8,11,sun)
      line(-6,8,-6,15,iron);line(-5,8,-5,15,steel)
      line(6,8,6,15,iron);line(7,8,7,15,silver)
      rivet(s,...p(0,13))
      break
    case 4:
      handle(-8,14)
      path([[-10,9],[-6,10],[-3,9],[3,9],[8,11],[11,16],[5,14],[1,14],[-4,13],[-10,15]],steel)
      line(-9,10,-9,14,silver);line(-2,10,4,10,shine)
      rivet(s,...p(0,11))
      break
    case 13:
      for(let j=0;j<3;j++){
        const loop=(t,w=0)=>p(-j*2+2+(8-w)*sin(t),9+j+(10-w)*cos(t))
        for(let i=0;i<38;i++){
          const a=tau*i/38,b=tau*(i+1)/38
          for(const [w,c] of [[-1,wood],[0,sun],[1,i%3?light:oak],[2,ink]])
            s.line(...loop(a,w),...loop(b,w),c)
        }
      }
      line(6,7,12,21,wood);line(7,7,13,21,sun)
      line(-9,5,-12,16,wood);line(-8,5,-11,16,light)
      break
    case 7:
      handle(-5,8)
      line(0,7,3,9,iron);line(1,6,4,9,silver)
      path([[-7,10],[4,8],[9,9],[4,21],[2,23]],steel)
      line(-5,11,2,22,silver);line(-4,11,7,10,shine)
      line(1,9,3,17,iron);line(3,10,4,14,silver)
      break
  }
}

for(let shore=0;shore<cultures;shore++)for(const [slot,id] of roles.entries())for(let d=0;d<4;d++){
  const n=staged(shore)
  for(let i=0;i<16;i++){
    s.frame(((shore*6+slot)*4+d)*16+i)
    const walk=i<8,f=i%8,t=f*tau/8,rear=d>=2
    const sway=walk?cos(t):0,dip=walk?-round(.75*sin(t)**2):0
    const far=[(rear?-2:5)+round(sway*4),-14+dip-round(Math.abs(sway)*2)]
    const near=[(rear?5:-5)-round(sway*1.5),-14+dip-(id===13?1:0)]
    const swing=(walk?.14:.03)*sin(t+.3)
    worker(s,n,id,d,walk?poses.walk:poses.idle,f,false,{near,far,lean:walk?.75:0,dip,nod:0,raised:true})
    s.fine(()=>equipment(id,near,swing))
    grip(s,near,complexion(n,id))
  }
}
s.save('builders',banks)
