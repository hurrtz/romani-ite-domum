import { rnd, random, pick, reseed, palette } from './pixels.mjs'
import { H, W, Panorama } from './bay.mjs'
import { pine, lineMap } from './headland.mjs'

const ink=0x10142a
const trunk=palette('0f1226 1d1630 331e34 4c2638 71323b 954238 be6037 e88c48 ffc053')
const honey=palette('151630 242039 3d2540 5c3140 873e39 ac5535 d97e3d ffb043 ffe77e')
const canopy=palette('10132b 151b31 182536 1b353b 3a4139 5d5735 91692b c98329 ffac39')
const near=palette('0c1125 17152e 1b2034 142934 19393d 2d5140 52683c 93933c f6b448')
const dry=palette('1d1930 292035 4b273f 62374b 85474a a65a4a cd7d53 d49152 f2b057')
const flower=palette('18192f 361736 6c1a47 932043 ca2a36 e64c2e f9783b fead38 ffe473')

function branch(s,points,west){
  for(let i=1;i<points.length;i++){
    const [x0,y0,r0]=points[i-1],[x1,y1,r1]=points[i]
    const len=Math.max(Math.abs(x0-x1),Math.abs(y0-y1))
    for(let n=0;n<=len;n++){
      const t=n/len,x=x0+t*(x1-x0),y=y0+t*(y1-y0)
      const r=r0+t*(r1-r0)
      const offset=Math.sin(n*.13)*1.5
      const w=Math.ceil(r)
      for(let j=-w;j<=w;j++){
        const f=j/r+offset*.04
        const stripe=Math.sin(j*.72-offset*.51)+Math.sin(n*.16+j*.51)
        let id=f<-.71?1:f<-.45?2:f<.36?1:f<.69?3:f<.89?4:6
        if(stripe<-.21)id-=1
        if(random()<.03)id+=1
        s.dot(x+j*west,y,trunk[id])
      }
    }
  }
}

function crown(s,x,y,r,light,dir,colors=canopy){
  const tone=i=>colors[Math.max(0,Math.min(8,i))]
  const h=Math.round(r*.66)
  s.ellipse(x,y,r,h,colors[0])
  for(let i=0;i<r*3;i++){
    const theta=random()*Math.PI*2
    const a=Math.sin(theta),b=Math.cos(theta)
    const u=x+r*a,v=y+h*b
    const k=light+Math.floor(dir*a*1.6-b)
    const z=rnd(2,7)
    s.ellipse(u,v,z,Math.round(z*.75),tone(k-2))
    if(random()<.75){
      s.line(u+dir*z,v-3,u+dir*z+3,v-4,tone(k))
      s.line(u+dir*(z+4),v+1,u+dir*(z+8),v,tone(k+1))
    }
  }
  for(let i=0;i<r*h*.45;i++){
    const a=rnd(-r,r),b=rnd(-h,h)
    if(a*a/(r*r)+b*b/(h*h)>1)continue
    const k=light+Math.floor(dir*a/r*2-b/h*1.3+random()*1.7)
    const u=x+a,v=y+b
    const size=rnd(1,6)
    s.line(u-2,v+2,u+size,v+1,tone(k-2))
    s.line(u-1,v,u+size,v,tone(k-1))
    s.line(u,v-1,u+size-1,v-1,tone(k))
    if(random()>.82)s.dot(u+size,v-2,tone(k+2))
  }
}

