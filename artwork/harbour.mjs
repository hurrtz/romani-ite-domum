import {elevation} from './elevation.mjs'
import {shopBack} from './shopbacks.mjs'

// Native pixels of each counting house. The threshold lies just below
// the two door leaves, at the head of the steps. The bell hangs from
// the inner lintel of the belfry and must clear both uprights in motion.
export const halls=[
  {
    shore:'aur',pivot:[211,267],door:[259,303,9.75,27,.50],arch:7.5,
    mast:[92,22],bell:[108,68,.65],chimney:[158,84],
    roof:[[27,220,57,205,57,221],[55,44,92,22,131,44,92,64],
      [122,143,156,101,186,95,278,85,304,121,254,144,293,163,216,197],
      [115,233,128,214,214,253,198,276],[96,271,113,254,184,287,166,305],
      [295,197,322,211,295,220],[174,111,181,91,197,73,218,101,221,120,176,120]],
    bare:[[149,80,170,80,165,129,148,121],[172,117,214,122,214,138,196,151,174,144]],
    glass:[[142,203,5,12,.5],[169,218,5,11,.5],[195,213,6,14,.5],[231,222,6,13,-.45],
      [253,213,6,13,-.45],[276,200,6,13,-.45],[197,138,4,5,0]],
    lamps:[[233,264],[283,240]]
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
    roof:[[42,84,66,34,84,30,102,34,127,83,85,106],[80,176,130,134,182,120,220,73,234,40,303,107,330,180,255,228,198,178,171,211],
      [155,109,170,77,212,59,222,110,168,132],[159,264,195,207,220,201,189,268],
      [239,229,318,188,340,210,265,261]],
    bare:[[208,266,243,245,243,298,209,317],[160,69,179,73,176,102,163,99],[183,147,204,143,201,197,182,202],
      [286,97,304,97,309,151,286,152],[261,119,283,117,271,143,253,157]],
    glass:[[114,218,6,11,.43],[113,270,6,10,.43],[201,125,4,6,-.47],
      [218,200,5,10,-.44],[237,191,5,10,-.44],[256,181,5,10,-.44],[274,172,5,10,-.44]],
    lamps:[[205,278],[248,254]],bright:101
  },
  {
    shore:'jade',pivot:[188,272],door:[155,313,10,22,-.49],
    mast:[84,35],bell:[69,93,.7],chimney:[53,175],
    roof:[[30,49,82,32,137,48,96,88,80,91],[135,71,172,62,185,32,254,63,295,75,225,129,145,98],
      [117,119,150,106,210,134,275,111,312,124,242,173,218,180,130,146],
      [5,213,33,166,107,174,139,220,104,219,60,258],[93,226,137,203,175,169,192,214,287,184,266,237,203,293],
      [250,218,277,172,312,185,334,216,279,232],[230,278,283,249,323,291,249,319],[300,221,352,234,314,250]],
    bare:[[132,254,178,277,178,326,132,303],[43,174,62,173,60,220,42,220],[145,162,223,181,218,229,148,200],[85,87,111,79,115,148,83,157]],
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
