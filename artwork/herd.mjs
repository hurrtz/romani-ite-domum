import {readFileSync} from 'node:fs'
import {rgba} from './source.mjs'

// The animals of fauna/, cut from the pictures PixelLab delivered and set
// on their feet. Nothing is resized: one pixel of a source is one pixel of
// a sheet, two to a world unit, as with the people.
const book=JSON.parse(readFileSync(new URL('fauna/manifest.json',import.meta.url)))
const {round,floor,min,max,abs}=Math
const channels=c=>[c>>16,(c>>8)&255,c&255]
export const light=c=>{const [r,g,b]=channels(c);return r*.3+g*.59+b*.11}

// A picture holds a colour per pixel, or -1 where nothing is.
class Picture {
  constructor(w,h,data=new Int32Array(w*h).fill(-1)){this.w=w;this.h=h;this.data=data}
  at(x,y){return x<0||y<0||x>=this.w||y>=this.h?-1:this.data[y*this.w+x]}
  map(change){
    return new Picture(this.w,this.h,this.data.map((c,i)=>c<0?c:change(c,i%this.w,floor(i/this.w))))
  }
  bounds(top=0){
    let x0=this.w,y0=this.h,x1=-1,y1=-1
    for(let y=top;y<this.h;y++)for(let x=0;x<this.w;x++)if(this.data[y*this.w+x]>=0){
      x0=min(x0,x);x1=max(x1,x);y0=min(y0,y);y1=max(y1,y)
    }
    return {x0,y0,x1,y1}
  }
}

// Blades of grass at a muzzle would stand in the snow as well.
const grass=c=>{const [r,g,b]=channels(c);return g>r*1.08+3&&g>b*1.15+3}
// Of a trough the animal was drawn with, only its thin dark rim is left.
const rim=p=>p.map((c,x,y)=>{
  const bare=u=>{
    if(p.at(u,y)<0||light(p.at(u,y))>=16)return false
    let n=1
    for(const d of [-1,1])for(let v=y+d;p.at(u,v)>=0&&n<3;v+=d)n++
    return n<3
  }
  if(!bare(x))return c
  let a=x,b=x
  while(bare(a-1))a--
  while(bare(b+1))b++
  return b-a>=2?-1:c
})
// Whatever does not hang together with the animal is not part of it. Of a
// thing seen on both sides of an animal, every piece of some size counts.
function whole(p,least=0){
  const mark=new Int32Array(p.data.length),sizes=[0]
  for(let start=0;start<mark.length;start++){
    if(p.data[start]<0||mark[start])continue
    const id=sizes.length,stack=[start]
    let n=0
    mark[start]=id
    while(stack.length){
      const i=stack.pop(),x=i%p.w,y=floor(i/p.w)
      n++
      for(let v=y-1;v<=y+1;v++)for(let u=x-1;u<=x+1;u++){
        const j=v*p.w+u
        if(p.at(u,v)>=0&&!mark[j]){mark[j]=id;stack.push(j)}
      }
    }
    sizes.push(n)
  }
  const body=sizes.indexOf(max(...sizes))
  return p.map((c,x,y)=>{
    const id=mark[y*p.w+x]
    return id===body||least&&sizes[id]>=least?c:-1
  })
}

// A stroking hand came with the picture. It lies right of and below these
// corners; the people of the game bring their own.
const hands={
  'donkey-greet-south-east':[,,[[88,49],[81,53]],[[88,46],[80,54]],[[88,46],[80,54]],[[88,46],[80,54]],[[87,47],[81,53]]],
  'donkey-greet-north-east':Array(9).fill([[90,42],[78,47]])
}

export function clip(name){
  const {width:w,height:h,frames}=book.clips[name]
  const bytes=rgba('fauna/'+name+'.png',w*frames,h)
  return Array.from({length:frames},(_,f)=>{
    let p=new Picture(w,h)
    for(let y=0;y<h;y++)for(let x=0;x<w;x++){
      const i=4*(y*w*frames+f*w+x)
      if(bytes[i+3]>127)p.data[y*w+x]=bytes.readUIntBE(i,3)
    }
    p=p.map(c=>grass(c)?-1:c)
    for(const [u,v] of hands[name]?.[f]??[])p=p.map((c,x,y)=>x>=u&&y>=v?-1:c)
    if(/^cow.*feed$/.test(name))p=rim(p)
    return whole(p)
  })
}

// Where an animal stands: midway between the outer hooves of the first
// picture. Seen across, it stands on the near pair. In the other views the
// hooves lie on a longer patch of ground, and it stands in the middle.
export function footing(p,depth=0,reach=9){
  const low=p.bounds().y1
  const {x0,x1}=p.bounds(low-reach)
  return [round((x0+x1)/2),low+1-depth]
}

// One round of a gait: from a picture of the clip to the one that repeats
// it, spread over the frames of a row. Where the body wandered over the
// round, the last two numbers say how far, and it is led back.
export function gait(pictures,[from,to,east=0,south=0],count){
  const n=to-from
  return Array.from({length:count},(_,i)=>{
    const k=floor(i*n/count+.5)%n
    return {picture:pictures[from+k],x:-round(east*(k/n-.5)),y:-round(south*k/n)}
  })
}

// Put a picture on a sheet with its feet on the pivot, or at x, y from it.
// The sheet turns it round itself (s.flip).
export function stamp(s,p,[u,v],x=0,y=0,change=null){
  for(let j=0;j<p.h;j++)for(let i=0;i<p.w;i++){
    const c=p.data[j*p.w+i]
    if(c<0)continue
    const tone=change?change(c,i,j):c
    if(tone>=0)s.dot(i-u+x,j-v+y,tone)
  }
}

// The sun throws the shadow (shade.gd). Right under the animal the ground
// stays a little darker, in shade and in rain too.
export function contact(s,x,y,w,h){
  for(const [k,a] of [[1,26],[.8,38],[.55,50]]){
    const deep=round(h*k)
    for(let v=-deep;v<=deep;v++){
      const wide=round(w*k*Math.sqrt(1-(v/(deep+.6))**2))
      s.line(x-wide,y+v,x+wide,y+v,0x1d2b26,a)
    }
  }
}

// Another coat: the tones of one keep their order in the other.
export function dye(tones,[dark,bright],fits){
  return c=>{
    if(!fits(channels(c)))return c
    const t=max(0,min(1,(light(c)-dark)/(bright-dark)))*(tones.length-1)
    const k=min(tones.length-2,floor(t)),f=t-k
    const a=channels(tones[k]),b=channels(tones[k+1])
    return a.reduce((sum,n,i)=>sum+(round(n+(b[i]-n)*f)<<(16-8*i)),0)
  }
}

// What a second picture has and the first has not, as a layer of its own.
export function added(plain,dressed,box=[0,0,plain.w,plain.h]){
  return whole(dressed.map((c,x,y)=>{
    if(x<box[0]||y<box[1]||x>=box[2]||y>=box[3])return -1
    const was=plain.at(x,y)
    if(was<0)return c
    const a=channels(c),b=channels(was)
    return abs(a[0]-b[0])+abs(a[1]-b[1])+abs(a[2]-b[2])>42?c:-1
  }),40)
}
export {Picture}
