import {Sheet, palette, tint} from './pixels.mjs'

// A pennant hangs from two rings. Draw warp and weft in cloth coordinates
// before projecting the folds, including the embroidery and the turned hem.
const s=new Sheet(96,96,8,4,[28,86])
const [ink,shade,oak,cedar,honey,brass,gold,shine]=palette('2c1f2c 482336 723135 ac5734 ed9955 c27832 ffd766 fff2ae')
const cloths=[
  '4f2130 7d2431 ac2a27 cc3827 e54d29 f35e31 ff8244 ffaf5a',
  '1d1b3c 242457 332f78 3e449d 4b54bb 6267d3 8688f1 acaefa',
  '13243d 17324a 164963 1a6270 227c81 299e92 59bd9f 9cd4b0',
  '591b30 832137 a92530 d02e25 e43a20 f15929 ff7738 ff9c42'
].map(palette)
const crests=[
  ['.....#.....','....###....','...#####...','..##.#.##..','.##..#..##.','.#..###..#.','##...#...##','#....#....#','.##.....##.','...#####...','.....#.....'],
  ['#....#....#','##...#...##','.##.###.##.','..###.###..','..##...##..','...#####...','.....#.....','...#####...','..##.#.##..','.###.#.###.','##...#...##'],
  ['.....#.....','....###....','...##.##...','..##.#.##..','.##..#..##.','##.#####.##','.##..#..##.','..##.#.##..','...##.##...','....###....','.....#.....'],
  ['..#########','..#..#....#','..#..#....#','..####....#','.....#....#','######.####','#....#.#...','#....####..','#....#..#..','#....#..#..','#########..']
]

function pole(n){
  s.ellipse(6,0,19,5,ink,52);s.ellipse(1,0,13,4,ink,88)
  s.ellipse(0,-1,9,3,ink)
  s.rect(-8,-5,16,5,shade);s.ellipse(0,-5,8,3,ink)
  s.ellipse(-1,-5,7,2,cedar);s.line(-7,-5,-3,-7,honey)
  for(const x of [-6,-3,1,5])s.line(x,-4,x,-1,oak)
  s.rect(-3,-69,7,65,ink)
  for(const [i,c] of [cedar,honey,cedar,oak,shade].entries())s.line(i-2,-67,i-2,-6,c)
  for(const y of [-63,-43,-15,-9]){
    s.rect(-4,y,9,4,ink)
    s.line(-3,y+1,3,y+1,brass);s.line(-3,y+2,1,y+2,gold)
    s.dot(-2,y+1,shine);s.dot(2,y+2,cedar)
  }
  s.ellipse(0,-65,4,2,ink);s.ellipse(0,-66,4,1,brass)
  s.line(-2,-66,1,-66,shine)
  const tip=n===2?-78:-76
  s.poly([[0,tip],[4,-71],[2,-67],[-3,-67],[-4,-71]],gold,ink)
  s.line(-2,-71,-1,tip+3,shine);s.line(2,-72,1,-68,brass)
  s.dot(1,-73,shine);s.dot(0,-68,cedar)
}

function pennant(n,f){
  const c=cloths[n],step=Math.PI*f/4
  const fringe=n===3
  const edge=41+Math.round(Math.cos(step))
  const notch=n===0||n===2
  const tints=n===2?[0x4ba695,0xace2ae,0xfff0a0,0xfffcdc]:[brass,0xf5b23d,gold,shine]
  const top=u=>-63+Math.round(u*.06+Math.sin(.21*u-step)*(.35+u*.098))
  const shade=u=>Math.round(4.5-1.6*Math.cos(.21*u-step)-.75*Math.sin(.42*u-step))
  function colour(u,v){
    const sh=shade(u),thread=tints[Math.min(3,Math.max(1,sh-2))]
    const cut=notch?Math.max(u-edge+10,0)*(n===0?.85:.65):0
    const tail=Math.abs(v-11)
    if(tail<cut)return -1
    if(v===0||v===22||u===0||u===edge||(cut>0&&tail<cut+1))return c[0]
    if(v===1||v===21||(cut>0&&tail<cut+2))return thread
    if(u<4||u===edge-2&&!notch||u===27&&n===1)return u===2?thread:c[1]
    if(n===1&&u>30&&(u+v)%6<2)return c[sh-1]
    if(n===3&&u+1===edge)return thread
    const x=u-10,y=v-6
    const symbol=(x,y)=>crests[n][y]?.[x]==='#'
    if(symbol(x,y))return (y%3===0&&sh>3)?tints[3]:thread
    if(symbol(x-1,y-1))return c[2]
    if((n===0||n===2)&&u>=25&&u<28){
      if(u===26)return thread
      return c[sh-1]
    }
    const base=c[sh]
    return (3*v+u)%5===0?tint(base,-8):base
  }
  for(let u=0;u<=edge;u++){
    const x=u+4,y=top(u)
    for(let v=0;v<=22;v++){
      const colourHere=colour(u,v)
      if(colourHere>=0)s.dot(x,y+v,colourHere)
    }
    if(fringe&&u%6===4){
      const offset=Math.round(Math.sin(u*.32-step))
      s.line(x,y+23,x+offset,y+27,ink)
      s.line(x+1,y+23,x+1+offset,y+26,brass)
      s.dot(x+offset,y+26,gold)
    }
  }
  if(n===3){
    s.line(9,-41,10,-33,ink)
    s.ellipse(10,-33,2,2,brass);s.dot(9,-34,shine)
    s.line(10,-31,10,-28,c[4])
  }
}
for(let n=0;n<4;n++)for(let f=0;f<8;f++){
  s.frame(n*8+f)
  pole(n)
  pennant(n,f)
  for(const y of [-62,-42]){
    s.line(-3,y,6,y,ink);s.line(-2,y-1,5,y-1,gold);s.dot(-1,y-1,shine)
  }
}
s.save('flags')
