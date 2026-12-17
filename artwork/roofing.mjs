import {tint} from './pixels.mjs'
import {shade as shadow} from './eaves.mjs'

const frac=x=>x-Math.floor(x)
const mix=(a,b,t)=>a+(b-a)*t
const clamp=(x,low=0,high=1)=>Math.max(low,Math.min(x,high))
const hash=(x,y,n)=>{
  let w=Math.imul(x,0x243f6a89)^Math.imul(y,0x77212179)^Math.imul(n,0x21f0aaad)
  w=Math.imul(w^(w>>>16),0x51ccc9d9)
  return ((w^(w>>>14))&1023)/1023
}

// Shade fired clay, metal and timber in discrete steps. Always blend in
// the local material palette, including the violet occlusion at the lap.
function ramp(colors) {
  return Array.from({length:49},(_,i)=>{
    const a=colors[i>>3],b=colors[Math.min(6,(i>>3)+1)]
    const byte=j=>Math.round(mix((a>>j)&255,(b>>j)&255,(i%8)*.125))
    return (byte(16)<<16)|(byte(8)<<8)|byte(0)
  })
}

function ceramic(i,j,n,fired){
  const u=j/(fired?4.8:4.1)
  // Narrow convex covers overlap a wider hollow pan. Each row hangs a
  // little farther over the channel than it does over the top of a rib.
  const x=frac(u)
  const rib=x<.55
  const arc=Math.sin(x*Math.PI/.55)
  const v=(i+(rib?.27*arc:.22*(x-.77)**2))/(fired?4:4.8)
  const y=frac(v)
  const heat=hash(Math.floor(u)+(rib?0:100),Math.floor(v),n)-.5
  let c=2.86+heat*.9
  if(rib){
    c+=x<.09?-.78:x<.19?.04:x<.32?.9:x<.45?1.52:.46
    if(!fired && x>.33 && x<.45 && y<.75)c+=.55
  }else{
    c+=x<.68?-.99:x<.76?-.3:x<.92?-.01:.38
  }
  if(y<.09)c-=1.04
  else if(y<.19)c-=.46
  else if(y>.92)c+=rib?.82:.35
  if(heat>.38 && y>.68 && x<.24)c-=.66
  return c
}

function shingles(i,j,n,metal){
  const h=metal?4.35:4.6,w=metal?6.2:5.1
  const row=Math.floor((i+.6)/h)
  const u=j/w+(row%2)*.5
  const raw=frac((i+.6)/h)
  const x=frac(u),back=1-Math.abs(x*2-1)
  const cut=metal?.255*(1-Math.sqrt(Math.max(0,1-(x*2-1)**2))):.055*(x+.1)
  const y=raw+cut
  const seed=hash(row,Math.floor(u),n)
  let c=metal?3:2.86
  c+=(seed-.5)*1.1 + (metal?.3*back:.1*back)
  if(y>1 || x<.075)return c-1.6
  c+=x<.18?-.42:x>.85?.5:0
  if(y<.16)c-=.88
  if(y>.88)c+=.86
  if(metal){
    if(y>.61 && y<.74 && x>.48 && x<.60)c+=1.36
    if(seed>.7 && x<.44 && y<.48)c+=.3
  }else{
    const grain=frac(x*4+.08*Math.sin(i+seed))
    if(grain<.21 && y>.26)c+=seed<.3?-.63:.36
    if(y>.70 && x>.43 && x<.58 && seed<.26)c-=1.26
  }
  return c
}

function meadow(i,j,n){
  const moss=Math.sin(i*.68+j*.52)+Math.cos(j*.46-i*.22+1.9*n)
  const grass=hash(Math.floor(i/1.2),Math.floor(j/1.72),n)
  const stem=hash(Math.floor(i*1.7),Math.floor(j),n+3)
  return 3.17+moss*.56+(grass-.5)*1.22+(stem-.5)*.8
}

// Moving an equal distance along both isometric axes traces one vertical
// screen column. Fill between projected samples to include the sharply
// upturned ends of a tiled roof. Work into the snow mask as we go.
export function courses(s,{at,A,B,mirror,roof,id,profile,style}) {
  const scale=ramp(roof)
  s.exposed=true
  for(let col=-B;col<=A+B;col+=.5){
    const first=Math.max(0,col-B)
    const end=Math.min(A,col+B)
    const height=i=>at(i,i-col,profile(i,i-col))[1]
    const x=at(first,first-col,0)[0]
    let prev=Math.round(height(first)*2)
    for(let i=first;i<=end;i+=.5){
      const row=Math.round(height(i)*2)
      const steps=Math.max(1,Math.abs(row-prev))
      for(let k=1;k<=steps;k++){
        const y=mix(prev,row,k/steps)
        const px=i-(1-k/steps)*.5, py=px-col
        const u=py+B
        let band
        if(style==='sod')band=meadow(px,u,id)
        else if(style==='copper'||style==='shakes')band=shingles(px,u,id,style==='copper')
        else band=ceramic(px,u,id,style==='clay')
        const weather=Math.sin(u*.19+id)*.15+Math.cos(u*.35-px*.59)*.10
        const ridge=.65*clamp(1-px/3)+.52*clamp(1-(2*B-u)/2.6)
        const falloff=style==='glaze'?.48*clamp(px/A):0
        const value=band+(mirror?.82:0)+weather-ridge+falloff
        const color=scale[clamp(Math.round(value*8),0,48)]
        s.speck(x,y/2,color)
      }
      prev=row
    }
  }
}

