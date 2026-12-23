// Colours and weaves of the townsfolk. A dye is a ramp of six: the ink of a
// seam, deep shade, shade, half light, the cloth itself and a glint. Most of a
// garment shows the fifth; folds and the side away from the sun go down the
// ramp towards a warm dark, as in the painted studies (SPEC.md).
const parts=c=>[c>>16&255,c>>8&255,c&255]
const pack=v=>v.reduce((sum,n)=>sum<<8|Math.max(0,Math.min(255,Math.round(n))),0)
export const blend=(a,b,t)=>{const x=parts(a),y=parts(b);return pack(x.map((n,i)=>n+(y[i]-n)*t))}
const DARK=0x1a0b0c
const STEPS=[.08,.32,.54,.77]
export function dye(hex,glint=.16,steps=STEPS){
  const base=parseInt(hex,16)
  return [...steps.map(t=>blend(DARK,base,t)),base,blend(base,0xfff1d6,glint)]
}
export const ramp=text=>text.trim().split(/\s+/).map(v=>parseInt(v,16))

// Undyed and plant-dyed cloth.
export const linen=dye('d8c2a1'),bleached=dye('e6dccb',.4),tow=dye('bfa27c'),sand=dye('b1935f')
export const fawn=dye('9f8463'),umberWool=dye('7a5c42'),earth=dye('654833'),peat=dye('4c3a30')
export const ash=dye('948f87'),slate=dye('66707c'),storm=dye('4a5663'),soot=dye('423d42'),coal=dye('302d34')
export const madder=dye('a33a2a'),brick=dye('8c3b26'),wine=dye('74272f'),rust=dye('a8582e'),rose=dye('b9786a')
export const weld=dye('b08a3c'),ochre=dye('a8782f'),saffron=dye('dd9e32'),amber=dye('c5842e')
export const olive=dye('83803f'),moss=dye('5c6b35'),leaf=dye('4a6a3a'),pine=dye('30503c'),sage=dye('a0b087')
export const woad=dye('3f6a90'),indigo=dye('3e4c78'),navy=dye('2b3a5e'),teal=dye('367471'),jade=dye('4a8068')
export const purple=dye('6f2c5c'),plum=dye('7c3854'),mauve=dye('8a6a8e'),vermilion=dye('b8452c')
// Leather, straw, metal and fur.
export const leather=dye('78462a'),hide=dye('9a6a40'),boot=dye('4e3022'),strap=dye('3c261d')
export const straw=dye('d0a452',.35),wicker=dye('a87f45',.25)
export const gold=dye('d9a441',.6),bronze=dye('b08038',.5),iron=dye('8b9097',.55),steel=dye('a7aeb3',.6),darkIron=dye('565a62',.45)
export const furs=dye('8f7a62',.3),fleece=dye('d3c6ae',.3)
export const clay=dye('b9744a'),flame=dye('c23a2a'),turquoise=dye('3f9a98',.3),coral=dye('c2503a',.25)

// Skins: warm in the half light, red in the shade.
export const skins={
  olive:ramp('22100b 6f4430 9f6247 c78462 dd9b74 f0bb93'),
  sun:ramp('240f0b 74412f a9624a d08262 e49973 f5bd97'),
  warm:ramp('26120d 7c4a38 b26f57 d69278 eab091 f8cfb2'),
  pale:ramp('27130f 84503f bb7a63 dda085 efbb9d fbdac2'),
  rosy:ramp('27110d 87493a c0705a df937a f0ad90 fbd0b6'),
  amber:ramp('25120a 75462c a66b45 c88e60 dfab7a f0c79b'),
  honey:ramp('26130b 7d4d32 b17850 d29b70 e8b98c f6d5ac'),
  umber:ramp('140807 3a2017 552e1f 6d3f29 844d31 a56a47'),
  ebony:ramp('110706 2f1a14 45261b 593222 6d4029 8d5939'),
  sienna:ramp('170a07 45281b 673c27 834f33 9c6341 bb8159')
}
export const hairs={
  raven:ramp('0c0a0d 17141a 221e26 302b34 413b46 5a5361'),
  soot:ramp('0e0b0b 1d1715 2c2320 3b302b 4d3f38 6a594f'),
  brown:ramp('120907 27150f 3f2419 553323 6d4530 8c6145'),
  chestnut:ramp('150907 33170f 54281a 6f3823 8a4a2d aa6a43'),
  ginger:ramp('190806 4c170d 7a2815 a03b1d c0522a dc7d49'),
  blond:ramp('1c1007 5a3c1c 86602c ae8440 d0a859 e8cb85'),
  grey:ramp('131214 38363a 57555a 77757a 98969a bcbabb'),
  white:ramp('1a191b 565356 827f80 a9a6a4 cdc9c4 eceae4')
}

// Weaves. A weave gets the place on the cloth: u runs once round the wearer
// in 32 steps from the middle of the front, v down the cloth in pixels.
const wrap=u=>u>16?u-32:u
const front=u=>{const a=Math.abs(wrap(u));return a>8?16-a:a}
export const plain=a=>()=>a
// Two narrow stripes from the shoulders to the hem, in front and behind.
export const clavi=(a,b)=>u=>{const x=front(u);return x>=3.1&&x<4.5?b:a}
export const stripes=(a,b,every=4,wide=1.4)=>u=>u%every<wide?b:a
export const hoops=(a,b,every=7,wide=1.6)=>(u,v)=>((v%every)+every)%every<wide?b:a
// Broad blocks of two dyes, and a third where they cross.
export const plaid=(a,b,c,w=2.7,h=4)=>(u,v)=>{
  const x=Math.floor(u/w)&1,y=Math.floor(v/h+40)&1
  return x&&y?c:x||y?b:a
}
// Thin lines on a plain ground.
export const checked=(a,b,c,w=3.2,h=4)=>(u,v)=>{
  const x=u%w<1.25,y=((v%h)+h)%h<1.15
  return x&&y?c:x||y?b:a
}
export const panel=(a,b,from,to)=>u=>{const x=wrap(u);return x>=from&&x<to?b:a}
