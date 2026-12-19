// Yard props drawn beside a facade, one texel to one source pixel like
// the PixelLab elevations, so a code prop never shows a coarser pixel
// than the building behind it. Each prop stands on the ground point it is
// given in local units and may be mirrored. Tops take snow, flames glow
// at night, and everything goes through the same rear and mirrored views
// as the facade.

const INK=0x342333
const C={
  oak:[0x4a2a24,0x71322c,0xab5c2e,0xd08a4a,0xf5b455],
  pine:[0x3a2620,0x5c3a28,0x86553a,0xa8724a,0xc99364],
  bark:[0x2e221e,0x4b3326,0x6d4a33,0x8f6845],
  cut:[0x8a5a34,0xc98f55,0xe8bc7c,0xf7dba6],
  stone:[0x4a4650,0x6d6772,0x938b92,0xb9b0ad,0xdcd3c8],
  leaf:[0x1f3a2a,0x2f5a32,0x4a7d3a,0x6fa245,0x9cc95a],
  soil:[0x3b2a24,0x5a3c2c,0x7a5238],
  hide:[0x6b3f2a,0x9a6340,0xc48a5a,0xe2b07c],
  hay:[0x8a6a2a,0xc29a3c,0xe4c45a,0xf6e08c],
  cloth:[0x2a2f4e,0x3a4a8a,0x4e68b4,0x7a94d6],
  water:[0x1d3a52,0x2e5f80,0x4f8fb0,0x9fd0e0],
  bronze:[0x3a2a22,0x6a4a2c,0x9a6e3a,0xc89a52,0xf0cc7c],
  fish:[0x5a5e6a,0x8a909a,0xbcc2c8,0xe6ecef],
  sack:[0x6a5238,0x957552,0xbfa077,0xdcc39a],
  rope:[0x5a4430,0x8a6a48,0xb89468],
  fire:[0xb12e1e,0xe0602a,0xff9c38,0xffd65c,0xfff6c0],
}

