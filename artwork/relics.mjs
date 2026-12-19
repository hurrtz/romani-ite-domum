// The six finds of each island and the seal of the four shores.
// Atlas order matches Landmarks.RELICS. A find from home is never offered.
import { Sheet, palette } from './pixels.mjs'

// Eight relics and the seal, three to a row.
const s = new Sheet(72, 72, 3, 3, [36,36])
const ink=0x291e34, edge=0x462536, white=0xfff8d3
const gold=palette('622b30 ac5225 e58e32 ffc857 ffe88a fff7be')
const silver=palette('272641 414366 617192 839fb1 b2d7d6 eafbe6')
const copper=palette('532535 86372a b9502a da7d44 eeb563 f7dd95')
const sea=palette('12333f 174e55 147878 33b19b 6fd5b5 d2f7c8')
const ruby=palette('3e202e 7f2233 b53432 de5134 ff8554 ffd787')
const blue=palette('262147 302c68 37458e 536dbc 85add9 e0f7df')
const poly=(points,c,b)=>s.poly(points,c,b)
const path=(a,k)=>a.slice(1).forEach((p,i)=>s.line(...a[i],...p,k))
const facet=(n,t=0)=>Array.from({length:n},(_,i)=>Math.PI*(2*i/n+t))
const polar=(t,r)=>[Math.round(Math.cos(t)*r), Math.round(Math.sin(t)*r)]
function stone(x,y,w,h,colors=gold) {
  s.ellipse(x,y,w,h,colors[0])
  s.ellipse(x,y-1,w-1,h-1,colors[2])
  s.ellipse(x-1,y-1,w-2,h-2,colors[3])
  s.ellipse(x-1,y-2,Math.floor(w*.64),Math.floor(h*.55),colors[4])
  s.ellipse(x-w*.4,y-h*.45,Math.floor(w*.24),Math.floor(h*.16),colors[5])
}
function flash(x,y) {
  s.line(x-3,y,x+3,y,white)
  s.line(x,y-4,x,y+4,white)
  s.rect(x-1,y-1,3,3,0xffffef)
}
function rim(x,y,rx,ry,c=gold) {
  s.ellipse(x,y,rx,ry,ink)
  s.ellipse(x,y-1,rx-1,ry-1,c[4])
  s.ellipse(x,y+1,rx-1,ry-2,c[1])
  s.ellipse(x,y,rx-2,ry-2,c[3])
  s.ellipse(x,y,rx-4,ry-4,ink)
}
function amber() {
  rim(0,-21,7,10)
  for(const d of [-1,1]) {
    s.flip=d
    for(const dy of [-1,1]){
      const leaf=[[10,4],[12,dy*7],[31,dy*22],[30,dy*15],[26,dy*7],[23,dy*5],[18,dy*2]]
      poly(leaf,gold[1],ink)
      poly([[16,dy*5],[29,dy*19],[27,dy*10],[19,dy*4]],gold[3],gold[2])
      s.line(25,dy*10,29,dy*17,gold[5])
    }
    rim(24,0,9,7)
    stone(26,0,5,4,sea)
    stone(19,0,4,4,copper)
  }
  s.flip=1
  rim(0,0,19,25,copper)
  s.ellipse(0,-1,15,21,gold[1])
  for(const a of facet(16)) {
    const x=Math.cos(a)*16,y=Math.sin(a)*22
    s.ellipse(x,y,2,2,gold[0])
    s.ellipse(x-.5,y-1,1,1,gold[4])
  }
  stone(0,0,14,19,ruby)
  s.ellipse(0,0,11,16,0xd95619)
  s.ellipse(0,-2,10,13,0xf78b15)
  s.ellipse(0,1,8,11,0xf9aa1a)
  s.ellipse(-4,-9,4,4,0xffd457)
  s.line(6,7,2,12,gold[4])
  // A tiny fern caught in the amber.
  s.line(-4,10,4,-8,0x933118)
  for(let i=0;i<5;i++){
    const x=i*1.7-3,y=7-i*3
    s.line(x,y,x-2,y-5,0xab4014)
    s.line(x,y,x+4,y-2,0xbc4d13)
  }
  stone(0,23,5,4)
  stone(0,28,4,5,sea)
  flash(-6,-10)
}
function ledger(){
  poly([[-26,-17],[-17,-24],[9,-29],[24,-25],[28,19],[26,22],[-13,30],[-21,27]],0x693430,ink)
  poly([[-18,18],[25,10],[25,20],[-14,27],[-18,26]],0xf8db96,ink)
  for(let i=0;i<3;i++)s.line(-16,21+2*i,24,14+2*i,i===1?white:0xc78750)
  poly([[7,20],[15,18],[18,30],[13,28],[10,32]],ruby[3],edge)
  s.line(10,21,12,28,ruby[4])
  poly([[-26,-17],[-19,-24],[19,-30],[26,12],[-15,20],[-21,26]],0x7d3029,ink)
  poly([[-19,-23],[17,-29],[24,10],[-13,17]],0xb7452c,0xe47540)
  poly([[-16,-20],[14,-25],[20,8],[-11,14]],0x85352a,0xffb94a)
  poly([[-14,-18],[13,-23],[18,6],[-10,12]],0xa33b2a,0x582529)
  for(let i=0;i<3;i++){
    const x=-25+2*i,y=-14+16*i
    poly([[x,y],[x+5,y-5],[x+6,y-1],[x+1,y+4]],gold[2],edge)
    s.line(x+1,y,x+5,y-3,gold[5])
  }
  for(const [x,y,dx,dy] of [[17,-29,-1,1],[24,10,-1,-1],[-18,-23,1,1],[-13,17,1,-1]]){
    poly([[x,y],[x+10*dx,y-2*dx],[x+2*dy,y+10*dy]],gold[3],gold[0])
    s.line(x,y,x+8*dx,y-1*dx,gold[5])
    s.dot(x+3*dx,y+2*dy,edge)
  }
  rim(2,-5,12,12,copper)
  for(const a of facet(8)){
    const [x,y]=polar(a,10)
    s.line(2,-5,2+x,-5+y,gold[2])
    s.dot(x+2,y-5,gold[5])
  }
  stone(2,-5,5,5,gold)
  s.dot(2,-6,white)
  poly([[15,-6],[24,-7],[26,1],[17,3],[14,0]],gold[3],gold[0])
  s.line(16,-5,23,-6,gold[5])
  stone(19,-2,3,3,sea)
  flash(-8,-11)
}
function bell(){
  rim(0,-24,8,8)
  const cast=[[0,-21],[6,-20],[13,-16],[17,-8],[19,4],[22,10],[27,14],[27,22],[22,25],[0,28]]
  const both=pts=>[...pts,...pts.slice(1,-1).reverse().map(([x,y])=>[-x,y])]
  poly(both(cast),gold[2],ink)
  for(let y=-19;y<=16;y++){
    const i=cast.findIndex(([x,v])=>v>=y)
    const [a,b]=cast[i-1],[c,d]=cast[i]
    const w=Math.round(a+(c-a)*(y-b)/(d-b))-1
    for(let x=-w;x<=w;x++){
      const n=(x/w+1)*.5
      const light=n<.04?2:n<.13?3:n<.24?4:n<.35?5:n<.39?4:n<.56?3:n<.67?2:n<.81?1:n<.92?2:3
      s.dot(x,y,gold[light])
    }
  }
  for(const [y,w] of [[-13,14],[-9,16],[3,19],[10,23],[16,26]]){
    for(let x=-w;x<=w;x++){
      const a=y-3*(x/w)**2
      s.dot(x,a,gold[0]); s.dot(x,a+1,gold[2]); s.dot(x,a+2,x<0?white:gold[3])
    }
  }
  for(let x=-18;x<=18;x++){
    const a=6-3*(x/19)**2
    s.line(x,a,x,a+3,sea[x>6?1:2])
    s.dot(x,a+(x%2===0?0:3),sea[4])
  }
  for(let x=-15;x<=15;x+=6)s.ellipse(x,7-3*(x/19)**2,1,1,gold[4])
  s.ellipse(0,22,27,6,gold[0])
  s.ellipse(0,21,27,5,gold[4])
  s.ellipse(0,22,25,4,ink)
  s.ellipse(1,23,20,2,0x702d28)
  stone(0,25,7,7,copper)
  flash(-9,-7)
}
function sun() {
  for(const [i,t] of facet(16).entries()){
    const n=i%2===0?32:26
    const a=polar(t-.23,18), b=polar(t+.23,18), c=polar(t,n), mid=polar(t,17)
    poly([a,b,c],copper[1],ink)
    poly([mid,a,c],copper[4],copper[0])
    s.line(...mid,...polar(t,n-2),copper[3])
    if(i%2===0) s.line(...polar(t-.085,21),...polar(t,n-2),gold[5])
  }
  rim(0,0,22,22,copper)
  for(const t of facet(12)){
    const a=polar(t,19)
    s.ellipse(...a,2,2,gold[0])
    s.ellipse(a[0],a[1]-1,1,1,gold[4])
  }
  rim(0,0,16,16,gold)
  s.ellipse(0,0,12,12,sea[1])
  for(const a of facet(8)){
    const p=polar(a,12)
    poly([polar(a-.35,6),polar(a+.35,6),p],sea[3],sea[0])
    s.line(...polar(a,6),...p,sea[4])
  }
  stone(0,0,8,8,copper)
  s.ellipse(0,0,5,5,copper[1])
  stone(0,0,4,4,ruby)
  flash(-12,-14)
}
function sash() {
  // Weave a narrow band along a series of quadratic curves.
  function weave(xs,ys,width,start,end,fringe=false) {
    const sample=(a,t)=>a[0]*(1-t)**2+2*t*(1-t)*a[1]+t*t*a[2]
    for(let i=0;i<end;i++){
      const u=i/(end-1), x=Math.round(sample(xs,u)), y=Math.round(sample(ys,u))
      const m=(i+start)%16
      const shade=i<6?-1:(i>=end-5?-1:0)
      for(let j=0;j<=width;j++){
        const d=Math.min(j,width-j)
        const bright=Math.round(1.3*(Math.sin(j*.5+.7)-.3)*.65)
        const n=Math.max(1,Math.min(4,3+bright+shade))
        let c=blue[n]
        if(d<=3) c=d===0?ink:d===2?gold[n]:blue[1]
        else if(m===1||m===14) c=gold[n]
        else if([5,7].includes(Math.abs(m-8)+Math.abs(j-width/2))) c=blue[5]
        else if(m===8&&Math.abs(j-width/2)<3) c=gold[3]
        s.line(x+j,y,x+j,y+1,c)
      }
    }
    const x=xs[2],y=ys[2]
    if(fringe) for(let j=1;j<width;j+=2){
      const size=5+j%3
      s.line(x+j+2,y+size,x+j+1,y+1,ink)
      s.line(x+j+1,y+size,x+j,y+1,j%4==1?gold[4]:gold[2])
    }
  }
  weave([-23,-31,-10],[-21,-32,23],20,0,58,true)
  weave([2,10,5],[-23,9,20],20,12,49,true)
  poly([[-24,-20],[-17,-25],[7,-30],[20,-26],[-9,-9],[-22,-11]],blue[2],ink)
  weave([5,-36,-25],[-28,-11,11],20,8,44,true)
  path([[-22,-8],[-14,-15],[-7,-18],[4,-23],[13,-24]],blue[5])
  path([[0,-10],[3,-12],[10,-9],[19,-13],[28,-20],[28,-17],[19,-8],[9,-4],[2,-7]],gold[3])
  rim(8,-5,10,8)
  stone(8,-5,6,5,ruby)
  flash(4,-11)
}
function whale() {
  rim(2,0,26,26,silver)
  rim(2,0,21,21,gold)
  for(const a of facet(12)){
    const [x,y]=polar(a,23)
    s.ellipse(x+2,y,2,2,silver[0])
    s.ellipse(x+2,y-1,1,1,silver[5])
  }
  poly([[-31,-2],[-29,-8],[-22,-14],[-16,-16],[-6,-16],[5,-12],[13,-4],[17,-4],[22,-11],[16,-15],[13,-22],[23,-20],[26,-16],[32,-23],[32,-12],[28,-8],[25,-7],[23,1],[18,10],[10,14],[1,15],[-11,14],[-20,10],[-27,5]],sea[1],ink)
  poly([[-30,-2],[-27,-8],[-20,-13],[-5,-15],[4,-9],[12,0],[20,-2],[16,8],[6,12],[-12,9],[-21,3]],0x285670)
  poly([[-29,-4],[-23,-11],[-16,-14],[-5,-14],[4,-10],[11,-3],[3,-5],[-5,-9],[-16,-9],[-24,-6]],0x448da1)
  path([[-26,-8],[-20,-12],[-11,-14],[-6,-14]],0xace2da)
  poly([[-29,0],[-21,1],[-9,-1],[0,9],[13,10],[7,13],[-8,13],[-18,10]],silver[4],ink)
  for(let i=0;i<4;i++)s.line(-22+i*4,2,-14+i*4,10+i%2,silver[2])
  s.line(-24,2,-16,1,white)
  s.ellipse(-13,-5,2,2,ink)
  s.dot(-14,-6,white)
  poly([[-3,1],[5,4],[12,17],[9,17],[1,13],[-4,9]],0x184559,ink)
  s.line(-3,4,9,15,0x45949d)
  path([[16,-20],[22,-18],[25,-13],[30,-18],[29,-12]],sea[4])
  for(const [x,y,r] of [[-25,-18,3],[-31,-24,2],[-21,-26,4]])stone(x,y,r,r,silver)
  flash(9,-23)
}
function jade(){
  rim(15,-24,9,9,ruby)
  rim(23,-15,9,9,ruby)
  s.line(22,-21,31,-28,gold[1])
  s.line(23,-21,31,-29,gold[4])
  stone(17,-17,6,6,gold)
  poly([[-30,29],[-26,14],[-26,0],[-21,-13],[-9,-20],[6,-21],[16,-16],[21,-5],[20,5],[14,15],[0,21],[-16,22]],sea[1],ink)
  poly([[-29,27],[-23,13],[-24,-3],[-17,-15],[-9,-18],[5,-19],[14,-15],[-4,5]],sea[3])
  poly([[-24,22],[-13,14],[-1,13],[10,7],[17,-4],[18,4],[12,13],[-1,19],[-17,20]],0x219879)
  poly([[-22,6],[-20,-8],[-16,-14],[-5,-17],[-12,-11],[-15,-2]],sea[4])
  path([[-24,2],[-21,-10],[-16,-15],[-8,-18],[0,-19]],sea[5])
  for(let i=0;i<4;i++){
    const x=-16+7*i,y=13-7*i
    path([[x,y],[x-3,y-9],[x-2,y-14]],sea[1])
    path([[x+1,y],[x-1,y-6],[x-1,y-14]],sea[4])
    path([[x,y],[x+10,y+2],[x+14,y+1]],sea[3])
    path([[x+2,y-1],[x+10,y],[x+14,y-1]],sea[4])
  }
  path([[-26,24],[-1,-1],[12,-12],[17,-18]],gold[0])
  path([[-27,24],[-6,2],[5,-9],[18,-19]],gold[4])
  stone(13,-14,5,5)
  stone(13,-14,3,3,sea)
  flash(-17,-12)
}
// A neck ring of twisted bronze, open at the front, with two round
// terminals. The twist is drawn as alternating light and dark strands.
function torc(){
  const ring=(t,r=1)=>[Math.round(Math.cos(t)*24*r),Math.round(Math.sin(t)*19*r)-3]
  const gap=.62, from=Math.PI*.5+gap, to=Math.PI*2.5-gap, steps=64
  const at=i=>from+(to-from)*i/steps
  for(let i=0;i<=steps;i++){const [x,y]=ring(at(i));s.ellipse(x,y,5,5,ink)}
  for(let i=0;i<=steps;i++){const [x,y]=ring(at(i));s.ellipse(x,y,4,4,copper[1])}
  for(let i=0;i<=steps;i++){
    const t=at(i),[x,y]=ring(t)
    s.ellipse(x,y-1,3,2,[copper[3],copper[2],gold[2],copper[4]][i%4])
  }
  for(let i=1;i<steps;i+=3){
    const t=at(i),[x,y]=ring(t),[u,v]=ring(t+.06)
    s.line(x-1,y-2,u+1,v,gold[4])
  }
  for(const t of [from-.05,to+.05]){
    const [x,y]=ring(t)
    stone(x,y+1,7,7,copper)
    s.ellipse(x,y+1,3,3,copper[1])
    stone(x,y,2,2,gold)
  }
  flash(-15,-20)
}
function seal(){
  for(const d of [-1,1]){
    s.flip=d
    poly([[0,10],[13,5],[26,31],[15,26],[10,32]],d===1?ruby[2]:blue[2],ink)
    s.line(12,9,22,27,d===1?ruby[4]:blue[4])
    s.line(8,10,17,26,gold[3])
  }
  s.flip=1
  for(const a of facet(20)){
    const [x,y]=polar(a,23)
    stone(x,y-4,4,4,copper)
  }
  rim(0,-4,25,25)
  rim(0,-4,20,20,copper)
  const pt=(a,r)=>{const [x,y]=polar(a,r);return [x,y-4]}
  for(const [i,t] of facet(4).entries()){
    const c=[ruby,blue,sea,gold][i]
    const b=t+Math.PI*.5
    poly([[0,-4],pt(t,17),pt(t+.39,17),pt(t+.78,17),pt(t+1.18,17),pt(b,17)],c[2],c[0])
    poly([pt(t+.45,5),pt(t+.58,13),pt(t+.96,13),pt(t+1.1,4)],c[4])
    poly([pt(t,21),pt(t+.79,7),[0,-4],pt(t-.79,7)],gold[2],gold[0])
    s.line(...pt(t,20),0,-4,gold[5])
  }
  stone(0,-4,7,7)
  stone(0,-4,5,5,sea)
  flash(-14,-21)
}
for (const [i,draw] of [amber,ledger,bell,sun,sash,whale,jade,torc,seal].entries()) {
  s.frame(i)
  draw()
}
s.save('relics')
