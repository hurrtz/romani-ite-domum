import {heel,toe} from './stride.mjs'
import {Ink,local,add,mix,mul,sub,unit,light} from './ink.mjs'
import {leather,strap,boot,gold,bronze,iron,steel,darkIron,straw,wicker,linen,bleached,hide,earth,clay,blend} from './dyes.mjs'

const sides=[-1,1]
const raise=(p,y)=>add(p,[0,-y,0])
const wrap=u=>u>16?u-32:u
const dyeOf=c=>typeof c==='function'?c(0,0):c

// --- Surfaces -------------------------------------------------------------

// Where the cloth of a skirt falls into folds, once around the wearer. Broad
// light ridges with one or two dark lines between them, never evenly spaced.
const FOLDS=[0,0,.42,.16,0,0,0,.46,.2,0,.4,0,0,0,.44,.18,0,.4,0,0,0,.45,.14,0,.38,0,0,.16,.46,0,0,.12]
// Hair falls in strands.
const STRANDS=[0,.45,0,-.5,.6,.2,0,.5,0,0,.4,-.5,.62,0,0,.45]

// Cloth that hangs from the belt. The folds open towards the hem.
const hanging=(r,weave,depth=1)=>(u,v)=>{
  const c=typeof weave==='function'?weave(u,v):weave
  r.dip=-FOLDS[Math.floor(u)&31]*depth
  return c
}
// Cloth over the chest: two slack arcs between the shoulders, and short
// creases where it is gathered in the belt.
const draped=(r,weave,belt,slack=1)=>(u,v)=>{
  const c=typeof weave==='function'?weave(u,v):weave,x=wrap(u),a=Math.abs(x)
  const arc=(at,wide)=>a<wide&&Math.abs(v-at+.11*a*a)<.62
  if(slack&&(arc(8.4,5.2)||arc(12.6,3.4)))r.dip=-.34
  else if(v>belt-3.4&&FOLDS[Math.floor(u+5)&31]>.3)r.dip=-.34
  return c
}
// A garment laid round the shoulders: folds run across the wearer.
const swathed=(r,weave,slope=.42,every=3.4)=>(u,v)=>{
  const c=typeof weave==='function'?weave(u,v):weave
  const w=(((v+wrap(u)*slope)%every)+every)%every
  r.dip=w<1?-.42:w<1.7?-.16:0
  return c
}
// Worn leather: a little uneven, darker towards the lap.
const SPECKS=[0,0,.2,0,.34,0,0,.22,0,0,.3,0,0,.2,0,.36,0]
const blot=(a,b)=>((Math.imul(a+91,73856093)^Math.imul(b+57,19349663))>>>3)%13
const worn=(r,weave,much=1)=>(u,v)=>{
  const n=blot(Math.floor(u*.55+20),Math.floor(v*.45)),m=blot(Math.floor(u+40),Math.floor(v*.9)+31)
  r.dip=(n<3?-.3:0)-(m<2?.34:0)+(m>11?.3:0)
  r.dip*=much
  return typeof weave==='function'?weave(u,v):weave
}
const hairy=(r,hair)=>(u,v)=>{
  r.dip=-STRANDS[Math.floor(u*.9+v*.16+64)&15]
  return hair
}
const shaggy=(r,fur)=>(u,v)=>{
  const row=Math.floor(v/2.2+20)
  r.dip=-SPECKS[(Math.floor(u*1.3+row*2.5+40)*5+row*3+170)%17]*1.3
  return fur
}
const plaited=(r,dye)=>(u,v)=>{
  r.dip=(Math.floor(u*.8+32)+Math.floor(v*.8+32))&1?-.3:0
  return dye
}
// Bands of cloth or straps wound round the shin.
const bound=(r,dye,under,every=2.6,wide=1.1,slant=1.2)=>(u,v)=>{
  const w=(((v+u*slant)%every)+every)%every
  if(w<wide){if(!under)r.dip=-.55;return under??dye}
  return dye
}

// --- Head -----------------------------------------------------------------

// Hair that shows whatever is worn on top of it. Lengths are those of a head
// eleven pixels wide.
const crops={
  shaved(){},
  short(){},
  // Down to the shoulders, tucked behind the ears.
  long({r,at,hair}){
    for(const s of sides){
      r.cord(at(s*4.6,1,-1.4),at(s*5.2,-7.5,-2),2.3,hair,1.7)
      r.cord(at(s*1.8,0,-4.2),at(s*2.1,-9.5,-4.9),2.8,hair,2)
    }
  },
  // Two plaits falling forward over the shoulders.
  plaits({r,at,hair,braid,d}){
    for(const s of sides){
      r.cord(at(s*4.8,.4,-.2),at(s*4.9,-5.5,2.4),1.9,hair,1.7)
      r.cord(at(s*4.9,-5.5,2.4),at(s*3.7,-14.5,5.2),1.75,braid,1.3)
      r.ball(at(s*3.6,-15,5.3),1.35,1,1.3,d.trim)
      r.ball(at(s*3.5,-16.6,5.4),1.2,1.4,1.2,hair)
    }
  },
  // One thick plait down the back, over the shoulder on the near side.
  plait({r,at,hair,braid,d}){
    r.cord(at(-1.6,.5,-4),at(-5.4,-5.6,-3.2),2.6,hair,2.2)
    r.cord(at(-5.4,-5.6,-3.2),at(-8,-19,-1.4),2,braid,1.5)
    r.ball(at(-8.1,-19.8,-1.3),1.5,1.1,1.5,gold)
    r.ball(at(-8.3,-21.8,-1.2),1.5,2.1,1.4,hair)
  },
  knot({r,at,hair,d}){
    r.ball(at(0,8.4,-1.6),2.3,2.4,2.3,hair)
    r.fabric([[at,5.9,2.1,2.1],[at,6.9,2.2,2.2,d.tie??d.trim]])
  },
  // Two looped buns with a pin.
  loops({r,at,hair,d}){
    for(const s of sides)r.ball(at(s*3,7.6,-2.4),2.4,2.6,2.3,hair)
    r.cord(at(-6,7.2,-1.6),at(6,7.2,-1.6),.62,gold)
    r.ball(at(-6.3,7.2,-1.6),1.05,1.05,1,d.trim)
  },
  bun({r,at,hair}){
    r.ball(at(0,3.6,-6),3,2.9,2.8,hair)
  },
  // Stiff with lime water and combed back, as warriors wore it.
  spikes({r,at,hair}){
    for(const [x,y,z] of [[0,10,-4],[-3.4,9,-4.4],[3.4,9,-4.4],[-5.6,6.2,-5.4],[5.6,6.2,-5.4],[0,7,-8.6]])
      r.cord(at(x*.5,4,-1),at(x,y,z),2.3,hair,.7)
  },
  // Pinned up at the nape, below whatever covers the head.
  nape({r,at,hair}){
    r.ball(at(0,-1.6,-5.4),2.7,2.4,2.3,hair)
  },
  // Curls piled on the crown.
  crown({r,at,hair}){
    for(let i=-2;i<=2;i++)r.ball(at(2.2*i,4.6-.55*i*i,2.6),2.2,2.3,2.2,hair)
    r.ball(at(0,5,-1.6),5.6,3.4,5.2,hair)
  },
  // Close and springy.
  cropped({r,at,hair}){
    r.ball(at(0,2.6,-1.1),6.3,5.4,6.1,hair)
  }
}

// Hair piled on the crown has no room under a hat.
const under=d=>!d.hat||d.hat==='band'?d.crop:{knot:'nape',loops:'nape',bun:'nape',crown:'short',spikes:'short',cropped:'short'}[d.crop]??d.crop