// A drawing pen on the texel grid around a ground point.
function pen(s,x,y,flip){
  const ox=Math.round(x*2),oy=Math.round(y*2),f=flip?-1:1
  const p={
    px(u,v,c){if(c!=null)s.speck((ox+f*u)/2,(oy+v)/2,c)},
    rect(u,v,w,h,c){for(let j=0;j<h;j++)for(let i=0;i<w;i++)p.px(u+i,v+j,c)},
    seg(u0,v0,u1,v1,c){
      const n=Math.max(Math.abs(u1-u0),Math.abs(v1-v0),1)
      for(let i=0;i<=n;i++)p.px(Math.round(u0+(u1-u0)*i/n),Math.round(v0+(v1-v0)*i/n),c)
    },
    fill(pts,c){
      const ys=pts.map(q=>q[1]),lo=Math.floor(Math.min(...ys)),hi=Math.ceil(Math.max(...ys))
      for(let v=lo;v<=hi;v++){
        const hits=[]
        for(let j=0;j<pts.length;j++){
          const [a,b]=pts[j],[c2,d]=pts[(j+1)%pts.length]
          if((b<=v+.5&&d>v+.5)||(b>v+.5&&d<=v+.5))hits.push(a+(v+.5-b)*(c2-a)/(d-b))
        }
        hits.sort((m,n)=>m-n)
        for(let i=0;i+1<hits.length;i+=2)for(let u=Math.round(hits[i]);u<Math.round(hits[i+1]);u++)p.px(u,v,c)
      }
    },
    edge(pts,c){for(let j=0;j<pts.length;j++)p.seg(...pts[j],...pts[(j+1)%pts.length],c)},
    snow(paint){const was=s.exposed;s.exposed=true;paint();s.exposed=was},
    glow(paint){const was=s.exposed;s.exposed=3;paint();s.exposed=was},
    lit(paint){const was=s.exposed;s.exposed=2;paint();s.exposed=was},
    // An isometric block: back corner (u,v) on top, a texels along the
    // right axis, b along the left axis, h high. Colours: top, left, right.
    box(u,v,a,b,h,[top,left,right],snowy=true){
      const B=[u,v],R=[u+2*a,v+a],L=[u-2*b,v+b],F=[u+2*a-2*b,v+a+b]
      const dn=q=>[q[0],q[1]+h]
      p.fill([L,F,dn(F),dn(L)],left);p.fill([F,R,dn(R),dn(F)],right)
      const t=()=>p.fill([B,R,F,L],top)
      snowy?p.snow(t):t()
      p.edge([B,R,dn(R),dn(F),dn(L),L],INK);p.seg(...F,...dn(F),INK)
      p.seg(L[0]+1,L[1],F[0],F[1]-0,lighten(top))
    },
    // A log lying along the right axis, its cut end facing the viewer.
    log(u,v,len,r){
      for(let i=0;i<len;i++){
        for(let j=-r;j<=r;j++){
          const c=j<=-r+1?C.bark[3]:j<0?C.bark[2]:j<r-1?C.bark[1]:C.bark[0]
          p.px(u+2*i,v+i+j,c);p.px(u+2*i+1,v+i+j,c)
        }
        p.px(u+2*i,v+i-r-1,INK);p.px(u+2*i+1,v+i+r+1,INK)
      }
      p.disc(u,v,r,[C.cut[0],C.cut[1],C.cut[2],C.cut[3]])
    },
    disc(u,v,r,cs){
      for(let j=-r;j<=r;j++)for(let i=-r;i<=r;i++){
        const d=Math.hypot(i,j)
        if(d>r+.3)continue
        p.px(u+i,v+j,d>r-.7?INK:d<r*.35?cs[3]:(i+j<0?cs[2]:cs[1]))
      }
    },
    post(u,v,h,cs=C.oak){
      p.rect(u,v-h,2,h,cs[2]);p.seg(u,v-h,u,v-1,cs[3]);p.seg(u+2,v-h,u+2,v,INK)
      p.seg(u-1,v-h,u-1,v,INK);p.seg(u-1,v-h-1,u+2,v-h-1,INK);p.px(u+1,v-1,cs[1])
    },
  }
  return p
}
function lighten(c){
  const r=Math.min(255,(c>>16)+28),g=Math.min(255,((c>>8)&255)+28),b=Math.min(255,(c&255)+28)
  return (r<<16)|(g<<8)|b
}

// A woodcutter's chopping block with an axe in it and a pile of split logs.
function chopping(s,x,y,flip){
  const p=pen(s,x,y,flip)
  p.log(-30,-8,9,4);p.log(-22,-12,9,4);p.log(-26,-16,9,4)
  p.box(-1,-12,4,4,9,[C.cut[2],C.oak[2],C.oak[1]])
  for(const [u,v] of [[0,-9],[1,-8],[-1,-8]])p.px(u,v,C.cut[0])
  p.seg(2,-11,9,-22,INK);p.seg(3,-11,10,-22,C.oak[3]);p.seg(4,-11,11,-21,C.oak[2])
  p.fill([[-1,-13],[4,-15],[5,-10],[0,-9]],C.stone[3]);p.edge([[-1,-13],[4,-15],[5,-10],[0,-9]],INK)
  p.seg(0,-12,3,-14,C.stone[4])
}

// A forester's bed of saplings in a plank frame.
function saplings(s,x,y,flip){
  const p=pen(s,x,y,flip)
  p.box(-12,-12,14,5,3,[C.soil[1],C.pine[2],C.pine[1]])
  for(const [u,v,h] of [[-8,-8,10],[0,-4,13],[8,0,9],[-2,-10,8],[6,-6,11]]){
    p.seg(u,v,u,v-h,C.oak[1]);p.px(u+1,v-h+2,C.oak[0])
    for(let j=-3;j<=3;j++)for(let i=-3;i<=3;i++){
      if(i*i+j*j*1.4>10)continue
      p.px(u+i,v-h-2+j,i+j<-2?C.leaf[4]:i+j<1?C.leaf[3]:i+j<3?C.leaf[2]:C.leaf[1])
    }
    p.px(u-3,v-h-2,INK);p.px(u+3,v-h-1,INK);p.px(u,v-h-5,INK)
  }
}

