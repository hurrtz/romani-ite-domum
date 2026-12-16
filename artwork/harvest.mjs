import {rnd, pick, palette} from './pixels.mjs'

const ink=0x392937,wood=0x714039,sun=0xebae63,light=0xffdc86
const cream=palette('693337 9e4229 c86723 e89020 ffb632 ffd96a fff7bb')
const clay=palette('482632 7f3231 9d4331 bb5531 d96c3e f59a57 ffc47b')
const leaves=palette('263430 235036 316337 448433 75a437 a8bd3a dadd64')

// The same proportions for the wares at the kiln, on the potter's
// wheel and under the cider press. Raise the neck as the wheel turns.
export function vessel(s,x,y,stage=7,glazed=false,spin=0){
  const h=5+stage*1.6
  if(glazed){
    for(const d of [1,-1]){
      s.ellipse(x+d*5,y-10,3,4,ink)
      s.ellipse(x+d*5,y-10,2,3,d<0?clay[6]:clay[3])
      s.ellipse(x+d*5,y-10,1,2,ink)
    }
  }
  for(let j=0;j<h;j++){
    const t=j/h, width=Math.round(3+3.1*Math.sin(t*Math.PI)-2.4*Math.max(0,(t-.6)/.4)*stage/7)
    for(let i=-width;i<=width;i++){
      const n=i/width, v=y-j+Math.round(.28*Math.sqrt(width**2-i**2))
      const band=n<-.78?3:n<-.55?6:n<-.1?5:n<.4?4:n<.64?3:2
      let col=clay[Math.max(1,band-Number(j%3===0&&!glazed))]
      if(glazed && j>4 && j<8)col=j===6?0x337574:0xffd984
      if(!glazed && Math.abs(i+width*.52+Math.sin(spin)*1.3)<.75 && t>.35)col=clay[6]
      s.dot(x+i,v,j===0||Math.abs(i)===width?ink:col)
    }
  }
  const r=stage<4?5:4
  s.ellipse(x,y-h,r,2,ink)
  s.line(x-r+1,y-h,x+r-1,y-h,clay[4])
  s.line(x-r+1,y-h+1,x,y-h+1,clay[6])
  s.line(x-2,y-h,x+1,y-h,clay[1])
}

export function round(s,x,y,r=8){
  for(let j=0;j<7;j++){
    s.ellipse(x,y-j,r+1,4,ink)
    s.ellipse(x,y-j,r,3,cream[2])
    s.ellipse(x-2,y-j,r-2,3,cream[4])
    s.dot(x-r+2,y-j+2,cream[6])
  }
  s.ellipse(x,y-6,r,3,cream[5])
  s.line(x-r+1,y-7,x,y-9,cream[6])
  s.ellipse(x+3,y-7,1,1,cream[3]);s.dot(x-3,y-5,cream[3])
  s.dot(x,y,cream[1]);s.dot(x+1,y,cream[3])
}

export function apple(s,x,y,gold=false){
  s.ellipse(x,y,3,3,0x4e272a)
  s.ellipse(x,y,2,2,gold?0xe58123:0xc42423)
  s.ellipse(x-1,y-1,1,1,gold?0xffc333:0xff5230);s.dot(x-1,y-2,0xffdb8b)
  s.line(x,y-2,x+1,y-4,ink);s.line(x+1,y-3,x+3,y-5,0xa0c837)
}