// One kind of headgear each. The forehead and the face stay clear.
const hats={
  band({r,at,d}){
    r.fabric([[at,2.2,6.1,5.9],[at,3.9,6.35,6.25,d.scarf]])
    r.cord(at(-3.4,2.6,-5.2),at(-5.4,-3.4,-6.4),.95,d.scarf)
    r.cord(at(-3,2.6,-5.4),at(-3,-4.4,-7),.95,d.scarf)
  },
  turban({r,at,d}){
    const cloth=swathed(r,d.scarf,.5,2.5)
    r.fabric([[at,2,6,5.8],[at,3,7.3,7.1,cloth],[at,5.4,7.6,7.4,cloth],[at,7.6,6,5.8,cloth],[at,8.6,2.4,2.4,cloth],[at,8.7,.1,.1,cloth]])
    r.take()
    r.cord(at(2.6,2.4,-6),at(4.4,-6.6,-6.6),1.7,d.scarf,1.2)
  },
  // Cloth wound high over the hair.
  wrap({r,at,d}){
    const cloth=swathed(r,d.scarf,.55,2.6)
    r.fabric([[at,2.1,6,5.8],[at,3.1,6.6,6.4,d.trim],[at,4,6.9,6.7,cloth],[at,7,7.5,7.3,cloth],[at,9.8,6,5.8,cloth],[at,11,2.4,2.4,cloth],[at,11.1,.1,.1,cloth]])
  },
  // A little round cap.
  cap({r,at,d}){
    r.fabric([[at,2.4,6,5.8],[at,3.6,6.4,6.2,d.trim],[at,6.4,6.1,5.9,d.scarf],[at,7.6,4.6,4.4,d.scarf],[at,7.9,.1,.1,d.scarf]])
  },
  // The wide straw hat of the fields.
  brim({r,at,d}){
    const w=plaited(r,d.straw)
    r.fabric([[at,3.4,5.6,5.6],[at,2.6,10.4,10,d.straw],[at,3.2,10.6,10.2,w],[at,4.1,6.3,6.1,w]])
    r.take()
    r.fabric([[at,3.7,6,5.8],[at,4.9,6,5.8,d.band??strap]])
    r.take()
    r.fabric([[at,4.8,5.9,5.7],[at,7.4,5.3,5.1,w],[at,8.6,3,2.9,w],[at,8.7,.1,.1,w]])
  },
  // A broad felt hat, brim turned down.
  petasos({r,at,d}){
    r.fabric([[at,3.6,5.6,5.6],[at,2.6,9,8.6,d.scarf],[at,3.2,9.2,8.8,d.scarf],[at,4.4,6.1,5.9,d.scarf]])
    r.take()
    r.fabric([[at,4,6,5.8],[at,6.8,5.3,5.1,d.scarf],[at,8.2,2.6,2.5,d.scarf],[at,8.3,.1,.1,d.scarf]])
  },
  cone({r,at,d}){
    const w=plaited(r,d.straw)
    r.fabric([[at,3.6,5.6,5.6],[at,2.5,10.8,10.4,d.straw],[at,3.1,11,10.6,w],[at,6,6.6,6.4,w],[at,8.8,2.4,2.3,w],[at,10.4,.3,.3,w]])
  },
  // A hood, open at the face, over its own shoulder cape.
  hood({r,at,d}){
    r.ball(at(0,1.8,-1.9),6.8,6.6,6.6,d.scarf)
    r.cord(at(0,6,-3.6),at(0,4.8,-9.4),3,d.scarf,1)
    for(const s of sides){
      r.cord(at(s*5,4,2),at(s*5.4,-3.6,2.6),1.5,d.scarf,1.7)
      r.cord(at(s*5.4,-3.6,2.6),at(s*2.2,-6.4,3.8),1.8,d.scarf)
    }
    r.cord(at(-4.4,5.2,3.2),at(4.4,5.2,3.2),1.3,d.scarf)
  },
  // Knitted, with a turned-up edge.
  wool({r,at,d}){
    const knit=(u,v)=>{r.dip=Math.floor(v*.8+20)&1?-.28:0;return d.scarf}
    r.fabric([[at,2,6,5.8],[at,2.4,6.6,6.4,d.fur],[at,4.2,6.7,6.5,d.fur]])
    r.take()
    r.fabric([[at,4.1,6.3,6.1],[at,6.9,5.6,5.4,knit],[at,8.6,3,2.9,knit],[at,8.9,.1,.1,knit]])
  },
  // The pointed felt cap of craftsmen: a pilos, or a northern cap.
  felt({r,at,d}){
    r.fabric([[at,2.2,6,5.8],[at,3.3,6.5,6.3,d.scarf],[at,5.6,6,5.8,d.scarf],[at,8.4,3.9,3.8,d.scarf],[at,10.4,1.8,1.7,d.scarf],[at,11,.1,.1,d.scarf]])
  },
  // Black gauze over the knot, with two stiff wings.
  gauze({r,at,d}){
    r.fabric([[at,2.4,6,5.8],[at,3.4,6.4,6.2,d.scarf],[at,5.8,6.1,5.9,d.scarf]])
    r.take()
    r.fabric([[at,5.4,4.9,4.6],[at,9.8,5.3,4.9,d.scarf],[at,10,.1,.1,d.scarf]])
    for(const s of sides)r.cord(at(s*4,4,-5),at(s*9.6,3.4,-5.4),1.05,d.scarf,.9)
  },
  // A square of cloth tied over the crown.
  cloth({r,at,d}){
    r.ball(at(0,3.4,-1.2),6.5,4.9,6.4,d.scarf)
    r.fabric([[at,2.2,6.2,6],[at,3.6,6.5,6.4,d.scarf]])
    r.take()
    r.ball(at(0,1.4,-7),1.8,1.5,1.5,d.scarf)
    r.cord(at(-.6,1,-6.8),at(-2.6,-3.8,-7.2),1.15,d.scarf)
    r.cord(at(.6,1,-6.8),at(2.2,-3,-7.6),.95,d.scarf)
  },
  // A veil or shawl over the hair, down to the shoulders.
  shawl({r,at,d}){
    r.ball(at(0,2.9,-1.6),6.6,5.6,6.5,d.scarf)
    for(const s of sides)r.cord(at(s*4.6,3,-1.6),at(s*5.6,-7.4,-2.6),2.2,d.scarf,2.9)
    r.cord(at(0,1,-4.6),at(0,-8.4,-5),4,d.scarf,4.4)
    r.take()
    r.cord(at(-4.6,3.9,2.5),at(4.6,3.9,2.5),.7,d.trim)
  },
  // White and full, for whoever bakes or cooks.
  cook({r,at,d}){
    r.fabric([[at,2.1,6.1,5.9],[at,4,6.5,6.3,bleached]])
    r.take()
    r.ball(at(0,5.6,-.8),7.3,3.3,6.9,bleached)
  },
  // A close cap of hide with flaps over the ears.
  leather({r,at,d}){
    const skin=d.leather
    r.ball(at(0,3,-1),6.5,5.2,6.3,skin)
    for(const s of sides)r.cord(at(s*5.6,2,-.8),at(s*5.2,-3.8,.4),1.5,skin,1.2)
    r.take()
    r.fabric([[at,2.2,6.3,6.1],[at,3.5,6.7,6.5,skin]])
    r.cord(at(0,3.6,6),at(0,8.2,-1),.75,skin)
  },
  // The helmet of the legions: a neck guard, a brow band, broad cheek pieces.
  legion({r,at,d}){
    r.ball(at(0,3,-.8),6.5,5.6,6.4,d.helm)
    r.cord(at(-3.4,-2.6,-5.6),at(3.4,-2.6,-5.6),2,d.helm)
    for(const s of sides)r.cord(at(s*4.9,1.6,-1.3),at(s*4.3,-4.4,.4),1.2,d.helm,.9)
    r.take()
    r.fabric([[at,2.1,6.4,6.4],[at,3.6,6.8,7.2,d.brass??bronze]])
    r.ball(at(0,8.4,-1),1.1,1,1.1,d.brass??bronze)
    if(d.crest){
      r.take()
      r.cord(at(0,8.6,3.4),at(0,8.6,-5),1.7,d.crest,1.5)
      r.cord(at(0,10,2.6),at(0,9.6,-5.4),1.5,d.crest,1.2)
    }
  },
  // Steel cone with a guard over the nose, rings over the neck.
  nasal({r,at,d}){
    for(const s of sides)r.cord(at(s*5.2,1,-1.8),at(s*5.2,-4.8,-2),1.9,d.mail,2.2)
    r.cord(at(0,0,-4.6),at(0,-5.4,-4.8),3.6,d.mail,3.9)
    r.take()
    r.fabric([[at,2,6.1,5.9],[at,5.4,6,5.8,d.helm],[at,8,3.9,3.8,d.helm],[at,9.8,.5,.5,d.helm],[at,9.9,.1,.1,d.helm]])
    r.take()
    r.fabric([[at,1.9,6.2,6],[at,3.1,6.6,6.4,d.brass??darkIron]])
    r.cord(at(0,3,6.1),at(0,-1,6.4),.9,d.brass??darkIron)
  },
  // Round bronze cap with a padded rim and a white plume.
  plume({r,at,d}){
    r.ball(at(0,3.2,-.6),6.4,5.4,6.2,d.helm)
    r.take()
    r.fabric([[at,1.9,6.2,6],[at,3.3,6.8,6.6,d.scarf]])
    r.take()
    r.cord(at(0,8.4,-.6),at(.4,11.4,-4.6),1.2,d.plume,2)
  },
  // Lacquered plates over the neck, a red tuft on the spike.
  lacquer({r,at,d}){
    const lames=(u,v)=>{r.dip=((v%2.6)+2.6)%2.6<.9?-.5:0;return d.helm}
    for(const s of sides)r.cord(at(s*5.6,1.8,-.8),at(s*6,-4.6,-1),1.8,lames,2.1)
    r.cord(at(0,.8,-5),at(0,-5,-6),3.6,lames,4)
    r.take()
    r.ball(at(0,3.4,-.8),6.3,5.4,6.2,d.helm)
    r.take()
    r.fabric([[at,2,6.3,6.1],[at,3.3,6.7,6.5,d.brass??darkIron]])
    r.cord(at(0,8.2,-.8),at(0,10,-.8),.8,d.brass??bronze)
    r.take()
    r.cord(at(0,10.2,-1),at(0,9.4,-4.8),1.7,d.plume,1)
  },
  // The bronze cap of the Celts: a neck guard, cheek pieces and a knob.
  knob({r,at,d}){
    r.ball(at(0,3,-.7),6.4,5.7,6.3,d.helm)
    r.cord(at(-3,-1.8,-5.4),at(3,-1.8,-5.4),1.7,d.helm)
    for(const s of sides)r.cord(at(s*4.9,1.6,-1.3),at(s*4.3,-4.2,.4),1.2,d.helm,.9)
    r.take()
    r.fabric([[at,2,6.4,6.2],[at,3.2,6.8,6.7,d.brass??gold]])
    r.cord(at(0,8.4,-.8),at(0,10.4,-.8),1,d.brass??gold,1.3)
  }
}