// A hunter's frame with a stretched hide.
function hideframe(s,x,y,flip){
  const p=pen(s,x,y,flip)
  p.post(-12,0,30);p.post(12,-6,30)
  p.seg(-13,-30,14,-37,INK);p.seg(-13,-29,14,-36,C.oak[3]);p.seg(-13,-28,14,-35,C.oak[1])
  const hide=[[-8,-25],[0,-29],[9,-30],[8,-17],[10,-10],[0,-7],[-9,-6],[-7,-15]]
  p.fill(hide,C.hide[2])
  p.fill([[-6,-23],[2,-26],[6,-24],[0,-15],[-5,-12]],C.hide[3])
  p.fill([[2,-15],[8,-17],[8,-11],[1,-9]],C.hide[1])
  p.edge(hide,INK)
  for(const [a,b,c,d] of [[-8,-25,-11,-27],[9,-30,11,-33],[10,-10,11,-8],[-9,-6,-11,-5]])p.seg(a,b,c,d,C.rope[1])
}

// A fishing net hung over a rail beside a basket of fish.
function netrack(s,x,y,flip){
  const p=pen(s,x,y,flip)
  p.post(-14,0,26);p.post(14,-8,26)
  p.seg(-15,-26,16,-35,INK);p.seg(-15,-25,16,-34,C.pine[3])
  for(let i=0;i<28;i++){
    const top=-25-Math.round(i*8/28),sag=Math.round(14+3*Math.sin(i/28*Math.PI))
    for(let j=1;j<sag;j++)if((i+j)%4===0||(i-j+40)%4===0)p.px(-13+i,top+j,C.rope[(i+j)%3===0?2:1])
  }
  p.box(-20,-6,5,5,7,[C.fish[2],C.pine[2],C.pine[1]],false)
  for(const [u,v] of [[-20,-6],[-18,-5],[-21,-4],[-17,-3]]){p.px(u,v,C.fish[3]);p.px(u+1,v,C.fish[1])}
}

// A farm cart heaped with hay.
function haycart(s,x,y,flip){
  const p=pen(s,x,y,flip)
  p.seg(14,-6,30,2,INK);p.seg(14,-7,30,1,C.oak[2])
  p.box(-14,-16,14,7,6,[C.oak[2],C.oak[2],C.oak[1]],false)
  const hay=[[-15,-17],[-6,-25],[8,-22],[14,-17],[13,-11],[-1,-4],[-14,-10]]
  p.snow(()=>p.fill(hay,C.hay[2]))
  p.fill([[-10,-19],[-4,-23],[4,-21],[-2,-15]],C.hay[3]);p.fill([[4,-14],[12,-16],[11,-12],[2,-8]],C.hay[1])
  for(const [u,v] of [[-8,-17],[0,-20],[6,-15],[-3,-12],[9,-19]])p.px(u,v,C.hay[0])
  p.edge(hay,INK)
  for(const [u,v] of [[-9,-1],[9,-6]]){p.disc(u,v,5,[C.oak[1],C.oak[2],C.oak[3],C.oak[0]]);p.px(u,v,INK)}
}

// A hurdle of woven rails beside a hay rack.
function hurdle(s,x,y,flip){
  const p=pen(s,x,y,flip)
  for(const u of [-20,-6,8,22])p.post(u,Math.round(u/2),14,C.pine)
  for(const v of [-12,-8,-4]){p.seg(-20,v-10,23,v+11,INK);p.seg(-20,v-9,23,v+12,C.pine[3])}
  p.box(-34,-22,8,4,12,[C.hay[2],C.pine[2],C.pine[1]])
  for(let i=0;i<8;i++)p.seg(-34+2*i,-22+i,-36+2*i,-12+i,C.pine[0])
}

