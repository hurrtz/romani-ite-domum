// Small plants remain buildable. Distinguish places by flower, leaf and
// prevailing wind at the same scale as the canopies above them.
import {palette, random, pick, rnd, reseed} from './pixels.mjs'

const ink=0x263336
const sun=palette('422a2e 71402e 9d5a31 c28732 e2a943 fdcb62 ffe18c')
const shore=palette('1b3634 235043 307242 4e8c40 839f38 abc841 ded768')
const tau=2*Math.PI

function shade(s,x,y,r){
  s.ellipse(x+3,y+1,r+2,r*.33,ink,65)
  for(let i=0;i<r*3;i++){
    const a=random()*tau,d=random()*r
    const u=x+d*Math.sin(a),v=y+.32*d*Math.cos(a)
    s.stroke(u-2,v,u+2,v,pick([ink,0x443329,0x5e5727]),rnd(77,154))
  }
}

function reed(s,x,y,fan){
  shade(s,x,y,14)
  for(let i=0;i<32;i++){
    const u=x+rnd(-10,10),v=y+rnd(-3,2)
    const h=rnd(6,23), bend=fan?rnd(-6,4):rnd(6,13)
    const p=u+bend*.28, q=v-h*.72
    const a=u+bend,b=v-h
    const c=fan?shore:sun
    s.line(u,v,p,q,c[1])
    s.stroke(p,q,a,b,c[3])
    s.stroke(u-.5,v,p-.5,q,c[4])
    if(i%3!==0||h<12)continue
    for(let k=0;k<8;k++){
      const e=a+(fan?rnd(-5,5):rnd(1,4))
      const top=b+(fan?.66*Math.abs(e-a)+random()-1:rnd(-2,1))
      s.stroke(a,b,e,top,c[rnd(3,6)])
      s.speck(e,top-.5,c[5])
    }
  }
}

function fallen(s){
  shade(s,0,1,16)
  const c=palette('413739 654834 90664a ad8358 cfa671 f2cc84 ffe4ac')
  for(const [x,y,a,b,w] of [[-18,3,7,-4,2],[-9,1,-17,-5,1],[5,-3,19,-2,1],[5,-4,9,-9,1]]){
    s.poly([[x,y-w],[a,b-.5],[a,b+1],[x,y+w]],c[2],c[0])
    s.line(x,y,a,b,c[4]);s.stroke(x,y-w,a,b-.5,c[5])
    s.stroke(x+3,y+1,a-3,b+1,c[3])
  }
  for(let j=0;j<12;j++){
    const x=rnd(-18,20),y=rnd(1,7)
    s.ellipse(x,y,1.5,.7,c[0])
    s.stroke(x-1,y-.4,x+.5,y-.4,pick(c.slice(3)))
  }
}

export function undergrowth(s){
  reseed(13270)
  s.frame(2);reed(s,-9,-3,false);reed(s,10,2,false)
  s.frame(3);reed(s,-9,-3,true);reed(s,8,2,true)
  s.frame(14);fallen(s)
}