// A helmet or a hat by itself, at the head it was made for.
export const headgear=(r,at,d)=>hats[d.hat]({r,at,d})

function head(r,p,d){
  const {hair,skin,beard}=d
  // Keep the head turn and the chin angle through each crouch. The head is
  // seen from less high above than the body, on whichever side: otherwise
  // the crown of a hat covers the face.
  const [u,v,w]=p.Rh.map(a=>{const [x,y,z]=unit(a);return [x,y*.94-z*.342,z*.94+y*.342]})
  const at=local(raise(p.headC,1.8),[u,v,w])
  const ball=(x,y,z,rx,ry,rz,c)=>r.ball(at(x,y,z),rx,ry,rz,c)
  const slim=d.female?.92:1
  r.take(4)
  ball(0,.9,-.2,5.1*slim,5.7,5.4,skin)
  ball(0,-2.7,1.1,4.1*slim,3.5,4.1,skin)
  ball(0,-1.2,5.6,.95,1.3,1.35,skin)
  for(const s of sides)ball(s*5*slim,-.2,-.7,1.15,1.8,1.4,skin)
  if(p.still)asleep(r,at,d)
  else face(r,at,d,w)
  r.take(5)
  const mane=hairy(r,hair),braid=(u,v)=>{r.dip=(Math.floor(v/2.1+u*.13+40)&1)?-.42:0;return hair}
  if(d.crop!=='shaved'){
    // Whatever covers the crown presses the hair flat under it.
    const flat=d.hat&&d.hat!=='band'
    if(flat)ball(0,1.6,-1.3,5.5,4,5,mane)
    else ball(0,2.7,-1.3,5.8*slim+.1,4.6,5.6,mane)
    ball(0,-.2,-2.9,5.4*slim,4.7,3.9,mane)
    for(const s of sides)ball(s*4.6*slim,flat?1.4:1.9,1,1.25,flat?1.9:2.4,2,mane)
  }
  if(beard)beards[beard===true?'full':beard]({r,at,ball,hair:mane,d})
  crops[under(d)]?.({r,at,hair:mane,braid,d})
  if(d.earring)for(const s of sides)ball(s*5.3,-2.6,.4,.95,1.15,.9,gold)
  if(d.hat){
    r.take()
    hats[d.hat]({r,at,d})
  }
  if(d.net){
    // A veil of thin cloth from the brim to the collar.
    r.take()
    for(let i=-4;i<=4;i++){
      const a=i*.34
      r.cord(at(8.4*Math.sin(a),2,8.4*Math.cos(a)),at(6.4*Math.sin(a),-6.8,7*Math.cos(a)),.5,linen)
    }
  }
}

const beards={
  full({r,at,ball,hair}){
    ball(0,-4.7,1.6,4.7,2.7,4.1,hair)
    for(const s of sides)ball(s*4.1,-2.4,1.2,1.3,3,2.6,hair)
    r.cord(at(-1.7,-2.7,5.2),at(1.7,-2.7,5.2),.7,hair)
    ball(0,-5.6,3.6,2.8,2.3,2,hair)
  },
  long({r,at,ball,hair,d}){
    beards.full({r,at,ball,hair})
    r.cord(at(0,-5.6,3.8),at(0,-11.4,4.6),3,hair,1.3)
  },
  moustache({r,at,hair}){
    for(const s of sides){
      r.cord(at(s*.5,-2.5,5.5),at(s*2.9,-3.5,4.5),.95,hair,.85)
      r.cord(at(s*2.9,-3.5,4.5),at(s*3.4,-6.2,3.8),.85,hair,.6)
    }
  },
  goatee({r,at,hair}){
    for(const s of sides)r.cord(at(s*.5,-2.6,5.4),at(s*2.6,-3.6,4.4),.75,hair,.6)
    r.cord(at(0,-5,4.6),at(0,-9.6,4.6),1.5,hair,.5)
  },
  // A day or two without a razor.
  stubble(){}
}

// The features are placed on whole pixels of the drawn head and keep their
// shape while the head turns: a brow of three over an eye of two, the shaded
// side of the nose, two or three for the mouth. A single dot would come and
// go at the size people have on the road.
function face(r,at,d,w){
  const {skin}=d
  if(w[2]<-.05)return
  const brow=d.female?blend(d.hair[2],skin[1],.3):blend(d.hair[2],0x120808,.35),white=blend(skin[4],0xfff6ea,.62),iris=0x1c0f0d
  const lip=d.female?blend(skin[2],0xa02c2c,.42):skin[2]
  const turn=w[0]
  const spot=(x,y,z)=>{const q=at(x,y,z);return [Math.round(q[0]),Math.round(q[1]),q[2]]}
  if(Math.abs(turn)>.8){
    // From the side: one eye close behind the bridge of the nose.
    const out=Math.sign(turn),s=(at(1,0,0)[2]>at(-1,0,0)[2]?1:-1)
    const [x,y]=spot(s*2.4,.35,4.9),[mx,my]=spot(s*.8,-3.9,4.4)
    r.mark(x,y,iris);r.mark(x-out,y,white)
    for(let i=d.female?-1:-2;i<1;i++)r.mark(x+i*out+(d.female?0:out),y-1,brow)
    if(!d.beard||d.beard==='stubble'||d.beard==='goatee')for(const i of [0,1])r.mark(mx-i*out,my,lip)
    return
  }
  const eye=(s)=>{
    // Off to the far side of a turned head, only the corner is left.
    const [x,y]=spot(s*2.35,.35,4.9)
    const away=s*turn
    if(away<-.8)return
    const out=turn>=0?1:-1
    if(away>.72)return
    const far=away>.2
    if(far){
      r.mark(x,y,iris);r.mark(x-out,y,white)
      r.mark(x,y-1,brow);r.mark(x-out,y-1,brow)
      return
    }
    const look=Math.abs(turn)<.12?-s:out
    r.mark(x,y,white)
    r.mark(x+look,y,iris)
    // Looking straight ahead, the inner end of the brow stays open.
    const facing=Math.abs(turn)<.12
    r.mark(x-look,y-1,d.female&&!facing?skin[3]:brow);r.mark(x,y-1,brow);r.mark(x+look,y-1,facing?skin[d.female?4:3]:brow)
  }
  eye(-1);eye(1)
  // The nose casts its shade away from the sun.
  const [nx,ny]=spot(0,-1.6,6)
  const side=turn>.3?-1:1
  r.mark(nx+(turn<-.3?1:side),ny,skin[2]);r.mark(nx,ny+1,skin[2])
  r.mark(nx+(turn>.3?0:1),ny-1,skin[3])
  const [mx,my]=spot(0,-3.9,5)
  if(!d.beard||d.beard==='stubble'||d.beard==='goatee'){
    for(let i=-1;i<2;i++)r.mark(mx+i,my,lip)
  }
}

