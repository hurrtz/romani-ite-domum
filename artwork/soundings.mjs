// The pilots' book. All five shorelines are plotted on top of the sea
// by the game using the actual terrain function for the voyage.
import { Sheet, tint, palette, pick, rnd, reseed } from './pixels.mjs'

reseed(210118)
const s=new Sheet(292,302,1,1)
const gold=palette('532f37 94502f c37c32 ebb74b f7dc7d fff1b9 fff8dd')
const shoal=palette('0c2e41 113b50 104359 135467 166679 197589 248696 42949a 60a5a1 99c5ad')
const ink=0x202339
const path=(a,k)=>a.slice(1).forEach((p,i)=>s.line(...a[i],...p,k))
const point=(x,y,r,a)=>[x+Math.round(r*Math.cos(a)),y+Math.round(r*Math.sin(a))]
function sea(){
  for(let y=1;y<301;y++){
    const ridge=Math.sin(y*.75)*.22
    for(let x=1;x<291;x++){
      const n=Math.sin(.03*x+.05*y+1.6)+Math.sin(-x*.075+y*.05)+Math.cos(x*.054+y*.14)+.46*Math.cos(x*.08-y*.31)
      const edge=Math.min(x,y,292-x,302-y)
      const level=Math.round(3.1+n*.33+ridge+rnd(0,40)*.019-Math.max(0,12-edge)*.26)
      s.dot(x,y,tint(shoal[Math.max(0,level)],rnd(-3,3)))
    }
  }
  for(let i=0;i<180;i++){
    const x=rnd(13,270),y=rnd(12,285),w=rnd(2,5)
    for(let r=0;r<3;r++) {
      const t=x+rnd(-w,w)
      s.line(t,y+r*2,t+w,y+r*2,r===0?shoal[5]:shoal[2])
    }
  }
  // Old courses and soundings.
  for(let i=0;i<16;i++){
    const angle=Math.PI*i/16
    for(let j=40;j<440;j++){
      const [x,y]=point(241,45,j,angle)
      if(x>9&&x<284&&y>9&&y<295)s.dot(x,y,shoal[5])
    }
  }
  for(let i=0;i<3;i++){
    for(let t=0;t<270;t+=.25){
      const x=14+t,y=269-t*.93-28*i+16*Math.sin(.015*t+1)
      if(y>12&&Math.round(x)%5<3)s.dot(x,y,shoal[2])
    }
  }
  for(let i=0;i<86;i++){
    const x=rnd(13,269),y=rnd(13,284)
    for(let r=0;r<2;r++){
      const d=rnd(2,6)
      path([[x+r*7,y],[x+2+r*7,y-1],[x+4+r*7,y-2],[x+6+r*7,y]],pick([shoal[6],shoal[5],shoal[2]]))
      s.line(x+d,y+2,x+d+3,y+2,shoal[2])
    }
  }
}
function rose(x,y) {
  function circle(r,color){
    for(let i=0;i<360;i++)s.dot(...point(x,y,r,i*Math.PI/180),color)
  }
  for(const [r,c] of [[27,1],[26,3],[24,3],[19,4],[12,2]])circle(r,gold[c])
  for(let i=0;i<32;i++){
    const ang=Math.PI*i/16
    s.line(...point(x,y,20,ang),...point(x,y,24,ang),gold[i%2===0?5:1])
  }
  for(const adjacent of [1,0]){
    for(let i=adjacent;i<8;i+=2){
      const theta=Math.PI*i/4
      const xy=(r,v)=>point(x,y,r,theta+v)
      const end=xy(adjacent?22:34,0),left=xy(7,-.85),right=xy(7,.85)
      s.poly([[x,y],left,end,right],gold[2],ink)
      s.poly([[x,y],left,end],gold[5],gold[3])
      s.line(x,y,...end,gold[1])
    }
  }
  s.ellipse(x,y,6,6,ink)
  s.ellipse(x,y,5,5,gold[4])
  s.ellipse(x,y,4,4,0xa4482c)
  s.ellipse(x-1,y-1,2,2,0xe4753b)
  s.dot(x-2,y-2,gold[6])
}
function whale(x,y){
  const water=palette('163244 1b4860 2c6577 48959a 77bfb5 add9bc d7ecd1')
  const a=palette('1d233b 273356 394b6a 52778c 7ca3a9 aac7b7 dfe0b0')
  const poly=(ps,c,b)=>s.poly(ps.map(([u,v])=>[x+u,y+v]),c,b)
  for(let i=0;i<40;i++){
    const u=x+rnd(-48,43),v=y+rnd(-1,13)
    s.line(u,v,u+rnd(2,8),v,pick(water.slice(1,5)))
  }
  poly([[11,-4],[23,-2],[32,-6],[35,-13],[28,-14],[24,-18],[22,-23],[30,-21],[36,-22],[41,-19],[47,-24],[54,-24],[51,-18],[46,-13],[41,-11],[40,-4],[35,3],[16,8]],a[2],ink)
  poly([[26,-20],[36,-20],[41,-17],[46,-22],[52,-23],[45,-17],[42,-14],[39,-15],[35,-17]],a[4])
  poly([[11,-2],[24,-3],[31,-6],[38,-14],[34,-6],[28,0],[12,6]],a[3])
  poly([[-46,1],[-45,-6],[-37,-12],[-26,-15],[-21,-17],[-12,-17],[-6,-14],[3,-12],[10,-6],[19,-5],[29,-2],[28,5],[2,9],[-27,8],[-41,5]],a[2],ink)
  poly([[-43,-5],[-38,-10],[-24,-14],[-20,-16],[-13,-16],[-9,-13],[4,-9],[11,-4],[-14,-8],[-30,-8]],a[3])
  poly([[-41,-8],[-33,-12],[-17,-15],[-9,-12],[-23,-13]],a[4])
  poly([[-44,0],[-28,1],[-18,4],[-2,5],[22,3],[17,7],[-24,9],[-41,5]],a[5],ink)
  for(let j=0;j<7;j++)s.line(x-37+j*4,y+2+j*.4,x-34+j*4,y+5+j*.35,a[3])
  s.ellipse(x-25,y-3,3,2,ink)
  s.dot(x-26,y-4,a[6])
  s.line(x-29,y-6,x-27,y-7,a[4])
  poly([[-8,-5],[-6,-1],[-3,5],[5,11],[10,10],[6,5],[4,0],[9,-1]],a[1],ink)
  poly([[-6,-5],[-3,2],[5,8],[0,-3]],a[3])
  for(let j=0;j<45;j++){
    const u=x+rnd(-45,34),v=y+rnd(5,11)
    if(u>=x-5&&u<x+12)continue
    s.line(u,v,u+rnd(2,6),v,pick(water.slice(1,5)))
  }
  for(let j=0;j<2;j++){
    for(let i=0;i<14;i++){
      const u=x+(j===0?-49:40)+rnd(-3,4),v=y+rnd(-3,6)
      s.line(u,v,u+rnd(1,3),v,pick(water.slice(3,7)))
    }
  }
  for(let i=0;i<8;i++){
    const side=i%2===0?1:-1
    for(let t=0;t<17;t++){
      const dx=side*t*(.52+i*.06),dy=-t*(2+i*.14)+t*t*.114
      s.dot(x-19+dx,y-17+dy,pick(water.slice(3,7)))
    }
  }
  for(let i=0;i<20;i++)s.dot(x-19+rnd(-12,10),y-rnd(21,35),pick(water.slice(3)))
}
function edging(){
  for (const [w,h] of [[1,1],[1,-1],[-1,1],[-1,-1]]){
    const xy=(a,b)=>[w===1?a:291-a,h===1?b:301-b]
    for(const [j,color] of [[1,ink],[2,gold[2]],[3,gold[4]],[4,ink],[6,gold[1]],[7,gold[3]],[8,ink]]){
      s.line(...xy(j,j),...xy(146,j),color)
      s.line(...xy(j,j),...xy(j,151),color)
    }
    for(let i=9;i<=147;i+=9) {
      s.line(...xy(i,3),...xy(i,6),gold[2])
      s.line(...xy(3,i),...xy(6,i),gold[2])
    }
    s.poly([xy(1,1),xy(17,1),xy(16,6),xy(6,16),xy(1,17)],gold[2],ink)
    path([xy(2,16),xy(2,2),xy(16,2)],gold[4])
    s.ellipse(...xy(7,7),4,4,ink)
    s.ellipse(...xy(7,7),3,3,gold[4])
    s.ellipse(...xy(7,7),2,2,0xaa4630)
    s.dot(...xy(6,6),gold[5])
  }
}
sea()
rose(241,45)
whale(214,265)
edging()
s.save('soundings')

