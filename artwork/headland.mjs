import { rnd, pick, random, palette, tint } from './pixels.mjs'
import { clamp, mix } from './bay.mjs'

const ink=0x211c36
const rock=palette('1d1b32 28223e 45324d 603c53 845059 9f5852 cc754a e68a50 ffc660')
const moss=palette('162c38 273841 374441 5c5535 8a672d ac752b d19732 f9b445 fcd868')
const grass=palette('182333 213741 244542 3f593d 676c35 908334 b49f3c ddb94d fbe47d')
const plaster=palette('271f3e 43304a 69405a 95545a c97758 eea75e ffcd7a ffe4a3 fff6ce')
const red=palette('251d37 431f3a 6b293a 8e3434 b3442c d65e2f f78335 fca547 ffc956')
const slate=palette('1d1834 23233e 263454 224364 246175 398579 58a78a 85d3a1 ddd698')
export function lineMap(points,x){
  for(let i=1;i<points.length;i++){
    const [a,b]=points[i-1],[u,v]=points[i]
    if(x>=a&&x<=u)return Math.round(b+(v-b)*(x-a)/(u-a))
  }
  return points.at(-1)[1]
}
function boulder(s,dx,dy,w,h,col=rock){
  const west=dx>605?1:-1
  const p=(u,v)=>[dx+u*w*west,dy-v*h]
  const shoulder=random()*.48+.23
  const top=.69+.18*random()
  const a=rnd(2,7)*.09
  const light=west>0?5:3
  const ridge=[p(-1,0),p(-.89,shoulder),p(-.59,top),p(-.24,1),p(a,.95),p(.95,top),p(1,0)]
  s.poly(ridge,col[1],ink)
  s.poly([p(-.96,.07),p(-.83,shoulder),p(-.57,top),p(-.24,.99),p(a,.95),p(.18,.62),p(.32,.23),p(.2,.07)],col[light-2])
  s.poly([p(-.98,.1),p(-.84,shoulder),p(-.58,top),p(-.25,.99),p(-.22,.69),p(-.42,.41),p(-.33,.23)],col[light-1])
  s.poly([p(-.58,top),p(-.24,1),p(a,.95),p(.36,.79),p(-.21,.69)],col[light])
  s.line(...p(-.63,top),...p(-.24,1),col[light+2])
  s.line(...p(-.25,1),...p(a,.95),col[light+1])
  s.line(...p(-.83,shoulder),...p(-.59,top),col[light+1])
  for(let i=0;i<Math.floor(h*.38);i++){
    const u=rnd(-8,7)*.09,v=rnd(1,7)*.1
    s.line(...p(u,v),...p(u+.1,v+.07),pick([col[1],col[2],col[3],u<0?col[light]:col[1]]))
  }
}
function ridgeSurface(s,upper,lower,backlit){
  const start=upper[0][0],end=upper.at(-1)[0]
  for(let x=start;x<=end;x++){
    let y=lineMap(upper,x)
    const b=lineMap(lower,x)
    s.line(x,y,x,b-2,ink)
    s.line(x,y,x,b-6,rock[2])
    s.line(x,y-2,x,y+14,moss[2])
  }
  for(let x=start+2;x<end;x+=rnd(5,13)){
    const base=lineMap(lower,x)+rnd(-4,5)
    const high=lineMap(upper,x)
    const h=base-high
    if(h<3)continue
    const foot=x+rnd(-5,5)
    boulder(s,foot,base-rnd(1,8),rnd(7,27),Math.max(4,h+rnd(-24,4)))
    if(h>30)boulder(s,x-2,base-rnd(7,16),rnd(6,23),rnd(12,h-10))
    if(random()<.89)boulder(s,x+rnd(-4,7),base-3,rnd(4,17),Math.min(rnd(7,36),h))
    for(let i=0;i<3;i++)boulder(s,x+rnd(-9,9),base+rnd(-3,6),rnd(2,10),rnd(3,10))
  }
  for(let x=start;x<end;x+=rnd(1,4)){
    const y=lineMap(upper,x)+Math.sin(x*.29)*2+rnd(-2,1)
    const r=rnd(3,11)
    const a=backlit?1:0
    const sh=pick([1,2,2,3])
    s.ellipse(x,y+5,r,rnd(6,17),grass[sh-a])
    s.ellipse(x-1,y+1,r,rnd(5,8),grass[sh+2-a])
    s.ellipse(x-3,y,r-1,4,grass[sh+4-a])
    for(let i=0;i<23;i++){
      const u=x+rnd(-5,5),v=y+rnd(-3,15)
      s.line(u,v,u+rnd(1,4),v,grass[rnd(2,Math.max(3,7-Math.floor((v-y)*.25)))])
    }
  }
  for(let x=start;x<end;x+=rnd(3,7)){
    const y=lineMap(lower,x)+rnd(2,10)
    s.line(x,y,x+rnd(2,9),y,pick([0x4f5070,0x765873,0x754054,0xf79a69]))
  }
}
export function cliff(s){
  const rim=[[651,279],[665,273],[689,263],[708,256],[732,233],[762,226],[781,223],[835,230],[864,237],[874,245],[934,243],[988,226],[1032,208],[1119,212]]
  const shore=[[651,284],[665,287],[689,294],[714,292],[729,300],[739,301],[769,315],[799,312],[838,326],[882,324],[905,315],[988,307],[1032,309],[1119,302]]
  ridgeSurface(s,rim,shore,false)
  ridgeSurface(s,[[0,190],[272,211],[349,208],[406,227],[464,239],[502,259],[526,263]],[[0,298],[332,308],[419,289],[526,268]],true)
  for(const [x,y,w,h] of [[656,307,9,10],[667,307,6,6],[724,332,15,12],[710,329,7,5],[538,287,8,7],[874,354,15,14],[890,356,9,7],[363,327,27,17],[1002,342,17,14],[692,313,4,5]]){
    boulder(s,x,y,w,h)
    s.line(x-w-2,y+2,x+w,y+2,0xf6a05a)
    s.line(x-w,y+1,x+w+4,y+1,0x34304a)
    s.line(x-w,y+4,x-w+7,y+4,0xe48769)
  }
}
export function pine(s,x,y,height,colours=grass){
  s.rect(x-1,y-height+3,2,height,ink)
  const bush=rnd(16,26)*.01
  for(let i=2;i<height*.9;i+=2){
    let h=Math.round(i*.16)+1
    let w=Math.max(1,Math.round((i*bush+rnd(-1,2))*(.8+.23*Math.sin(i/height*26))))
    let v=y-height+i
    s.poly([[x-1,v-h],[x-w,v+rnd(0,3)],[x+1,v+2],[x+w,v+rnd(0,2)],[x+2,v-h]],colours[0])
    s.line(x,v-h,x-w,v,colours[rnd(2,4)])
    s.line(x+1,v-h,x+w*.55,v,colours[1])
    for(let j=0;j<w;j++){
      const dx=rnd(-w,w)
      s.dot(x+dx,v+rnd(-1,1),colours[dx<0?rnd(2,4):rnd(0,2)])
    }
    s.dot(x-w,v-1,colours[rnd(4,6)])
  }
}