// The eyes are closed and the head may lie on any side, so the features are
// short strokes that turn with it instead of whole pixels in a row.
function asleep(r,at,d){
  const {skin}=d,brow=blend(d.hair[2],0x120808,.35),lash=blend(skin[0],0x120808,.55)
  const stroke=(a,b,colour)=>{
    for(let i=0;i<=8;i++){
      const q=mix(at(...a),at(...b),i/8)
      r.mark(q[0],q[1],colour)
    }
  }
  for(const s of sides){
    stroke([s*1.5,1.7,5],[s*3.4,1.7,4.4],brow)
    stroke([s*1.4,.1,5],[s*3.2,.1,4.4],lash)
  }
  stroke([0,-.9,6.4],[0,-2.4,6],skin[2])
  if(!d.beard||d.beard==='stubble'||d.beard==='goatee')stroke([-1.2,-3.9,4.8],[1.2,-3.9,4.8],blend(skin[1],0x401414,.3))
}

// --- Legs -----------------------------------------------------------------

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
    const shin=limb(knee,ankle,mul(body.Rp[0],sign)),at=local(ankle,foot)
    r.take(side==='L'?6:7)
    const shoe=d.shoe??boot,kind=d.feet??'shoes'
    const sole=(dye,top,wide=2.35)=>{
      r.cord(at(0,-heel[0],heel[1]),at(0,-toe[0],toe[1]),heel[2],dye,toe[2])
      if(top)r.cord(at(0,-1.1,-1.4),at(0,-1.2,4.7),wide,top,wide)
    }
    // Skin first: whatever is worn on the leg lies over it.
    const bare=!d.legs||d.short
    if(bare){
      r.relief=FLESH*.7
      r.cord(hip,mix(hip,knee,.54),4.05*w,d.skin,3.85*w)
      r.cord(mix(hip,knee,.54),knee,3.85*w,d.skin,2.6*w)
      r.ball(add(knee,mul(front,1.2)),2.1*w,2.4*w,2.1*w,(u,v)=>{r.dip=v>1.1&&v<2.1?-.36:0;return d.skin})
      const calf=add(shin(.32),mul(front,-.5))
      r.cord(knee,calf,2.5*w,d.skin,2.95*w)
      r.cord(calf,ankle,2.95*w,d.skin,1.75*w)
      r.relief=0
    }
    if(d.legs){
      // Trousers: wide at the thigh, gathered at the ankle or bound to the
      // knee. The short ones of field and shore are rolled up below it.
      const t=(u,v)=>{const c=typeof d.legs==='function'?d.legs(u+3,v):d.legs;r.dip=Math.abs(u-1.4+v*.07)<.5?-.34:0;return c}
      const thigh=Math.hypot(...sub(knee,hip))*.46
      r.relief=SLEEVE
      r.cord(hip,mix(hip,knee,.54),4.5*w,t,4.35*w)
      r.cord(mix(hip,knee,.54),knee,4.35*w,gathered(r,t,thigh),3.6*w)
      if(d.short){
        r.cord(knee,shin(.26),3.6*w,gathered(r,t,0),3.7*w)
        r.relief=0
        r.take()
        r.cord(shin(.24),shin(.34),3.75*w,t,3.75*w)
      }else{
        r.cord(knee,shin(.42),3.6*w,gathered(r,t,0),3.45*w)
        r.cord(shin(.42),shin(.92),3.45*w,t,2.6*w)
        r.relief=0
        if(d.wraps){
          r.take()
          r.cord(shin(.16),shin(.95),3.7*w,bound(r,d.wraps,undefined,2.7,1,.7),2.7*w)
        }
      }
    }
    if(kind==='bare'){
      sole(d.skin,d.skin,2.15)
      continue
    }
    r.take()
    if(kind==='caligae'||kind==='sandals'){
      // Straps over the bare foot, laced up the shin. The sole rolls on the
      // planted foot; its edge is dark.
      const lace=bound(r,shoe,d.skin,3,1.5,0)
      if(kind==='caligae')r.cord(shin(.52),shin(.97),2.6*w,lace,2.05*w)
      sole(shoe)
      r.take()
      r.cord(at(0,-.5,-.95),at(0,-1,4.5),2.35,bound(r,d.skin,shoe,2.8,1.2,0),2.05)
      r.cord(shin(.9),ankle,2.1*w,shoe,2.1)
      continue
    }
    if(kind==='boots'){
      r.cord(shin(.36),shin(.95),3.3*w,shoe,2.4*w)
      r.take()
      r.cord(shin(.34),shin(.42),3.45*w,d.cuffed??shoe,3.4*w)
    }else r.cord(shin(.84),ankle,2.6*w,shoe,2.5)
    sole(shoe,shoe,2.2)
  }
}

// --- What somebody carries ------------------------------------------------

// On the back while they work out of doors.
const gear={
  quiver({r,at,d}){
    r.cord(at(4,0,-7.6),at(-5,11.5,-8.6),2,leather,2.4)
    r.take()
    for(const x of [-1.5,.2,1.9])r.cord(at(-5.2+x,12.4,-8.6),at(-6.4+x*1.3,16.2,-8.8),.8,bleached)
    r.take()
    r.cord(at(7,-1,4.2),at(-6.4,10.4,5.4),.9,strap)
  },
  pack({r,at,d}){
    r.ball(at(0,4.6,-9.6),6.4,6.6,4.3,worn(r,d.pack??hide))
    r.take()
    r.cord(at(-5.8,11.4,-8.9),at(5.8,11.4,-8.9),2.3,d.bed)
    r.take()
    for(const s of sides)r.cord(at(s*5.2,11.2,3.2),at(s*6.2,2.6,5.6),.95,strap)
  },
  basket({r,at,d}){
    const w=plaited(r,wicker),back=(x,y,z)=>at(x,y,z-9.4)
    r.fabric([[back,-3,.1,.1],[back,-2.8,4.8,3.6,w],[back,4,6,4.6,w],[back,9.2,7,5.4,w]])
    r.take()
    r.fabric([[back,9.1,7,5.4],[back,10.3,7.3,5.7,wicker],[back,10.4,5.6,4,wicker[1]],[back,10.3,.1,.1,wicker[0]]])
    r.take()
    for(const s of sides)r.cord(at(s*5.2,11.2,3.2),at(s*6.2,2.6,5.6),.95,strap)
  },
  coil({r,at,d}){
    const rope=(u,v)=>{r.dip=Math.floor(v*.7+u*.4+40)&1?-.4:0;return linen}
    r.cord(at(-7.2,11,3),at(5.8,-.4,6.6),1.7,rope)
    r.cord(at(-7.2,11,-3),at(5.8,-.4,-6.6),1.7,rope)
  },
  bag({r,at,d}){
    r.cord(at(-7,11,3.4),at(7.6,-3,4.6),.95,strap)
    r.cord(at(-7,11,-3.4),at(7.6,-3,-4.6),.95,strap)
    r.take()
    r.ball(at(9,-6,.4),2.9,4,3.6,d.satchel??hide)
  },
  // A pick across the back, its iron above the shoulder.
  pickaxe({r,at}){
    r.cord(at(6,-7,-8),at(-6.4,13.6,-8.4),1.05,hide)
    r.take()
    const iron2=[[-13.4,10.4],[-10.4,13.4],[-6.6,14.9],[-2.6,15.4],[1.4,14.2]]
    for(let i=1;i<iron2.length;i++)r.cord(at(...iron2[i-1],-8.4),at(...iron2[i],-8.4),i===1?.7:1.3,iron,i===4?.7:1.3)
  },
  // A folded net over the shoulder.
  net({r,at,d}){
    const mesh=(u,v)=>{r.dip=0;return (Math.floor(v*.9+u*.5+40)+Math.floor(v*.9-u*.5+40))&1?linen:storming}
    r.cord(at(-6.6,11,3.4),at(-7.6,-1,6),2.4,mesh,2.8)
    r.cord(at(-6.6,11,-3.4),at(-7.6,1,-6),2.4,mesh,2.8)
    r.cord(at(-6.6,11.4,3.4),at(-6.6,11.4,-3.4),2.4,mesh)
  }
}
const storming=earth

