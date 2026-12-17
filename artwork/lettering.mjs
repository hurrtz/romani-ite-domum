import { Sheet, palette, tint } from './pixels.mjs'

// A tapered Roman hand for an engraved sign. Encoded at a thirty-pixel
// cap height so its highlights and the finer serifs survive at 2×.
const letters={
  A:[26,[[0,30],[0,29],[3,28],[12,3],[14,0],[16,5],[25,28],[27,29],[26,30],[15,30],[15,29],[18,28],[12,10],[6,28],[9,29],[9,30]],[[8,20],[18,20],[18,22],[7,22]]],
  L:[20,[[0,0],[12,0],[12,1],[9,2],[9,28],[16,28],[19,24],[20,24],[19,30],[0,30],[0,29],[3,28],[3,2],[0,1]]],
  D:[25,[[0,0],[12,0],[17,1],[21,3],[24,7],[25,12],[25,18],[23,24],[20,27],[16,29],[11,30],[0,30],[0,29],[3,28],[3,2],[0,1]],[[9,2],[12,2],[16,4],[18,8],[19,13],[19,18],[18,23],[16,26],[12,28],[9,28]]],
  E:[21,[[0,0],[19,0],[20,6],[19,6],[16,2],[9,2],[9,13],[14,13],[16,11],[17,11],[17,18],[16,18],[14,16],[9,16],[9,28],[17,28],[20,24],[21,24],[20,30],[0,30],[0,29],[3,28],[3,2],[0,1]]],
  R:[25,[[0,0],[13,0],[18,1],[21,4],[22,9],[20,13],[16,16],[23,27],[26,29],[27,30],[21,30],[18,29],[15,25],[11,17],[9,17],[9,28],[12,29],[12,30],[0,30],[0,29],[3,28],[3,2],[0,1]],[[9,2],[12,2],[15,4],[16,7],[16,10],[14,14],[11,15],[9,15]]],
  W:[38,[[0,0],[12,0],[12,1],[9,2],[15,22],[20,5],[22,2],[29,22],[35,2],[32,1],[32,0],[40,0],[40,1],[38,2],[29,30],[27,31],[25,28],[19,12],[13,31],[11,30],[3,2],[0,1]]],
  K:[25,[[0,0],[12,0],[12,1],[9,2],[9,15],[20,2],[17,1],[17,0],[25,0],[25,2],[23,2],[14,13],[24,28],[27,30],[19,30],[16,28],[9,17],[9,28],[12,29],[12,30],[0,30],[0,29],[3,28],[3,2],[0,1]]]
}

export function lettering(){
  const s=new Sheet(302,80,1,1)
  const mask=new Sheet(s.w,s.h,1,1)
  let x=11
  for(const [i,l] of [...'ALDERWAKE'].entries()){
    const [w,...shapes]=letters[l]
    const scale=i===0||l==='W'?1.25:1
    const base=51-Math.round(3*Math.sin(Math.PI*i/8))
    for(const [n,glyph] of shapes.entries()){
      const outline=glyph.map(([u,v])=>[x+Math.round(u*scale),base+Math.round((v-30)*scale)])
      mask.poly(outline,1,1,l==='D'&&n===1||l==='R'&&n===1?0:255)
    }
    x+=Math.round((w+4)*scale)
    if(i===7)x+=3
    if(i===4)x-=3
    if(i===5||i===0)x-=1
  }
  const colours=palette('091421 3a1c29 6b3027 a75024 cc7426 e39b37 f7be4f ffdf80 fff3ac fffedc')
  const solid=(a,b)=>a>=0&&a<mask.w&&b>=0&&b<mask.h&&mask.data[b*mask.stride+1+4*a+3]!==0
  for(let y=0;y<s.h;y++)for(let u=0;u<s.w;u++){
    if(!solid(u,y))continue
    for(const [dx,dy,r,c] of [[0,3,4,0],[0,0,3,0]])s.ellipse(u+dx,y+dy,r,r,colours[c])
  }
  for(const [dy,c] of [[3,2],[2,4],[1,1]]){
    for(let y=0;y<s.h;y++)for(let u=0;u<s.w;u++){
      if(!solid(u,y))continue
      s.ellipse(u,y+dy,1,1,colours[c])
    }
  }
  for(let y=1;y<s.h;y++)for(let u=1;u<s.w;u++){
    if(!solid(u,y))continue
    const edge=!solid(u-1,y)||!solid(u,y-1)
    const shade=!solid(u+1,y)||!solid(u,y+1)
    const gleam=(u-y)%65<11?1:0
    const index=edge?9:shade?4:y<30?8:y<33?7:y<37?6:y<43?5:6
    s.dot(u,y,tint(colours[index],gleam*13))
  }
  s.pivot=[5,0]
  for(const dx of [-1,1]){
    for(let i=11;i<112;i++){
      const u=144+i*dx,v=63+Math.floor((i/64)**1.85)
      s.line(u,v-1,u,v+3,colours[0])
      s.line(u,v,u,v+1,colours[i<46?7:5])
    }
    s.poly([[144+dx*4,63],[144+dx*13,57],[144+dx*22,57],[144+dx*18,61]],colours[6],colours[0])
    s.poly([[144+dx*5,64],[144+dx*20,66],[144+dx*12,68]],colours[5],colours[1])
  }
  s.poly([[144,54],[151,63],[144,72],[137,63]],colours[6],colours[0])
  s.poly([[144,56],[144,68],[139,63]],colours[8])
  s.poly([[144,60],[146,63],[144,66],[142,63]],0x23505b)
  return s
}
