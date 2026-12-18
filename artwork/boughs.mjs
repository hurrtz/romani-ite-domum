import {palette, random, reseed, rnd, pick} from './pixels.mjs'
import {add, at, axis, mix, radius} from './arboretum.mjs'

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
    const s=this.s,c=this.tree.bark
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
        s.line(x,y,x+2,y,pick(tree.bark.slice(1,4)))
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
    s.ellipse(4,2,Math.round(tree.r*4.2),8,0x261e28,136)
    const spread=tree.r*1.84+3
    for(let i=0;i<9;i++){
      const point=at([0,0,0],i*.69,spread*(.79+.41*random()),0)
      const rise=12+random()*5
      this.stick(point,axis(tree,stump?4.7:rise),.3,tree.r*.63,i%2?0:-1)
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

  tuft(where,width,shape,tone){
    const {s,tree,turn,side}=this
    const c=tree.leaf
    const [x,y]=this.p(where)
    const rx=width*2*(1-(1-shape)*turn*.71)
    const ry=width*2*(shape+(1-shape)*turn*.69)*(1-.18*turn)
    s.exposed=true
    s.ellipse(x,y,Math.round(rx*.88),Math.round(ry*.83),leaf(c,tone-2))
    const clusters=[]
    for(let i=0;i<Math.max(14,Math.round(width*2.7));i++){
      const a=i*2.39996
      const d=Math.sqrt(random())*.96
      const dx=Math.cos(a)*d*side,dy=Math.sin(a)*d
      const z=Math.sqrt(1-d*d)
      const u=x+dx*rx,v=y+dy*ry
      const r=width*(.27+random()*.29)
      const l=tone+z*.84-1.42*dx*side-1.94*dy+random()-.74
      clusters.push([u,v,r,l,z+dy*.14])
    }
    clusters.sort((a,b)=>a[4]-b[4])
    for(const [u,v,r,l] of clusters){
      const h=r*(shape*.39+.43)
      const wide=Math.round(r),tall=Math.ceil(h)
      s.ellipse(u,v,wide,tall,leaf(c,l-2))
      s.ellipse(u-side,v-1,wide-1,tall-1,leaf(c,l-.69))
      s.ellipse(u-r*side*.17,v-h*.32,Math.round(r*.66),Math.round(h*.58),leaf(c,l+.48))
      for(let j=0;j<Math.ceil(r*1.72);j++){
        const a=random()*tau, d=Math.sqrt(random())*1.11
        const dx=d*Math.cos(a)*side,dy=d*Math.sin(a)
        const left=u+r*dx,top=v+h*dy
        const e=l-dy*1.53-dx*side*.9+random()-.25
        const w=side*rnd(1,4)
        const tilt=tree.needle?rnd(-2,3):rnd(-1,1)
        s.line(left-side,top+1,left+w,top+tilt+1,leaf(c,e-1.4))
        s.line(left,top,left+w,top+tilt,leaf(c,e))
        if(j%3===0)s.line(left-side,top-1,left+side,top-1,leaf(c,e+1.6))
        // The growing tip catches light, with paired leaves below.
        // Keep the same seed through every frame of the fall.
        if(j%5===1&&!tree.needle){
          const tip=tilt+(tree.form==='willow'?4:-3)
          s.line(left,top,left-side*3,top+tip,leaf(c,e-1.6))
          s.line(left,top-1,left-side*2,top+tip-1,leaf(c,e+.45))
          s.dot(left-3*side,top+tip-1,leaf(c,e+1.9))
          s.dot(left+w,top+tilt-1,leaf(c,e+1))
        }
        if(!tree.growth && tree.id===16 && j===3){
          for(const [a,b] of [[-2,-1],[0,-2],[2,0],[1,2],[-1,1]])
            s.ellipse(left+a,top+b,1,1,leaf(c,e+2.7))
          s.dot(left,top,0xe39c49)
        }
        if(!tree.growth && tree.id===7 && j===3){
          s.ellipse(left,top,2,2,0x762830)
          s.rect(left-2,top-2,2,2,0xfe6733)
          s.dot(left-1,top+1,0xeb421c)
        }
      }
    }
    s.exposed=false
  }

  curtain(where,width,tone){
    const {s,tree}=this
    s.exposed=true
    for(let j=0;j<13;j++){
      const from=add(where,rnd(-10,10)*width*.068,rnd(-5,8),2)
      const reach=rnd(17,42)*(tree.growth??1)
      const fall=add(from,-1.4,1,-reach)
      const l=tone+rnd(-2,1)
      s.line(...this.p(from),...this.p(fall),leaf(tree.leaf,l-2))
      for(let k=0;k<reach;k++){
        if(random()<.095)continue
        const pt=add(mix(from,fall,k/reach),Math.sin(j+k*.34)*.83,0,0)
        const [u,v]=this.p(pt)
        s.line(u,v,u+(k%2?2:-2),v+3,leaf(tree.leaf,l+k/reach+random()))
        if(k%3===0)s.line(u-1,v,u-2,v+2,leaf(tree.leaf,l+2))
      }
    }
    s.exposed=false
  }

  bough(branch){
    const {tree}=this
    const {base,mid,end,fork,width,r,t,type}=branch
    const shape=tree.form==='flat'?.408:tree.form==='pine'?.47:tree.form==='spire'?.907:.732
    const l=3.12+t*1.88-end[0]/tree.w*1.17+(tree.variant?-.37:0)
    if(type==='bough'){
      this.stick(base,mid,r,r*.79)
      this.stick(mid,end,r*.81,.48)
      this.stick(mid,fork,r*.55,.27)
      this.tuft(fork,width*.74,shape,l+.34)
    }
    if(tree.form==='willow')this.curtain(end,width,l)
    this.tuft(end,width,shape,l)
  }

  frond(branch){
    const {s,tree,side}=this
    const {base,mid,end,angle,length}=branch
    const l=3.64+Math.cos(angle)*-1.46+(end[2]-base[2])*.048
    const along=t=>mix(mix(base,mid,t),mix(mid,end,t),t)
    const c=tree.leaf
    s.exposed=true
    for(let i=0;i<36;i++){
      const t=i/36, point=along(t)
      for(const wing of [1,-1]){
        const spread=(.38+Math.sin(t*3.1))*(2.5+random()*.87)
        const tip=at(at(point,angle+wing*1.51,spread,-spread*1.6),angle,spread*1.78,-1.7)
        const [x,y]=this.p(tip),[u,v]=this.p(point)
        s.poly([[x,y],[u-1,v],[u+2,v+1]],leaf(c,l+random()*1.47),leaf(c,l-1))
        s.line(u-side,v-1,x,y,leaf(c,l+random()*1.52))
      }
      s.line(...this.p(point),...this.p(along(t+.028)),leaf(c,l+2))
    }
    s.exposed=false
    if(!tree.growth&&angle<4){
      const [x,y]=this.p(add(base,-2,2,-2))
      for(let i=0;i<11;i++){
        const u=x+rnd(-5,6),v=y+i
        s.ellipse(u,v,2,3,0x85352a)
        s.dot(u-side,v-1,0xffaf39)
      }
    }
  }

  spray(branch){
    const {s,tree,side}=this
    const {base,mid,end,angle,length,t}=branch
    const l=2.84+t*1.89-Math.cos(angle)*1.14+random()*.83
    const along=n=>mix(mix(base,mid,n),mix(mid,end,n),n)
    const c=tree.leaf
    this.stick(base,mid,1.3,.77,-.5)
    this.stick(mid,end,.75,.19)
    s.exposed=true
    for(let i=0;i<17;i++){
      const n=i/17
      const center=along(n)
      const reach=(.71+length*.31)*(1-.68*n)
      const down=tree.form==='spruce'?1.06:tree.form==='larch'?.38:.66
      for(const wing of [-1,0,1]){
        const spread=reach*(.71+.43*random())
        const shoot=at(center,angle+wing*1.02,spread,-down*spread)
        const [u,v]=this.p(center),[x,y]=this.p(shoot)
        const h=l+1.01*n+(wing-.4)*.43
        s.poly([[x,y],[u-3,v-3],[u+2,v-2]],leaf(c,h-1.6),leaf(c,h-2.5))
        for(let j=0;j<4;j++){
          const a=j*.23
          const p=mix(center,shoot,a)
          const b=at(p,angle+wing*.97,1.7,-rnd(1,3))
          const [sx,sy]=this.p(p),[ex,ey]=this.p(b)
          s.line(sx-side,sy-2,ex,ey,leaf(c,h+random()*1.14-j*.38))
          s.line(sx-side,sy-2,ex-side,ey-2,leaf(c,h+random()*1.54+.57-j*.36))
        }
      }
    }
    if(!tree.growth&&branch.seed%7===0&&tree.form!=='larch'){
      const [x,y]=this.p(along(.78))
      s.ellipse(x,y+3,2,4,0x38281b)
      s.line(x-1,y,x,y+5,0xa56836)
      s.dot(x-1,y+1,0xe9a651);s.dot(x+1,y+3,0xba7946)
    }
    s.exposed=false
  }

  limb(b){
    reseed(b.seed)
    if(b.type==='spray')this.spray(b)
    else if(b.type==='frond')this.frond(b)
    else this.bough(b)
  }

  stump(){
    const {tree,s}=this
    this.roots(true)
    const c=tree.bark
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
    let h=tree.h
    if(trim)h=tree.h-(tree.h-51.97)*(trim/6)
    // Remove branch groups progressively along the stem. Shorten the
    // unusable tip in the final cuts. The remaining log has a single grip.
    const order=branches.filter((b,i)=>!trim || (trim<5 && b.z<=h+3 && 1+(i*7%5)>trim))
    order.sort((a,b)=>a.end[1]-b.end[1])
    for(const b of order)if(b.end[1]<0)this.limb(b)
    this.stem(h)
    for(const b of order)if(b.end[1]>=0)this.limb(b)
    if(tree.needle && tree.form!=='pine' && trim===0){
      reseed(178+tree.id)
      this.tuft(axis(tree,h-1),3.12,1.42,5.72)
    }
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