// What hangs at the belt: a sign of the trade that shows from the front and
// from the side. Drawn from the hip (x out to the side, y up, z forward).
const tools={
  hammer({r,at}){
    r.cord(at(0,3,0),at(.6,-6,.6),.95,hide)
    r.take()
    r.cord(at(-1.8,-6.6,.8),at(2.8,-6.2,.8),1.9,iron)
  },
  tongs({r,at}){
    r.cord(at(-1,3,0),at(-2,-7,.6),.75,darkIron);r.cord(at(1,3,0),at(1.2,-7,.6),.75,darkIron)
    r.ball(at(0,2.6,.4),1.5,1.3,1,darkIron)
  },
  axe({r,at}){
    r.cord(at(0,3.4,0),at(.6,-7.4,.4),.85,hide)
    r.take()
    for(const x of [.4,1.6,2.8])r.cord(at(x,-4.4+x*.5,.8),at(x,-6-x*.6,.8),1,steel)
  },
  saw({r,at}){
    r.ball(at(0,2,.4),1.7,1.6,1,hide)
    r.take()
    r.cord(at(0,.6,.4),at(.6,-9,.8),1.3,steel,.8)
  },
  chisel({r,at}){
    r.cord(at(-1.4,3,0),at(-1.4,-1.4,.2),1,hide);r.cord(at(-1.4,-1.4,.2),at(-1.4,-6,.2),.8,steel)
    r.take()
    r.cord(at(1.4,3,0),at(1.6,-3,.2),.8,hide);r.cord(at(.6,-4.4,.8),at(2.8,-4.4,-.2),1.7,hide)
  },
  sickle({r,at}){
    r.cord(at(0,2.6,0),at(0,-1.4,.2),.95,hide)
    r.take()
    let a=at(0,-1.4,.4)
    for(const q of [[1.8,-3.6],[2.6,-6],[1.6,-8.2],[-1,-9.2]]){const b=at(q[0],q[1],.8);r.cord(a,b,.8,steel);a=b}
  },
  knife({r,at}){
    r.cord(at(0,2.4,0),at(.2,-.6,.3),.95,strap)
    r.take()
    r.cord(at(.2,-.6,.3),at(1,-7,.6),1.3,leather,.7)
  },
  cleaver({r,at}){
    r.cord(at(0,3,0),at(0,-.4,.2),.95,strap)
    r.take()
    r.cord(at(-.8,-1.8,.4),at(-.8,-6.4,.4),1.1,steel);r.cord(at(.9,-1.8,.4),at(.9,-6.4,.4),1.1,steel)
  },
  purse({r,at,d}){
    r.ball(at(0,-2.8,.6),2.7,3.3,2.2,worn(r,d.purse??hide))
    r.take()
    r.cord(at(-1.4,0,.8),at(1.4,0,.8),.95,strap)
    r.ball(at(0,-1.4,2.4),.9,.9,.8,gold)
  },
  spindle({r,at,d}){
    r.cord(at(0,2.6,0),at(0,-1.4,.3),.6,hide)
    r.take()
    r.ball(at(0,-3.8,.5),2.1,2.7,1.9,(u,v)=>{r.dip=Math.floor(v*.9+20)&1?-.35:0;return d.yarn??bleached})
    r.take()
    r.cord(at(0,-6.6,.5),at(0,-9.4,.5),.7,hide)
  },
  scroll({r,at}){
    r.cord(at(-1.4,2,0),at(-1.4,-7,.4),1.5,bleached);r.cord(at(1.6,1,0),at(1.6,-7.6,.4),1.5,linen)
    r.take()
    r.cord(at(-2.6,-2.4,1),at(2.8,-2.8,1),.7,wineTie)
  },
  keys({r,at}){
    r.cord(at(0,1.6,.2),at(0,-3,.4),.6,iron);r.cord(at(-.4,-3.4,.6),at(-1.6,-6.4,.6),.75,iron);r.cord(at(.6,-3.4,.6),at(1.8,-6,.6),.75,iron)
  },
  flask({r,at}){
    r.ball(at(0,-3.4,.5),2.4,2.9,2.1,clay)
    r.take()
    r.cord(at(0,.6,.3),at(0,-1,.4),1.1,clay)
  },
  cloth({r,at,d}){
    r.cord(at(0,1,.2),at(.6,-8,1),1.9,d.towel??bleached,2.2)
  },
  brush({r,at}){
    r.cord(at(0,2.6,0),at(0,-3,.3),.9,hide)
    r.take()
    r.cord(at(0,-3.6,.4),at(0,-6.4,.5),1.7,straw,2)
  },
  pick({r,at}){
    r.cord(at(0,3.4,0),at(.4,-7,.4),.85,hide)
    r.take()
    r.cord(at(-3,-4.2,.8),at(0,-5.4,.8),.8,iron,1.1);r.cord(at(0,-5.4,.8),at(3.2,-4,.8),1.1,iron,.7)
  }
}
const wineTie=[0x1a0809,0x3c1214,0x5a1c20,0x74272f,0x8a3038,0xb05a5a]

// What lies round the neck.
const necks={
  // An open ring of twisted gold with two knobs.
  torc({r,at}){
    const twist=(u,v)=>{r.dip=Math.floor(u*.9)&1?-.4:0;return gold}
    r.fabric([[at,-2.4,4.2,4],[at,-3,5,4.8,twist],[at,-4.2,5.2,5,twist],[at,-4.7,4.2,4,twist]])
    r.take()
    for(const s of sides)r.ball(at(s*1.7,-3.8,5.1),1.35,1.3,1.2,gold)
  },
  // Rows of beads as wide as the shoulders.
  collar({r,at,d}){
    const row=(a,b)=>u=>Math.floor(u)%3?a:b
    r.fabric([[at,-1.8,3.8,3.6],[at,-2.7,5.4,5,row(d.beads,gold)],[at,-3.7,6.9,6,row(gold,d.beads)],[at,-4.8,8.2,6.9,row(d.beads,d.beads2??bleached)],[at,-5.6,8.9,7.3,gold]])
  },
  fur({r,at,d}){
    const coat=shaggy(r,d.fur)
    for(let i=0;i<10;i++){
      const a=i*Math.PI/5
      r.ball(at(8*Math.sin(a),-3.4-.5*Math.cos(a),5.8*Math.cos(a)),3.2,2.7,2.9,coat)
    }
  },
  // The bound edge of a neck opening.
  hem({r,at,d}){
    r.fabric([[at,-1.9,4.2,3.9],[at,-2.9,5.2,4.8,d.trim],[at,-3.5,5.7,5.2,d.trim]])
  },
  // A slit at the throat, bound with braid.
  slit({r,at,d}){
    r.fabric([[at,-1.9,4.2,3.9],[at,-2.9,5.2,4.8,d.trim],[at,-3.5,5.7,5.2,d.trim]])
    r.take()
    r.cord(at(0,-3.4,5.4),at(0,-7.4,6.6),1.15,d.trim)
    r.cord(at(0,-3,5.8),at(0,-4.6,7.2),.5,d.skin)
  },
  scarf({r,at,d}){
    const cloth=swathed(r,d.scarf,.2,2.4)
    r.fabric([[at,-.8,3.9,3.7],[at,-1.9,5.6,5.3,cloth],[at,-3.7,7.1,6.3,cloth],[at,-5.2,6.8,6.1,cloth]])
    r.take()
    r.cord(at(1.6,-4.6,6),at(3,-10.6,7.4),1.6,d.scarf,1.2)
  },
  beads({r,at,d}){
    r.fabric([[at,-2.9,4.6,4.4],[at,-3.8,5.6,5.3,u=>Math.floor(u)%2?d.beads:gold]])
  },
  bare(){}
}

// --- Garments ---------------------------------------------------------------