// A stone trough with water and two pails.
function trough(s,x,y,flip){
  const p=pen(s,x,y,flip)
  p.box(-8,-14,12,5,7,[C.stone[3],C.stone[2],C.stone[1]],false)
  p.fill([[-7,-13],[14,-3],[11,-1],[-10,-11]],C.water[1]);p.seg(-5,-12,10,-4,C.water[3])
  for(const [u,v] of [[-20,-4],[18,6]]){
    p.box(u,v-6,3,3,6,[C.water[2],C.oak[2],C.oak[1]],false)
    p.seg(u-5,v-3,u+6,v-3,C.stone[0])
  }
}

// A bronze figure raising an arm on a stepped plinth.
function statue(s,x,y,flip){
  const p=pen(s,x,y,flip)
  p.box(0,-12,8,8,6,[C.stone[4],C.stone[3],C.stone[2]])
  p.box(0,-24,5,5,12,[C.stone[3],C.stone[3],C.stone[2]])
  const b=C.bronze,body=[[-3,-44],[3,-44],[4,-36],[3,-24],[-3,-24],[-4,-36]]
  p.fill(body,b[2]);p.fill([[-3,-44],[0,-44],[-1,-24],[-3,-24],[-4,-36]],b[3])
  p.edge(body,INK)
  p.disc(0,-48,3,[b[1],b[2],b[3],b[4]])
  p.seg(3,-42,9,-53,INK);p.seg(4,-42,9,-52,b[3]);p.seg(-3,-41,-6,-32,b[1])
  p.px(9,-54,b[4]);p.px(-1,-49,b[4])
}

// A stack of grain sacks on a pallet.
function sacks(s,x,y,flip){
  const p=pen(s,x,y,flip)
  p.box(-4,-10,12,8,2,[C.pine[3],C.pine[2],C.pine[1]],false)
  const sack=(u,v)=>{
    const o=[[u-6,v-3],[u,v-7],[u+7,v-4],[u+7,v+2],[u+1,v+5],[u-6,v+2]]
    p.snow(()=>p.fill([[u-6,v-3],[u,v-7],[u+7,v-4],[u+1,v-1]],C.sack[3]))
    p.fill([[u-6,v-3],[u+1,v-1],[u+1,v+5],[u-6,v+2]],C.sack[2])
    p.fill([[u+1,v-1],[u+7,v-4],[u+7,v+2],[u+1,v+5]],C.sack[1])
    p.edge(o,INK);p.px(u,v-6,C.rope[0])
  }
  sack(-6,-12);sack(6,-6);sack(-8,-4);sack(4,2);sack(-1,-14)
}

// Two vats of indigo and a pole of dyed cloth.
function dyevats(s,x,y,flip){
  const p=pen(s,x,y,flip)
  p.post(-24,-2,30);p.post(4,-16,30)
  p.seg(-25,-32,5,-47,INK);p.seg(-25,-31,5,-46,C.oak[3])
  p.fill([[-20,-33],[-10,-38],[-10,-14],[-20,-10]],C.cloth[2]);p.fill([[-8,-39],[0,-43],[0,-24],[-8,-20]],C.cloth[1])
  p.edge([[-20,-33],[-10,-38],[-10,-14],[-20,-10]],INK);p.edge([[-8,-39],[0,-43],[0,-24],[-8,-20]],INK)
  for(const [u,v] of [[-6,-2],[12,4]]){
    p.box(u,v-10,5,5,10,[C.cloth[0],C.oak[2],C.oak[1]],false)
    p.fill([[u,v-9],[u+8,v-5],[u,v-1],[u-8,v-5]],C.cloth[2]);p.seg(u-5,v-6,u+2,v-8,C.cloth[3])
    for(const d of [3,7])p.seg(u-10,v-10+d+5,u,v-10+d+10,C.stone[1])
  }
}

