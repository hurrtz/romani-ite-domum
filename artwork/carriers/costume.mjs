import {heel,toe} from './stride.mjs'
import {flatPalette as palette,Ink,local,add,mix,mul,sub,unit} from './ink.mjs'

// Use the three middle values (2–4) on surfaces. The seam, deep shade
// and pinpoint light are reserved for drawn accents.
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

const moss=palette('1e272c 273c35 3d5941 608844 86ab54 b7cf77')
const plum=palette('311d35 542541 72304f 984567 c76584 e8939a')
const lapis=palette('1b1d38 292956 384579 415da0 6088ce 85b4e8')
const bronze=palette('413031 624137 8c5c37 b58544 e5ad54 ffd68a')
export const designs=[
  {id:0,cloth:red,trim:flax,scarf:wine,hair:chestnut,skin:sun,girth:1.18,hem:12,beard:true},
  {id:1,cloth:blue,trim:gold,scarf:flax,hair:silver,skin:warm,girth:.92,hem:23,bun:true},
  {id:2,cloth:ochre,trim:flax,scarf:plum,hair:black,skin:olive,girth:.91,hem:14,cap:true},
  {id:3,cloth:plum,trim:flax,scarf:wine,hair:black,skin:sun,girth:.94,hem:21,bun:true,braid:true},
  {id:4,cloth:moss,trim:gold,scarf:flax,hair:chestnut,skin:olive,girth:1.04,hem:19,bun:true,veil:true},
  {id:5,cloth:lapis,trim:flax,scarf:blue,hair:silver,skin:sun,girth:1.05,hem:14,beard:true,curl:true},
  {id:6,cloth:flax,trim:pine,scarf:blue,hair:black,skin:sun,girth:1.04,hem:12,beard:true,apron:hide},
  {id:7,cloth:ochre,trim:flax,scarf:wine,hair:chestnut,skin:warm,girth:.94,hem:19,bun:true,apron:boot},
  {id:8,cloth:blue,trim:gold,scarf:flax,hair:chestnut,skin:olive,girth:1.17,hem:13,beard:true,cap:true,apron:hide},
  {id:9,cloth:flax,trim:plum,scarf:plum,hair:black,skin:warm,girth:.96,hem:20,bun:true,veil:true,apron:pine},
  {id:10,cloth:moss,trim:flax,scarf:ochre,hair:chestnut,skin:sun,girth:1.08,hem:11,curl:true,apron:boot},
  {id:11,cloth:red,trim:gold,scarf:wine,hair:black,skin:sun,girth:1.08,hem:12,helm:bronze,crest:true},
  {id:12,cloth:lapis,trim:gold,scarf:plum,hair:black,skin:warm,girth:.95,hem:22,bun:true,veil:true},
  {id:13,cloth:blue,trim:gold,scarf:red,hair:chestnut,skin:olive,girth:1.09,hem:12,curl:true},
  {id:14,cloth:flax,trim:pine,scarf:blue,hair:black,skin:sun,girth:.98,hem:18,bun:true},
  {id:15,cloth:moss,trim:flax,scarf:ochre,hair:black,skin:sun,girth:1.12,hem:12,beard:true,cap:true},
  {id:16,cloth:red,trim:gold,scarf:flax,hair:silver,skin:olive,girth:1.03,hem:21,bun:true,braid:true},
  {id:17,cloth:ochre,trim:pine,scarf:wine,hair:chestnut,skin:warm,girth:.98,hem:14},
  {id:18,cloth:wine,trim:flax,scarf:red,hair:chestnut,skin:warm,girth:.96,hem:15,helm:silver},
  {id:19,cloth:red,trim:bronze,scarf:wine,hair:black,skin:olive,girth:1.13,hem:11,beard:true,helm:silver},
  {id:20,cloth:wine,trim:gold,scarf:red,hair:black,skin:sun,girth:1,hem:14,helm:bronze},
  {id:21,cloth:plum,trim:gold,scarf:blue,hair:black,skin:warm,girth:.94,hem:19,bun:true,braid:true,apron:flax},
  {id:22,cloth:pine,trim:ochre,scarf:red,hair:silver,skin:sun,girth:1.1,hem:12,beard:true,curl:true,apron:hide},
  {id:23,cloth:ochre,trim:flax,scarf:moss,hair:chestnut,skin:olive,girth:1.02,hem:20,bun:true,veil:true,apron:hide},
]
// Match the shorter step of the three study builds to their new wearers.
export const build=id=>designs[id].bun||id===18||id===20?1:designs[id].girth>1?0:2
const sides=[-1,1]
const raise=(p,y)=>add(p,[0,-y,0])