export function harvest({s,start,house,bush,barrel,fence,support,canopy,chimney,hoop,water,
                         hay,cylinder,furnace,wheel,crate,trough,strut,
                         banner,brass,timber,sea,slate,moss,straw,tile,stone}){
  // Raised clay beds, stepped sides in wet earth, bucket derrick.
  start(40,52)
  house({x:-14,y:-9,a:14,b:16,h:18,pitch:14,open:true,roof:tile})
  for(let j=0;j<5;j++){
    const y=7+j,r=33-j*3
    s.ellipse(17,y,r,13-j*2,clay[1])
    s.ellipse(17,y,r-2,12-j*2,clay[4-j%2])
    s.line(16-r,y,10,y+10-j*2,clay[5])
    for(let i=0;i<r;i++){
      const a=i/r*Math.PI
      s.dot(17+Math.cos(a)*(r-2),y-(11-j*2)*Math.sin(a),clay[rnd(2,6)])
    }
  }
  water(18,11,11,clay[2])
  support(31,2,43,6);strut(11,-24,31,-16);strut(8,-38,37,-49)
  wheel(12,-36,6)
  s.line(10,-36,10,-16,wood);s.line(11,-37,11,-16,light)
  cylinder(11,-9,6,8,timber)
  for(const [x,y] of [[-37,6],[-29,11],[-20,15],[-30,4]])crate(x,y,clay)
  bush(-42,2,7);bush(46,8,5)

  // Fired vessels cool next to a squat kiln with a bright mouth.
  start(41)
  house({x:6,y:-11,a:17,b:22,h:26,pitch:22,roof:sea,open:true,mirror:true})
  furnace(-25,0,14)
  for(const [x,y] of [[25,5],[37,6],[32,13],[22,17]])vessel(s,x,y,7,true)
  bush(-39,7,6,true)

  // Crystal pools step down to the sea on the right. A salt roof
  // shields the dry white heaps on the left side of the workshop.
  start(42,53)
  house({x:-10,y:-12,a:15,b:18,h:19,pitch:16,roof:straw,mirror:true,open:true})
  const pans=[[27,0],[44,9],[7,10],[24,19]]
  for(const [x,y] of pans){
    const bed=[[x-20,y],[x,y-10],[x+17,y-2],[x-3,y+8]]
    s.poly(bed,0x337f84,wood)
    for(let i=0;i<95;i++){
      const u=rnd(1,19),v=rnd(1,16)
      const salt=(u+v>23&&rnd(0,5)>2)
      s.line(x-20+u+v,y+(v-u)*.5,x-19+u+v,y+(v-u)*.5,
        salt?0xfff8d4:pick([0x4a9d9a,0x84b6ac,0x70c5be,0x399c9b,0x3e888d]))
    }
    for(let i=0;i<4;i++){
      const [a,b]=bed[i], [c,d]=bed[(i+1)%4]
      s.line(a,b,c,d,wood);s.line(a,b-1,c,d-1,0xe4c087)
    }
  }
  for(const [x,y,r] of [[-35,3,12],[-22,10,9],[-36,11,7]]){
    s.ellipse(x,y,r,4,ink)
    for(let h=0;h<r*1.45;h++){
      const w=Math.round(r-h*.68)
      for(let i=-w;i<=w;i++)s.dot(x+i,y-h,pick(i<=0?[0xfff6d5,0xffffef,0xe4f7f1]:[0xc4dada,0x8db1c1,0xa2c3cf]))
      s.dot(x+w,y-h,slate[2])
    }
  }
  support(-45,3,25);support(-17,11,33);canopy(-31,-22,19,14,sea,true)
  barrel(-25,15)

  // Hayloft, flecked copper cowbell and a small cream churn.
  start(43,54)
  cylinder(-26,-6,12,35,stone,2)
  canopy(-26,-40,15,20,sea);fence(14,-12,5)
  house({x:4,y:-7,a:18,b:23,h:25,pitch:27,roof:tile,loft:true,open:true})
  const bellX=-21
  strut(bellX-8,-21,bellX+10,-29)
  s.line(bellX,-21,bellX,-16,ink)
  s.ellipse(bellX,-12,5,6,ink);s.ellipse(bellX,-12,4,5,brass[4])
  s.line(bellX-5,-9,bellX+5,-9,light);s.dot(bellX-2,-15,light)
  s.ellipse(bellX,-7,1,1,ink)
  hay(37,3,9);hay(43,10,6);trough(-41,9,13)
  fence(-44,7,3);bush(-44,3,7,true)
  cylinder(-25,17,5,11,slate);water(-25,6,4,0xfff5dc)

  // Stone cooling house and stacked wheels under a low striped awning.
  start(44,51)
  house({x:-6,y:-11,a:20,b:17,h:29,pitch:22,roof:straw,stone:true,smoke:true})
  for(const x of [18,43])support(x,7,40,4)
  for(const y of [6,-6,-18]){
    strut(16,y,46,y-4)
    for(let i=0;i<2;i++)round(s,23+i*14,y-2-i*2,6)
  }
  canopy(31,-31,20,12,straw,true)
  cylinder(-29,4,9,13,timber);hoop(-29,-9,8);water(-29,-9,6,0xffeed9)
  barrel(-35,10);barrel(-24,14);bush(41,11,8)

  // Low branches carry a separate cluster of fruit for the picker.
  function appleTree(x,y,h){
    s.ellipse(x,y,18,4,0x353628,92)
    for(const d of [1,-1]){
      s.poly([[x+d*8,y],[x-3,y],[x-4,y-h*.6],[x+d*14,y-h],[x+2,y-h*.6],[x+3,y-4]],wood,ink)
      s.line(x-2,y-2,x-1,y-h*.61,sun)
      s.line(x-2,y-h*.56,x+d*9,y-h*.9,timber[4])
    }
    s.exposed=true
    for(const [u,v,r] of [[0,-11,15],[-11,-5,13],[12,-2,11],[-2,1,16],[9,9,9],[-13,8,9]]){
      const a=x+u,b=y-h+v
      s.ellipse(a,b,r,r,leaves[0])
      s.ellipse(a,b-1,r-1,r-1,leaves[1])
      for(let j=0;j<40;j++){
        const dx=rnd(-r+1,r-1),dy=rnd(-r+1,r-1)
        if(dx*dx+dy*dy>(r-1)**2)continue
        const glow=dx/r+dy/r
        const shade=glow<-.75?4:glow<0?3:2
        s.ellipse(a+dx,b+dy,3,3,leaves[shade])
        s.line(a+dx-1,b+dy-2,a+dx+1,b+dy-3,leaves[shade+1])
        s.dot(a+dx-2,b+dy-2,leaves[shade+2])
      }
    }
    s.exposed=false
    for(const [u,v] of [[-21,0],[-13,-11],[0,-19],[14,-10],[3,-6],[-8,4],[12,7],[-12,12]])apple(s,x+u,y-h+v,rnd(0,8)===0)
  }
  start(45,55)
  appleTree(6,-14,44);appleTree(32,5,34)
  house({x:-22,y:-6,a:11,b:14,h:14,pitch:11,roof:moss,open:true})
  appleTree(-39,1,29)
  fence(-34,10,4)
  for(const [x,y] of [[-21,10],[-11,15]]){
    cylinder(x,y,7,8,timber)
    for(let i=0;i<3;i++)apple(s,x-5+i*4,y-8-i%2*4)
  }
  bush(39,7,6,true)

  // Cider cellar, stacked oak casks and an apple sign.
  start(46)
  house({x:-8,y:-10,a:16,b:24,h:30,pitch:17,roof:moss,open:true,loft:true})
  for(const [x,y] of [[31,-10],[41,-5],[36,3],[28,8]]){
    cylinder(x,y,8,16,timber,1);hoop(x,y-14,7)
    s.line(x-6,y-15,x+5,y-15,light)
  }
  for(const [x,y] of [[-39,4],[-31,10],[-24,14]])barrel(x,y)
  strut(-36,-30,-15,-40)
  s.line(-29,-28,-29,-23,ink)
  s.ellipse(-29,-18,8,8,ink);s.ellipse(-29,-18,7,7,cream[5])
  apple(s,-29,-17)
  bush(40,8,9,true)

  // Community kitchen, two flues, racks of smoked fish and herbs.
  start(47,54)
  chimney(-5,-28,64);chimney(9,-29,57)
  house({x:6,y:-11,a:19,b:21,h:23,pitch:19,roof:sea,open:true,stone:true})
  for(const x of [-43,-20])support(x,2,38)
  canopy(-31,-36,18,11,banner,true)
  strut(-45,-24,-18,-29)
  for(let i=0;i<5;i++){
    const x=-42+5*i,y=-22-i
    s.line(x,y,x,y+7,light)
    const hanging=i%2===0
    s.ellipse(x,y+11,2,6,ink)
    s.ellipse(x,y+11,1,5,hanging?sea[5]:leaves[5])
    s.dot(x,y+14,hanging?ink:leaves[3])
    s.line(x-1,y+4,x+2,y+7,hanging?sea[4]:moss[5])
  }
  crate(-36,8);crate(-25,14)
  cylinder(33,2,8,12,timber);water(33,-10,5,0xaab761)
  barrel(26,11);bush(34,9,9,true)
}
