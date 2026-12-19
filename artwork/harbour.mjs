import {elevation} from './elevation.mjs'
import {shopBack} from './shopbacks.mjs'

// Native pixels of each counting house. The threshold lies just below
// the two door leaves, at the head of the steps. The bell hangs from
// the inner lintel of the belfry and must clear both uprights in motion.
export const halls=[
  {
    shore:'aur',size:[448,480],radius:78,pivot:[266,333],door:[326,378,12.1,33.7,.50],arch:9.3,
    mast:[118,27],bell:[138,84,.65],chimney:[200,104],
    roof:[[37,274,75,255,75,275],[72,54,118,27,166,54,118,79],
      [155,178,198,126,235,118,349,106,382,151,319,179,368,203,272,245],
      [147,290,163,267,270,315,250,344],[123,338,144,316,232,358,210,380],
      [370,245,404,263,370,274],[220,138,229,113,249,91,275,126,278,149,222,149]],
    bare:[[189,99,215,99,209,160,188,151],[217,146,270,152,270,172,247,188,220,179]],
    glass:[[180,253,6,15,0.5],[214,272,6,14,0.5],[246,265,7,17,0.5],[291,277,7,16,-0.45],[318,265,7,16,-0.45],[347,249,7,16,-0.45],[249,172,5,6,0]],
    lamps:[[293,329],[355,299]]
  },
  {
    shore:'saffron',pivot:[188,266],door:[159,305,10.5,26,-.46],
    mast:[112,27],bell:[128,79,.62],chimney:[46,160],
    roof:[[84,69,105,24,118,24,142,67,113,82],[157,81,257,55,300,110,239,136,172,99],
      [140,182,175,149,224,153,216,198,162,210],[236,260,313,221,349,233,282,268,248,282],
      [213,252,238,238,266,267,235,285],[12,202,46,185,69,192,68,227]],
    bare:[[40,157,57,155,53,198,39,198]],
    glass:[[29,235,9,10,.5],[51,249,7,10,.45],[269,187,2,5,-.4],[297,169,2,5,-.4]],
    lamps:[[129,244],[187,268]],bright:90
  },
  {
    shore:'fjord',pivot:[186,270],door:[226,311,9.5,26,.50],
    mast:[84,32],bell:[66,94,.85],chimney:[164,65],
    // The tower cap, the south slope of the hall between its ridge and
    // the eave over the upper windows, the bargeboard of the front gable,
    // both dormers, the porch and the shed. Timber gables, dormer walls,
    // chimneys and the finial stay bare.
    roof:[[42,84,66,34,84,30,102,34,127,83,85,106],
      [117,136,219,88,262,62,268,70,331,181,291,172,289,151,210,187,157,219],
      [75,183,116,134,119,137,78,187],
      [166,87,210,58,213,66,224,109,183,125,180,118],[229,108,257,116,243,150,231,140],
      [181,219,222,210,226,216,196,271,161,256],
      [237,208,262,196,289,172,324,195,325,200,257,236,244,222]],
    bare:[[48,84,63,57,80,101],[86,102,103,57,122,84],[80,20,89,20,89,47,80,47],
      [150,112,166,90,184,124,185,145,160,131],[183,126,224,110,224,128,188,144],
      [255,116,270,134,261,152,241,153],
      [153,60,174,60,174,104,153,118],[186,168,203,168,204,224,186,224],[288,96,304,96,305,152,288,152]],
    glass:[[114,218,6,11,.43],[113,270,6,10,.43],[201,125,4,6,-.47],
      [218,200,5,10,-.44],[237,191,5,10,-.44],[256,181,5,10,-.44],[274,172,5,10,-.44]],
    lamps:[[205,278],[248,254]],bright:101
  },
  {
    shore:'jade',pivot:[188,272],door:[155,313,10,22,-.49],
    mast:[84,35],bell:[69,93,.7],chimney:[53,175],
    // Teal tiles on a hall of red timber and white plaster: the hue
    // tells the roofs from the gables, railings and ridge dragons. The
    // banners share it and stay bare. The store has a plank roof.
    tiles:[140,205],
    roof:[[0,0,368,0,368,384,0,384]],
    plain:[[311,260,321,251,350,244,364,263,329,279],[294,269,303,263,321,285,316,287]],
    bare:[[132,254,178,277,178,326,132,303],[43,174,62,173,60,220,42,220],[145,162,223,181,218,229,148,200],[85,87,111,79,115,148,83,157],
      [112,244,127,244,127,288,112,288],[179,282,196,282,196,320,179,320]],
    glass:[[32,260,9,13,.44],[56,269,8,11,.45],[186,113,16,6,.45],[160,185,6,7,.4],
      [192,200,7,7,.4],[216,210,6,7,.4],[239,205,6,7,-.42],[250,270,9,7,-.43],[276,257,10,7,-.43]],
    lanterns:[[144,100],[289,105],[129,148],[224,135],[225,186],[302,151],[94,241],[201,289],[69,260]],bright:92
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
  const data=halls[n]
  const [ox,oy]=data.pivot
  const p=([x,y])=>[(x-ox)*.5,(y-oy)*.5]
  const fit=elevation(s,0,n,turf,window,smoke,'harbour/'+data.shore+'.png',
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
  pennant(...p(data.mast).map(Math.round))
}