// A small boat turned keel up on two trestles.
function upturned(s,x,y,flip){
  const p=pen(s,x,y,flip)
  for(const [u,v] of [[-12,-2],[12,10]]){p.seg(u-3,v,u,v-9,INK);p.seg(u+3,v,u,v-9,INK);p.seg(u-3,v-1,u,v-8,C.oak[2])}
  // The keel runs from the bow at the left to the transom at the right.
  const keel=t=>[-26+50*t,-24+24*t-Math.round(3*Math.sin(Math.PI*t))]
  const rail=t=>{const k=keel(t),d=1+10*Math.sin(Math.PI*Math.min(1,t*1.15))**.7;return [k[0]-3*d/10,k[1]+d]}
  const top=[],low=[]
  for(let i=0;i<=20;i++){top.push(keel(i/20));low.unshift(rail(i/20))}
  const hull=[...top,...low]
  p.fill(hull,C.pine[2])
  for(let k=1;k<4;k++){
    const line=[];for(let i=0;i<=20;i++){const a=keel(i/20),b=rail(i/20);line.push([a[0]+(b[0]-a[0])*k/4,a[1]+(b[1]-a[1])*k/4])}
    for(let i=0;i<20;i++)p.seg(Math.round(line[i][0]),Math.round(line[i][1]),Math.round(line[i+1][0]),Math.round(line[i+1][1]),k===1?C.pine[3]:C.pine[1])
  }
  p.fill([[22,-3],[24,0],[23,5],[20,3]],C.pine[0])
  p.snow(()=>{for(let i=0;i<20;i++){const a=keel(i/20),b=keel((i+1)/20);p.seg(Math.round(a[0]),Math.round(a[1])-1,Math.round(b[0]),Math.round(b[1])-1,C.pine[4])}})
  p.edge(hull.map(q=>q.map(Math.round)),INK)
}

// A rack of split fish drying in the wind.
function fishrack(s,x,y,flip){
  const p=pen(s,x,y,flip)
  for(const [u,v] of [[-18,0],[18,-12]]){p.seg(u-5,v,u,v-30,INK);p.seg(u+5,v,u,v-30,INK);p.seg(u-4,v,u,v-29,C.pine[3])}
  p.seg(-19,-31,19,-43,INK);p.seg(-19,-30,19,-42,C.pine[3])
  for(let i=0;i<6;i++){
    const u=-14+i*6,v=-30-Math.round(i*12/6*1)
    p.seg(u,v,u,v+3,C.rope[1])
    const f=[[u-2,v+3],[u+2,v+3],[u+3,v+11],[u,v+15],[u-3,v+11]]
    p.fill(f,C.fish[i%2?2:1]);p.seg(u-1,v+5,u-1,v+11,C.fish[3]);p.edge(f,INK)
  }
}

// A gilded sun disc above a stepped plinth.
function sundisc(s,x,y,flip){
  const p=pen(s,x,y,flip)
  p.box(0,-19,7,7,5,[C.stone[4],C.stone[3],C.stone[2]])
  p.fill([[-3,-11],[3,-11],[2,-32],[-2,-32]],C.stone[3]);p.seg(-3,-11,-2,-32,C.stone[4]);p.edge([[-3,-11],[3,-11],[2,-32],[-2,-32]],INK)
  p.disc(0,-40,8,[C.bronze[2],C.bronze[3],C.bronze[4],0xfff6c0])
  for(let a=0;a<12;a++){const t=a*Math.PI/6;p.px(Math.round(11*Math.cos(t)),-40+Math.round(11*Math.sin(t)),C.bronze[4])}
}

