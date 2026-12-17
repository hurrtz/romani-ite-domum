import {Sheet, palette, tint} from './pixels.mjs'

// A four-direction pack animal. The near and far hooves have individual
// contact and swing phases. The saddle follows the shoulder rhythm.
const a = new Sheet(56,48,8,8,[28,40])
const [ink,shade,bay,russet,dun,cream,light] = palette('322532 56323a 784238 99543a c97b49 eaba88 ffedb1')
const [dark,blue,teal,pale] = palette('202738 225160 208486 8cdbc3')
const [brass,gold] = palette('c6772e ffd65d')
for(let d=0;d<8;d++)for(let f=0;f<8;f++){
  a.frame(d*8+f)
  a.flip = d%2 ? -1 : 1
  const fitted=d>=4, rear=d%4>=2, up=rear?-1:1, time=f*Math.PI/4
  const bounce=Math.round(-Math.sin(time*2)), tail=Math.round(2*Math.cos(time))
  a.ellipse(-1,0,18,4,0x292639,49)
  a.ellipse(-1,0,12,2,0x2c1f22,63)
  const leg = (front,near)=>{
    const phase=(f+(front?0:3)+(near?0:4))%8
    const base=front?7:-9
    const x=base+(near?-2:2), y=(near?0:-4)+up*(front?2:-2)
    const stride=[4,3,1,-1,-3,-4,-1,3][phase], lift=[0,0,0,0,0,1,3,2][phase]
    const hoof=[x+stride,y-lift], knee=[x+stride*.48+lift*(front?1:-1),y-6-lift/2]
    for(const [w,c] of [[-2,ink],[1,ink],[-1,near?russet:shade],[0,near?bay:ink]]){
      a.line(x+w,y-11,knee[0]+w,knee[1],c)
      a.line(knee[0]+w,knee[1],hoof[0]+w,hoof[1]-1,c)
    }
    a.rect(hoof[0]-2,hoof[1]-2,5,3,ink)
    a.line(hoof[0]-1,hoof[1]-2,hoof[0]+1,hoof[1]-2,near?cream:bay)
    if(near)a.dot(hoof[0]+1,hoof[1]-1,0x815e54)
  }
  leg(false,false); leg(true,false)
  const body=(x,y)=>[x,y+bounce+Math.round(x*up*.2)]
  const oval=(x,y,w,h,c)=>a.ellipse(...body(x,y),w,h,c)
  const line=(x,y,u,v,c)=>a.line(...body(x,y),...body(u,v),c)
  const poly=(ps,c,stroke=c)=>a.poly(ps.map(p=>body(...p)),c,stroke)
  const trunk=()=>{
    oval(-7,-14,8,7,ink); oval(6,-14,7,7,ink)
    oval(-2,-14,12,8,ink); oval(-7,-14,7,6,bay)
    oval(4,-14,8,6,russet); oval(-4,-15,9,6,russet)
    oval(-8,-16,5,4,dun); oval(2,-17,8,3,dun)
    line(-12,-18,-8,-20,cream)
    line(-7,-8,2,-7,cream);line(-5,-9,4,-8,dun)
  }
  const neck=()=>{
    poly([[4,-16],[7,-24],[10,-28],[16,-26],[14,-14],[9,-11]],russet,ink)
    poly([[9,-21],[10,-25],[13,-24],[12,-17],[10,-14]],dun)
    line(6,-20,10,-28,ink);line(7,-20,10,-27,shade)
    for(let i=0;i<5;i++)line(6+i,-19-2*i,4+i,-21-2*i,ink)
    const nod=Math.round(Math.cos(time*2))
    for(const x of [9,14]){
      const twitch=nod+(x===9?-2:1)
      poly([[x,-26],[x-1+twitch,-34],[x+1+twitch,-33],[x+3,-29],[x+2,-25]],bay,ink)
      line(x+1,-28,x+twitch,-32,0xf28774)
    }
    oval(14,-25+nod,5,5,ink);oval(14,-25+nod,4,4,dun)
    oval(16,-23+nod,4,3,russet)
    if(!rear){
      line(15,-28+nod,19,-24+nod,cream)
      oval(15,-25+nod,2,2,bay)
      oval(15,-25+nod,1,1,dark);line(15,-26+nod,15,-26+nod,light)
    }else{
      oval(12,-25+nod,3,4,bay); line(11,-28+nod,11,-22+nod,shade)
    }
    oval(19,-21+nod,4,3,ink);oval(19,-21+nod,3,2,cream)
    line(20,-22+nod,21,-22+nod,shade);line(19,-20+nod,21,-20+nod,bay)
    line(19,-24+nod,16,-20+nod,dark);line(18,-23+nod,16,-21+nod,teal)
    line(11,-26+nod,14,-20+nod,dark);line(11,-25+nod,14,-20+nod,blue)
    oval(14,-20+nod,1,1,brass);line(14,-21+nod,14,-21+nod,gold)
    line(13,-19+nod,9,-14,shade)
  }
  const brush=()=>{
    for(let x=0;x<3;x++)line(-11-x,-17,-17+tail+x,-8,x===1?bay:ink)
    oval(-16+tail,-7,2,3,ink);line(-17+tail,-8,-19+tail,-5,ink)
  }
  if(rear)neck();else brush()
  trunk();leg(false,true);leg(true,true)
  oval(-10,-13,3,4,russet);oval(-11,-15,2,3,dun)
  if(rear)brush();else neck()
  poly([[-8,-20],[-5,-24],[5,-23],[7,-12],[4,-9],[-8,-11]],blue,ink)
  line(-7,-12,5,-11,gold);line(-5,-22,4,-22,pale)
  line(-3,-21,-4,-10,dark);line(3,-21,4,-10,dark)
  poly([[-6,-19],[3,-19],[5,-17],[4,-12],[-5,-12],[-7,-15]],bay,ink)
  line(-6,-18,3,-18,dun);line(-6,-17,3,-17,cream)
  line(-4,-16,3,-16,russet);line(-4,-14,3,-14,russet)
  line(-2,-18,-2,-12,shade);line(-2,-15,-1,-15,gold)
  if (fitted) {
    // Quilted pad, breast strap and brass link at the shoulder.
    poly([[-10,-19],[-6,-24],[4,-23],[5,-20],[-7,-20],[-9,-16]],0xcc3430,ink)
    line(-7,-22,3,-22,0xff8653);line(-5,-23,1,-23,light)
    line(-10,-19,-12,-12,ink);line(-9,-19,-11,-12,brass)
    line(-9,-17,-8,-11,shade);line(-8,-16,-7,-11,cream)
    line(3,-21,8,-14,ink);line(4,-21,9,-14,shade)
    line(4,-20,8,-14,0xef4831);line(5,-19,8,-15,0xffab6e)
    line(6,-10,11,-14,ink);line(6,-11,11,-15,brass)
    line(6,-12,10,-15,0xff6742);line(9,-15,12,-18,ink)
    oval(8,-14,2,2,dark);oval(8,-14,1,1,gold);line(8,-15,8,-15,light)
    for (const x of [-6,-3,0,3]) {
      line(x,-11,x,-9,0xc7312e);line(x,-10,x,-10,gold)
    }
  }
}
a.save('mules')