// The main garment, from the shoulders to the hem. What is open at the chest
// (a wrap skirt, one bare shoulder) lets the body show.
function gown(r,p,d,f){
  const {upper,belt,hips,hemAt,flare,depth,w}=f
  const weave=d.cloth,trim=d.trim??dyeOf(weave)
  const waist=f.reach,bust=d.female?.9:0,slim=d.female?.4:0
  const chest=draped(r,weave,waist),skirt=hanging(r,d.skirt??weave,d.pleated?1.25:1)
  r.take(2)
  const body=d.chest==='bare'||d.chest==='shoulder'
  if(body){
    // Breast and belly, with a line down the middle and under the ribs.
    const flesh=(u,v)=>{
      const x=wrap(u),a=Math.abs(x)
      if(a<.55&&v>5&&v<17||a<4.4&&Math.abs(v-9.6+.05*a*a)<.55||a<1.8&&Math.abs(v-14.4)<.5)r.dip=-.34
      else if(a>15.2)r.dip=-.34
      return d.skin
    }
    r.fabric([[upper,12.6,3,3],[upper,11.7,6.6*w,4.6,flesh],[upper,10.2,9.3*w,5.9,flesh],[upper,6,9*w,6.3*w,flesh],[upper,0,8.1*w,6*w,flesh],[belt,-1.4,7.7*w,5.7*w,flesh]])
  }
  if(d.chest==='shoulder'){
    // The exomis: fastened on one shoulder, the other side slips to the belt.
    r.take()
    const over=(u,v)=>{
      return v>5.5-6.4*Math.sin(u*Math.PI/16)?(r.dip=0,chest(u,v)):null
    }
    cut(r,[[upper,12.7,3.1,3.1],[upper,10.6,9.1*w,6.1,over],[upper,6,9.4*w,6.6*w,over],[upper,0,8.5*w,6.3*w,over],[belt,1.6,8.4*w,6.4*w,over],[belt,0,7.8*w,5.9*w,over]])
  }else if(d.chest!=='bare')r.fabric([
    [upper,12.6,3,3],[upper,11.7,(6.8-slim)*w,4.8,chest],[upper,10.2,(9.5-slim)*w,6.1,chest],[upper,6,(9.3-slim)*w,6.5*w+bust,chest,.15],
    [upper,0,(8.5-slim)*w,6.35*w,chest,.1],[belt,1.8,(8.5-slim)*w,6.5*w,chest,.1],[belt,0,(7.8-slim)*w,5.9*w,chest]],4)
  r.take()
  const edge=d.braided?((u,v)=>Math.floor(u*1.2)&1?trim:d.braided):trim
  const rows=[[belt,.4,(7.9-slim)*w,6*w],[hips,.6,8.7*w,6.6*w,skirt,.12],[hemAt,2.2,flare,depth,skirt,.3]]
  if(d.tiers)rows.splice(2,0,[f.between(.5),0,(8.7*w+flare)/2+.6,(6.6*w+depth)/2+.6,skirt,.2])
  rows.push([hemAt,d.border??.9,flare,depth+.05,d.border?edge:skirt,.3],[hemAt,-.7,flare-.1,depth,edge===trim||d.border?edge:edge,.28],
    [hemAt,-.8,.1,.1,dyeOf(trim)[0]])
  r.fabric(rows,4,waist)
}
// A weave may leave holes: whatever is under it shows.
function cut(r,rows,pleats){
  const dab=r.dab
  r.dab=function(x,y,z,dye,v){if(dye)dab.call(r,x,y,z,dye,v)}
  r.fabric(rows,pleats)
  delete r.dab
}

const armour={
  mail({r,upper,hips,w,d}){
    const rings=(u,v)=>{r.dip=(Math.floor(u*1.5+(Math.floor(v)&1))&1)?-.36:0;return d.mail}
    r.fabric([[upper,11.4,8*w,6*w],[upper,9.4,9.6*w,6.9*w,rings],[upper,0,9*w,6.8*w,rings],[hips,1,9.3*w,7.3*w,rings],[hips,-6,10*w,8.6*w,rings],[hips,-6.8,10*w,8.6*w,d.mail[1]]])
    r.take()
    for(const s of sides)r.ball(upper(s*8,9.6,0),4*w,3.4*w,4.6*w,rings)
  },
  scale({r,upper,w,d}){
    const scales=(u,v)=>{
      const row=Math.floor(v/2.3+20),x=(u*.8+(row&1)*.9)%1.8,y=v/2.3+20-row
      r.dip=y>.62?-.62:x<.55?-.34:0
      return d.helm
    }
    r.fabric([[upper,11.2,7.4*w,6*w],[upper,9.2,9.4*w,6.9*w,scales],[upper,0,8.9*w,6.8*w,scales],[upper,-3.4,8.8*w,6.8*w,scales]])
    r.take()
    for(const s of sides)r.cord(upper(s*5.6,12,-3),upper(s*5.6,10.6,4.6),2.2,iron)
  },
  // Iron hoops round the chest and over the shoulders, brass hooks in front.
  segments({r,upper,belt,w,d}){
    const hoops=(u,v)=>{
      const y=((v%3.1)+3.1)%3.1
      r.dip=y<.95?-.75:0
      const x=Math.abs(wrap(u))
      return x<.7&&y>1.2&&y<2.4?bronze:d.helm
    }
    r.fabric([[upper,11.4,5*w,4.8*w],[upper,9.8,9*w,6.7*w,hoops],[upper,0,9.3*w,7*w,hoops],[upper,-3.6,9*w,6.9*w,hoops]])
  },
  // Lacquered plates laced with cord, and a skirt of the same.
  plates({r,upper,hips,w,d}){
    const lace=(u,v)=>{
      const y=((v%3)+3)%3,x=u%2.1
      if(y<.9)return d.lace
      r.dip=x<.6?-.5:0
      return d.plate
    }
    r.fabric([[upper,11,7.6*w,6.2*w],[upper,8.8,9.6*w,7*w,lace],[upper,-3,9.2*w,7*w,lace],[hips,1.4,9.4*w,7.3*w,lace],[hips,-5.4,10.8*w,9*w,lace],[hips,-6.2,10.7*w,9*w,d.lace]])
    r.take()
    r.fabric([[hips,3.4,9.2*w,7.2*w],[hips,1.4,9.6*w,7.5*w,strap]])
  }
}

function aprons(r,p,d,f){
  const {upper,belt,hemAt,depth,w}=f
  const skin=d.stained?worn(r,d.apron,1.15):(u,v)=>{r.dip=Math.abs(u-1.6)<.55||Math.abs(u+2.6)<.5?(v>12?-.3:0):0;return d.apron}
  r.take()
  if(d.bib!==false)for(const s of sides){
    r.cord(upper(3.4*s,11.2,5),upper(4*s,6.4,6.7*w),.95,d.strings??d.apron)
    r.cord(upper(3.4*s,11.2,-5),upper(3*s,2,-6.8*w),.95,d.strings??d.apron)
  }
  r.take()
  const over=d.pinafore?1.7:.4,fall=hemAt(0,d.long?0:3.4,depth+.5+over)
  const rows=d.bib===false?[[belt(0,1,6.9*w),6]]:[[upper(0,7,7.3*w),5],[upper(0,0,7.5*w),6.6]]
  rows.push([belt(0,0,7.1*w),6.6],[add(mix(belt(0,0,7.3*w),fall,.5),mul(unit(p.Rp[2]),.8+over)),8.2],[fall,8.8])
  let down=0,last
  const across=unit(p.Rp[0]),ring=rows.map(([m,half])=>{
    if(last)down+=Math.hypot(...sub(m,last))
    last=m
    // Three points across, bent round the wearer.
    return [-1,0,1].map(s=>{
      const q=add(m,add(mul(across,s*half*w),mul(unit(p.Rp[2]),s?-2.4:0)))
      return [...q,light(...unit(add(unit(p.Rp[2]),mul(across,s*.5)))),s*half,down]
    })
  })
  for(let i=1;i<ring.length;i++)for(const j of [0,1]){
    const [a,b,c,e]=[ring[i-1][j],ring[i-1][j+1],ring[i][j],ring[i][j+1]]
    r.triangle(a,b,c,skin);r.triangle(b,c,e,skin)
  }
}

function belts(r,p,d,f){
  const {belt,w}=f,kind=d.belt??'leather'
  if(kind==='none')return
  r.take(3)
  if(kind==='leather'||kind==='broad'){
    const dye=d.girdle??strap,half=kind==='broad'?1.7:1.1
    r.fabric([[belt,half+.2,8*w,6.2*w],[belt,half,8.45*w,6.7*w,dye],[belt,-half,8.5*w,6.75*w,dye],[belt,-half-.2,8.2*w,6.5*w,dye[0]]])
    r.take()
    r.ball(belt(0,0,7*w),1.35,1.3,1,d.buckle??bronze)
    if(d.tail!==false){r.take();r.cord(belt(1.6,-.6,7*w),belt(2.2,-6.4,8.2*w),.9,dye)}
  }else if(kind==='cord'){
    const dye=d.girdle??hide
    r.fabric([[belt,.9,8*w,6.2*w],[belt,.7,8.35*w,6.6*w,plaited(r,dye)],[belt,-.7,8.4*w,6.65*w,plaited(r,dye)]])
    r.take()
    r.cord(belt(-1.2,-.4,7*w),belt(-2,-8,8.6*w),.7,dye)
    r.cord(belt(.4,-.4,7*w),belt(.4,-9.4,8.8*w),.7,dye)
  }else{
    // A broad sash, knotted, with loose ends.
    const dye=d.sash,cloth=swathed(r,dye,.1,2.1)
    r.fabric([[belt,3,7.9*w,6.1*w],[belt,2.5,8.4*w,6.6*w,cloth],[belt,-1.7,8.5*w,6.75*w,cloth],[belt,-2,8.3*w,6.6*w,dye[0]]])
    r.take()
    const s=kind==='side'?1:-1
    r.ball(belt(s*2.6,.2,7*w),1.5,1.5,1,dye)
    r.cord(belt(s*2.8,-.6,7*w),belt(s*4,-9.6,8.6*w),1.15,hanging(r,dye,.8),1.5)
    r.cord(belt(s*2.2,-.6,7*w),belt(s*1.4,-7.6,8.8*w),1.05,dye,1.3)
  }
}

