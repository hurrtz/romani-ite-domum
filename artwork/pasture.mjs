import {FaunaGrid,hoof} from './fauna-grid.mjs'
import {Sheet, palette, pick, rnd, reseed, random, tint} from './pixels.mjs'

// A cycle begins with furrows, followed by germination, ears and a moving
// harvest front. Hold the location of every stem across all 64 frames.
const soil=palette('522e31 713f2c 925337 a56735 bb7638 cd8c47 e3a557')
const greens=palette('39442b 4a5b25 567229 609127 82a32f b1c236 dae153')
const wheat=palette('76452b 9e5c25 b96e20 d58322 e39d2a f2ba36 f8d65d fff396')
const ink=0x332332
const clamp=x=>Math.max(0,Math.min(1,x))
const round=Math.round
const lerp=(a,b,t)=>round(a+(b-a)*t)
const mix=(a,b,t)=>[16,8,0].reduce((c,k)=>c+lerp((a>>k)&255,(b>>k)&255,t)*(1<<k),0)
const field=new Sheet(128,96,8,8,[64,63])

function furrows(s,frame){
  reseed(664)
  const phase=frame/63
  const stalks=[]
  for(let n=0;n<12;n++){
    const u=-46+n*4,v=-1+n*2
    for(let i=0;i<48;i++){
      const x=u+i,y=v-i*.5
      s.line(x+3,y+3,x+5,y+4,0x293926,107)
      s.line(x,y,x+4,y+2,soil[rnd(1,2)])
      s.line(x,y,x+2,y,soil[rnd(3,5)])
      s.dot(x,y-1,soil[rnd(4,6)])
      if(random()<.29)s.line(x,y,x+1,y+1,soil[2])
      if(i%2!==n%2)continue
      stalks.push({x,y,h:rnd(10,17),offset:random(),lush:rnd(0,2),angle:rnd(-1,1)})
    }
  }
  for(const {x,y,h,offset,lush,angle} of stalks){
    const l=clamp((x+44)/88)
    const sown=.135+l*.16
    const age=clamp((phase-sown-.024*offset)/(.48-sown))
    const ripe=clamp((phase-.391-offset*.036+l*.032)*8.5)
    const cut=phase>.565+.222*l
    const z=cut?3:round(age*h)
    if(!z)continue
    const bend=round(Math.sin(frame*.54+y*.23+x*.08)*1.25*age)+angle
    const X=x+bend,Y=y-z
    const stem=mix(greens[1],wheat[1],ripe)
    const leaf=mix(greens[3+lush],wheat[3+lush],ripe)
    const edge=mix(greens[6],wheat[7],ripe)
    s.line(x,y,X,Y,stem)
    s.line(x+1,y-1,X+1,Y+1,leaf)
    if(z<4)continue
    s.line(x,y-3,X-2,Y+4,leaf)
    s.line(x+1,y-5,X+3,Y+6,stem)
    if(age>=.69){
      s.line(X-1,Y+3,X,Y-1,stem)
      s.line(X,Y+3,X+1,Y-1,leaf)
      s.dot(X,Y,edge)
      s.dot(X+1,Y+2,edge)
      s.line(X+1,Y-2,X+1+bend,Y-4,leaf)
    }
  }
  for(let n=0;n<25;n++){
    const x=rnd(-46,46)
    const y=round((48-Math.abs(x))*.5)+rnd(-2,1)
    if(n%2===0)s.dot(x,y+1,greens[1])
    s.line(x,y,x+rnd(-2,2),y-rnd(1,4),pick(greens.slice(1,5)))
  }
  for(let i=0;i<3;i++){
    if(phase<.616+i*.067||phase>.835)continue
    const x=-25+23*i, y=7+(i===1?8:0)
    s.ellipse(x,y+1,9,3,ink,117)
    for(let j=0;j<20;j++){
      const top=x+rnd(-6,6),h=rnd(7,12)
      const n=pick(wheat.slice(3,7))
      s.line(x+rnd(-5,5),y,x,y-5,n)
      s.line(x,y-5,top,y-h,n)
      s.dot(top,y-h,wheat[7])
    }
    s.line(x-3,y-4,x+3,y-5,ink);s.line(x-2,y-5,x+2,y-6,soil[4])
  }
}
for(let i=0;i<64;i++)furrows(field.frame(i),i)
field.save('furrows')

const animals=new FaunaGrid(64,64,8,10,[32,46])
const fleece=palette('372934 57413e 856853 a88460 c0a27d e1c79e f2e1be fff6dc')
const apricot=palette('492535 672d25 823429 a04c2b b66732 d5893a efad50 ffea92')

