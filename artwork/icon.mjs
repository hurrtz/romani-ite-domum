import {Sheet, palette, pick, rnd, reseed} from './pixels.mjs'

// A beacon framed by a breaking wave. Draw at 128 design pixels.
const s = new Sheet(128,128,1,1)
reseed(814)
const dark=0x182338, amber=0xffc356, light=0xfff1b3, rust=0xaa432e
const sky=palette('16314a 1b4860 245c77 287296 4195a4 83bbc1 ffc881 ff9d5a')
for(let y=8;y<120;y++) {
  for(let x=8;x<120;x++) {
    const d=Math.hypot(Math.max(0,Math.abs(x-63.5)-32),Math.max(0,Math.abs(y-63.5)-32))
    if (d>=24) continue
    let fill=sky[Math.min(7,Math.floor((y-8)/9))]
    if (d>22 || y<10 || x<10 || x>117 || y>117) fill=dark
    s.dot(x,y,fill)
  }
}
for(let i=0;i<27;i++)s.dot(rnd(22,107),rnd(13,42),light)
s.poly([[66,46],[13,21],[14,45]],0xf8c568,0xf5c458,165)
s.poly([[60,46],[13,33],[14,41]],light)
s.poly([[70,44],[115,23],[115,56]],0xf6c059,amber,175)
s.poly([[73,44],[115,34],[115,49]],light)
s.ellipse(66,46,16,16,amber)
s.ellipse(66,46,12,12,light)
s.rect(65,13,3,14,dark)
s.poly([[65,13],[47,12],[50,17],[44,21],[65,22]],0xf46537,dark)
s.rect(52,36,29,17,dark)
s.rect(55,36,23,15,0xe77d39)
s.rect(59,38,16,12,amber)
s.rect(62,38,10,11,0xfffdcc)
for(let x of [57,75])s.rect(x,36,2,16,dark)
s.poly([[47,36],[66,20],[85,36]],0xc44729,dark)
s.poly([[51,34],[66,22],[60,34]],0xfe8638)
s.line(55,30,62,24,light);s.rect(47,35,39,3,dark)
s.rect(46,51,41,5,dark);s.rect(49,51,33,1,amber)
s.poly([[55,56],[77,56],[87,100],[45,101]],light,dark)
for(let y=56;y<99;y++){
  const w=Math.round(10+0.21*(y-56))
  const red=(y>=65&&y<75)||(y>=85&&y<=92)
  s.line(66-w,y,66+w,y,red?0xe5562d:0xffe6a1)
  s.line(66-w,y,58,y,red?0xff7f39:0xfff9cd)
  s.line(70,y,66+w,y,red?rust:0xd59968)
  s.line(63+w,y,66+w,y,red?0x773448:0xa76953)
}
for(let y of [59,78])s.rect(63,y,4,5,dark)
s.poly([[13,96],[43,90],[57,84],[85,90],[108,82],[113,94],[101,109],[24,109]],0x23505b,dark)
s.poly([[11,94],[23,83],[40,87],[32,99],[66,104],[99,92],[114,89],[113,103],[101,115],[33,117],[19,111]],0x198b95,0x18485e)
s.poly([[14,96],[23,80],[38,77],[48,86],[36,82],[30,89],[49,100],[73,103],[47,104],[21,99]],0x54d3c6)
s.poly([[14,88],[24,77],[39,77],[48,85],[38,81],[29,82],[19,94]],0xfffbc7)
s.poly([[52,113],[77,106],[100,91],[115,92],[108,104],[93,113]],0x39bcbc)
s.line(87,102,101,93,0xfffacb);s.line(100,93,112,92,0xfffacb)
for(let i=0;i<39;i++) {const x=rnd(22,99), y=rnd(101,112);s.line(x,y,x+rnd(2,7),y,pick([0xa9eded,0x47c9c4,0x10556d]))}
s.save('icon')
