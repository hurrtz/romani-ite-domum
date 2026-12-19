import {palette} from '../pixels.mjs'
import {Ink,local,add,mix,mul,sub,unit} from './ink.mjs'

// Warm outlines and cool occlusion in the folds. Each dye includes the
// deep seam colour, two shadows, the local colour, light and glint.
const red=palette('421c32 652139 90273b b4363f dc5143 ff8661')
const wine=palette('321c32 4e2034 751e38 9b2940 c44251 ef675b')
const blue=palette('1d2332 172f40 16485a 116772 299791 57c5ad')
const pine=palette('1b2034 192b41 233f51 2a5765 39717a 659598')
const ochre=palette('68302b 8a3c24 b85726 d77b2a f0a339 ffd167')
const gold=palette('693224 8e4924 b36a23 e9a23c ffd768 fff2ae')
const flax=palette('693537 986051 b98966 e5b67c ffdda2 fff0cd')
const hide=palette('35202b 4b2531 68332b 91472b bc6933 e8984a')
const boot=palette('251b27 39202c 4d292b 6d372d 8f4b30 c2713c')
const chestnut=palette('321d29 481f29 6b2c25 8f3720 b15728 e98b42')
const silver=palette('332439 483b50 62576b 8b8492 bcbac1 f5eade')
const black=palette('211927 271e2b 332939 423343 564251 795d60')
const sun=palette('632731 8e3932 b95837 e5814f ffaa68 ffd294')
const warm=palette('713033 924237 c16449 e58a60 ffb67d ffdeb0')
const olive=palette('592532 74302e 9d4731 bd603b e18a55 f9b971')

export const designs=[
  {id:0,cloth:red,trim:flax,scarf:wine,hair:chestnut,skin:sun,girth:1.18,hem:12,beard:true},
  {id:1,cloth:blue,trim:gold,scarf:flax,hair:silver,skin:warm,girth:.92,hem:23,bun:true},
  {id:2,cloth:ochre,trim:wine,scarf:pine,hair:black,skin:olive,girth:.91,hem:10,cap:true},
]
const sides=[-1,1]
const raise=(p,y)=>add(p,[0,-y,0])