// One folded sheet behind the chapter letter, printed at twice size.
// A pale centre keeps dark body type readable above a changing sky.
const leaf=new Sheet(292,98,1,1)
const tears=[13,14,46,87,88,103,143,144,159,165,223,224,225,249,250,265]
for(let y=2;y<96;y++){
  const left=3+Math.round(Math.sin(y*.08))+rnd(0,1)
  for(let x=left;x<291-left;x++){
    let top=3+Math.round(Math.sin(x*.034))+rnd(0,1)
    if(tears.includes(x))top+=rnd(1,3)
    const edge=Math.min(y-top,94-y+(x%61===3?-1:0),x-left,290-left-x)
    if(edge<0)continue
    const fold=Math.min(Math.abs(x-144),Math.abs(y-48))
    const grain=rnd(-5,5)+Math.round(Math.sin(x*.14-y*.19)*1.5)
    let paper=0xffe6af
    if(edge<=7)paper=[ink,0xab6839,0xc58244,0xd89953,0xeeb266,0xeec47c,0xf5cc81,0xfadb9b][edge]
    else if(fold<5)paper=[0xf1d095,0xf5dba4,0xffebb2,0xffecb2,0xffe7b0][fold]
    leaf.dot(x,y,tint(paper,grain))
  }
}
for(const [x,y] of [[15,14],[277,14],[15,83],[277,83]]){
  const u=x<145?1:-1,v=y<49?1:-1
  const p=(a,b)=>[x+a*u,y+b*v]
  leaf.poly([p(-4,1),p(1,-4),p(6,1),p(1,6)],0x97442b)
  leaf.poly([p(-2,1),p(1,-2),p(4,1),p(1,4)],gold[4])
  leaf.line(...p(5,-1),...p(35,-1),gold[2])
  leaf.line(...p(-1,5),...p(-1,19),gold[2])
  leaf.line(...p(8,1),...p(20,1),gold[3])
  leaf.dot(...p(1,1),gold[1])
}
leaf.save('vellum')
