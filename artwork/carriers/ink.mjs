// Orthographic pixel renderer. Work at the sprite's final integer grid. Depth,
// garment boundaries and the near wrist all come from the same visible surface.
export const add=(a,b)=>[a[0]+b[0],a[1]+b[1],a[2]+b[2]]
export const sub=(a,b)=>[a[0]-b[0],a[1]-b[1],a[2]-b[2]]
export const mul=(a,t)=>[a[0]*t,a[1]*t,a[2]*t]
export const mix=(a,b,t)=>add(a,mul(sub(b,a),t))
export const unit=a=>mul(a,1/(Math.hypot(...a)||1))
export function local(origin,axes){
  const [u,v,w]=axes.map(unit)
  return (x,y,z)=>add(origin,add(mul(u,x),add(mul(v,y),mul(w,z))))
}

// The drawing area: room for a raised sword and a lunge around the foot point.
export const W=176
const H=148,origin=120*W+88,TURN=16/Math.PI
// The sun stands on the left, a little behind the viewer.
export const light=(x,y,z)=>-.42*x-.3*y+.86*z
// A place on the ramp of a dye: most of a surface is the dye itself.
const tone=v=>v<-.27?1:v<.07?2:v<.38?3:v<1.05?4:5
const across=[-W,-1,1,W]
// What a part of the drawing belongs to: cloth (0), legs (1,2), arms (3,4),
// the head (5) or a tool (6). A sleeve and its forearm are one surface across
// the elbow.
const surface=[0,0,0,0,5,5,1,2,3,4,3,4,0,6]
const limb=s=>s>0&&s<5