function sheep(s,f,sheared,grazing){
  const turn=f*Math.PI/4
  const z=grazing?0:round(.6*Math.sin(turn*2))
  const y=-15+z
  const neck=grazing?[0,2,6,9,10,9,7,3][f]:0
  s.ellipse(1,0,14,3,0x152e28,101)
  for(const side of [-1,1])for(const d of [-1,1]){
    const x=d*6-side*1.25
    const phase=(f+(d>0?0:2)+(side>0?0:4))%8
    const step=grazing?side*d:[3,1.5,0,-1.5,-3,-3,0,3][phase]
    const lift=grazing?0:[0,0,0,0,0,1,3,2][phase]
    const toe=x+step,end=side-1-lift,knee=x+d*(d<0?2:lift)+step*.4
    for(const j of [-1,-.5,0,.5,1]){
      const tone=Math.abs(j)===1?ink:fleece[side>0?2:1]
      s.line(x+j,y,knee+j,-6-lift,tone)
      s.line(knee+j,-6-lift,toe+j,end-1,tone)
    }
    s.line(x-.5,y,knee-.5,-6-lift,side>0?fleece[4]:fleece[2])
    s.dot(knee,-6-lift,fleece[5]);hoof(s,toe,end,side>0)
  }
  s.ellipse(0,y+1,10,sheared?5:7,ink)
  s.ellipse(0,y,9,sheared?4:6,fleece[sheared?3:4])
  s.ellipse(-1,y-2,8,sheared?3:5,fleece[sheared?5:6])
  if(!sheared){
    for(const [x,h,r] of [[-8,3,3],[-3,5,3],[2,5,3],[7,4,3],[-9,-1,4],[-6,-4,4],[-1,-5,4],[4,-4,4],[8,-3,3]]){
      const shade=h>2?3:5
      s.ellipse(x,y+h+1,r,r,fleece[shade])
      s.ellipse(x,y+h,r-1,r-1,fleece[shade+1])
      s.line(x-1,y+h-1,x+1,y+h-2,fleece[shade+2])
    }
    s.ellipse(0,y-1,6,3,fleece[6]);s.line(-4,y-3,-1,y-4,fleece[7])
    s.line(-1,y-1,2,y-2,fleece[7])
    // Broken loops follow the fleece over the curved flank.
    for(let i=0;i<42;i++){
      const turn=i*2.39996,u=Math.sqrt(i/42)
      const x=-1+8.8*u*Math.cos(turn),z=5.8*u*Math.sin(turn)
      const tone=Math.max(2,Math.min(6,round(5.3-z*.28-x*.11)))
      s.ellipse(x,y+z+.5,1.8,1.6,fleece[tone-1])
      s.ellipse(x,y+z,1.5,1.5,fleece[tone])
      s.line(x-1,y+z-.5,x,y+z-1,fleece[tone+1])
      s.dot(x+.5,y+z,fleece[tone-1])
    }
  }else{
    for(let j=0;j<20;j++){
      const x=j*7%13-6,v=y-2+(j%4)
      s.line(x,v,x-.5,v+.5,fleece[j%2?4:6])
    }
  }
  s.ellipse(-10,y-2+z,2,2,fleece[3]);s.ellipse(-11,y-3+z,2,2,fleece[6])
  const h=y-1+neck,x=11+neck*.23
  s.poly([[6,y-3],[x+2,h-2],[x+1,h+5],[x-3,h+4],[5,y+4]],fleece[1],ink)
  s.poly([[8,y-2],[x,h-5],[x+3,h-3],[x+4,h+1],[x+4,h+4],[x+2,h+5],[x-2,h+3],[7,y+3]],0x59423e,ink)
  s.line(x+2,h-2,x+3,h+2,fleece[2])
  s.ellipse(x+3,h+4,2,1.5,ink);s.line(x+2,h+3,x+4,h+3,0x936b5f)
  s.dot(x+3,h+3,ink)
  s.line(x+.5,h-2,x+2,h-2.5,fleece[3])
  s.ellipse(x+1,h-.75,1,1,0x221f30);s.dot(x+.5,h-1,0xffffce)
  const tip=h+(f===2?1:-1)
  s.poly([[x,h-3],[x-6,tip-1],[x-5,tip+1],[x-2,h]],fleece[1],ink)
  s.line(x-5,tip,x-2,h-1,0xab7058)
  for(const [u,v] of [[-3,-3],[-1,-3.5],[1,-3.5],[2.5,-3],[-1,-5]]){
    s.ellipse(x+u,h+v,1.5,1.5,fleece[4])
    s.ellipse(x+u-.25,h+v-.5,1.3,1.1,fleece[6])
    s.line(x+u-.5,h+v-1,x+u,h+v-1.5,fleece[7])
  }
  const knot=y+4+neck*.39
  s.line(6,knot,10,knot,0xaa3e2e);s.line(6,knot-.5,10,knot-.5,0xd55928)
  s.poly([[8,knot],[9,knot],[10,knot+2.5],[7,knot+2.5]],0xe5a731,0x793f19)
  s.dot(8,knot+1.5,0xffee8e);s.dot(8.5,knot+3,ink)
}

