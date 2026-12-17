import {at,ink,wood,oak,sun,light,shine,round,sin} from './yard.mjs'

export const gold=0xffbd25,amber=0xdb6318,cream=0xffffba,deep=0x9b3b20
// A glazed earthenware honey pot with a folded cloth lid. Put the
// amber level and the second highlight behind the lip of the pot.
export function honey(s,x,y,fill=1,sealed=false){
  at(s,x,y,()=>s.fine(()=>{
    s.ellipse(0,0,10,3,ink,130)
    for(let i=0;i<19;i++){
      const radius=round(6+3.6*sin(i*Math.PI/19))
      s.line(-radius,-i,radius,-i,ink)
      if(!i)continue
      const full=i<round(3+fill*16)
      const cols=full?[deep,amber,gold,light]:[wood,oak,0xc46734,sun]
      for(let d=-radius+1;d<radius;d++){
        const a=d/radius
        s.dot(d,-i,cols[a<-.69?1:a<-.38?3:a<.04?2:a<.6?1:0])
      }
      if(i===3||i===5||i===15)s.line(-radius+1,-i,radius-1,-i,i===5?0x28746e:light)
    }
    s.ellipse(0,-18,8,3,ink);s.ellipse(0,-18,7,2,light)
    s.ellipse(0,-18,5,1,fill>.92?gold:wood)
    if(sealed){
      s.poly([[-9,-13],[-7,-20],[-4,-22],[5,-22],[8,-19],[9,-14],[4,-15],[0,-13],[-4,-15]],0xeeb266,ink)
      s.line(-6,-19,-2,-21,cream);s.line(-3,-21,4,-21,cream)
      s.line(-8,-16,8,-16,wood);s.line(-7,-17,7,-17,0xd94722)
      s.dot(2,-16,light);s.line(-1,-18,-3,-14,shine)
    }
    s.line(-5,-12,-6,-8,shine);s.dot(-5,-7,cream)
    s.ellipse(0,-10,3,3,wood);s.ellipse(0,-10,2,2,gold)
    s.dot(-2,-11,cream);s.dot(2,-11,cream);s.line(0,-10,0,-8,deep)
  }))
}

export function drip(s,from,to,amount,t){
  const [x,y]=from.map(v=>v*2),[u,v]=to.map(v=>v*2)
  s.fine(()=>{
    const z=amount<.5?0:Math.min(1,(amount-.7)/.3)
    const w=amount<.5?Math.min(1,amount/.3):1
    for(let i=Math.max(0,round(z*32));i<round(w*32);i++){
      const p=i/32,a=round(x+(u-x)*(2*p-p*p)+sin(t*19+p*4)),b=round(y+(v-y)*p)
      s.rect(a-1,b,4,2,amber);s.rect(a,b,2,2,gold)
      if((i+round(60*t))%8<3)s.dot(a,b,cream)
    }
    if(w===1&&z<.8)s.ellipse(u,v,4,1,gold)
  })
}