function cover(s,x,y,side){
  for(let k=0;k<8;k++)crown(s,x+side*rnd(32,106),y-rnd(351,450),rnd(26,68),rnd(1,3),side)
  const points=[[0,0,49],[17,-95,36],[-2,-150,31],[11,-208,27],[8,-269,23],[36,-320,18],[42,-353,14],[80,-403,6],[129,-436,4],[177,-474,1]]
  const path=p=>p.map(([dx,dy,r])=>[x+dx*side,y+dy,r])
  branch(s,path(points),side)
  branch(s,path([[9,-239,18],[53,-294,13],[104,-311,8],[143,-349,3],[201,-366,1]]),side)
  branch(s,path([[103,-311,5],[125,-308,4],[155,-323,2],[184,-329,1]]),side)
  branch(s,path([[42,-294,8],[62,-344,5],[63,-412,2]]),side)
  branch(s,path([[84,-401,6],[116,-394,5],[148,-420,2]]),side)
  for(const [u,v,r] of [[6,-261,36],[6,-320,54],[18,-401,64],[37,-445,71],[156,-413,35],[176,-357,22],[207,-380,29],[142,-349,19],[85,-345,43],[172,-330,12],[89,-362,27],[123,-436,26],[28,-352,60]]){
    crown(s,x+u*side,y+v,r,rnd(1,3),side)
  }
  for(let i=0;i<150;i++){
    const u=rnd(69,225),v=rnd(-458,-333)
    const a=x+side*u,b=y+v
    const k=pick(canopy)
    s.line(a,b,a+side*rnd(1,6),b-rnd(0,3),k)
  }
}
function terrace(s,profile){
  for(let x=0;x<W;x++){
    let y=lineMap(profile,x)
    if(y>=H)continue
    s.line(x,y,x,H,ink)
    s.line(x,y,x,Math.min(H,y+61),dry[3])
    s.line(x,y,x,y+12,canopy[2])
    s.line(x,y,x,y+rnd(2,6),canopy[4])
  }
  for(let i=0;i<1480;i++){
    const x=rnd(0,W-1),y=lineMap(profile,x)+rnd(2,91)
    const z=rnd(2,15)
    const k=pick([1,1,2,2,3,4,5])
    s.line(x,y,x+z,y,dry[k]);s.line(x+3,y-1,x+z+3,y-1,dry[k+1])
  }
}

function blooms(s,x,y,lit){
  const c=lit?pick([flower,honey,canopy]):near
  for(let i=0;i<6;i++){
    const dx=rnd(-9,9),dy=rnd(-7,8)
    const h=rnd(5,22)
    const a=x+dx,b=y+dy
    const stem=rnd(-6,6)
    s.line(a,b,a+stem,b-h,near[rnd(2,6)])
    s.line(a,b-2,a-rnd(3,8),b-h*.67,near[5])
    s.line(a+2,b-2,a+rnd(5,9),b-h*.4,near[3])
    if(random()>.67){
      s.ellipse(a+stem,b-h,2,2,c[rnd(3,6)])
      s.line(a+stem-2,b-h,a+stem-1,b-h-2,c[rnd(6,7)])
      s.dot(a+stem,b-h-1,c[8])
    }
  }
}

function railing(s,x,y,offset){
  for(let i=0;i<5;i++){
    let a=x+i*64,b=y+i*offset
    if(i>0){
      for(let j=0;j<5;j++)s.line(a-64,b-offset-14+j,a,b-14+j,trunk[j===0?6:3-j%3])
      for(let j=0;j<4;j++)s.line(a-64,b-offset-25+j,a,b-25+j,trunk[j===0?7:2])
    }
    s.rect(a-5,b-34,11,40,ink)
    s.rect(a-4,b-32,3,36,trunk[4])
    s.rect(a-2,b-32,4,36,trunk[2])
    s.rect(a-6,b-35,13,5,trunk[2])
    s.rect(a-5,b-34,8,2,trunk[6])
    s.line(a-6,b-35,a+5,b-35,trunk[7])
    for(let n=0;n<3;n++)s.line(a-6,b-23+n*3,a+5,b-21+n*3,honey[3])
    s.ellipse(a+1,b+3,13,3,ink)
  }
}
export function ridge(){
  reseed(84147)
  const s=new Panorama()
  for(let i=0;i<16;i++)pine(s,rnd(801,1076),rnd(426,481),rnd(47,123),canopy)
  for(let i=0;i<45;i++)pine(s,rnd(81,472),rnd(407,473),rnd(64,156),canopy)
  cover(s,171,439,1);cover(s,1014,400,-1)
  const profile=[[0,368],[262,351],[317,407],[415,389],[495,425],[572,450],[639,414],[805,413],[871,373],[952,366],[1119,318]]
  terrace(s,profile)
  railing(s,629,421,-2)
  for(let i=0;i<185;i++){
    const x=rnd(0,W-1),y=lineMap(profile,x)
    if(x>620&&x<800)continue
    crown(s,x,y+rnd(-14,62),rnd(9,43),rnd(1,3),x>635?-1:1,random()<.58?near:canopy)
  }
  for(let i=0;i<270;i++){
    const x=rnd(0,W-1),y=lineMap(profile,x)
    if(x>662&&x<782)continue
    blooms(s,x,y+rnd(2,70),random()<.55)
  }
  s.ellipse(689,444,28,5,ink);s.ellipse(780,443,25,5,ink)
  return s
}
