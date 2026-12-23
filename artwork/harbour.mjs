import {elevation} from './elevation.mjs'
import {shopBack} from './shopbacks.mjs'

// Native pixels of each counting house. The threshold lies just below
// the two door leaves, at the head of the steps. The bell hangs from
// the inner lintel of the belfry and must clear both uprights in motion.
// The door stands 14 units beside and behind the middle of the plot, so
// that the steps end behind the flag, as at a Settlers II headquarters
// (owner, 2026-12-22). The base is the middle of the walls on the ground.
export const halls=[
  {
    // A principia, the headquarters of a Roman fort (owner, 2026-12-22):
    // a basilica with a buttressed granary along its side, a porch with
    // the eagle in its gable and a bell arch on the ridge.
    shore:'aur',size:[448,480],radius:78,pivot:[312,388],base:[228,334],door:[340,360,8,26,.45],
    mast:[113,25],bell:[331,106,.42],
    roof:[[112,24,335,137,290,193,71,80],[112,24,160,29,383,144,378,149,335,137],
      [75,141,290,253,253,297,35,182],[52,204,210,285,190,312,32,229],
      [335,221,358,238,313,296,285,281],[335,221,378,229,408,246,405,249,358,238],
      [380,187,423,209,419,212,380,209],[306,101,322,83,349,93,349,96,332,89,316,109]],
    bare:[[309,104,316,109,332,90,346,93,346,137,322,145,309,137]],
    glass:[[102,128,4.5,15,.5,1],[130.5,142,4.5,15,.5,1],[158.7,157,4.5,15,.5,1],[187,172,4.5,15,.5,1],
      [215,186,4.5,15,.5,1],[243,201,4.5,15,.5,1],[272,216,4.5,15,.5,1],
      [308,213,5,14,-.45],[332,202,4.5,13,-.45,1],[356,191,4.5,13,-.45,40],
      [69,269,1.5,9,.5,1],[119,294,1.5,9,.5,1],[169,320,1.5,9,.5,1],[230,318,1.5,9,.5,1]],
    lamps:[[310,346],[396,304]]
  },
  {
    shore:'saffron',size:[448,480],radius:78,pivot:[220,410],base:[228,336],door:[192,382,10,32,-.50],
    mast:[137,26],bell:[127,128,.75],chimney:[62,204],
    // The tower cap, the two awnings of the terraces, the market awning,
    // the small shade beside the door and the roof of the west wing.
    roof:[[108,92,131,50,143,50,168,90,138,104],[213,127,308,96,356,146,322,172,262,135],
      [172,236,225,196,272,210,250,258,200,262],[322,292,376,268,410,300,362,326],
      [270,332,305,316,322,335,290,355],[32,248,62,236,92,245,60,262]],
    bare:[[52,203,72,203,72,250,52,250]],
    glass:[[43,303,9,13,.5],[76,317,6,11,.5],[317,251,2,6,-.4]],
    lamps:[[160,322],[219,350]],bright:90
  },
  {
    shore:'fjord',size:[448,480],radius:78,pivot:[255,425],base:[231,344],door:[283,397,10.75,31,.45],
    mast:[91,18],bell:[88,138,.9],chimney:[196,83],
    // Teal shingles and green turf on dark timber: the hue tells the
    // roofs from the gables, dormer walls and chimneys. Shrubs, banners
    // and the teal window frames share it and stay bare.
    tiles:[60,200],
    roof:[[0,0,448,0,448,480,0,480]],
    bare:[[10,310,90,310,95,390,10,390],[165,365,228,365,228,450,165,450],
      [54,190,74,190,74,292,54,292],[93,255,112,255,112,322,93,322],[150,282,169,282,169,348,150,348],[206,345,224,345,224,395,206,395],
      [120,266,142,266,142,308,120,308],[120,336,142,336,142,382,120,382],
      [250,236,332,200,368,216,368,246,252,286],[84,8,98,8,98,60,84,60]],
    glass:[[132,292,6,11,.43],[131,360,6,11,.43],[267,262,5,10,-.44],[296,250,5,10,-.44],[318,240,5,10,-.44]],
    lamps:[[255,374],[312,347]],bright:101
  },
  {
    shore:'jade',size:[448,480],radius:78,pivot:[209,391],base:[219,326],door:[181.5,363,9.25,25,-.46],
    mast:[104,16],bell:[103,120,.85],chimney:[67,208],
    // Teal tiles on a hall of red timber and white plaster: the hue
    // tells the roofs from the gables, railings and ridge dragons. The
    // banners and the swags under the gallery share it and stay bare.
    // The store has a plank roof.
    tiles:[140,205],
    roof:[[0,0,448,0,448,480,0,480]],
    plain:[[348,325,385,288,425,312,380,348]],
    bare:[[156,292,208,316,208,384,156,362],[135,298,152,298,152,338,135,338],[214,342,230,342,230,388,214,388],[168,192,264,224,264,248,168,222]],
    glass:[[43,307,7,14,.45],[67,318,7,13,.45],[208,140,8,9,.45],[231,150,9,9,.45],[305,143,13,7,-.45],
      [184,222,6,12,.45],[254,260,6,12,.45],[318,311,6,10,-.45],[288,328,5,10,-.45]],
    lanterns:[[173,120],[338,128],[155,175],[265,160],[355,180],[265,225],[115,286],[87,308],[237,345]],bright:92
  },
  {
    shore:'celt',size:[448,480],radius:78,pivot:[303,407],base:[242,353],door:[331,379,11.5,36,.50],arch:9,
    // No pennant: the belfry's finial stands at the top of the cell.
    bell:[120,90,.6],chimney:[262,62],
    // Thatch on the belfry, the great round roof, the two porches and the
    // two wings. The finials, the standing stones and the palisade stay bare.
    roof:[[64,62,118,22,175,62,165,72,118,88,72,74],
      [258,58,300,75,340,100,372,130,388,165,380,195,350,215,300,230,250,235,200,228,168,210,160,180,165,150,190,115,220,85],
      [148,285,180,262,280,298,300,318,268,345,255,345],[125,338,140,320,232,348,232,362,215,370],
      [370,232,380,225,415,265,410,276,385,266],[33,272,60,250,72,260,70,278]],
    bare:[[112,4,125,4,125,26,112,26],[252,40,268,40,268,62,252,62]],
    glass:[[62,308,3,8,.5]],
    lamps:[[287,318],[372,290]]
  }
]

