import {woods,plank,post,brace,pin} from './timber-frame.mjs'
import {tint} from './pixels.mjs'

const {sin,cos,round}=Math
const pitch=x=>round((13-x)*.12)
const metal=[0x302929,0x62584f,0x938e7d,0xcac7ad]

// An offset wooden flywheel with a pin on its near face. The connecting
// rod follows that pin, driving a vertical sash inside two timber guides.
function flywheel(s,p,x,y,angle){
  const [ink,shade,end,face,sun]=p
  for(let k=5;k>=0;k--){
    const u=x+k, v=y-round(k*.42)
    for(let i=0;i<120;i++){
      const a=i*Math.PI/60
      for(let r=15;r<=19;r++)
        s.dot(u+cos(a)*r*.83,v+sin(a)*r+cos(a)*2,k===0?(r===15||r===19?ink:r===18?face:end):sin(a)<-.3?face:shade)
    }
  }
  for(let i=0;i<8;i++){
    const a=angle+i*Math.PI/4
    const u=round(x+cos(a)*14),v=round(y+sin(a)*17+cos(a)*2)
    s.line(x+1,y,u+1,v,ink)
    s.line(x,y,x+round(cos(a)*13),v,face)
    s.line(x,y+1,u,v+1,shade)
    s.dot(u,v,sun)
  }
  s.ellipse(x,y,5,5,ink);s.ellipse(x,y-1,4,4,end)
  pin(s,x,y)
}

export function bench(s,n,motion){
  s.fine(()=>{
    const p=woods(n)
    const [ink,shade,end,face,sun,paint]=p
    const a=motion*Math.PI
    // Footings on a bed of chips. Split shadows let the dirt show through.
    s.poly([[-62,7],[-42,-2],[57,-11],[89,-2],[61,7],[-37,18]],0x251810,0x251810,82)
    for(let i=0;i<91;i++){
      const x=(i*41)%133-56,y=round(8+pitch(x)+(i*47)%9-5)
      s.line(x,y,x+(i%3),y-(i%2),[face,sun,shade,end][i%4],i%4?157:221)
    }
    for(const x of [-54,49])post(s,p,x,1+pitch(x),28)
    plank(s,p,-57,-30+pitch(-57),58,-30+pitch(58),6)
    // Rear truss, splayed braces and a paint band in the local colours.
    brace(s,p,29,-67,58,-32)
    post(s,p,26,-19,61,9)
    post(s,p,3,-17,62,8)
    flywheel(s,p,42,-53,a)
    const pinX=42+round(10*cos(a)), pinY=-53+round(12*sin(a))
    const head=-58+round(7*cos(a))
    brace(s,p,15,head,pinX,pinY)
    pin(s,pinX,pinY)
    for(const x of [6,21]){
      s.rect(x,-72,4,43,metal[0]);s.rect(x+1,-72,2,40,metal[1])
    }
    s.rect(9,head-5,14,9,ink)
    s.rect(10,head-4,12,6,paint)
    s.line(11,head-4,19,head-4,sun)
    pin(s,15,head-1)
    plank(s,p,1,-77,36,-81,7,5)
    pin(s,5,-74);pin(s,30,-77)
    // Stout trestles under the feed bed, with a crossed stretcher.
    brace(s,p,-37,-20,-9,4)
    brace(s,p,49,-21,20,3)
    for(const x of [-45,52]){
      post(s,p,x,8+pitch(x),28,10)
      plank(s,p,x-3,2+pitch(x),x+12,pitch(x),6,5)
    }
    plank(s,p,-46,-22+pitch(-46),70,-22+pitch(70),8,13)
    for(let x=-44;x<70;x+=12){
      const y=-21+pitch(x)
      for(let k=-4;k<=3;k++)
        s.line(x+k,y,x+k-13,y-7,[ink,shade,end,face,sun,face,end,ink][k+4])
      s.ellipse(x,y,4,4,ink);s.ellipse(x,y,3,3,end)
      s.dot(x+round(cos(a)*2),y+round(sin(a)*2),sun)
    }
    plank(s,p,-44,-16+pitch(-44),71,-16+pitch(71),5,1)
    for(const x of [-40,57])pin(s,x,-14+pitch(x))
  })
}

export function blade(s,x,motion){
  s.fine(()=>{
    const u=x*2,top=-55+round(7*cos(motion*Math.PI))
    s.rect(u-2,top,5,-12-top,metal[0])
    s.rect(u-1,top,3,-15-top,metal[2])
    s.line(u-1,top+2,u-1,-13,metal[3])
    for(let y=top+3;y<-15;y+=4){
      s.line(u+2,y,u+4,y+1,metal[0]);s.dot(u+3,y,metal[3])
    }
    s.rect(u-6,-22,13,6,metal[0]);s.rect(u-5,-21,11,3,metal[1])
    s.line(u-4,-21,u+4,-21,metal[3])
  })
}

export function log(s,x,y,length){
  s.fine(()=>{
    const start=2*x, finish=2*(x+length)
    for(let j=0;j<20;j++){
      const c=[0x39211c,0x98633e,0xc39058,0xb67c48,0xb47c48,0x754028,0x995334,0x834724,0x905330,0x66341e,0x77412e,0x6a3721,0x633a20,0x8d5734,0x734127,0x623319,0x592c20,0x442721,0x4c261c,0x321f19][j]
      for(let u=start;u<=finish;u++){
        const d=round(2*y+j-10+pitch(u)*.6)
        const grain=round(12*sin(.4*j+.2*u)+8*sin(j*.7+u))
        s.dot(u,d,tint(c,grain))
      }
    }
    const v=2*y+round(.6*pitch(start))
    for(const [r,c] of [[10,0x42241b],[8,0xb67640],[7,0xf0cd91],[5,0xcb8e50],[4,0xe8b671],[2,0x97592d]])
      s.ellipse(start,v,round(r*.73),r,c)
    s.line(start-3,v-6,start,v-2,0x8f542b)
  })
}

export function board(s,x,y,width,light){
  if(width<2)return
  s.fine(()=>{
    const start=2*x,u=start+width*2
    plank(s,[0x512d1b,0x7d4827,0xba7b42,light?0xebb969:0xd19a55,0xffdc98],
      start,y*2+round(pitch(start)*.6),u,y*2+round(pitch(u)*.6),5,5)
  })
}