function garb(r,p,d){
  const w=d.girth
  const upper=local(p.base,p.Rs),belt=local(p.waist,p.Rp),hips=local(p.hips,p.Rp)
  // Follow the thighs when crouching. While walking let the two sides of the
  // skirt meet below the knees and hang free of the stride.
  const long=d.hem>17
  const forward=mix(p.L.knee,p.R.knee,.5)
  const squat=Math.max(0,Math.min(1,(p.hips[1]+31)/10))
  // On somebody who lies down it follows the legs, and is no longer round.
  const lying=p.lying??0,flat=lying?1-.3*lying:1
  const hang=mix(add(p.hips,[0,.866*d.hem,-.5*d.hem]),add(p.hips,mul(unit(p.Rp[1]),-d.hem)),lying)
  const edge=mix(hang,mix(p.hips,forward,Math.min(1,d.hem/18)),long?.18+.8*squat:.54+.44*squat)
  const depth=(long?11.2:9.9)*flat,flare=(d.flare??(long?11.8:10))*w
  const hemAt=local(edge,p.Rp)
  const reach=Math.hypot(...sub(upper(0,12.6,0),upper(0,0,0)))+Math.hypot(...sub(upper(0,0,0),belt(0,0,0)))
  const between=t=>(x,y,z)=>add(mix(hips(x,0,z),hemAt(x,2,z),t),[0,-y,0])
  const f={upper,belt,hips,hemAt,flare,depth,w,reach,between}
  r.take(2)
  r.ball(p.waist,7.6*w,5.6,5.7*w,dyeOf(d.cloth))
  // The neck is bare skin above any collar.
  const at=local(p.neck,p.Rs)
  gown(r,p,d,f)
  if(d.vest){
    // A sleeveless jerkin, open in front.
    const open=(u,v)=>Math.abs(wrap(u))<2.2?null:worn(r,d.vest)(u,v)
    r.take()
    cut(r,[[upper,11.4,6.4*w,5.4*w],[upper,9.8,9.3*w,6.5*w,open],[upper,5,9.6*w,6.9*w,open],[upper,0,8.9*w,6.7*w,open],[belt,-1,8.6*w,6.7*w,open],[belt,-4.6,9*w,7.1*w,open]])
  }
  if(d.pinafore){
    // The apron dress: a tube of wool hung from two straps, a bronze brooch
    // on each and beads between them.
    r.take()
    const wool=hanging(r,d.pinafore,.8),low=f.hemAt
    r.fabric([[upper,5.8,8.3*w,6.3*w],[upper,5.2,9*w,7.3*w,d.band??d.trim],[upper,4.2,9*w,7.3*w,d.band??d.trim],[upper,0,8.5*w,6.9*w,wool],[belt,0,8.2*w,6.5*w,wool],
      [hips,0,9.1*w,7*w,wool,.15],[low,6.2,flare+.2,depth+.3,wool,.3],[low,4.8,flare+.25,depth+.35,d.band??d.trim,.3]],4)
    r.take()
    for(const s of sides){
      r.cord(upper(4.4*s,11.4,3.6),upper(4.2*s,5.4,7.1*w),1.15,d.pinafore)
      r.cord(upper(4.4*s,11.4,-3.6),upper(4.2*s,5.4,-7.1*w),1.15,d.pinafore)
    }
    r.take()
    for(const s of sides)r.ball(upper(4.2*s,5.8,7.9*w),1.6,1.9,1.1,bronze)
    r.take()
    r.cord(upper(-3.6,4.4,8*w),upper(0,2.6,8.4*w),.8,(u,v)=>Math.floor(v*.7)&1?d.beads:gold)
    r.cord(upper(0,2.6,8.4*w),upper(3.6,4.4,8*w),.8,(u,v)=>Math.floor(v*.7)&1?d.beads:gold)
  }
  if(d.armour)r.take(),armour[d.armour]({r,upper,belt,hips,w,d})
  if(d.cross){
    // The left side of the front closes over the right one. An apron hides
    // where it is tied.
    const bib=d.apron&&d.bib!==false
    r.take()
    r.cord(upper(3.4,12.4,3.4),upper(1.6,9.6,6.4*w),1.2,d.under??bleached)
    r.cord(upper(-3,12.4,3.6),upper(1,8.4,6.7*w),1.2,d.under??bleached)
    r.take()
    r.cord(upper(4.6,12,2.8),upper(1.7,8.6,6.7*w),1.25,d.trim)
    r.take()
    r.cord(upper(-4.4,12,3),upper(-.6,8.6,7*w),1.35,d.trim)
    r.cord(upper(-.6,8.6,7*w),bib?upper(.6,7.2,7.1*w):upper(3.4*w,4,7*w),1.35,d.trim)
    if(!bib)r.cord(upper(3.4*w,4,7*w),belt(5.6*w,2.4,5.4*w),1.35,d.trim)
    if(d.hem>17){r.take();r.cord(belt(3.4*w,-1.6,6.4*w),hemAt(4.6*w,.4,depth-1),1.1,d.trim)}
  }
  if(d.apron)aprons(r,p,d,f)
  belts(r,p,d,f)
  if(d.kit){
    // Up to three things hang at the belt: on either side of the buckle, where
    // the hands do not cover them, and on the right hip.
    const place=[[-4.9*w,6.3*w,-1],[5.2*w,6*w,1],[-7.8*w,2.6,-1]]
    for(const [i,name] of d.kit.entries()){
      if(!name)continue
      const [x,z,s]=place[i],hip=local(belt(x,-2,z),p.Rp)
      r.take(13)
      tools[name]({r,at:(a,b,c)=>hip(a*s,b,c),d})
    }
  }
  r.take(3)
  r.cord(raise(p.neck,-1.6),mix(p.neck,p.headC,.7),3*Math.min(1.08,w),d.skin,2.7)
  r.take()
  necks[d.neck??'hem']({r,at,d})
  if(d.palla)palla(r,p,d,f)
  if(d.stole)stole(r,d,f)
  if(d.back){r.take();gear[d.back]({r,at:upper,d})}
}

// The mantle of a Roman matron: over the left shoulder, across the back, under
// the right arm and over the left one again.
function palla(r,p,d,f){
  const {upper,belt,hips,w}=f
  const cloth=(u,v)=>{
    const side=Math.sin(u*Math.PI/16)
    if(v<9.4-8.6*side)return null
    const q=((v+side*10)%3.6+3.6)%3.6
    r.dip=q<1?-.44:q<1.8?-.18:0
    return d.palla
  }
  r.take()
  cut(r,[[upper,12.6,3.6,3.6],[upper,10.8,9.7*w,6.7*w,cloth],[upper,6,10.1*w,7.6*w,cloth],[upper,0,9.4*w,7.5*w,cloth],[belt,0,9.4*w,7.5*w,cloth],[hips,0,9.9*w,7.9*w,cloth],[hips,-6.5,10.6*w,9*w,(u,v)=>Math.sin(u*Math.PI/16)*4.4+v<31?cloth(u,v):null]])
  r.take()
  r.cord(upper(6.6*w,11.6,1),upper(7*w,-2,7.4*w),2.6,hanging(r,d.palla,.9),2.9)
  r.cord(upper(7*w,-2,7.4*w),hips(8*w,-9,8.4*w),2.9,hanging(r,d.palla,.9),3)
}

// A cloth laid over both shoulders, falling in arcs on the breast.
function stole(r,d,f){
  const {upper,w}=f,at=upper
  const fold=(u,v)=>{const a=Math.abs(wrap(u));r.dip=(((v+.07*a*a)%2.7)+2.7)%2.7<1?-.42:0;return d.stole}
  r.take()
  r.fabric([[at,13,4.4,4.2],[at,11.2,8.8*w,6.4*w,fold],[at,7.4,10*w,7.6*w,fold],[at,5.6,10*w,7.7*w,fold],[at,5,9.6*w,7.4*w,dyeOf(d.stole)[1]]])
}

// Drawn over the shoulders in front, where the cloak is pinned.
function clasp(r,p,d){
  const at=local(p.neck,p.Rs),weave=d.furry?shaggy(r,d.cloak):d.cloak
  r.take(3)
  if(d.closed){
    // The paenula: closed in front, a hood thrown back.
    const cape=(u,v)=>{const x=wrap(u);r.dip=Math.abs(x)<.6?-.5:-FOLDS[Math.floor(u+3)&31]*.8;return typeof weave==='function'?weave(u,v):weave}
    r.fabric([[at,-1.4,4,3.8],[at,-3,7,6.2,cape],[at,-6,10.6,8.4,cape],[at,-12.4,11.6,9.6,cape],[at,-13.2,11.6,9.6,dyeOf(d.cloak)[1]]])
  }else{
    for(const s of sides){
      r.cord(at(8*s,-3,-3),at(7.2*s,-3.6,3.2),2.7,weave)
      r.cord(at(7.2*s,-3.6,3.2),at(-3.2,-5.4,6.4),2,weave)
    }
    r.take()
    r.ball(at(-3.4,-5.2,8),1.6,1.6,1.2,d.brooch??gold)
  }
}