function head(r,p,d){
  const {hair,skin,bun,cap,beard}=d
  // A slightly raised chin keeps both eyes and the mouth visible under
  // a pitched camera. The crouch still follows the rig's full head turn.
  const [u,v,w]=p.Rh
  const centre=raise(p.headC,cap?1.4:2.25)
  const at=local(centre,[u,add(v,mul(w,-.34)),add(w,mul(v,.34))])
  const ball=(x,y,z,rx,ry,rz,colour)=>r.ball(at(x,y,z),rx,ry,rz,colour)
  r.group=4
  r.ball(centre,6.6,7.3,6.6,skin)
  ball(0,-2.5,2,5.4,5.1,5,skin)
  for(const s of sides){
    ball(s*6.3,-1,0,1.65,2.4,1.5,skin)
    if(bun)ball(s*6.8,-3,0,1,1.5,1,gold)
  }
  // Place the eye sockets, brows, nose and lip in the head's own axes.
  // Their positions are stable even while the chest twists during a step.
  for(const s of sides){
    const x=2.8*s
    ball(x,.2,6,1.65,1.3,1.2,skin[2])
    if(!p.blink){
      ball(x,.22,6.65,1.7,1.05,1,flax[5])
      ball(x,.1,7.23,1,1.25,1,0x2a1923)
    }
    r.cord(at(1.35*s,2.2,6.35),at(4.2*s,2,5.65),.75,hair[1])
    if(p.blink)r.cord(at(x-1,.1,6.85),at(x+1,.1,6.85),.68,hair[0])
  }
  ball(0,-1.15,7,1.55,1.8,1.9,skin)
  ball(-.3,-.9,8.35,.86,.86,.86,skin[5])
  ball(0,-3.55,6.8,1.58,.65,.95,bun?0xaa3e39:0x792834)
  if(!beard)ball(.3,-4.9,6.1,1.95,.8,1,skin[4])
  if(beard){
    ball(0,-5,2,6.9,5.2,5.8,hair)
    for(const s of sides){
      ball(s*5,-3,2,2.5,4.2,3.8,hair)
      r.cord(at(.2*s,-2.8,7.5),at(3.35*s,-4,6.25),1.25,hair)
      ball(s*3.1,-6.2,4,2.6,3.15,2.95,hair)
    }
    ball(0,-7.65,5,3.4,4.2,2.65,hair)
    ball(0,-4.4,7.6,1.85,.64,.65,hair[0])
  }
  r.group=5
  ball(0,3.8,-1.8,7.55,5.9,7.3,hair)
  ball(0,-.8,-4.1,6.9,5.6,5.3,hair)
  for(const s of sides){
    ball(s*5.7,2.2,1.2,2.3,3.2,3,hair)
    ball(s*4.8,3.7,3,2.5,2.6,2.5,hair)
  }
  if(bun){
    ball(0,7.2,-4.8,4.9,2.7,4.9,gold)
    ball(.3,10.2,-5.7,5.5,4.8,5.4,hair)
    ball(1.9,10.6,-5.3,3.3,3.5,3.4,hair)
    for(const s of sides)r.cord(at(s*5,3.5,3.9),at(s*1,7,3.5),1.5,hair)
    ball(-4.3,7,-4,1.4,1.7,1.6,gold)
  }else if(cap){
    ball(0,6.3,-.4,8.1,5.8,8.2,wine)
    ball(-2.7,8.3,1.5,6.9,3.45,5.7,wine)
    ball(-6.35,7.2,5.1,5.4,2.95,4.25,red)
    ball(-9.45,6.25,6.4,3.35,2.5,2.8,wine)
    r.fabric([[at,3.4,8,7.8],[at,4.5,8.5,8.4,boot],[at,5.4,8.3,8.3,red]])
    ball(6.7,4.4,4.4,1.55,1.7,1.8,gold)
    for(let i=-2;i<=2;i++)ball(2.2*i,3+Math.abs(i)*.15,5.45-.43*i*i,1.7,1.9,2,hair)
  }else{
    for(let i=0;i<10;i++){
      const a=i*Math.PI/5
      ball(Math.sin(a)*5.5,5.4+(i%2),Math.cos(a)*5.2,2.8,2.8,2.8,hair)
    }
    r.fabric([[at,2.75,8.1,7.7],[at,4.5,8.4,8.25,flax],[at,5,8.2,7.9,hide]])
    ball(-7.3,3.6,-2,2.25,1.9,2.65,flax)
    r.cord(at(-7.5,3,-2),at(-8,-4.75,-7),1.42,flax)
    r.cord(at(-7.5,3,-2),at(-9.5,-1.7,-9),1.11,flax)
  }
}

const cross=([x,y,z],[u,v,w])=>[y*w-z*v,z*u-x*w,x*v-y*u]

// Local coordinates along a shin or forearm. A buckle is on the outside
// of the limb, even seen from the back or during the return swing.
function limb(a,b,out){
  const down=unit(sub(b,a)),across=unit(cross(out,down)),outer=cross(down,across)
  return (t,x=0,z=0)=>add(mix(a,b,t),add(mul(outer,x),mul(across,z)))
}

function legs(r,p,d,body){
  for(const side of ['L','R']){
    const {knee,ankle,foot}=p[side],hip=body[side].hip,w=d.girth
    const sign=side==='L'?1:-1,front=unit(body.Rp[2])
    const shin=limb(knee,ankle,mul(body.Rp[0],sign))
    r.group=side==='L'?6:7
    if(!d.bun){
      r.cord(hip,mix(hip,knee,.54),4.15*w,d.skin,3.98*w)
      r.cord(mix(hip,knee,.54),knee,3.98*w,d.skin,2.52*w)
      const kneecap=add(knee,mul(front,1.35))
      r.ball(kneecap,2.1*w,2.52*w,2.1*w,d.skin)
    }
    const calf=add(shin(.32),mul(front,-.5))
    r.cord(d.bun?shin(.12):knee,calf,2.45*w,d.skin,3.04*w)
    r.cord(calf,ankle,3.04*w,d.skin,1.68*w)
    const cuff=d.beard?.42:d.cap?.55:.75
    r.cord(shin(cuff),ankle,3.04*w,boot,2.21*w)
    r.cord(shin(cuff),shin(.85),2.88*w,hide,2.47*w)
    r.cord(shin(cuff,-3*w),shin(cuff,3*w),1.04,boot)
    r.cord(shin(cuff+.03,3*w),shin(cuff+.07,3*w),.85,d.beard?gold:hide)
    // The sandal and heel roll on the original planted foot. The
    // toe projects beyond the instep and the sole has a dark edge.
    const at=local(ankle,foot)
    r.cord(at(0,-2.36,-1.7),at(0,-2.32,5.1),1.89,boot,2.34)
    r.cord(at(0,-1.52,-1.6),at(0,-1.38,4.9),2.24,hide,2.41)
    r.cord(at(0,-.1,-.95),at(0,-.78,4.6),2.42,d.beard?boot:d.skin,2.17)
    for(const z of [1.1,3.65]){
      const mid=at(0,z>2?1.18:1.75,z)
      for(const x of sides)r.cord(at(x*2.08,-1.55,z-.6),mid,.8,z>2?boot:hide)
    }
  }
}