function lantern(s,x,ground){
  const base=ground-102
  // The lens sits inside an octagonal brass cage. Each pane has a
  // lit edge, a reflected sky and a separate centre for the bloom.
  const y=base-18
  s.rect(x-14,y-6,29,25,ink)
  s.rect(x-12,y-6,25,21,0xb34e37)
  for(let i=-11;i<12;i++){
    for(let j=-6;j<=13;j++){
      const d=Math.hypot(i,j-4)
      let c=d<5?0xffffed:d<8?0xffff8c:d<11?0xffbe4d:0xef7037
      if(j%5==0)c=mix(c,0xfffc8b,.38)
      if(Math.abs(i)>8&&j<0)c=0xb14b38
      s.dot(x+i,y+j,c)
    }
  }
  for(const dx of [-13,-9,-3,4,10,13]){
    s.line(x+dx,y-6,x+dx,y+15,dx===-3?0xd5702e:0x652636)
    s.line(x+dx-1,y-6,x+dx-1,y+15,dx===-3?0xffe251:0xf39b3f)
  }
  for(let i=0;i<5;i++){
    s.line(x-19+i,y-8+i,x+19-i,y-8+i,[slate[2],ink,plaster[6],red[4],ink][i])
  }
  for(let h=0;h<19;h++){
    let half=18-Math.sqrt(h)*5.8+h*.58
    const z=y-9-h
    s.line(x-half,z,x+half,z,ink)
    s.line(x-half+1,z,x+half-1,z,slate[2])
    s.line(x-half+2,z,x+.22*half,z,slate[h%5===0?2:4])
    s.line(x-half+1,z,x-.54*half,z,slate[h%5===0?4:6])
    s.dot(x-half+2,z,plaster[6])
    if(h%3===0)s.line(x-half+3,z,x+half-3,z,0x2d4556)
    if(h%5===3)s.dot(x+Math.round(.31*half),z,slate[5])
  }
  s.rect(x-3,y-29,7,3,ink)
  s.rect(x-2,y-31,5,3,red[3])
  s.line(x,y-50,x,y-29,ink)
  s.line(x-1,y-50,x-1,y-29,red[7])
  s.ellipse(x,y-33,3,3,ink);s.ellipse(x-1,y-34,2,2,red[7])
  s.dot(x-1,y-35,0xffffbd)
  s.ellipse(x,y-50,1,1,0xffc167)
}
function platform(s,x,y,r){
  s.rect(x-r-1,y,2*r+3,5,ink)
  s.rect(x-r,y+1,2*r,1,red[3])
  s.rect(x-r,y+1,r+3,1,plaster[6])
  for(let i=-r+1;i<=r;i+=5){
    s.line(x+i,y-7,x+i,y+1,ink)
    if(i<0)s.line(x+i-1,y-7,x+i-1,y-1,red[6])
    s.line(x+i,y+4,x+i-Math.sign(i)*3,y+9,ink)
    s.line(x+i+1,y+4,x+i-Math.sign(i)*3+1,y+9,0x662a30)
  }
  s.line(x-r,y-7,x+r,y-7,ink)
  s.line(x-r,y-8,x+4,y-8,0xffb452)
  s.line(x-r,y-4,x+r,y-4,0x49303c)
}
function window(s,x,y,w,h,light){
  s.rect(x-w-1,y,2*w+3,h,plaster[3])
  for(let i=-w-1;i<=w+1;i++){
    const a=y-Math.round(Math.sqrt((w+1)**2-i*i))
    s.line(x+i,a,x+i,y+h,Math.abs(i)<=w?ink:plaster[4])
    s.dot(x+i,a,plaster[2])
    if(i<0)s.dot(x+i,a-1,plaster[7])
    if(Math.abs(i)<w)s.line(x+i,a+2,x+i,y+h-2,light?red[7]:slate[2])
  }
  if(light)s.line(x-1,y,x-1,y+h-3,plaster[8])
  s.line(x,y-2,x,y+h,0x4a2035)
  s.line(x-w,y+2,x+w,y+2,0x4a2035)
  s.rect(x-w-2,y+h,2*w+5,2,ink)
  s.rect(x-w-2,y+h,w+4,1,plaster[6])
}