// Raised embroidered crests in the same order as the four communities.
const standards = [
  ['882a31 c44132 f05b32 ff9450 ffe075', ['..#..','.#.#.','#...#','#.#.#','.###.']],
  ['24244d 323580 4854af 818cee ffe878', ['#.#.#','.###.','..#..','.###.','#.#.#']],
  ['163b54 1b6474 20929a 55cbb4 fff0ac', ['..#..','.#.#.','#.#.#','.###.','..#..']],
  ['673132 a32232 d5332b f45230 ffde63', ['.####','.#..#','###.#','#...#','#####']]
]
const s = new Sheet(48,48,8,4,[14,43])
for(let culture=0;culture<4;culture++)for(let f=0;f<8;f++){
  s.frame(culture*8+f)
  const [colours,crest]=standards[culture]
  const [deep,fold,cloth,shine,trim]=palette(colours)
  s.ellipse(4,0,10,3,ink,62)
  s.ellipse(0,-1,4,2,ink);s.rect(-3,-3,6,3,bay)
  s.line(-3,-3,2,-3,dun)
  s.rect(-1,-33,3,30,ink)
  s.line(0,-32,0,-3,brass);s.line(-1,-30,-1,-8,russet)
  for(const y of [-30,-21,-6]){s.line(-2,y,2,y,ink);s.line(-1,y,1,y,light)}
  s.ellipse(0,-34,2,3,ink);s.ellipse(0,-34,1,2,gold);s.dot(0,-35,light)
  for(let x=2;x<=20;x++){
    const wave=Math.sin(x*.45-f*Math.PI/4)
    const dy=Math.round(1.6*wave*(x-2)/18), y=-31+dy
    const h=culture===3?10+((x%4===0)?2:0):10
    const notch=culture===0||culture===2 ? Math.max(x-15,0) : 0
    const cols=[fold,cloth,shine], c=cols[Math.round(Math.cos(x*.45-f*Math.PI/4)+1)]
    s.line(x,y,x,y+h,deep)
    s.line(x,y+1,x,y+h-1,c)
    s.dot(x,y+1,tint(c,32))
    if(x===2||x===3||x===19||culture===1&&x%7===0)s.line(x,y+1,x,y+h-1,x===3?trim:fold)
    if(x>=6 && x<11)for(let k=0;k<5;k++)if(crest[k][x-6]==='#')s.dot(x,y+3+k,trim)
    s.dot(x,y+h-1,culture===1?trim:fold)
    if(notch){
      s.line(x,y+6-notch,x,y+4+notch,0,0)
      s.dot(x,y+5-notch,deep);s.dot(x,y+5+notch,deep)
    }
    if(x===20&&!notch)s.line(x,y,x,y+h,deep)
  }
  if(culture===3){
    s.line(4,-19,4,-16,deep);s.rect(3,-17,3,2,trim)
  }
}
s.save('flags')
