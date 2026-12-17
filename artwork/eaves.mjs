import {tint,rnd,pick} from './pixels.mjs'

// Paint the shadow into the pixels below a projecting cornice. Preserve
// transparency (and the underlying geometry) in the openings behind it.
function shade(s,x,y,t){
  x=Math.round(x*2)*s.flip+s.pivot[0];y=Math.round(y*2)+s.pivot[1]
  if(x<0||y<0||x>=s.w||y>=s.h)return
  const p=(s.y+y)*s.stride+(s.x+x)*4+1
  if(s.data[p+3]<238)return
  s.data[p]=Math.round(s.data[p]*(1-t*.58))
  s.data[p+1]=Math.round(s.data[p+1]*(1-t*.59))
  s.data[p+2]=Math.round(s.data[p+2]*(1-t*.36))
}

export function eaves({s,at,beam,len,height,bright,side,heritage}) {
  const jade=heritage===3, sahel=heritage===1
  const shadeHeight=sahel?5:jade?12:9
  const wood=jade?0x853330:sahel?0x7d3731:0x753935
  for(let i=.5-len;i<len;i+=.5){
    const depth=shadeHeight-(bright?1:0)-Math.round(jade?6*(i/len)**4:0)
    const drop=Math.round((side?1:.6)*depth)
    const [x,y]=at(i,height)
    for(let n=0;n<drop;n+=.5) {
      const t=n>=drop-1?.34:n<drop-3?.68:.53
      shade(s,x,y+n,t)
    }
    const [ax,ay]=at(i,1)
    for(let j=0;j<3;j+=.5)shade(s,ax,ay-j,.22-.04*j)
  }
  if(!side||sahel)return
  for(let i=-len+3;i<len;i+=6) {
    const stop=height-(jade?9:7)+Math.round(jade?5*(i/len)**4:0)
    beam(i-1,stop+3,i-1,stop,0x382937)
    beam(i,stop+3,i,stop-1,0x382937)
    beam(i+1,stop+3,i+1,stop,wood)
    beam(i-1,stop+1,i+1,stop+1,bright?0xffce84:0xc78750)
  }
}

export function ground(s,at,a,b,height){
  // The afternoon silhouette falls to screen right even for reflected sites.
  // Composite structures share one ground shadow.
  const key=s.y*s.width+s.x
  if(s.foundation===key)return
  s.foundation=key
  const contour=[[-a,-b],[a,-b],[a,b],[-a,b]].map(([i,j])=>at(i,j,0))
  const v=Math.floor(height*.16)
  const tip=(p,x,y)=>[Math.max(-73,Math.min(73,p[0]+s.flip*x)),p[1]+y]
  for(const [x,y,opacity] of [[15+v,1,69],[11+v,0,84],[5,1,106]]){
    const c=contour.map(p=>tip(p,x,y))
    const [near,far]=s.flip===1?[1,3]:[3,1]
    s.poly([contour[0],c[0],c[near],c[2],contour[2],contour[far]],0x26263b,0x26263b,opacity)
  }
  // Broken stone and the trampled edge of the plinth.
  const earth=[0x664a37,0x795437,0x946b41,0xa27d47,0xbf9958]
  for(let side of [0,1]){
    const len=side?b:a
    for(let x=-len;x<len-2;){
      const w=rnd(2,5)
      const [u,v]=side?at(a,x,0):at(x,b,0)
      const d=side?-1:1
      s.line(u,v+3,u+w*d,v+3+w/2,0x473238,158)
      s.line(u,v+2,u+w*d,v+2+w/2,pick(earth),203)
      s.line(u,v+1,u+w*d,v+1+w/2,0x4c3431,223)
      x+=w+1
    }
  }
}

export function agedRoof(color,i,j,id){
  const u=Math.floor((j+62)/4),v=Math.floor(i/4)
  const chip=((u+v*5+id*3)*137+u*v*11)%23
  const patina=Math.sin((u+id)*.81+v*.45)*9+Math.cos(u*.78-v*.9)*6
  return tint(color,patina+(chip===1?10:chip<4?-13:0))
}