export function beacon(s){
  const x=770,y=225
  // Alternate sun, reflected light and the cool shadow around a tapering drum.
  // Stagger the bed joints, with wider stones at the foot.
  for(let row=0;row<98;row++){
    const z=y-row,r=Math.round(23-row*.067-Math.sin(row*.034)*3.2)
    const band=row<12||row>=29&&row<44||row>=65&&row<81
    const colours=band?red:plaster
    s.line(x-r-1,z,x+r+1,z,ink)
    for(let i=-r;i<=r;i++){
      const a=i/r
      const t=row-Math.floor(2.2*(1-a*a))
      const face=clamp(.85-.68*a-.7*(a+.28)**2)
      const id=a<-.84?6:a<-.54?7:a<-.19?6:a<.04?5:a<.3?4:a<.58?3:a<.95?2:3
      const grid=Math.round(Math.asin(a)*19)
      const joint=t%5===0||(grid+((Math.floor(t/5)%2)*6))%11===0
      let level=joint?id-1:id
      if(random()<.081)level+=rnd(-1,1)
      if(row>89||row<2)level=Math.max(0,level-2)
      if(Math.abs(row-14)<2||Math.abs(row-63)<2||Math.abs(row-83)<2)level=id-(row===15||row===64||row===84?-1:2)
      s.dot(x+i,z,tint(colours[Math.min(8,Math.max(0,level))],rnd(-4,3)+Math.round(3*face)))
    }
  }
  for(const a of [[-11,46,2,7,false],[4,53,3,9,true],[8,82,2,6,false],[-7,86,2,6,true],[14,27,2,6,true],[-6,21,4,15,false]]){
    window(s,x+a[0],y-a[1],a[2],a[3],a[4])
  }
  for(let i=0;i<4;i++){
    s.line(x-13-i,y-5+i,x+1+i,y-5+i,i%2?plaster[3]:plaster[6])
  }
  lantern(s,x,y)
  platform(s,x,y-104,21)
  platform(s,x,y-64,21)
  for(const dx of [-23,21]){
    s.line(x+dx,y+2,x+dx*.79,y-56,ink)
    s.line(x+dx+1,y+2,x+dx*.79+1,y-55,plaster[dx<0?5:2])
  }
  for(let i=0;i<49;i++)s.dot(x+rnd(-25,25),y+rnd(-2,3),pick(rock))
}