function head(r,p,d){
  const {hair,skin,bun,cap,beard}=d
  // Keep the head turn and the chin angle through each crouch.
  const [u,v,w]=p.Rh
  const centre=raise(p.headC,d.crest||d.id===15?.15:cap?1.4:2.25)
  const at=local(centre,[u,add(v,mul(w,-.34)),add(w,mul(v,.34))])
  const ball=(x,y,z,rx,ry,rz,colour)=>r.ball(at(x,y,z),rx,ry,rz,colour)
  r.group=4
  // One uninterrupted plane of colour, even in profile. The hair,
  // head covering and beard carry the likeness at road scale.
  r.ball(centre,6.6,7.3,6.6,skin[3])
  ball(0,-2.5,2,5.4,5.1,5,skin[3])
  r.group=5
  if(beard){
    ball(0,-5.7,2,6.9,4.2,5.8,hair)
    for(const s of sides)ball(s*5,-3,2,2.5,4.2,3.8,hair)
    ball(0,-7.2,5,4.65,4.3,3.1,hair)
  }
  ball(0,3.8,-1.8,7.55,5.9,7.3,hair)
  ball(0,-.8,-4.1,6.9,5.6,5.3,hair)
  for(const s of sides){
    ball(s*5.7,2.2,1.2,2.3,3.2,3,hair)
    ball(s*4.8,3.7,3,2.5,2.6,2.5,hair)
  }
  if(d.helm){
    ball(0,4.6,-.6,8.7,6.6,8.8,d.helm)
    r.fabric([[at,2.1,8.9,9.4],[at,3.8,9.2,9.45,gold],[at,4.7,8.6,8.7,d.helm]])
    for(const s of sides)r.cord(at(s*7,3,2),at(s*6.5,-5.7,3.5),2.1,d.helm,1.8)
    if(d.crest){
      r.cord(at(0,8,4),at(0,8,-4),1.55,bronze)
      ball(0,10,-1,2.4,2.1,7.4,red)
    }
  }else if(d.veil){
    ball(0,5,-2,8.65,6,8.2,d.scarf)
    for(const s of sides)r.cord(at(s*6,4,-3),at(s*7,-8,-6),3,d.scarf,4)
    r.fabric([[at,3.1,8.6,8.2],[at,4.7,8.8,8.4,d.trim]])
  }else if(d.braid){
    ball(0,5.4,-1.7,8.2,5.5,8,hair)
    for(let i=0;i<5;i++)ball(i%2,3-i*4,-9,3.6-i*.33,3,3.2,i===4?d.trim:hair)
    r.fabric([[at,3,8.4,8.1],[at,4.6,8.6,8.2,d.trim]])
  }else if(d.curl){
    for(let i=-2;i<=2;i++)ball(3*i,6-.75*i*i,3,3.7,4.3,4,hair)
  }else if(bun){
    ball(0,7.2,-4.8,4.9,2.7,4.9,gold)
    ball(.3,10.2,-5.7,5.5,4.8,5.4,hair)
    for(const s of sides)r.cord(at(s*5,3.5,3.9),at(s*1,7,3.5),1.5,hair)
    ball(-4.3,7,-4,1.4,1.7,1.6,gold)
  }else if(cap){
    // A folded linen kerchief pulled back off the brow and knotted low.
    // Leave the curls in front of the fold visible in profile.
    for(let i=-2;i<=2;i++)ball(3*i,3-.4*i*i,4,2.7,2.6,2.9,hair)
    ball(0,6.1,-2,8.35,5.2,7.8,flax)
    r.fabric([[at,3.8,8.3,8.5],[at,5.6,8.65,8.5,flax],[at,6.9,8.25,8,flax[3]]])
    ball(-1.6,2.1,-9.6,3,2.5,2.6,flax)
    r.cord(at(-2,1,-9),at(-5,-6,-10),1.85,flax)
    r.cord(at(-1,1,-9),at(2,-4,-11),1.45,flax)
  }else{
    ball(0,5.6,-.2,8.1,4.35,7.7,hair)
    r.fabric([[at,2.75,8.1,7.7],[at,4.5,8.4,8.25,flax],[at,5,8.2,7.9,hide]])
    ball(-7.3,3.6,-2,2.25,1.9,2.65,flax)
    r.cord(at(-7.5,3,-2),at(-8,-4.75,-7),1.42,flax)
    r.cord(at(-7.5,3,-2),at(-9.5,-1.7,-9),1.11,flax)
  }
}

const cross=([x,y,z],[u,v,w])=>[y*w-z*v,z*u-x*w,x*v-y*u]