// An armillary sphere of bronze rings on a stone pedestal.
function armillary(s,x,y,flip){
  const p=pen(s,x,y,flip)
  p.box(0,-18,6,6,6,[C.stone[4],C.stone[3],C.stone[2]])
  p.fill([[-2,-11],[2,-11],[2,-24],[-2,-24]],C.stone[2]);p.edge([[-2,-11],[2,-11],[2,-24],[-2,-24]],INK)
  const cx=0,cy=-36,r=11
  for(let i=0;i<64;i++){
    const t=i/64*2*Math.PI
    p.px(cx+Math.round(r*Math.cos(t)),cy+Math.round(r*Math.sin(t)),C.bronze[3])
    p.px(cx+Math.round(r*Math.cos(t)),cy+Math.round(r*.35*Math.sin(t)),C.bronze[2])
    p.px(cx+Math.round(r*.4*Math.cos(t)),cy+Math.round(r*Math.sin(t)),C.bronze[4])
  }
  p.seg(cx-12,cy+8,cx+12,cy-8,INK);p.disc(cx,cy,2,[C.bronze[1],C.bronze[2],C.bronze[4],C.bronze[4]])
}

// A guard's brazier: an iron bowl of fire on three legs.
function brazier(s,x,y,flip){
  const p=pen(s,x,y,flip)
  for(const [a,b] of [[-6,0],[6,0],[0,3]])p.seg(a,b,a*.4,-12,INK)
  p.fill([[-8,-16],[8,-16],[5,-11],[-5,-11]],C.stone[1]);p.edge([[-8,-16],[8,-16],[5,-11],[-5,-11]],INK)
  p.glow(()=>{
    const f=C.fire
    p.fill([[-6,-17],[6,-17],[3,-24],[0,-30],[-3,-23]],f[1])
    p.fill([[-4,-17],[4,-17],[1,-26],[-2,-22]],f[2]);p.fill([[-2,-17],[2,-17],[0,-22]],f[3]);p.px(0,-18,f[4])
  })
}

// A lamp post beside a door where the walls have no window to light: an
// iron lantern on a bracket, its candle glass lit at night.
function lamppost(s,x,y,flip){
  const p=pen(s,x,y,flip)
  p.rect(-1,-26,2,26,C.pine[1]);p.seg(-1,-26,-1,-1,C.pine[0]);p.rect(-2,-2,4,2,C.stone[1])
  p.seg(0,-26,6,-26,C.bark[0]);p.px(6,-25,INK)
  p.rect(3,-24,7,1,INK);p.rect(4,-23,5,1,C.bark[1])
  p.edge([[3,-22],[9,-22],[9,-14],[3,-14]],INK);p.rect(4,-13,5,1,C.bark[1])
  p.lit(()=>{p.rect(4,-21,5,7,0xffc957);p.rect(5,-20,3,5,0xfff1a6)})
}

// The same post with a red paper lantern, as Jade streets hang them.
function paperlamp(s,x,y,flip){
  const p=pen(s,x,y,flip)
  p.rect(-1,-26,2,26,C.oak[1]);p.seg(-1,-26,-1,-1,C.oak[0]);p.rect(-2,-2,4,2,C.stone[1])
  p.seg(0,-26,6,-26,C.oak[0]);p.px(6,-25,INK);p.rect(4,-24,5,1,C.bronze[3])
  p.lit(()=>{
    p.fill([[3,-22],[10,-22],[11,-18],[10,-14],[3,-14],[2,-18]],0xe0602a)
    p.rect(4,-21,6,6,0xff8a3c);p.rect(5,-20,3,3,0xffd65c)
  })
  p.edge([[3,-23],[10,-23]],INK);p.rect(4,-13,5,1,C.bronze[3]);p.px(6,-12,0xe0602a);p.px(6,-11,0xe0602a)
}

export const props={chopping,saplings,hideframe,netrack,haycart,hurdle,trough,statue,sacks,dyevats,upturned,fishrack,sundisc,armillary,brazier,lamppost,paperlamp}

// Draw a measured entry's props: [name, x, y, flip] in source pixels.
export function furnish(s,home,local){
  for(const [name,x,y,flip] of home.props??[])props[name](s,...local(home,[x,y]),!!flip)
}
