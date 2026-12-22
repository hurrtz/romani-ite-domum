import {heel,toe} from './stride.mjs'
import {Ink,local,add,mix,mul,sub,unit} from './ink.mjs'

import {palettes} from './wardrobe.mjs'

const {red,gold,flax,hide,boot,silver,black,bronze}=palettes
const sides=[-1,1]
const raise=(p,y)=>add(p,[0,-y,0])

// Hair that shows whatever is worn on top of it.
const crops={
  shaved(){},
  short(){},
  // Down to the shoulders, tucked behind the ears.
  long({r,at,hair}){
    for(const s of sides){
      r.cord(at(s*5.9,1,-2.4),at(s*6.6,-9.5,-3.4),3.3,hair,2.5)
      r.cord(at(s*2.4,0,-6),at(s*2.8,-11,-7),3.7,hair,2.7)
    }
  },
  // Two plaits falling forward over the shoulders.
  plaits({r,at,hair,d}){
    for(const s of sides){
      r.cord(at(s*6,0,-.4),at(s*5.9,-6.5,3.4),2.6,hair,2.3)
      r.cord(at(s*5.9,-6.5,3.4),at(s*4.4,-14.4,6.6),2.3,hair,1.6)
      r.ball(at(s*4.3,-15,6.8),1.9,1.6,1.9,d.trim)
    }
  },
  // One thick plait down the back.
  plait({r,at,ball,hair,d}){
    for(let i=0;i<5;i++)ball(i%2,1-i*4,-9,3.6-i*.33,3,3.2,i===4?d.trim:hair)
  },
  knot({r,at,ball,hair,d}){
    ball(0,9.2,-1.8,3.4,3.4,3.4,hair)
    r.fabric([[at,6.4,3.2,3.2],[at,8.1,3.3,3.3,d.trim]])
  },
  // Two looped buns with a pin.
  loops({r,at,ball,hair,d}){
    for(const s of sides)ball(s*4.3,8.6,-3,3.4,3.7,3.2,hair)
    r.cord(at(-7.6,8,-2),at(7.6,8,-2),.9,d.pin)
    ball(-7.7,8,-2,1.5,1.5,1.4,d.trim)
  },
  bun({r,at,ball,hair}){
    ball(0,6.4,-7.2,4.5,4.1,4,hair)
  },
  // Stiff with lime water and combed back, as warriors wore it.
  spikes({r,at,hair}){
    for(const [x,y,z] of [[0,13,-5],[-4.4,11.6,-5.6],[4.4,11.6,-5.6],[-7.6,8.2,-7],[7.6,8.2,-7],[0,9,-11.5]])
      r.cord(at(x*.5,5,-1.5),at(x,y,z),3.3,hair,.9)
  },
  // Pinned up at the nape, below whatever covers the head.
  nape({ball,hair}){
    ball(0,-2.4,-7.2,4,3.5,3.4,hair)
  },
  crown({ball,hair}){
    for(let i=-2;i<=2;i++)ball(3*i,6-.75*i*i,3,3.7,4.3,4,hair)
    ball(0,6.4,-2.6,8.2,5,7.6,hair)
  }
}

// Hair piled on the crown has no room under a hat.
const under=d=>!d.hat||d.hat==='band'?d.crop:{knot:'nape',loops:'nape',bun:'nape',crown:'short',spikes:'short'}[d.crop]??d.crop