// A cloak hangs from the shoulders. Its free edge falls under gravity even
// when the hips roll forward in a squat.
function mantle(r,p,d){
  const shoulder=local(p.neck,p.Rs),hip=local(p.hips,p.Rp)
  const sway=(p.L.ankle[1]-p.R.ankle[1])*.18
  const dye=d.cloak,edge=d.border
  r.take(12)
  const n=16,ring=[]
  const cloth=(u,v)=>{
    const c=d.furry?shaggy(r,dye)(u,v):typeof dye==='function'?dye(u,v):dye
    const f=(u*1.31+(v>14?.5*Math.sin(v*.2):0))%4
    if(!d.furry)r.dip=f<1&&v>4?-.44:f<1.5&&v>4?-.18:0
    return edge&&v>d.long-2?edge:c
  }
  const fall=(d.fall??17)-2,lying=p.lying??0
  const drape=mix([0,.866*fall,-.5*fall],mul(unit(p.Rp[1]),-fall),lying)
  for(let i=0;i<=n;i++){
    const x=2*i/n-1,back=3*x*x
    const a=shoulder(7.4*x,-1.4,(d.armour?-7.4:-5.6)+back),b=hip(9.6*x-.6,-1.5,(d.armour?-10.4:-9.6)+back)
    const c=add(hip(10.6*x+sway-.6,-1.5,-11.4+4*x*x),drape)
    ring.push([a,b,c].map((q,j)=>[...r.rest(q),.5-.4*x,8+i,[0,17,17+fall][j]]))
  }
  d.long=17+fall
  for(let i=0;i<n;i++)for(const j of [0,1]){
    const [a,b,c,e]=[ring[i][j],ring[i+1][j],ring[i][j+1],ring[i+1][j+1]]
    r.triangle(a,b,c,cloth);r.triangle(b,c,e,cloth)
  }
}

// --- Arms -------------------------------------------------------------------

function fingers(r,el,hand,out,sign,d,free){
  const at=limb(el,hand,out),skin=d.skin,w=Math.min(1.08,d.girth)
  // The heel of the palm narrows at the wrist. The fingers curl
  // around a load and open slightly at the end of a relaxed hand.
  const length=Math.max(5,Math.hypot(...sub(hand,el)))
  const palm=(y,x,z)=>at(1+y/length,x*w,z*w*sign)
  r.cord(palm(-2.2,0,0),palm(.6,0,0),1.75*w,skin,2.5*w)
  for(const i of [-1,0,1]){
    const z=i*1.5
    r.take()
    r.cord(palm(.55,free?1.3:1.95,z),palm(2.2+(free?.56:0)-Math.abs(i)*.45,.42,z),1.15*w,skin,.95*w)
  }
  r.take()
  r.cord(palm(-1.25,-.6,1.65),palm(.7,-1.5,2.15),1.3*w,skin,1.02*w)
}

// Bare skin is round and smooth: a light along the upper edge and a shaded
// underside, where cloth breaks the light in its folds.
const FLESH=1.2
// Cloth over an arm or a leg is rounder than a skirt, but softer than skin.
const SLEEVE=.75
// Cloth gathers at a joint: short slanting folds on both sides of the elbow
// and the knee, the nearer the deeper. from: where along the piece the joint is.
const gathered=(r,dye,from,reach=5.4)=>(u,v)=>{
  const c=typeof dye==='function'?dye(u,v):dye,k=Math.abs(v-from)
  if(k<reach&&u<2.2&&((k+u*.45)%2.6+2.6)%2.6<.95)r.dip-=.8*(1-k/reach*.6)
  return c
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
      const offset=mul(out,d.hem>17?1.12:.62)
      el=add(el,offset)
      hand=add(hand,mul(offset,1.34))
    }
    const upper=limb(cap,el,out),lower=limb(el,hand,out)
    const cloth=d.sleeves??(d.chest==='bare'?d.skin:d.cloth),kind=d.sleeve??'short'
    const bareArm=d.chest==='bare'||kind==='none'||d.chest==='shoulder'&&side==='R'
    r.take(side==='L'?8:9)
    r.relief=FLESH
    // A slim elbow between the upper arm and the fuller forearm.
    r.cord(cap,upper(.45),4.1*w,d.skin,3.3*w)
    r.cord(upper(.45),el,3.3*w,d.skin,2.3*w)
    r.relief=0
    if(d.armlet){r.take();r.cord(upper(.5),upper(.58),3.3*w,gold)}
    if(!bareArm){
      r.take()
      const fold=(u,v)=>{const c=typeof cloth==='function'?cloth(u,v):cloth;r.dip=Math.abs(v-6.5-u*.5)<.6?-.34:0;return c}
      if(kind==='short'){
        r.cord(cap,upper(.42),4.7*w,fold,4.4*w)
        if(d.edged){r.take();r.cord(upper(.38),upper(.45),4.5*w,d.trim,4.4*w)}
      }else{
        const long=Math.hypot(...sub(el,cap))
        r.relief=SLEEVE
        r.cord(cap,upper(.6),4.55*w,fold,3.8*w)
        r.cord(upper(.6),el,3.7*w,gathered(r,fold,long*.4),3.3*w)
        r.relief=0
      }
      // Armour covers the shoulder: iron strips, or a short sleeve of rings.
      if(d.armour==='segments'){r.take();r.cord(cap,upper(.34),5.2*w,(u,v)=>{const y=((v%2.7)+2.7)%2.7;r.dip=y<.95?-.75:0;return d.helm},4.9*w)}
      if(d.armour==='mail'){r.take();r.cord(cap,upper(.5),4.8*w,(u,v)=>{r.dip=(Math.floor(u*1.2+40)+Math.floor(v+40))&1?-.36:0;return d.mail},4.6*w)}
      if(d.armour==='plates'){r.take();r.cord(cap,upper(.46),4.9*w,(u,v)=>{const y=v%2.8;if(y<.9)return d.lace;return d.plate},4.9*w)}
    }
    r.take(side==='L'?10:11)
    r.relief=FLESH
    r.cord(el,lower(.26),2.15*w,d.skin,2.65*w)
    r.cord(lower(.26),hand,2.65*w,d.skin,1.6*w)
    r.relief=0
    if(!bareArm&&kind==='long'){
      r.relief=SLEEVE
      r.cord(el,lower(.76),3.2*w,gathered(r,cloth,0),2.55*w)
      r.relief=0
      r.take()
      r.cord(lower(.74),lower(.82),2.7*w,d.cuff??d.trim,2.6*w)
    }else if(!bareArm&&kind==='wide'){
      r.relief=SLEEVE
      r.cord(el,lower(.62),3.3*w,gathered(r,cloth,0),4.3*w)
      r.relief=0
      r.take()
      r.cord(lower(.62),lower(.72),4.4*w,d.cuff??d.trim,4.4*w)
    }else if(!bareArm&&kind==='rolled'){
      r.cord(el,lower(.08),3.3*w,cloth,3.2*w)
      r.take()
      r.cord(lower(.06),lower(.16),3.45*w,cloth,3.4*w)
    }
    if(d.bracer){r.take();r.cord(lower(.36),lower(.78),2.75*w,bound(r,d.bracer,undefined,3.4,.8),2.2*w)}
    if(d.bangle){r.take();r.cord(lower(.74),lower(.8),2.15*w,gold)}
    r.take()
    r.relief=FLESH
    fingers(r,el,hand,out,sign,d.glove?{...d,skin:d.glove}:d,free)
    r.relief=0
  }
}

export function paint(p,design,free=false,body=p){
  const r=new Ink()
  r.lying=!!body.lying
  // Separate the two sides at the pass, even when the boots overlap.
  if(Math.abs(body.Rp[0][2])>1)r.far=body.Rp[0][2]<0?[6,8,10]:[7,9,11]
  legs(r,p,design,body)
  // A swinging knee can push a fold but cannot cut through the fabric.
  for(let i=0;i<r.z.length;i++)r.z[i]-=22
  garb(r,body,design)
  if(design.cloak){
    mantle(r,body,design)
    clasp(r,body,design)
  }
  head(r,body,design)
  if(p!==body)r.fixHead()
  arms(r,p,design,free,body)
  return r
}
