// Small plants remain buildable. Distinguish places by flower, leaf and
// prevailing wind at the same scale as the canopies above them.
import {palette, random, pick, rnd, reseed} from './pixels.mjs'

const ink=0x263336
const moss=palette('1d3430 234833 396738 618535 8ea036 b8c546 d8e665')
const heath=palette('432537 783b59 9b466e c45789 dd77aa ff9fc6 ffcfce')
const aloe=palette('1d3034 22453e 256651 428452 84ab51 b7ce65 dbe885')
const sun=palette('422a2e 71402e 9d5a31 c28732 e2a943 fdcb62 ffe18c')
const blue=palette('242c47 2b4070 50519b 716bd6 9899ef b4c6ff d9e8ff')
const shore=palette('1b3634 235043 307242 4e8c40 839f38 abc841 ded768')
const fire=palette('542337 91242a ab3623 d34620 f26a1c ffb634 ffd261')
const tau=2*Math.PI

function shade(s,x,y,r){
  s.ellipse(x+3,y+1,r+2,r*.33,ink,65)
  for(let i=0;i<r*3;i++){
    const a=random()*tau,d=random()*r
    const u=x+d*Math.sin(a),v=y+.32*d*Math.cos(a)
    s.stroke(u-2,v,u+2,v,pick([ink,0x443329,0x5e5727]),rnd(77,154))
  }
}

function shrub(s,x,y,r,c,n){
  shade(s,x,y,r)
  for(let i=0;i<n;i++){
    const dx=Math.cos(i*2.39)*r*random(),dy=Math.sin(i*2.39)*3
    const base=x+dx,ht=(r*.88-Math.abs(dx)*.34)*(.56+.62*random())
    const end=base+rnd(-3,4),top=y+dy-ht
    s.stroke(base,y+dy,end,top,moss[0])
    for(let j=0;j<ht;j++){
      const side=j%2?1:-1
      const u=base+(end-base)*j/ht,v=y+dy-j
      s.stroke(u,v,u+side*2,v-2,pick(moss.slice(1,5)))
      if(j>ht*.64 && random()>.18){
        s.ellipse(u,v,1.3,1,c[1])
        s.line(u-1,v-.5,u+.5,v-1,c[rnd(3,5)])
        s.speck(u,v-1.6,c[6])
      }
    }
  }
}

function spear(s,x,y,r,c){
  shade(s,x,y,r)
  for(let i=0;i<14;i++){
    const d=i*2.4
    const a=r*(.69+.38*random())
    const u=x+Math.sin(d)*a, v=y-a*(.44+Math.cos(d)*.39)+rnd(-2,2)
    const m=x*.48+u*.52,n=y*.52+v*.48-a*.26
    s.poly([[x,y],[m-1.7,n],[u,v],[m+1.5,n+2]],c[i%3+2],c[0])
    s.stroke(x,y,m-1,n+.5,c[4])
    s.stroke(m-1,n+.5,u,v,c[5])
    s.speck(u,v,c[6])
  }
}

function spike(s,x,y,h,c){
  const u=x+2
  s.line(x,y,u,y-h,moss[1]);s.stroke(x-.5,y,u-.5,y-h,moss[4])
  for(let i=0;i<h*.66;i++){
    const d=i%2?1:-1
    const v=y-h+i*.54,w=1+i*.11
    s.line(u-.3,v,u+w*d,v+1,c[1])
    s.line(u,v-.44,u+w*d,v,c[rnd(3,5)])
    s.speck(u+w*d,v-.5,c[6])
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
  s.frame(0);shrub(s,-7,-3,15,heath,36);shrub(s,7,5,11,heath,24)
  s.frame(1);spear(s,7,-3,15,aloe);spike(s,7,-3,24,fire);spear(s,-9,3,9,aloe)
  s.frame(2);reed(s,-9,-3,false);reed(s,10,2,false)
  s.frame(3);reed(s,-9,-3,true);reed(s,8,2,true)
  s.frame(4);shrub(s,0,1,18,sun,52)
  s.frame(5);shrub(s,0,0,13,moss,24)
  for(let i=0;i<12;i++)spike(s,rnd(-12,10),rnd(-4,4),rnd(8,21),blue)
  s.frame(10);spear(s,-6,0,13,aloe);spear(s,7,4,11,sun);spear(s,-17,5,7,aloe)
  s.frame(12);spear(s,-5,2,11,shore);spear(s,6,2,12,shore)
  for(let i=0;i<8;i++){
    const x=rnd(-11,11),y=rnd(-20,-8)
    s.stroke(x,1,x,y,shore[4])
    for(let j=0;j<4;j++){
      const a=x-2+j,b=y+Math.abs(j-2)*.7
      s.line(x,y+1,a,b-3,blue[j+2]);s.speck(a,b-3,blue[6])
    }
    s.dot(x,y,0xffcb43)
  }
  s.frame(14);fallen(s)
}