function tunic(r,p,d){
  const {girth:w,cloth,trim,hem}=d
  const upper=local(p.base,p.Rs),belt=local(p.waist,p.Rp)
  const hips=local(p.hips,p.Rp)
  r.group=2
  r.ball(p.waist,8*w,6,6*w,cloth)
  // Follow the thighs when crouching. While walking let the two sides
  // of the skirt meet below the knees and hang free of the stride.
  const forward=mix(p.L.knee,p.R.knee,.5)
  const squat=Math.max(0,Math.min(1,(p.hips[1]+31)/10))
  const hang=add(p.hips,[0,.866*hem,-.5*hem])
  const edge=mix(hang,mix(p.hips,forward,Math.min(1,hem/18)),d.bun ? .18+.8*squat : .54+.44*squat)
  const depth=d.bun?12.3:10.15
  const hemAt=local(edge,p.Rp),flare=(d.bun?13:10.1)*w
  r.fabric([
    [upper,13,3,3],[upper,10.5,9*w,6,cloth],[upper,6,9.3*w,6.5*w,cloth,.25],
    [upper,0,8.4*w,6.25*w,cloth,.15],[belt,0,8*w,6*w,cloth],
    [hips,0,8.75*w,6.6*w,cloth,.28],[hemAt,4,flare-.6,depth-.5,cloth,.62],
    [hemAt,3,flare-.2,depth-.15,trim,.7],[hemAt,1.7,flare,depth,cloth,.72],
    [hemAt,.1,flare,depth+.12,trim,.65],[hemAt,-.7,flare-.15,depth,cloth[1],.58],
    [hemAt,-.8,.1,.1,cloth[0]],
  ],8)
  for(const s of sides){
    const x=4.3*s
    r.cord(upper(x,9,5.5*w),upper(x,1,5.7*w),.85,d.beard?flax:trim[2])
    if(d.beard)r.cord(hips(x,0,5.9*w),hemAt(x,3.3,depth-1.6),.9,flax)
  }
  for(const z of [1,-1]){
    const a=upper(-6,11,z*4.5),b=upper(0,4,z*6.6*w),c=belt(5,1,z*5)
    r.cord(a,b,1.83,hide);r.cord(b,c,1.83,hide)
  }
  r.group=3
  r.fabric([[belt,2,8.1*w,6.4*w],[belt,1.6,8.5*w,6.7*w,hide],
    [belt,-1.2,8.7*w,6.95*w,boot],[belt,-1.85,8.6*w,6.85*w,hide]])
  r.ball(belt(0,0,7*w),2.3,2.05,1.3,gold)
  r.ball(belt(0,0,8*w),1.12,.93,.6,boot)
  const bag=belt(7.7*w,-3.6,3.9)
  r.ball(bag,3.8,4.8,3.05,boot)
  r.ball(belt(8*w,-2.4,4.6),3.65,2.65,3,hide)
  r.ball(belt(9*w,-3,7.1),1.03,1.15,.88,gold)
  const at=local(p.neck,p.Rs)
  r.cord(p.neck,p.headC,4.35,d.skin)
  r.ball(at(0,-3.55,0),9.1*w,3.55,6.7,d.scarf)
  for(const s of sides){
    r.cord(at(7.1*s,-2.8,1.3),at(1,-6.5,6.9),2.22,d.scarf)
    if(d.cap)r.cord(at(7*s,-3,-1),at(0,-10,-6.7),3.25,d.scarf)
  }
  r.ball(at(-4.6,-5.1,6.25),2.4,2.35,2.1,gold)
  r.ball(at(-4.6,-5.1,7.95),1.15,1.18,.98,red)
}