// Keep cuffs and fingers aligned with the shin or forearm.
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
    // The sandal and heel roll on the planted foot. The
    // toe projects beyond the instep and the sole has a dark edge.
    const at=local(ankle,foot)
    r.cord(at(0,-heel[0],heel[1]),at(0,-toe[0],toe[1]),heel[2],boot,toe[2])
    r.cord(at(0,-1.52,-1.6),at(0,-1.38,4.9),2.24,hide,2.41)
    r.cord(at(0,-.1,-.95),at(0,-.78,4.6),2.42,d.beard?boot:d.skin,2.17)
    for(const x of sides)r.cord(at(x*2.08,-1.55,1.9),at(0,1.45,2.5),1.04,boot)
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
    [hips,0,8.75*w,6.6*w,cloth,.12],[hemAt,2,flare,depth,cloth,.32],
    [hemAt,.1,flare,depth+.12,trim,.32],[hemAt,-.7,flare-.15,depth,cloth[1],.28],
    [hemAt,-.8,.1,.1,cloth[0]],
  ],4)
  for(const z of [1,-1]){
    const a=upper(-6,11,z*4.5),b=upper(0,4,z*6.6*w),c=belt(5,1,z*5)
    r.cord(a,b,1.83,hide);r.cord(b,c,1.83,hide)
  }
  if(d.helm){
    // Curved overlapping plates leave the belt and red skirt visible.
    for(const y of [0,4,8])r.fabric([
      [upper,y-2,9.6*w,7.3*w],[upper,y-1,9.8*w,7.5*w,black],
      [upper,y+2,9.6*w,7.2*w,silver],[upper,y+3,9.45*w,7*w,d.helm],
    ])
  }else if(d.apron){
    for(const s of sides)r.cord(upper(4*s,10,6),belt(4.5*s,0,6*w),1.6,d.apron)
    const panel=[upper(0,6,7*w),belt(0,0,7*w),hemAt(0,2,depth+.6)].map(v=>[...v,.24])
    for(const s of sides){
      const edge=panel.map((v,i)=>[...add(v,mul(unit(p.Rp[0]),s*[4,6,7][i]*w)),-.12])
      for(let i=0;i<2;i++){
        r.triangle(panel[i],edge[i],edge[i+1],d.apron)
        r.triangle(panel[i],edge[i+1],panel[i+1],d.apron)
      }
    }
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
function mantle(r,p,d){
  const shoulder=local(p.neck,p.Rs),hip=local(p.hips,p.Rp)
  const sway=(p.L.ankle[1]-p.R.ankle[1])*.18
  r.group=12
  const folds=[]
  const panels=6
  for(let i=0;i<=panels;i++){
    const u=i/panels,x=2*u-1,fold=i%2
    const a=shoulder(7.5*x,-2,-5.7+3*x*x)
    const b=hip(10*x-1,-1.5,-10+3*x*x+fold)
    const fall=14-5*x-fold
    const c=add(hip(11*x+sway-1,-1.5,-12+4*x*x+fold*1.35),[0,.866*fall,-.5*fall])
    folds.push([a,b,mix(b,c,.8),mix(b,c,.89),c].map(v=>[...v,.26-.46*x-.46*fold]))
  }
  for(let i=0;i<panels;i++){
    const a=folds[i],b=folds[i+1]
    for(const [j,colour] of [d.scarf,d.scarf,d.cloth,d.scarf].entries()){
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
    // The shoulder rotates under the sleeve. Anchor the top seam to
    // the collar so it cannot flicker against the jaw or headband.
    const cap=body[side].sh
    let {el,hand}=a
    if(free){
      // Keep the swing relative to its shoulder. The pleated skirt
      // needs more clearance at the hip than either short tunic.
      const offset=mul(out,d.bun?1.12:d.beard?.69:.58)
      el=add(el,offset)
      hand=add(hand,mul(offset,1.34))
    }
    const upper=limb(cap,el,out),lower=limb(el,hand,out)
    r.group=side==='L'?8:9
    // A rolled sleeve falls short of the biceps. Leave a slim elbow
    // between the upper arm and the fuller part of the forearm.
    r.cord(upper(.25),upper(.6),3.12*w,d.skin,3.02*w)
    r.cord(upper(.58),el,3.02*w,d.skin,2.04*w)
    r.cord(cap,upper(.24),4.59*w,d.cloth,4.11*w)
    r.cord(upper(.28),upper(.35),4.13*w,d.trim,4.07*w)
    r.cord(cap,upper(.19),4.62*w,d.cloth,4.23*w)
    r.group=side==='L'?10:11
    r.cord(el,lower(.25),2.06*w,d.skin,2.69*w)
    r.cord(lower(.25),hand,2.69*w,d.skin,1.57*w)
    if(d.bun)r.cord(lower(.7),lower(.75),2.4*w,gold)
    else r.cord(lower(d.cap?.53:.36),lower(.74),2.92*w,hide,2.18*w)
    fingers(r,el,hand,out,sign,d,free)
  }
}

export function paint(p,design,free=false,body=p){
  const r=new Ink()
  // Separate the two sides at the pass, even when the boots overlap.
  if(Math.abs(body.Rp[0][2])>1)r.far=body.Rp[0][2]<0?[6,8,10]:[7,9,11]
  legs(r,p,design,body)
  // A swinging knee can push a fold but cannot cut through the fabric.
  for(let i=0;i<r.z.length;i++)r.z[i]-=22
  tunic(r,body,design)
  if(design.cap&&!design.apron)mantle(r,body,design)
  head(r,body,design)
  if(p!==body)r.fixHead()
  arms(r,p,design,free,body)
  return r
}
