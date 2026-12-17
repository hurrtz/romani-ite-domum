import {Sheet, palette, tint} from './pixels.mjs'

const [ink,bay,russet,dun,light,brass,gold]=palette('322532 784238 99543a c97b49 ffedb1 c6772e ffd65d')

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