export function verge(s,{at,A,B,roof,profile,jade,bright}){
  // Mortar between individual ridge caps and the open ends of the
  // channels under the eave, with a bright line on the lip.
  const point=(i,j,z)=>at(i,j,profile(i,j)+z)
  for(let j=-B;j<B;j+=.5){
    const lap=frac((j+B)/6)
    const c=lap<.1?roof[0]:lap<.19?roof[4]:roof[2]
    s.stroke(...point(0,j,.5),...point(0,j,2.5),c)
    s.speck(...point(0,j,1.9),lap<.08?roof[0]:roof[bright?6:5])
    if(lap<.09)s.speck(...point(0,j,3),roof[2])
    if(!jade && !bright && lap>.86)s.speck(...point(0,j,.75),roof[1])
  }
  const pitch=jade?4.1:4.8
  for(let j=-B+1.68;j<B;j+=pitch){
    const [x,y]=point(A,j,.48)
    s.ellipse(x,y,1,1,roof[0])
    s.ellipse(x,y-.5,.5,.5,roof[4])
    s.stroke(x,y,x+.5,y,roof[1])
    s.stroke(x-.5,y-.5,x,y-1,jade?0xffdb73:roof[6])
    s.speck(x+.5,y+.5,roof[2])
  }
}

export function terrace(s,{at,a,b,H,clay,n}){
  // Sun-baked paving. A bright seam and a recessed seam follow the
  // same cracks in the earthen roof.
  for(let i=-a+.5;i<a;i+=.5)for(let j=-b+.5;j<b;j+=.5){
    const v=(j+b)/6
    const u=(i+a)/10+(Math.floor(v)%2)*.5
    const edge=frac(u)<.04 || frac(v)<.068
    const next=frac(u)<.10 || frac(v)<.12
    const patina=.4*Math.sin(i*.32+n)+.26*Math.cos(i*.48+j*.4)
    const shade=17*hash(Math.floor(u),Math.floor(v),n)-6
    const light=shade+patina*11+(edge?-23:next?19:3)
    const [x,y]=at(i,j,H)
    s.dot(x,y,tint(clay[4],light))
  }
}

export function sailcloth(s,{at,w,l,z,H,shade,ivory,ink,light,id}){
  // Tied corners and five different woven borders.
  const line=(u,v,c)=>s.stroke(...at(...u),...at(...v),c)
  const pole=0x66323a,lit=0xe79c53
  // Paint onto the stone already there. Work across screen columns
  // once to keep a diagonal shadow from being applied twice.
  const [ox,oy]=at(2,-1,H)
  for(let x=-w-l;x<=w+l;x+=.5){
    for(let y=-w-l;y<=w+l;y+=.5){
      const i=y+x*.5,j=y-x*.5
      const d=Math.min(w-Math.abs(i),l-Math.abs(j))
      if(d<0)continue
      shadow(s,ox+x,oy+y,.33+.38*clamp(d/1.6)+.08*Math.sin(i*.27))
    }
  }
  s.exposed=false
  for(const i of [-w,w])for(const j of [-l,l]){
    s.line(...at(i,j,H),...at(i,j,z+1),ink)
    line([i,j,H+1],[i,j,z+2],pole)
    line([i-.5,j,H+1],[i-.5,j,z+2],lit)
    for(let k=0;k<2;k++)line([i-.5,j,z-2*k],[i+1,j,z-2*k],light)
  }
  const style=id%5
  const length=(2*w)/(style===0?4:style===3?5:3)
  const height=(i,j)=>z-4*(1-(i/w)**2)-2*(1-(j/l)**2)
  const hem=(i,j)=>{
    const t=frac((i+w)/length)
    const stripe=t<(style===1?.4:.24)
    const body=stripe?ivory:shade
    const edge=Math.abs(Math.abs(j)-l)
    const band=(edge>1 && edge<=2) || (style===2 && edge>3 && edge<=4)
    const fold=t<.18 || (t>.58&&t<.69)
    const c=band?(stripe?shade[3]:ivory[5]):body[(stripe?5:3)+Number(fold)]
    return tint(c,Math.round(11*j/l-8*i/w+6*Math.sin(i*1.6)))
  }
  s.exposed=true
  for(let i=-w;i<=w;i+=.5){
    for(let j=-l;j<=l;j+=.5){
      s.dot(...at(i,j,height(i,j)),hem(i,j))
    }
    const a=height(i,l)
    const fringe=3+Math.round(.8*Math.sin(i*1.06))*.5
    s.line(...at(i,l,a),...at(i,l,a-fringe),tint(hem(i,l),-24))
    line([i,l,a-.5],[i+.5,l,a-.5],light)
    line([i,l,a-fringe],[i+.5,l,a-fringe],ink)
    if(i%4===0){
      const [x,y]=at(i,l,a-fringe)
      s.stroke(x,y,x+.5,y+2,ivory[6])
      s.speck(x,y+3,lit)
    }
  }
  for(let j=-l;j<=l;j+=.5){
    const h=height(w,j)
    s.line(...at(w,j,h),...at(w,j,h-3),shade[2])
    line([w,j,h-2],[w+.5,j,h-2],shade[4])
    line([w,j,h-3.5],[w+.5,j,h-3.5],ink)
    s.speck(...at(-w,j,height(-w,j)),light)
  }
  s.exposed=false
}
