import {palette, random, reseed, rnd, pick} from './pixels.mjs'
import {paint,footing} from './canopies.mjs'
import {at, axis, radius} from './arboretum.mjs'

const clamp=(v,lo,hi)=>Math.max(lo,Math.min(v,hi))
const leaf=(c,v)=>c[clamp(Math.round(v),0,c.length-1)]
const cut=palette('281f28 563130 bd6b37 e79748 fabe60 ffe990')
const ground=palette('263329 3c4828 647532 818e35 aabf43 dbdf69')
const tau=2*Math.PI

// Rotate a model around the hinge left by the axe. Project the trunk into
// the same 2:1 plane as the carried log. Leaves give as they hit the soil.
export class Boughs {
  constructor(s,tree,branches,side,frame){
    this.s=s
    this.tree=tree
    this.foot=footing(tree)
    this.bark=this.foot.bark
    this.branches=branches
    this.side=side
    this.standing=frame<0
    const t=Math.min(1,(frame+1)*.1)
    this.trim=Math.max(0,frame-9)
    const angle=Math.PI*.5*(t**1.8)
    this.turn=Math.sin(angle)
    this.up=Math.cos(angle)
    this.core=clamp((this.trim-2)/4,0,1)
  }

  p([x,y,z]){
    const {turn,up,side,core}=this
    const h=z-6
    const east=x*side*(1-core)
    const lift=h*up-east*turn
    const across=2*turn+(east*up+h*turn)*(1-.038*turn)
    const depth=turn*(.13*h)+y*.5
    let vertical=-6+depth-lift
    if(lift<0)vertical+=lift*.73*turn
    return [across*2,vertical*2]
  }

  // Draw a tapered limb with bark ridges following its own direction.
  stick(a,b,r1,r2,light=0,trunk=false){
    const s=this.s,c=this.bark
    const [x,y]=this.p(a),[u,v]=this.p(b)
    const dx=u-x, dy=v-y
    const length=Math.max(.15,Math.hypot(dx,dy))
    const across=[dy/length,-dx/length]
    if(across[0]*this.side+across[1]*1.3>0){
      across[0]*=-1
      across[1]*=-1
    }
    const offset=(p,q,r)=>[p+across[0]*r,q+across[1]*r]
    const strip=(lo,hi,color)=>{
      const l=r1*2,r=r2*2
      s.poly([offset(x,y,l*lo),offset(u,v,r*lo),offset(u,v,r*hi),offset(x,y,l*hi)],color)
    }
    strip(-1,1,c[0])
    strip(-.74,.81,leaf(c,2+light))
    if(r1>1)strip(-.3,.61,leaf(c,3+light))
    if(r1>1.55)strip(.35,.68,leaf(c,4+light))
    if(!trunk)return
    for(let i=0;i<Math.floor(length*r1*.56);i++){
      const t=random(), r=r1+(r2-r1)*t
      const d=(random()*1.69-.87)
      const l=d<-.29?2:d<.22?3:4
      const run=Math.min(1,t+(.6+random()*5)/length)
      const start=offset(x+t*dx,y+t*dy,r*d*2)
      const end=offset(x+run*dx,y+run*dy,r*d*2+Math.sin(d*3+t*4))
      s.line(...start,...end,leaf(c,l+rnd(-2,1)+light))
    }
    // A dark knot surrounded by a single raised ridge, seen from
    // either side as the bole tips away from the cutter.
    if(r1>=3.3 && (this.tree.id+Math.round(a[2]))%3===0){
      const [u,v]=offset(x+dx*.42,y+dy*.42,-r1*.51)
      const [a1,b1]=offset(u,v,r1*.96)
      s.line(u,v,u+dx*.28,v+dy*.28,c[0])
      s.line(u+1,v+1,a1,b1,c[1]);s.line(u+1,v,a1,b1-1,c[4])
      s.dot(u-1,v-1,c[2])
    }
    if(this.tree.id===5 || this.tree.form==='palm'){
      for(let j=2;j<length;j+=this.tree.id===5?9:5){
        const t=j/length, r=(r1+(r2-r1)*t)*2
        const first=offset(x+t*dx,y+t*dy,-r*.92)
        const last=offset(x+t*dx,y+t*dy,this.tree.id===5?random()*r:r*.81)
        s.line(...first,last[0],last[1]-1,c[1])
        s.line(first[0],first[1]-1,last[0],last[1]-2,c[4])
      }
    }
  }

