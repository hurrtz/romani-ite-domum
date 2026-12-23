import {tint} from './pixels.mjs'

// The far side of a Roman building has no door. A brick parapet closes the
// lower part of the opening, a wooden lattice the upper part, and a masonry
// bench with a few jars stands before it (2026-12-23). No flower boxes.
const ink=0x2f2028,wood=0x7a4f3c,brick=0xb0573a,mortar=0x8a4531,stone=0xdcc59a,edge=0xf0dfb8,side=0xb5946c

export function lattice(s,at,w,h,n,window){
  const sill=Math.floor(h*.5)
  const bar=(x,y,u,z,c)=>s.stroke(...at(x,y),...at(u,z),c)
  for(let i=-Math.floor(w);i<=w;i+=.5){
    bar(i,1,i,h,ink)
    if(Math.abs(i)>w-1)continue
    for(let z=1.5;z<sill;z+=.5){
      const row=Math.floor(z/1.5),joint=z%1.5===0||(Math.round(i*2)+row*3)%7===0
      s.speck(...at(i,z),joint?mortar:tint(brick,((row*31+Math.floor(i/3.5)*17)%5)*7-14))
    }
    s.illuminated(()=>{
      for(let z=sill+2;z<h-1.5;z+=.5){
        const k=Math.round(i*2),m=Math.round(z*2)
        if((k+m)%6!==0&&(k-m+600)%6!==0)s.speck(...at(i,z),0xecac61)
      }
    })
    for(let z=sill+2;z<h-1.5;z+=.5){
      const k=Math.round(i*2),m=Math.round(z*2)
      if((k+m)%6===0||(k-m+600)%6===0)s.speck(...at(i,z),wood)
    }
  }
  for(const [z,c] of [[sill,ink],[sill+.5,stone],[sill+1,edge],[sill+1.5,ink],[h-1.5,ink],[h-1,wood],[h-.5,wood]])bar(-w-1,z,w+1,z,c)
  window(...at(0,h*.75))
}

export function bench(s,door,w,slope){
  const at=(u,z,d=0)=>door(u+d,z-d*(.5+slope))
  const line=(u,z,v,y,c,d=0)=>s.stroke(...at(u,z,d),...at(v,y,d),c)
  const rim=w+1,ledge=4,depth=4
  s.poly([at(-rim,-1,0),at(-rim,ledge,0),at(-rim,ledge,depth),at(-rim,-1,depth)],edge,ink)
  for(let u=-rim;u<=rim;u+=.5)line(u,-1,u,ledge,u===-rim||u===rim?ink:side,depth)
  for(const z of [-1,1.5])line(-rim,z,rim,z,z<0?ink:0x94745a,depth)
  for(let u=-rim+3;u<rim;u+=5)line(u,1.5,u,ledge,0x94745a,depth)
  s.poly([at(-rim,ledge,0),at(rim,ledge,0),at(rim,ledge,depth),at(-rim,ledge,depth)],stone,ink)
  line(-rim+.5,ledge-.5,rim-.5,ledge-.5,edge,depth)
  // Two jars and a lidded pot in fired clay.
  const jar=(u,tall,wide,clay)=>{
    const [a,b]=at(u,ledge,2)
    for(let y=0;y<=tall;y+=.5){
      const t=y/tall,r=Math.round(wide*(t<.62?.45+.55*Math.sin(t/.62*1.57):t<.85?1-(t-.62)*2.7:.5)*2)/2
      for(let x=-r;x<=r;x+=.5)s.speck(a+x,b-y,Math.abs(x)===r||y===0||y===tall?ink:tint(clay,x<-r*.3?26:x>r*.4?-30:0))
    }
  }
  jar(-w*.55,9,2.5,0xc0663a);jar(-w*.55+6,8,2.5,0xb35a34);jar(w*.6,5,2.5,0xcb7a48)
}