function lamp(s,x,y,window){
  const ink=0x34202d,gold=0xd98633
  s.line(x-1,y-6,x-1,y+3,ink)
  s.line(x-2,y-5,x+1,y-5,gold)
  s.rect(x-2.5,y-3,5.5,6.5,ink)
  s.illuminated(()=>{
    s.rect(x-1.5,y-2.5,3.5,5,0xdb6328)
    s.rect(x-1,y-2,2,4,0xffbc47)
    s.stroke(x,y-1.5,x,y+1,0xfff8a5)
  })
  for(const z of [-3,2.5])s.stroke(x-2,y+z,x+2,y+z,gold)
  s.speck(x,y+3.5,gold)
  window(x,y)
}

// The trading wings are larger than a regular site. Keep the sky and
// space around the spire clear for selecting the streets behind it.
export function outline(s){
  const pixels=Buffer.alloc(s.w*s.h/32)
  for(let y=0;y<s.h;y++)for(let x=0;x<s.w;x++){
    if(s.data[(s.y+y)*s.stride+(s.x+x)*4+4]<216)continue
    const i=(y>>1)*(s.w>>1)+(x>>1)
    pixels[i>>3]|=1<<(i&7)
  }
  return pixels.toString('base64')
}

export function harbour(s,n,turf,window,smoke,pennant){
  const data=halls[s.culture??n]
  const [ox,oy]=data.pivot
  const p=([x,y])=>[(x-ox)*.5,(y-oy)*.5]
  const shade=radius=>{
    const middle=s.pivot
    s.pivot=[middle[0]+data.base[0]-ox,middle[1]+data.base[1]-oy]
    turf(radius)
    s.pivot=middle
  }
  const fit=elevation(s,0,n,shade,window,smoke,'harbour/'+data.shore+'.png',
    {size:[368,384],radius:64,...data})
  if(s.rear)shopBack(s,fit.door,fit.width,n,fit.slope,'hall')
  for(const lantern of data.lamps??[]) lamp(s,...p(lantern),window)
  s.bell=p(data.bell)
  const [x,y]=s.bell
  const arm=12*data.bell[2]
  s.stroke(x-arm,y-2,x+arm,y-2,0x231b2b)
  s.line(x-arm,y-1.5,x+arm,y-1.5,0x69372b)
  s.stroke(x-arm,y-1.5,x+arm,y-1.5,0xcd8947)
  s.line(x,y-2,x,y,0x34202d)
  s.stroke(x,y-2,x,y,0xe29d4e)
  if(data.mast)pennant(...p(data.mast).map(Math.round))
}