// One kind of headgear each. The forehead and the face stay clear.
const hats={
  band({r,at,d}){
    r.fabric([[at,2.75,8.1,7.7],[at,4.5,8.4,8.25,d.scarf]])
    r.cord(at(-7.5,3,-2),at(-8,-4.75,-7),1.42,d.scarf)
  },
  turban({r,at,ball,d}){
    r.fabric([[at,2.6,8.4,8.1],[at,4,10.2,9.9,d.scarf],[at,6.6,10.4,10.1,d.scarf],[at,8.8,8.2,8,d.scarf],[at,10,3,3,d.scarf],[at,10.1,.1,.1,d.scarf]])
    r.cord(at(-8.6,3.4,5),at(5.4,9.2,5.2),1.7,d.scarf[4])
    r.cord(at(-3,2.9,9.4),at(8.6,7.4,3.4),1.3,d.scarf[1])
    r.cord(at(4,3,-8.6),at(6.4,-8,-9),2.4,d.scarf,1.7)
  },
  // Cloth wound high over the hair.
  wrap({r,at,ball,d}){
    r.fabric([[at,2.9,8.3,8],[at,4.4,8.9,8.6,d.trim],[at,5.4,9,8.7,d.scarf],[at,8.8,9.1,8.8,d.scarf],[at,11.4,6.8,6.6,d.scarf],[at,12.4,2,2,d.scarf],[at,12.5,.1,.1,d.scarf]])
    r.cord(at(-8,6,4),at(7,10.4,4),1.3,d.scarf[1])
    ball(3.4,6.6,8,2.9,2.4,1.9,d.trim)
  },
  // A little round cap.
  cap({r,at,d}){
    r.fabric([[at,3.4,8.2,7.9],[at,4.6,8.5,8.2,d.trim],[at,8.2,8,7.7,d.scarf],[at,9.4,6.6,6.4,d.scarf],[at,9.5,.1,.1,d.scarf]])
  },
  brim({r,at,d}){
    const straw=d.straw
    r.fabric([[at,3.6,7,7],[at,3.1,13.6,13.2,straw],[at,3.9,13.8,13.4,straw],[at,4.6,8.3,8,straw],[at,5.8,8.2,7.9,d.scarf],[at,8.6,7.4,7.2,straw],[at,10,4.6,4.5,straw],[at,10.2,.1,.1,straw]])
  },
  cone({r,at,d}){
    const straw=d.straw
    r.fabric([[at,3,7,7],[at,2.4,14.2,13.8,straw],[at,3.2,14.4,14,straw],[at,5.9,9.9,9.6,straw],[at,6.5,8.9,8.6,straw[1]],[at,9.3,4.4,4.3,straw],[at,11.6,.4,.4,straw],[at,11.7,.1,.1,straw]])
  },
  // A hood with its shoulder cape, open at the face.
  hood({r,at,ball,d}){
    ball(0,2.4,-2.6,9,8.4,8.6,d.scarf)
    r.cord(at(0,8.6,-5),at(0,8,-13),4.2,d.scarf,1.4)
    for(const s of sides){
      r.cord(at(s*6.6,6.2,3),at(s*7.4,-4.8,3.4),2,d.scarf,2.3)
      r.cord(at(s*7.4,-4.8,3.4),at(s*3,-8.6,5),2.4,d.scarf)
    }
    r.cord(at(-5.6,7.3,4.4),at(5.6,7.3,4.4),1.7,d.scarf)
    r.fabric([[at,-5,7.6,6.8],[at,-8,10.4,8.6,d.scarf],[at,-11.6,12.6,10,d.scarf],[at,-12.6,12.7,10.1,d.trim]])
  },
  wool({r,at,ball,d}){
    r.fabric([[at,2.9,8.1,7.8],[at,3.2,9,8.7,d.fur],[at,5.6,9.1,8.8,d.fur],[at,6,8.4,8.1,d.scarf],[at,9.6,6.8,6.6,d.scarf],[at,12,3,3,d.scarf],[at,12.4,.1,.1,d.scarf]])
  },
  // The soft pointed felt cap of the north, tip folded back.
  felt({r,at,d}){
    r.fabric([[at,3.1,8.1,7.8],[at,4.4,8.8,8.5,d.trim],[at,7.4,8,7.7,d.scarf],[at,10,5.2,5,d.scarf],[at,10.6,.1,.1,d.scarf]])
    r.cord(at(0,9.4,-1),at(1.4,11.6,-6.6),3.6,d.scarf,1.6)
  },
  // Black gauze with two stiff wings.
  gauze({r,at,ball,d}){
    r.fabric([[at,3.4,8,7.7],[at,4,8.6,8.3,d.scarf],[at,7.4,8.5,8.2,d.scarf],[at,8,6.6,6.2,d.scarf],[at,8.1,.1,.1,d.scarf]])
    ball(0,9.2,-4,5.2,3.6,3.8,d.scarf)
    for(const s of sides)r.cord(at(s*5,5,-6.6),at(s*13.4,4.4,-7),1.5,d.scarf,1.2)
  },
  // A square of cloth tied over the crown.
  cloth({r,at,ball,d}){
    ball(0,5.4,-1.7,8.3,5.4,8,d.scarf)
    r.fabric([[at,3,8.4,8.1],[at,4.6,8.7,8.4,d.scarf],[at,5.4,8.5,8.2,d.scarf]])
    ball(0,2.4,-9.4,2.7,2.3,2.2,d.scarf)
    r.cord(at(-.8,1.6,-9),at(-3.4,-4.6,-9.8),1.6,d.scarf)
    r.cord(at(.8,1.6,-9),at(2.8,-3.4,-10.4),1.3,d.scarf)
  },
  shawl({r,at,ball,d}){
    ball(0,5,-2,8.65,6,8.2,d.scarf)
    for(const s of sides)r.cord(at(s*6,4,-3),at(s*7,-8,-6),3,d.scarf,4)
    r.fabric([[at,3.1,8.6,8.2],[at,4.7,8.8,8.4,d.trim]])
  },
  // White and full, for whoever bakes or cooks.
  cook({r,at,ball,d}){
    r.fabric([[at,3,8.2,7.9],[at,3.2,8.8,8.5,d.linen],[at,6.2,8.7,8.4,d.linen]])
    ball(0,9.2,-.6,9.8,4.6,9.3,d.linen)
  },
  leather({r,at,ball,d}){
    ball(0,5.2,-1.6,8.4,5.6,8.1,d.leather)
    r.fabric([[at,2.7,8.3,8],[at,4,8.9,8.6,d.leather],[at,4.8,8.6,8.3,d.leather]])
    for(const s of sides)r.cord(at(s*7.4,3,-1.4),at(s*7,-5.4,.4),2.2,d.leather,1.8)
  },
  // Helmets.
  legion({r,at,ball,d}){
    ball(0,4.6,-.6,8.7,6.6,8.8,d.helm)
    r.fabric([[at,2.1,8.9,9.4],[at,3.8,9.2,9.45,d.gold],[at,4.7,8.6,8.7,d.helm]])
    for(const s of sides)r.cord(at(s*7,3,2),at(s*6.5,-5.7,3.5),2.1,d.helm,1.8)
  },
  // Steel cone with a guard over the nose.
  nasal({r,at,d}){
    r.fabric([[at,2.6,8.4,8.1],[at,4.2,9,8.7,d.gold],[at,7.4,8.2,7.9,d.helm],[at,10.2,5.2,5,d.helm],[at,12.2,.6,.6,d.helm],[at,12.3,.1,.1,d.helm]])
    r.cord(at(0,4,8.7),at(0,-1.6,8.6),1.35,d.gold)
    for(const s of sides)r.cord(at(s*7,2,-3),at(s*7.4,-6,-4),2.6,d.mail,3)
  },
  // Round bronze cap with a padded rim and a white plume.
  plume({r,at,ball,d}){
    ball(0,4.9,-.8,8.7,6.3,8.5,d.helm)
    r.fabric([[at,2.4,8.6,8.3],[at,4.2,9.4,9.1,d.scarf],[at,5,8.7,8.4,d.helm]])
    r.cord(at(0,10,-2),at(1,12.6,-7.4),1.7,d.plume,2.6)
  },
  // Lacquered plates over the neck, a red tuft on the spike.
  lacquer({r,at,ball,d}){
    ball(0,5.2,-1,8.6,6.2,8.4,d.helm)
    r.fabric([[at,2.9,8.6,8.4],[at,4.4,9.1,8.8,d.gold],[at,5.2,8.6,8.4,d.helm]])
    for(const s of sides)r.cord(at(s*7.6,2.6,-1),at(s*8.6,-5.6,-1.6),2.5,d.helm,3)
    r.cord(at(0,1,-8.4),at(0,-6,-9.4),4.6,d.helm,5.2)
    r.cord(at(0,10.4,-1),at(0,12.6,-1),1.1,d.gold)
    r.cord(at(0,12.6,-1.4),at(0,12.2,-5.4),2.4,d.plume,1.4)
  },
  // Bronze dome with two short horns.
  horns({r,at,ball,d}){
    ball(0,4.8,-.8,8.7,6.4,8.6,d.helm)
    r.fabric([[at,2.3,8.6,8.4],[at,4,9.1,8.8,d.gold],[at,4.9,8.6,8.4,d.helm]])
    for(const s of sides){
      r.cord(at(s*6.4,7.4,-1),at(s*11.4,10.6,-1),2.3,d.linen,1.7)
      r.cord(at(s*11.4,10.6,-1),at(s*12.6,13.8,-1),1.7,d.linen,.6)
    }
  }
}