  roots(stump=false){
    const {s,tree}=this
    reseed(773+tree.id)
    if(tree.growth){
      const size=Math.round(tree.growth*22)
      s.ellipse(3,2,size+7,Math.round(size*.41),0x212e24,94)
      for(let j=0;j<size+4;j++){
        const x=rnd(-size,size),y=rnd(0,5)
        s.line(x,y,x+2,y,pick(this.bark.slice(1,4)))
        if(j%2)s.line(x,y,x+1,y-rnd(3,7),pick(ground.slice(2)))
      }
      return
    }
    const width=Math.round(tree.w*1.35)
    s.ellipse(17,2,width+8,Math.round(width*.37),0x1b2c29,55)
    for(let j=0;j<68;j++){
      const a=random()*tau, r=width*(.42+.58*random())
      s.ellipse(Math.cos(a)*r+14,Math.sin(a)*r*.35,rnd(4,17),rnd(2,7),0x172b2c,rnd(36,86))
    }
    // Low roots grip the soil around the foot of the painted trunk.
    // A swollen foot already spreads its own.
    const half=this.foot.half
    s.ellipse(2,2,Math.round(half*2.15+3),Math.round(half*.5+3),0x261e28,112)
    const count=half>6?0:half<1.7?5:7
    for(let i=0;i<count;i++){
      const point=at([0,0,0],.35+i*6.3/count+random()*.3,half*(1.2+.45*random())+.9,0)
      const rise=stump?3.2:2.6+random()*2.6
      this.stick(point,axis(tree,rise),.62,Math.min(2,half*.5+.45),i%2?0:-1)
    }
    for(let i=0;i<46;i++){
      const x=rnd(-31,34), y=rnd(-7,12)
      if(Math.abs(x)<tree.r*2.7 && y<7)continue
      s.ellipse(x,y,5,1,ground[0],108)
      s.line(x,y,x-2,y-rnd(3,8),pick(ground.slice(1,4)))
      s.line(x+1,y,x+rnd(2,4),y-rnd(2,7),pick(ground.slice(3)))
    }
  }

  stem(height){
    const {s,tree,turn,side,core}=this
    const trace=z=>axis(tree,z)
    reseed(58354+tree.id)
    for(let z=this.standing?0:6;z<height;z+=10){
      const end=Math.min(height,z+10)
      const r=h=>radius(tree,h/tree.h)*(1-core)+core*3.47
      const highlight=tree.id===5?1:0
      this.stick(trace(z),trace(end),r(z),r(end),highlight,true)
    }
    if(this.standing)return
    const [x,y]=this.p(trace(6))
    const r=Math.round(2*((1-core)*tree.r+core*3.47))
    const long=Math.round(r*(.4+turn*.60))
    s.ellipse(x,y,r,long,cut[0])
    for(let n=1;n<r;n++){
      const id=n===1?1:n===2?5:n%3===0?3:4
      s.ellipse(x,y,r-n,Math.max(1,long-n),cut[id])
    }
    s.line(x+r-2,y-2,x+2,y,cut[2])
    s.dot(x-side,y,cut[2])
  }

  stump(){
    const {tree,s}=this
    this.roots(true)
    const c=this.bark
    this.stick([0,0,0],axis(tree,6),tree.r,tree.r*.95,0,true)
    const [x,y]=this.p(axis(tree,6))
    const r=Math.round(tree.r*2.15)
    s.ellipse(x,y,r,Math.round(r*.45),c[0])
    s.ellipse(x-1,y-1,r-2,Math.round(r*.4),cut[2])
    s.ellipse(x-1,y-2,r-2,Math.round(r*.37),cut[4])
    s.ellipse(x-1,y-2,Math.round(r*.54),Math.round(r*.208),cut[2])
    s.ellipse(x-1,y-2,Math.round(r*.4),Math.round(r*.136),cut[4])
    s.line(x+3,y-1,x+r-3,y-3,cut[1])
    s.line(x-r*.43,y-r*.3-2,x+r*.35,y-r*.3-2,cut[5])
    for(let i=0;i<15;i++){
      const dx=x+(i%2?1:-1)*rnd(r+1,r+15),dy=y+rnd(2,20)
      s.line(dx,dy,dx+rnd(1,5),dy+rnd(-2,2),pick(c.slice(2)))
      s.dot(dx,dy-1,cut[4])
    }
  }

  draw(){
    const {s,tree,branches,turn,side,trim}=this
    if(this.standing)this.roots()
    else {
      s.ellipse(6+turn*54,turn*6,Math.round(19+turn*45),12,0x24352a,70)
      if(turn>.2 && trim<5){
        s.ellipse(turn*tree.h*1.46,turn*tree.h*.17,Math.round(tree.w*1.27),14,0x24342b,72)
      }
    }
    if(!this.standing){
      const h=tree.h-(tree.h-51.97)*(trim/6)
      this.stem(h)
      // The sawyer exposes the branching skeleton as the outer boughs go.
      if(trim&&trim<5)for(const [i,b] of branches.entries()){
        if(b.z>h||trim>=1+i*7%5||b.type==='crown')continue
        this.stick(b.base,b.mid,b.r??1,.65)
        this.stick(b.mid,b.end,.68,.26)
      }
    }
    paint(this)
    if(trim){
      reseed(37+tree.id)
      for(let j=0;j<trim*7;j++){
        const [x,y]=this.p([rnd(-9,8),rnd(-25,26),rnd(13,tree.h)])
        s.exposed=true
        s.line(x,y,x+rnd(2,7)*side,y+rnd(-2,3),pick(tree.leaf.slice(1,6)))
        s.exposed=false
      }
    }
  }
}