// The short shoulder mantle is pinned beside the neck. Its free edge
// falls under gravity even when the hips roll forward in a squat.
function mantle(r,p){
  const shoulder=local(p.neck,p.Rs),hip=local(p.hips,p.Rp)
  const sway=(p.L.ankle[1]-p.R.ankle[1])*.18
  r.group=12
  const folds=[]
  for(let i=0;i<=12;i++){
    const u=i/12,x=2*u-1,fold=i%2
    const a=shoulder(7.5*x,-2,-5.7+3*x*x)
    const b=hip(10*x-1,-1.5,-10+3*x*x+fold)
    const fall=14-5*x-fold
    const c=add(hip(11*x+sway-1,-1.5,-12+4*x*x+fold*1.35),[0,.866*fall,-.5*fall])
    folds.push([a,b,mix(b,c,.8),mix(b,c,.89),c].map(v=>[...v,.26-.46*x-.46*fold]))
  }
  for(let i=0;i<12;i++){
    const a=folds[i],b=folds[i+1]
    for(const [j,colour] of [pine,pine,ochre,pine].entries()){
      r.triangle(a[j],b[j],a[j+1],colour)
      r.triangle(b[j],a[j+1],b[j+1],colour)
    }
  }
}

function fingers(r,el,hand,out,sign,d,free){
  const at=limb(el,hand,out),skin=d.skin,w=d.girth
  // The heel of the palm narrows at the wrist. The fingers curl
  // around a load and open slightly at the end of a relaxed hand.
  const length=Math.max(5,Math.hypot(...sub(hand,el)))
  const palm=(y,x,z)=>at(1+y/length,x*w,z*w*sign)
  r.cord(palm(-2.2,0,0),palm(.6,0,0),1.82*w,skin,2.52*w)
  for(const i of [-1,0,1]){
    const z=i*1.52
    r.cord(palm(.55,free?1.34:1.99,z),palm(2.22+(free?.56:0)-Math.abs(i)*.45,.42,z),1.18*w,skin,.96*w)
  }
  r.cord(palm(-1.25,-.6,1.65),palm(.7,-1.5,2.15),1.36*w,skin,1.05*w)
}

function arms(r,p,d,free,body){
  for(const side of ['L','R']){
    const a=p[side],w=d.girth,sign=side==='L'?1:-1
    const out=mul(body.Rs[0],sign)
    const sh=body[side].sh
    let {el,hand}=a
    if(free){
      // Keep the swing relative to its shoulder. The pleated skirt
      // needs more clearance at the hip than either short tunic.
      const offset=mul(out,d.bun?1.12:d.beard?.69:.58)
      const reach=add(sub(sh,a.sh),offset)
      el=add(el,reach)
      hand=add(hand,add(reach,mul(offset,.34)))
    }
    const upper=limb(sh,el,out),lower=limb(el,hand,out)
    r.group=side==='L'?8:9
    // A rolled sleeve falls short of the biceps. Leave a slim elbow
    // between the upper arm and the fuller part of the forearm.
    r.cord(sh,upper(.6),3.12*w,d.skin,3.02*w)
    r.cord(upper(.58),el,3.02*w,d.skin,2.04*w)
    r.cord(sh,upper(.24),4.59*w,d.cloth,4.11*w)
    r.cord(upper(.28),upper(.35),4.13*w,d.trim,4.07*w)
    r.cord(sh,upper(.19),4.62*w,d.cloth,4.23*w)
    r.group=side==='L'?10:11
    r.cord(el,lower(.25),2.06*w,d.skin,2.69*w)
    r.cord(lower(.25),hand,2.69*w,d.skin,1.57*w)
    if(d.bun){
      r.cord(lower(.67),lower(.71),2.38*w,hide)
      r.cord(lower(.78),lower(.8),2.25*w,gold)
    }else{
      const start=d.cap?.53:.36
      r.cord(lower(start),lower(.74),2.92*w,boot,2.18*w)
      r.cord(lower(start+.09),lower(.66),2.86*w,hide,2.42*w)
      r.ball(lower(.59,2.59*w),.86,.86,.86,d.beard?gold:ochre)
    }
    fingers(r,el,hand,out,sign,d,free)
  }
}

export function paint(p,design,free=false,body=p,reach=p){
  const r=new Ink()
  legs(r,p,design,body)
  // A swinging knee can push a fold but cannot cut through the fabric.
  for(let i=0;i<r.z.length;i++)r.z[i]-=22
  tunic(r,body,design)
  if(design.cap)mantle(r,body)
  arms(r,reach,design,free,body)
  head(r,{...body,blink:p.blink},design)
  return r
}