// Threads of a second colour across the cloth, as it turns with the wearer.
const woven=d=>{
  const {cloth,check,rays}=d
  if(rays)return i=>i%rays===0?check:cloth
  return cloth
}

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
  if(beard==='moustache'){
    for(const s of sides){
      r.cord(at(s*.6,-2.9,7),at(s*4.4,-4.4,5.6),1.75,hair,1.5)
      r.cord(at(s*4.4,-4.4,5.6),at(s*5.3,-8.6,4.4),1.5,hair,1)
    }
  }else if(beard==='goatee'){
    for(const s of sides)r.cord(at(s*.8,-3.4,7),at(s*4,-4.6,5.8),1.15,hair,1)
    r.cord(at(0,-6.4,6),at(0,-13,5.4),2.3,hair,.8)
  }else if(beard){
    ball(0,-5.7,2,6.9,4.2,5.8,hair)
    for(const s of sides)ball(s*5,-3,2,2.5,4.2,3.8,hair)
    ball(0,-7.2,5,4.65,4.3,3.1,hair)
    if(beard==='long'){
      r.cord(at(0,-7,5),at(0,-15.5,5.4),4.2,hair,1.9)
      r.cord(at(-1.2,-15,5.6),at(1.2,-15,5.6),1.5,d.trim)
    }
  }
  if(d.crop!=='shaved'){
    // Whatever covers the crown presses the hair flat under it.
    if(d.hat&&d.hat!=='band')ball(0,2.6,-1.4,7.2,3.9,6.9,hair)
    else ball(0,3.8,-1.8,7.55,5.9,7.3,hair)
    ball(0,-.8,-4.1,6.9,5.6,5.3,hair)
    for(const s of sides){
      ball(s*5.7,d.hat?1.4:2.2,1.2,2.3,d.hat?2.4:3.2,3,hair)
      if(!d.hat||d.hat==='band')ball(s*4.8,3.7,3,2.5,2.6,2.5,hair)
    }
  }
  crops[under(d)]?.({r,at,ball,hair,d})
  if(d.hat)hats[d.hat]({r,at,ball,hair,d})
  if(d.net)for(let i=-3;i<=3;i++){
    // Threads of a net from the brim to the collar.
    const a=i*.36
    r.cord(at(10.4*Math.sin(a),3.2,10.4*Math.cos(a)),at(7.4*Math.sin(a),-8.4,8.6*Math.cos(a)),.62,d.linen)
  }
  else if(d.crop){
    // Hair of this kind is worn bare.
  }else if(d.helm){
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
    const shoe=d.shoe??boot
    if(d.legs){
      // Trousers, gathered at the ankle or bound to the knee.
      r.cord(hip,mix(hip,knee,.54),4.5*w,d.legs,4.3*w)
      r.cord(mix(hip,knee,.54),knee,4.3*w,d.legs,3.35*w)
      r.cord(knee,shin(.4),3.35*w,d.legs,3.6*w)
      r.cord(shin(.4),shin(.93),3.6*w,d.legs,2.7*w)
      if(d.stripe){
        for(const t of [.5,.82])r.cord(mix(hip,knee,t-.03),mix(hip,knee,t+.03),4.25*w,d.stripe)
        for(const t of [.14,.5,.84])r.cord(shin(t-.03),shin(t+.03),3.72*w,d.stripe)
      }
      if(d.wraps){
        r.cord(shin(.14),shin(.93),3.55*w,d.wraps,2.8*w)
        for(const t of [.26,.52,.78])r.cord(shin(t,-2.6*w,1),shin(t+.12,2.6*w,1),1.05,d.wraps[1])
      }
      const at=local(ankle,foot)
      r.cord(at(0,-heel[0],heel[1]),at(0,-toe[0],toe[1]),heel[2],shoe,toe[2])
      r.cord(at(0,-1.2,-1.5),at(0,-1.2,4.8),2.5,shoe,2.45)
      r.cord(shin(.9),ankle,2.75*w,shoe,2.6)
      continue
    }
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
    if(d.barefoot){
      const at=local(ankle,foot)
      r.cord(at(0,-heel[0],heel[1]),at(0,-toe[0],toe[1]),heel[2],d.skin,toe[2])
      r.cord(at(0,-1.2,-1.5),at(0,-1.2,4.8),2.2,d.skin,2.3)
      continue
    }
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

// What somebody carries on the back while they work out of doors.
const gear={
  quiver({r,at,d}){
    r.cord(at(4,1,-8.6),at(-5,12.5,-9.4),2.5,d.leather,2.9)
    for(const x of [-1.5,.2,1.9])r.cord(at(-5.2+x,13,-9.4),at(-6.6+x*1.3,17.2,-9.6),.95,d.linen)
    r.cord(at(6,-1,4.6),at(-6.4,10,5.4),1.3,d.leather)
  },
  pack({r,at,d}){
    r.ball(at(0,5,-10.4),7.2,7.4,4.9,d.leather)
    r.cord(at(-6.4,12.4,-9.6),at(6.4,12.4,-9.6),2.7,d.bed)
    for(const s of sides)r.cord(at(s*5.6,11.4,2.8),at(s*6.6,3,5.4),1.35,d.leather)
  },
  basket({r,at,d}){
    r.fabric([[at,-3,1,1],[at,-2.6,5.4,3.9,d.straw],[at,.4,6.2,4.6,d.straw],[at,1.6,6.4,4.8,d.straw[1]],[at,5.4,7,5.2,d.straw],[at,9.4,7.6,5.8,d.straw],[at,10.4,7.8,6,d.straw[1]]].map(([,...v])=>[(x,y,z)=>at(x,y,z-9.8),...v]))
    for(const s of sides)r.cord(at(s*5.6,11.4,2.8),at(s*6.6,3,5.4),1.25,d.leather)
  },
  coil({r,at,d}){
    r.cord(at(-7.6,11,2.8),at(5.8,.6,6.2),2.3,d.straw)
    r.cord(at(-7.4,9.4,3.6),at(4,-.6,6.8),1.1,d.straw[1])
    r.cord(at(-7.6,11,-2.6),at(5.8,.6,-6.2),2.3,d.straw)
  },
  bag({r,at,d}){
    r.cord(at(-7,11,3.4),at(7.6,-2,4.6),1.35,d.leather)
    r.cord(at(-7,11,-3.4),at(7.6,-2,-4.6),1.35,d.leather)
    r.ball(at(9.6,-5,.4),3.7,4.9,4.6,d.linen)
  }
}

// What lies round the neck.
const necks={
  // An open ring of twisted gold with two knobs.
  torc({r,at,d}){
    r.fabric([[at,-1.8,5,4.8],[at,-2.4,6.6,6.4,d.gold],[at,-3.8,6.8,6.6,d.gold],[at,-4.4,5,4.8,d.gold]])
    for(const s of sides)r.ball(at(s*2.3,-3.2,6.6),1.75,1.75,1.7,d.gold)
  },
  // Rows of beads as wide as the shoulders.
  collar({r,at,d}){
    r.fabric([[at,-1.4,4.9,4.6],[at,-2.4,6.8,6.2,d.gold],[at,-3.3,8.2,7,d.beads],[at,-4.6,9.3,7.7,d.beads],[at,-5.5,9.9,8,d.gold]])
  },
  fur({r,at,d}){
    for(let i=0;i<10;i++){
      const a=i*Math.PI/5
      r.ball(at(8.2*Math.sin(a),-3.1-.5*Math.cos(a),6*Math.cos(a)),3.4,2.9,3.1,d.fur)
    }
  },
  hem({r,at,d}){
    r.fabric([[at,-1.6,4.9,4.6],[at,-2.4,6.6,6,d.trim],[at,-4.2,8.1,6.9,d.trim]])
  },
  scarf({r,at,d}){
    r.ball(at(0,-3.55,0),9.1*d.girth,3.55,6.7,d.scarf)
    r.cord(at(2,-5,6.4),at(3.6,-11.6,7.6),2,d.scarf,1.5)
  },
  bare(){}
}

// The clothes of the other peoples, on the same body as the tunic.
function garb(r,p,d){
  const {girth:w,cloth,trim,hem,cut}=d
  const upper=local(p.base,p.Rs),belt=local(p.waist,p.Rp)
  const hips=local(p.hips,p.Rp),skirt=!!d.bun,dye=woven(d)
  r.group=2
  r.ball(p.waist,8*w,6,6*w,cloth)
  const forward=mix(p.L.knee,p.R.knee,.5)
  const squat=Math.max(0,Math.min(1,(p.hips[1]+31)/10))
  const hang=add(p.hips,[0,.866*hem,-.5*hem])
  const edge=mix(hang,mix(p.hips,forward,Math.min(1,hem/18)),skirt ? .18+.8*squat : .54+.44*squat)
  const depth=skirt?12.3:10.15
  const hemAt=local(edge,p.Rp),flare=(skirt?13:10.1)*w
  // Bands across the cloth sit between the turning sections.
  const rows=[
    [upper,13,3,3],[upper,10.5,9*w,6,dye],[upper,6,9.3*w,6.5*w,dye,.25],
    [upper,0,8.4*w,6.25*w,dye,.15],[belt,0,8*w,6*w,dye],
    [hips,0,8.75*w,6.6*w,dye,.12]]
  if(d.check&&!d.rays||d.bands){
    const c=d.check??d.trim
    rows.splice(3,0,[upper,4.6,9.2*w,6.45*w,c,.2],[upper,3.5,9*w,6.4*w,dye,.2])
    for(const t of skirt?[.32,.62]:[.45]){
      const between=(at=>(x,y,z)=>{
        const a=hips(x,0,z),b=hemAt(x,2,z)
        return add(mix(a,b,t),[0,-y,0])
      })()
      const wide=(8.75*w)*(1-t)+flare*t,deep=(6.6*w)*(1-t)+depth*t
      rows.push([between,.9,wide,deep,dye,.2],[between,-.5,wide+.1,deep+.1,c,.2])
    }
  }
  rows.push([hemAt,2,flare,depth,dye,.32],
    [hemAt,.1,flare,depth+.12,trim,.32],[hemAt,-.7,flare-.15,depth,trim===cloth?cloth[1]:trim,.28],
    [hemAt,-.8,.1,.1,cloth[0]])
  r.fabric(rows,4)

  if(d.armour==='mail'){
    // Rings, as rows of light and dark.
    const rows=[[upper,11,8.4*w,6.4*w]]
    for(let y=9.4;y>-3;y-=1.7)rows.push([upper,y,9.7*w,7*w,rows.length%2?d.mail:d.mail[2]])
    for(let y=1;y>-6;y-=1.8)rows.push([hips,y,9.6*w,7.6*w,rows.length%2?d.mail:d.mail[2]])
    r.fabric(rows)
  }else if(d.armour==='scale'){
    const rows=[[upper,11,8.4*w,6.4*w]]
    for(let y=9.2;y>-3;y-=2.4)rows.push([upper,y,9.8*w,7.1*w,i=>i%4?d.helm:d.helm[1]],[upper,y-.7,9.8*w,7.1*w,d.helm[1]])
    r.fabric(rows)
  }else if(d.armour==='plates'){
    // Lacquered plates laced with bright cord, and a skirt of the same.
    const lace=i=>i%5?d.plate:d.lace
    const rows=[[upper,11,8.4*w,6.4*w]]
    for(let y=8.6;y>-3;y-=3)rows.push([upper,y,9.8*w,7.2*w,lace],[upper,y-.9,9.7*w,7.1*w,d.lace])
    rows.push([hips,1,9.8*w,7.6*w,lace],[hips,.1,9.8*w,7.6*w,d.lace],[hips,-4.4,10.6*w,8.6*w,lace],[hips,-5.3,10.6*w,8.6*w,d.lace])
    r.fabric(rows)
  }

  if(d.vest){
    // A leather waistcoat, open in front.
    const open=i=>i<3||i>28?cloth:d.vest
    r.fabric([[upper,10.6,8.8*w,6.1*w],[upper,9.6,9.5*w,6.7*w,open],[upper,5,9.7*w,6.9*w,open],[upper,0,9*w,6.8*w,open],[belt,-1,8.7*w,6.7*w,open],[belt,-3.4,8.9*w,6.9*w,i=>i<3||i>28?cloth:d.vest[1]]])
  }
  if(d.pinafore){
    // A straight dress hangs from two straps with a brooch on each.
    r.fabric([[upper,5.4,8.8*w,6.4*w],[upper,5,9.5*w,6.9*w,d.pinafore],[upper,0,8.9*w,6.7*w,d.pinafore,.2],[belt,0,8.6*w,6.6*w,d.pinafore],
      [hips,0,9.3*w,7.1*w,d.pinafore,.15],[hemAt,5.4,flare+.3,depth+.3,d.pinafore,.32],[hemAt,4.2,flare+.35,depth+.35,trim,.32]],4)
    for(const s of sides){
      r.cord(upper(5*s,11,3.6),upper(4.7*s,5.4,6.8*w),1.7,d.pinafore)
      r.cord(upper(5*s,11,-3.6),upper(4.7*s,5.4,-6.8*w),1.7,d.pinafore)
      r.ball(upper(4.7*s,5.8,7.4*w),1.9,1.9,1.4,d.gold)
    }
    r.cord(upper(-4.4,4.6,7.5*w),upper(0,2.6,8*w),.9,d.beads)
    r.cord(upper(0,2.6,8*w),upper(4.4,4.6,7.5*w),.9,d.beads)
  }
  if(d.apron){
    if(d.bib!==false)for(const s of sides)r.cord(upper(4*s,10,6),belt(4.5*s,0,6*w),1.6,d.apron)
    const fall=hemAt(0,d.long?-1:2,depth+.6)
    const panel=[d.bib===false?belt(0,1.5,7*w):upper(0,6,7*w),belt(0,0,7.2*w),fall].map(v=>[...v,.24])
    for(const s of sides){
      const side=panel.map((v,i)=>[...add(v,mul(unit(p.Rp[0]),s*[4.6,7,7.6][i]*w)),-.12])
      for(let i=0;i<2;i++){
        r.triangle(panel[i],side[i],side[i+1],d.apron)
        r.triangle(panel[i],side[i+1],panel[i+1],d.apron)
      }
    }
  }
  r.group=3
  if(cut==='robe'){
    // The left side closes over the right one. A broad sash holds both.
    r.cord(upper(6.6,11.6,3.4),upper(1,5.6,6.9*w),1.75,trim)
    r.cord(upper(-6.6,11.6,3.4),upper(.4,5.4,7*w),1.9,trim)
    r.cord(upper(.4,5.4,7*w),belt(5.6*w,2,5*w),1.9,trim)
    r.fabric([[belt,4,8*w,6.4*w],[belt,3.4,8.7*w,6.8*w,d.sash],[belt,-1.6,8.8*w,6.9*w,d.sash],[belt,-2.2,8.6*w,6.7*w,d.sash[1]]])
    r.ball(belt(-2.6,.6,7.4*w),2,1.9,1.3,d.sash)
    for(const [x,l] of [[-3.6,-9.4],[-1.4,-7.6]])r.cord(belt(-2.6,0,7.4*w),belt(x,l,8.6*w),1.15,d.sash,1.4)
  }else if(cut==='kaftan'){
    // A slit at the throat, embroidered, and a sash with a loose end.
    if(!d.apron&&!d.armour){
      r.cord(upper(0,10.6,5.6*w),upper(0,3,7.1*w),1.7,trim)
      for(const y of [8.4,5.4])r.ball(upper(0,y,7.5*w),1,1,.8,d.beads)
    }
    r.fabric([[belt,3,8.1*w,6.4*w],[belt,2.4,8.7*w,6.8*w,d.sash],[belt,-1.4,8.8*w,6.9*w,d.sash],[belt,-1.9,8.6*w,6.7*w,d.sash[1]]])
    r.cord(belt(5.4*w,.4,5.4*w),belt(7*w,-9.6,7*w),1.5,d.sash,1.9)
  }else{
    r.fabric([[belt,2,8.1*w,6.4*w],[belt,1.6,8.6*w,6.8*w,hide],
      [belt,-1.2,8.8*w,7*w,boot],[belt,-1.85,8.6*w,6.85*w,hide]])
    r.ball(belt(0,0,7.1*w),2.2,2,1.3,d.gold)
    r.ball(belt(0,0,8.1*w),1,.9,.6,boot)
    if(!skirt&&!d.apron){
      // A knife in its sheath and a purse.
      r.cord(belt(-7.4*w,-1.4,3.6),belt(-8*w,-8.4,4.6),1.5,hide,1)
      r.ball(belt(7.7*w,-3.4,3.9),3,3.7,2.7,boot)
    }
  }
  const at=local(p.neck,p.Rs)
  r.cord(p.neck,p.headC,4.35,d.skin)
  necks[d.neck??'hem']({r,at,d})
  if(d.back)gear[d.back]({r,at:upper,d})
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

// Drawn over the shoulders in front, where the cloak is pinned.
function clasp(r,p,d){
  const at=local(p.neck,p.Rs)
  r.group=3
  for(const s of sides){
    r.cord(at(8.4*s,-2.6,-3),at(7.6*s,-3.4,3.4),3.1,d.cloak)
    r.cord(at(7.6*s,-3.4,3.4),at(-3.4,-5.6,6.6),2.4,d.cloak)
  }
  r.ball(at(-3.6,-5.4,8.2),2.3,2.3,1.6,d.gold)
  r.ball(at(-3.6,-5.4,9.4),1,1,.7,d.pin)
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
    const fall=(d.cloak?d.fall??17:14)-(d.cloak?2:5)*x-fold
    const c=add(hip(11*x+sway-1,-1.5,-12+4*x*x+fold*1.35),[0,.866*fall,-.5*fall])
    folds.push([a,b,mix(b,c,.8),mix(b,c,.89),c].map(v=>[...v,.26-.46*x-.46*fold]))
  }
  for(let i=0;i<panels;i++){
    const a=folds[i],b=folds[i+1]
    const pair=d.cloak?[d.cloak,d.tartan&&i%2?d.tartan:d.cloak,d.border??d.trim,d.border??d.cloak]:[d.scarf,d.scarf,d.cloth,d.scarf]
    if(d.tartan&&!(i%2))pair[0]=d.tartan
    for(const [j,colour] of pair.entries()){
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
    const cloth=d.sleeves??d.cloth
    if(d.sleeve==='none'){
      r.cord(cap,upper(.3),3.7*w,d.skin,3.3*w)
      if(d.cut)r.cord(upper(.42),upper(.5),3.35*w,d.gold)
    }else if(d.sleeve){
      r.cord(cap,upper(.6),4.5*w,cloth,3.7*w)
      r.cord(upper(.6),el,3.7*w,cloth,3.3*w)
      if(d.armour==='plates')r.cord(cap,upper(.42),5.1*w,d.plate,4.9*w)
    }else{
      r.cord(cap,upper(.24),4.59*w,cloth,4.11*w)
      r.cord(upper(.28),upper(.35),4.13*w,d.trim,4.07*w)
      r.cord(cap,upper(.19),4.62*w,cloth,4.23*w)
    }
    r.group=side==='L'?10:11
    r.cord(el,lower(.25),2.06*w,d.skin,2.69*w)
    r.cord(lower(.25),hand,2.69*w,d.skin,1.57*w)
    if(d.sleeve==='long'){
      r.cord(el,lower(.72),3.3*w,cloth,2.75*w)
      r.cord(lower(.7),lower(.8),2.95*w,d.cuff??d.trim,2.85*w)
    }else if(d.sleeve==='wide'){
      r.cord(el,lower(.66),3.4*w,cloth,4.5*w)
      r.cord(lower(.66),lower(.76),4.6*w,d.cuff??d.trim,4.6*w)
    }else if(d.sleeve==='rolled'){
      r.cord(el,lower(.12),3.4*w,cloth,3.2*w)
    }else if(d.cut&&d.bracer)r.cord(lower(.4),lower(.8),2.8*w,d.bracer,2.3*w)
    else if(d.cut&&d.sleeve!=='none')r.cord(lower(.72),lower(.78),2.35*w,d.gold)
    else if(d.cut){}
    else if(d.bun)r.cord(lower(.7),lower(.75),2.4*w,gold)
    else r.cord(lower(d.cap?.53:.36),lower(.74),2.92*w,hide,2.18*w)
    fingers(r,el,hand,out,sign,d.glove?{...d,skin:d.glove}:d,free)
  }
}

export function paint(p,design,free=false,body=p){
  const r=new Ink()
  // Separate the two sides at the pass, even when the boots overlap.
  if(Math.abs(body.Rp[0][2])>1)r.far=body.Rp[0][2]<0?[6,8,10]:[7,9,11]
  legs(r,p,design,body)
  // A swinging knee can push a fold but cannot cut through the fabric.
  for(let i=0;i<r.z.length;i++)r.z[i]-=22
  if(design.cut)garb(r,body,design)
  else tunic(r,body,design)
  if(design.cloak||design.cap&&!design.apron)mantle(r,body,design)
  if(design.cloak)clasp(r,body,design)
  head(r,body,design)
  if(p!==body)r.fixHead()
  arms(r,p,design,free,body)
  return r
}