export class Ink {
  constructor(){
    this.z=new Float32Array(W*H).fill(-Infinity)
    this.lit=new Float32Array(W*H)
    this.dyes=[]
    this.dye=new Uint16Array(W*H)
    this.part=new Uint8Array(W*H)
    this.layer=new Uint8Array(W*H)
    this.group=1
    this.piece=1
    this.dip=0
    // How much rounder than cloth something is lit: bare arms and legs.
    this.relief=0
    // Cloth of somebody who lies on the ground comes to rest on it.
    this.lying=false
    // What lies half in the ground ends at its surface. An outline is black on people.
    this.buried=false
    this.edge=0
  }
  // Start another garment. Its edge is drawn on whatever lies under it.
  take(group=this.group){
    this.group=group
    this.piece++
  }
  // The place of a point of cloth: no lower than the ground.
  rest(q){
    const deep=this.lying?.4+.866*q[1]-.5*q[2]:0
    return deep>0?[q[0],q[1]-.866*deep,q[2]+.5*deep]:q
  }
  dab(x,y,z,dye,v){
    const k=origin+y*W+x
    if(this.crown?.[k]||this.buried&&.5*z<.866*y)return
    if(z<this.z[k])return
    this.z[k]=z
    this.part[k]=this.group
    this.layer[k]=this.piece
    let n=this.dyes.lastIndexOf(dye)
    if(n<0)n=this.dyes.push(dye)-1
    this.dye[k]=n
    this.lit[k]=this.far?.includes(this.group)?v-.3:v
  }
  // A brow, an eye or a mouth: a colour of its own on the face, wherever
  // nothing covers the skin. It never moves in relation to the head.
  mark(x,y,colour){
    const k=origin+Math.round(y)*W+Math.round(x)
    if(this.part[k]!==4)return
    let n=this.dyes.lastIndexOf(colour)
    if(n<0)n=this.dyes.push(colour)-1
    this.dye[k]=n
  }
  // Protect the head and its outline before adding walking arms. A hidden
  // sleeve must not cast a moving shadow on the collar.
  fixHead(){
    const crown=this.crown=new Uint8Array(this.part.length)
    for(let i=0;i<crown.length;i++)if(surface[this.part[i]]===5){
      crown[i]=1
      for(const d of across)crown[i+d]=1
    }
  }
  // Caps and short strokes between two 3D points. Intersect the viewing
  // ray with the swept sphere, so foreshortened limbs retain their width.
  // A weave sees u around the limb and v along it.
  cord(a,b,r,dye,tip=r){
    // Sweep a linearly changing radius. Project the tapered shape in
    // one pass, so a calf or wrist has one continuous band of light.
    const [dx,dy,dz]=sub(b,a),dr=tip-r,span=dx*dx+dy*dy-dr*dr,len=span+dz*dz
    if(span<=0){
      this.ball(a,r,r,r,dye)
      this.ball(b,tip,tip,tip,dye)
      return
    }
    const weave=typeof dye==='function',long=Math.sqrt(len),flat=Math.hypot(dx,dy)||1
    const l=Math.ceil(Math.min(a[0]-r,b[0]-tip)),right=Math.floor(Math.max(a[0]+r,b[0]+tip))
    const t=Math.ceil(Math.min(a[1]-r,b[1]-tip)),end=Math.floor(Math.max(a[1]+r,b[1]+tip))
    for(let y=t;y<=end;y++)for(let x=l;x<=right;x++){
      const u=x-a[0],v=y-a[1],f=(u*dx+v*dy+r*dr)/span
      const d=(r+dr*f)**2-(u-dx*f)**2-(v-dy*f)**2
      if(d<0)continue
      const p=Math.max(0,Math.min(1,f+dz*Math.sqrt(d/(span*len))))
      const nx=u-p*dx,ny=v-p*dy,size=r+dr*p,h=size*size-nx*nx-ny*ny
      if(h<0)continue
      const nz=Math.sqrt(h)
      this.dip=0
      const c=weave?dye((nx*dy-ny*dx)/flat,p*long):dye
      this.dab(x,y,a[2]+dz*p+nz,c,(light(nx,ny,nz)+this.relief*light(nx,ny,0))/size+this.dip)
    }
  }
  ball([cx,cy,cz],rx,ry,rz,dye){
    const weave=typeof dye==='function',broad=rx>2.6
    for(let y=Math.ceil(cy-ry);y<=cy+ry;y++)for(let x=Math.ceil(cx-rx);x<=cx+rx;x++){
      const nx=(x-cx)/rx,ny=(y-cy)/ry,h=1-nx*nx-ny*ny
      // No single pixel sticks out at the top of a head or a cap.
      if(h<0||broad&&rx*Math.sqrt(1-ny*ny)<1.5)continue
      const nz=Math.sqrt(h)
      this.dip=0
      const c=weave?dye(Math.atan2(nx,nz)*TURN,ny*ry):dye
      this.dab(x,y,cz+rz*nz,c,light(nx,ny,nz)+this.dip)
    }
  }
  triangle(a,b,c,dye){
    const u=sub(b,a),v=sub(c,a),det=u[0]*v[1]-u[1]*v[0]
    if(Math.abs(det)<.00001)return
    const weave=typeof dye==='function'
    const x0=Math.ceil(Math.min(a[0],b[0],c[0])),x1=Math.max(a[0],b[0],c[0])
    const y0=Math.ceil(Math.min(a[1],b[1],c[1])),y1=Math.max(a[1],b[1],c[1])
    for(let y=y0;y<=y1;y++)for(let x=x0;x<=x1;x++){
      const s=((x-a[0])*v[1]-(y-a[1])*v[0])/det,t=((y-a[1])*u[0]-(x-a[0])*u[1])/det
      if(s<-.00001||t<-.00001||s+t>1.00001)continue
      const at=i=>a[i]+(b[i]-a[i])*s+(c[i]-a[i])*t
      this.dip=0
      const colour=weave?dye(at(4),at(5)):dye
      this.dab(x,y,a[2]+u[2]*s+v[2]*t,colour,at(3)+this.dip)
    }
  }
  // Each cross section can follow a different part of the rig: the place, the
  // height, the two radii, the dye down to there and the depth of the folds.
  // The folds are indexed around the cloth, so they turn with the wearer.
  fabric(rows,pleats=0,from=0){
    const n=32
    let prev,middle,down=from
    for(const [at,y,rx,rz,dye,fold=0] of rows){
      const ring=[],here=at(0,y,0)
      if(middle)down+=Math.hypot(...sub(here,middle))
      middle=here
      for(let i=0;i<=n;i++){
        const a=i*Math.PI*2/n,s=Math.sin(a),c=Math.cos(a)
        const f=pleats?fold*Math.cos(pleats*a):0
        const p=at(s*(rx+f),y,c*(rz+f))
        const normal=unit(sub(at(s,y+.04,c),at(0,y,0)))
        ring.push([...this.rest(p),light(...normal)+f*.3,i,down])
      }
      if(prev)for(let i=0;i<n;i++){
        this.triangle(prev[i],prev[i+1],ring[i],dye)
        this.triangle(ring[i],ring[i+1],prev[i+1],dye)
      }
      prev=ring
    }
  }
  // The colour of a covered pixel: its dye in the light, the shade of what
  // hangs over it, and one line of ink where a nearer thing begins.
  // → [colour, the pixel that owns it]
  colour(i){
    const {z,part,layer,lit}=this,dye=this.dyes[this.dye[i]],back=surface[part[i]]
    let line=-1,under=0,rim=0
    for(const d of across){
      const j=i+d
      if(!part[j]){if(d>0)rim=1;continue}
      if(layer[j]===layer[i]||z[j]<=z[i]+.35)continue
      const front=surface[part[j]]
      if(front!==back){
        if(line<0||z[j]>z[line])line=j
      }else if(back!==5||z[j]>z[i]+.9)under=Math.max(under,d<0?.75:.4)
    }
    if(line>=0){
      // The line stays with a limb, even at the hem where the cloth is in
      // front. Only a hand in front takes it along onto the cargo.
      const owner=limb(surface[part[line]])?line:i
      const near=this.dyes[this.dye[owner]]
      return [typeof near==='number'?0x120808:near[0],owner]
    }
    if(typeof dye==='number')return [dye,i]
    // Whatever hangs over from the upper left keeps the sun off.
    if(back<5||part[i]===4)for(const [d,by] of [[-W-1,.34],[-2,.34],[-2*W,.3],[-2*W-1,.24]]){
      const j=i+d
      if(part[j]&&layer[j]!==layer[i]&&z[j]>z[i]+1.4){under=Math.max(under,by);break}
    }
    return [dye[tone(lit[i]-under-(rim?.3:0))],i]
  }
  // Place overlap lines on the surface behind the edge so the nearer
  // fingers, sleeves and boots retain their full colour width.
  stamp(sheet,parts,dy=0){
    const {z,part}=this
    const flip=sheet.flip
    sheet.flip=1
    let pixels=0
    for(let y=-118;y<26;y++)for(let x=-86;x<86;x++){
      const i=origin+y*W+x
      let k=i,c=this.edge
      if(!part[i]){
        // One line of black around the figure. A touching sleeve owns its
        // edge before a more distant cheek; the head keeps its own.
        const head=this.crown?.[i]
        for(const d of across)if(part[i+d]&&(!head||surface[part[i+d]]===5)&&(k===i||z[i+d]>z[k]))k=i+d
        if(k===i)continue
      }else [c,k]=this.colour(i)
      if(parts&&!parts.includes(part[k]))continue
      const sx=x+sheet.pivot[0],sy=y+dy+sheet.pivot[1]
      if(sx<=0||sx>=sheet.w-1||sy<=0||sy>=sheet.h-1)throw Error('Figure outside cell at '+[x,y])
      sheet.dot(x,y+dy,c)
      pixels++
    }
    sheet.flip=flip
    if(!pixels)throw Error('Empty carrier layer')
    return pixels
  }
}