function hen(s,f,white){
  const lean=[0,0,0,1,3,4,1,0][f]
  const c=white?fleece:apricot
  s.ellipse(0,0,8,2,ink,95)
  for(const side of [-1,1]){
    const x=side*2
    s.line(x,-5,x+side,-1,apricot[4]);s.line(x+side,-1,x+side+2,-1,apricot[6])
  }
  for(let n=0;n<4;n++){
    const u=-9+n,v=-8-n+lean*.7
    s.poly([[-3,-5],[u,v],[u,v-1],[-4,-9]],n%2?0x294845:c[3],ink)
    s.line(-4,-7,u+.5,v-.5,n%2?0x447275:c[5])
  }
  s.ellipse(-1,-6,6,4,ink);s.ellipse(-1,-6,5,3,c[4])
  s.ellipse(-2,-8,4,2,c[6]);s.line(-4,-8,-1,-8,c[7])
  for(let i=0;i<5;i++){
    s.ellipse(-3+i*.8,-6.8+i*.25,1.75,1.5,c[3])
    s.ellipse(-3+i*.8,-7.4+i*.25,1.5,1.5,c[5])
    s.line(-4+i,-7.5+i*.25,-2+i,-7.5+i*.25,c[6])
  }
  const x=4+round(lean*.8),y=-11+lean*2
  s.poly([[0,-8],[x-1,y-1],[x+1,y+1],[4,-3],[2,-3]],c[4],ink)
  s.line(2,-7,x,y,c[6])
  s.ellipse(x,y,3,3,ink);s.ellipse(x,y,2,2,c[6])
  s.poly([[x+2,y],[x+5,y+1],[x+2,y+2]],apricot[6],apricot[2])
  s.ellipse(x+1.5,y+2.25,1,1.4,0xc63523)
  s.ellipse(x+1,y,.65,.65,ink);s.dot(x+.5,y-.5,0xfffedd)
  for(const j of [-1,0,1])s.ellipse(x+j,y-3-(j===0?.75:0),.8,1.25,0xc03929)
  s.line(x,y-4.5,x+1,y-4,0xff8261)
}
function gull(s,f){
  const phase=f*Math.PI/4
  const lift=round(8*Math.sin(phase))
  const far=round(-11*Math.sin(phase-.65))
  for(let side of [-1,1]){
    const wing=[[0,-2],[side*7,-lift-3],[side*11,-lift-2],[side*19,far-1],[side*10,1-lift],[side*2,2]]
    s.poly(wing,0xd8ded2,0x283c4d)
    s.line(0,-2,side*7,-lift-3,0xfffce4);s.line(side*8,-lift-3,side*11,-lift-2,0xfffce4)
    s.line(side*15,(far-lift)*.5-2,side*19,far-1,0x273446)
    for(let k=0;k<5;k++){
      const start=side*(8+k*.65),v=-lift-2+k*.64
      const end=side*(19-k),y=far-1+(1-far-lift)*k*.12
      s.poly([[start,v],[end,y],[start+side*2,v+1]],k<2?0x4e5e6b:0x899eac)
      s.line(start,v,end,y,k===0?0x233440:0xc2ced0)
    }
  }
  s.ellipse(0,0,3,4,0x33404a);s.ellipse(0,-1,2,3,0xfff9df)
  s.poly([[-1,-3],[-3,-6],[2,-6],[1,-3]],0xecf1ef,0x596a76)
  s.ellipse(.5,.75,2,2,0xfff9df)
  s.line(1,1,2,3,0xffaa34);s.dot(1,0,ink)
}
for(let row=0;row<10;row++)for(let f=0;f<8;f++){
  const s=animals.frame(row*8+f)
  if(row<4)sheep(s,f,!!(row%2),row>=2)
  else if(row<6)hen(s,f,row===4)
  else if(row===6)gull(s,f)
  else{
    const c=[0xffcf48,0xf78e35,0x82eaf9][row-7]
    const b=[1,2,4,3,1,2,4,3][f]
    for(const side of [-1,1]){
      s.ellipse(b*side,-2,b,3,ink)
      s.ellipse(b*side,-2,b-1,2,c)
      s.line(side,-2,side*b*1.6,-4,ink)
      s.ellipse(b*side,-3,b*.6,1.5,tint(c,14))
      s.dot(b*side,-3,0xfff4bf)
      s.ellipse(b*.86*side,-.5,b*.7,1.5,ink)
      s.ellipse(b*.86*side,-.5,b*.49,1,tint(c,-32))
    }
    s.line(0,-3,0,1,ink)
  }
}
animals.save('animals')
