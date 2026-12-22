import {palette} from '../pixels.mjs'

// Bring the lit and shaded bands one eighth closer to the middle tone.
// Keep the original seams, outlines and decorative colours distinct.
export function flatPalette(colours){
  const dye=palette(colours)
  for(const band of [2,4]){
    let colour=0
    for(const shift of [16,8,0]){
      const channel=dye[band]>>shift&255,mid=dye[3]>>shift&255
      colour|=Math.round(channel+(mid-channel)/8)<<shift
    }
    dye[band]=colour
  }
  return dye
}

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

const W=112,H=120,origin=96*W+56
const light=(x,y,z)=>-.55*x-.72*y+.43*z
// Broad areas of flat local colour, with one shadow and a narrow light.
const tone=v=>v<-.05?2:v<.79?3:4
const across=[-W,-1,1,W]
// Each map pixel can span two source pixels at the default zoom.
const faceEdge=[...across,-W-1,-W+1,W-1,W+1,-2,2,2*W,-2*W]
const outer=[-W-1,-W+1,W-1,W+1,-2,2,2*W]
const leg=part=>part===6||part===7
// Map costume groups to the surfaces that need a separate edge.
// Skip the head (-1). Cloth (0), legs (1,2) and arms (3,4) can overlap.
// Each sleeve and its forearm share one surface across the elbow.
const surface=[0,0,0,0,-1,-1,1,2,3,4,3,4,0,0]

export class Ink {
  constructor(){
    this.z=new Float32Array(W*H).fill(-Infinity)
    this.colour=new Uint32Array(W*H)
    this.part=new Uint8Array(W*H)
    this.shadow=new Uint32Array(W*H)
    this.group=1
  }
  dab(x,y,z,dye,v){
    const k=origin+y*W+x
    if(this.crown?.[k])return
    if(z<this.z[k])return
    this.z[k]=z
    this.part[k]=this.group
    this.colour[k]=typeof dye==='number'?dye:dye[tone(this.far?.includes(this.group)?v-.65:v)]
    this.shadow[k]=typeof dye==='number'?dye:dye[0]
  }
  // Protect the head and its two-pixel outline before adding walking
  // arms. A hidden sleeve must not cast a moving shadow on the collar.
  fixHead(){
    const crown=this.crown=new Uint8Array(this.part.length)
    for(let i=0;i<crown.length;i++)if(surface[this.part[i]]===-1){
      crown[i]=1
      for(const d of faceEdge)crown[i+d]=1
    }
  }
  // Caps and short strokes between two 3D points. Intersect the viewing
  // ray with the swept sphere, so foreshortened limbs retain their width.
  cord(a,b,r,dye,tip=r){
    // Sweep a linearly changing radius. Project the tapered shape in
    // one pass, so a calf or wrist has one continuous band of light.
    const [dx,dy,dz]=sub(b,a),dr=tip-r,span=dx*dx+dy*dy-dr*dr,len=span+dz*dz
    if(span<=0){
      this.ball(a,r,r,r,dye)
      this.ball(b,tip,tip,tip,dye)
      return
    }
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
      this.dab(x,y,a[2]+dz*p+nz,dye,light(nx,ny,nz)/size)
    }
  }
  ball([cx,cy,cz],rx,ry,rz,dye){
    for(let y=Math.ceil(cy-ry);y<=cy+ry;y++)for(let x=Math.ceil(cx-rx);x<=cx+rx;x++){
      const nx=(x-cx)/rx,ny=(y-cy)/ry,h=1-nx*nx-ny*ny
      if(h>=0)this.dab(x,y,cz+rz*Math.sqrt(h),dye,light(nx,ny,Math.sqrt(h)))
    }
  }
  triangle(a,b,c,dye){
    const u=sub(b,a),v=sub(c,a),det=u[0]*v[1]-u[1]*v[0]
    if(Math.abs(det)<.00001)return
    const x0=Math.ceil(Math.min(a[0],b[0],c[0])),x1=Math.max(a[0],b[0],c[0])
    const y0=Math.ceil(Math.min(a[1],b[1],c[1])),y1=Math.max(a[1],b[1],c[1])
    for(let y=y0;y<=y1;y++)for(let x=x0;x<=x1;x++){
      const s=((x-a[0])*v[1]-(y-a[1])*v[0])/det,t=((y-a[1])*u[0]-(x-a[0])*u[1])/det
      if(s<-.00001||t<-.00001||s+t>1.00001)continue
      this.dab(x,y,a[2]+u[2]*s+v[2]*t,dye,a[3]+(b[3]-a[3])*s+(c[3]-a[3])*t)
    }
  }
  // Each cross section can follow a different part of the rig. The folds
  // are indexed around the cloth, so they turn with the wearer.
  fabric(rows,pleats=0){
    const n=32
    let prev
    for(const [at,y,rx,rz,dye,fold=0] of rows){
      const ring=[]
      for(let i=0;i<n;i++){
        const a=i*Math.PI*2/n,s=Math.sin(a),c=Math.cos(a)
        const f=pleats?fold*Math.cos(pleats*a):0
        const p=at(s*(rx+f),y,c*(rz+f))
        const normal=unit(sub(at(s,y+.04,c),at(0,y,0)))
        ring.push([...p,light(...normal)+f*.48])
      }
      if(prev)for(let i=0;i<n;i++){
        const j=(i+1)%n,colour=typeof dye==='function'?dye(i):dye
        this.triangle(prev[i],prev[j],ring[i],colour)
        this.triangle(ring[i],ring[j],prev[j],colour)
      }
      prev=ring
    }
  }
  // Place overlap lines on the surface behind the edge so the nearer
  // fingers, sleeves and boots retain their full colour width.
  stamp(sheet,layer,dy=0){
    const {z,part,colour,shadow}=this
    const flip=sheet.flip
    sheet.flip=1
    let pixels=0
    for(let y=-94;y<22;y++)for(let x=-54;x<54;x++){
      const i=origin+y*W+x
      let k=i,c=colour[k]
      if(!part[i]&&this.crown?.[i]){
        k=i+faceEdge.find(d=>surface[part[i+d]]===-1)
        c=0x000000
      }else if(!part[i]){
        // A touching sleeve owns its edge before a more distant cheek.
        for(const d of across)if(z[i+d]>z[k])k=i+d
        if(k===i){
          for(const d of outer)if(z[i+d]>z[k])k=i+d
          // Put the second row of ink inside the sole to preserve foot contact.
          if(!leg(part[i-2*W])&&z[i-2*W]>z[k])k=i-2*W
          if(k===i)continue
        }
        c=0x000000
      }else if(leg(part[i])&&!part[i+W]){
        c=0x000000
      }else{
        const back=surface[part[i]]
        for(const d of across){
          const j=i+d,front=surface[part[j]]
          if(part[j]===part[i]||z[j]<=z[i]+1.5)continue
          if(back>=0&&front>=0&&back!==front){
            if(z[j]>z[k])k=j
          }else if(z[j]>z[i]+2.7)c=shadow[i]
        }
        // Keep the edge with the limb, even at the hem where the cloth
        // is in front. Only a hand in front takes ink onto the cargo.
        if(k!==i){
          c=0x000000
          if(surface[part[k]]===0)k=i
        }else if(back===0)for(const d of across){
          const j=i+d*2
          if(part[i+d]===part[i]&&surface[part[j]]>=3&&z[j]>z[i+d]+1.5){
            c=(colour[i]>>1)&0x7f7f7f
            break
          }
        }
      }
      if(layer&&!layer.includes(part[k]))continue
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
