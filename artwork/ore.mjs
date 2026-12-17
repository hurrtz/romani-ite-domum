import {at,ink,wood,oak,sun,light,iron,steel,round} from './yard.mjs'

export function creel(s,[x,y]){
  at(s,x,y,()=>s.fine(()=>{
    s.ellipse(0,12,16,5,0x211c33,122)
    s.poly([[-14,0],[14,0],[11,12],[0,15],[-11,12]],iron,ink)
    for(let i=-11;i<12;i++){
      const lo=round(13-Math.abs(i)*.27)
      s.line(i,2,i,lo,i%4===0?wood:i>3?oak:i<0?sun:oak)
      s.dot(i,lo-4,i%4===0?sun:wood)
      s.dot(i,lo-3,i%4===0?oak:light)
    }
    s.ellipse(0,0,14,4,ink);s.ellipse(0,-1,13,3,light)
    s.ellipse(0,0,12,3,wood);s.ellipse(0,-1,11,2,ink)
  }))
}

// Rusty iron ore from the ledger icon, with one cool exposed face.
export function ore(s,[x,y],size=1){
  const a=round(2*x),b=round(2*y)
  s.fine(()=>{
    const r=round(7*size)
    const p=(u,v)=>[a+round(u*r),b+round(v*r)]
    s.poly([p(-1,0),p(-.9,-1),p(0,-1.7),p(.8,-1.1),p(1,0),p(0,.3)],0x974335,ink)
    s.poly([p(-.88,-1),p(-.1,-1.46),p(.7,-1),p(0,-.55)],0xd67a40)
    s.line(...p(-.68,-1),...p(0,-1.38),0xffce81)
    s.line(...p(0,-.46),...p(.7,-.85),0xb16a47)
    s.line(...p(-.66,-.55),...p(-.3,-.24),steel)
    s.dot(...p(-.3,-.5),0xe0d4ae)
  })
}

export function pile(s,[x,y]){
  for(const [a,b] of [[-3,-1],[0,-3],[3,0],[-1,0]])ore(s,[x+a,y+b],.63)
}
