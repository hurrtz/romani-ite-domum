import {street,points,local,proportion,measured} from './street.mjs'
import {scales,everyone} from './elevation.mjs'
import {arrowslits} from './rampart.mjs'

// A palisade and a shield distinguish the outlying picket from a home.
const picket=[
  {
    pivot:[101,149],door:[145,175,4.75,19,.49],masts:[[78,60]],
    roof:[[39,104,75,56,182,106,152,101,116,143]],glass:[[77,146,6,9,.48]]
  },{
    pivot:[102,148],door:[146,173,5,19,.46],masts:[[112,41]],
    roof:[[62,62,90,54,112,39,133,56,158,62,137,80,113,89,85,81],
      [54,82,113,115,171,83,166,97,116,126,56,96]],glass:[[71,140,4,9,.47]]
  },{
    pivot:[104,149],door:[149,173,5.75,19,.5],masts:[[82,54]],
    roof:[[40,104,76,51,149,85,113,145]],glass:[[69,139,3,9,.49]]
  },{
    pivot:[105,154],door:[149,178,5.25,21,.48],masts:[[74,43]],
    roof:[[28,84,38,86,54,74,72,41,136,82,157,79,148,103,116,135,86,136,49,116],
      [152,80,178,97,197,86,180,102]],glass:[[66,140,6,10,.5]],lanterns:[[155,108]]
  }
]

// Both take every measurement from measures.json: the guardhouse, a small
// stone house with a turret, and the tall watchtower.
const post=Array.from({length:4},()=>({}))
const towers=Array.from({length:4},()=>({}))
// The catapult stands on a low house with a plank deck for a roof.
const platforms=Array.from({length:4},()=>({}))

for(const home of picket)home.scale=[1.24,1.36]

const barracks=[
  {
    pivot:[150,173],door:[198,199,8,17.5,.48],masts:[[145,33]],target:[51,148],
    roof:[[21,83,145,27,176,62,81,112],[76,137,219,72,256,115,148,174]],
    glass:[[53,109,3,7,.49],[104,113,2,5,-.4],[128,101,2,5,-.43],
      [153,89,2,5,-.4],[124,186,3,6,.47],[167,187,3,9,-.47],[229,156,3,6,-.46]]
  },{
    pivot:[146,175],door:[194,199,10,20,.47],masts:[[95,27]],target:[52,150],
    roof:[[44,49,74,45,95,24,118,39,135,46,109,69,82,73],
      [88,115,199,65,241,89,141,137],[28,79,79,103,145,75,145,87,83,115,27,90]],
    glass:[[96,153,2,6,.45],[123,169,3,7,.45],[164,184,3,8,-.4],[226,151,3,7,-.45]]
  },{
    pivot:[142,177],door:[190,201,8,17,.47],masts:[[169,28]],target:[66,157],
    roof:[[67,84,170,32,193,85,146,158,103,140,75,82],
      [69,80,89,36,142,58,98,98]],
    glass:[[134,180,3,8,.5],[164,181,3,8,-.46],[215,157,3,8,-.43]]
  },{
    pivot:[141,172],door:[189,196,9,20,.44],masts:[[181,16]],target:[52,173],
    roof:[[25,77,53,75,84,25,156,66,201,77,139,149,91,129,54,112],
      [120,47,181,15,212,51,237,53,198,79],
      [188,76,237,94,246,83,240,100,206,97]],
    glass:[[56,146,3,8,.47],[74,156,3,8,.47],[157,184,3,9,-.47],[220,151,3,9,-.47]],
    lanterns:[[35,110],[144,163],[221,72],[238,115]]
  }
]

const stores=[
  {
    pivot:[142,174],door:[190,198,7.5,23,.44],arch:5,
    roof:[[22,89,75,24,190,80,138,150],[75,24,135,36,248,90,189,81]],
    glass:[[63,148,7,14,.49],[107,170,7,15,.47]]
  },{
    pivot:[141,170],door:[189,194,7,19,.49],
    roof:[[76,52,111,46,130,26,151,44,186,55,163,75,137,86,103,76],
      [43,74,79,59,114,79,143,86,189,68,221,81,136,119]],
    glass:[[57,144,6,9,.48],[114,172,5,10,.5],[157,177,4,10,-.45],[214,150,4,9,-.42]]
  },{
    pivot:[141,169],door:[189,193,8,22,.48],
    roof:[[27,112,84,19,193,64,133,164]],
    glass:[[64,149,3,8,.47],[109,172,3,8,.47],[155,180,4,9,-.46],[217,149,4,8,-.46]]
  },{
    pivot:[138,174],door:[186,198,9.5,22,.43],
    roof:[[22,78,53,79,83,25,161,63,193,73,170,116,137,143,99,132,54,109],
      [185,75,219,85,244,77,232,94,208,96]],
    glass:[[70,150,5,9,.47],[114,173,5,9,.44],[155,183,5,9,-.49],[211,151,4,8,-.46]],
    lanterns:[[144,161]]
  }
]


// Mounts use native coordinates at the guards' feet. The third number
// is the height of the nearest central merlon above the platform.
const citadels=[
  {
    pivot:[177,229],door:[223,252,7,22,0.44],arch:6,masts:[[188,32]],
    watch:[[81,143,9],[267,135,9],[169,187,9]],
    roof:[[124,66,185,30,208,64,162,85,147,59],
      [109,110,131,77,164,93,143,124],[139,144,162,121,188,131,169,158]],
    glass:[[64,173,2,7,0.48],[126,130,2,5,0.48],[117,208,8,8,0.45],[151,218,2,6,0.46],
      [184,218,2,6,-0.45],[206,207,2,5,-0.44],[213,139,6,6,-0.48],[243,191,2,6,-0.48],[282,166,2,6,-0.46]],
    bright:109
  },{
    pivot:[191,239],door:[239,263,7.25,19,.48],masts:[[166,30]],
    watch:[[61,141,8],[277,141,8],[171,199,9]],
    roof:[[103,52,124,54,143,49,166,29,185,42,216,54,211,70,183,80,142,72],
      [102,83,167,59,236,84,170,116],[188,148,239,125,258,139,211,160]],
    glass:[[45,168,2,6,.47],[107,210,2,6,.47],[150,232,2,6,.47],[189,232,2,6,-.46],
      [210,225,2,6,-.46],[261,195,2,6,.43],[295,169,2,6,-.45],[153,147,2,6,.45]],bright:118
  },{
    pivot:[189,236],door:[237,260,8,23,.48],arch:5,masts:[[186,63]],
    watch:[[61,152,8],[283,152,8],[169,220,9]],
    roof:[[88,104,121,37,206,70,157,141,128,82],[179,59,205,42,238,104,191,81],
      [84,163,118,144,167,162,150,192,124,184,114,160],
      [191,198,208,183,241,172,268,203,246,191,212,230]],
    glass:[[46,176,2,6,.46],[112,123,2,6,.47],[131,133,2,6,.47],[152,143,2,6,.47],
      [175,144,2,6,-.47],[215,124,2,6,-.47],[152,241,2,6,.47],[297,176,2,6,-.47]]
  },{
    pivot:[190,235],door:[238,259,8.75,18,.48],masts:[[168,47]],
    watch:[[56,151,9],[290,149,9],[168,213,9]],
    roof:[[101,78,129,78,166,46,194,33,212,75,231,74,210,99,160,119,126,103],
      [88,115,108,120,118,112,159,135,218,101,247,108,220,128,161,161,122,147]],
    glass:[[41,180,2,6,.4],[84,216,2,6,.47],[122,236,2,6,.48],[152,241,2,5,.46],
      [184,241,2,6,-.48],[207,243,2,6,-.48],[264,212,2,6,-.47],[304,178,2,6,-.45]],
    lanterns:[[110,102],[159,126],[228,93]]
  }
]

for(const home of barracks)home.scale=[1.06,1.34]
for(const home of [...picket,...post,...platforms,...towers,...barracks,...citadels,...stores]){
  home.back=arrowslits
  for(const [x,y,lip] of home.watch??[]){
    // Only the open part of the platform holds snow. Keep the merlon faces bare.
    const z=y-lip-5
    home.roof.push([x-21,z,x,z-10,x+21,z,x,z+9])
  }
}

// Small hanging oil lamps at gates without fixed braziers.
export function torch(s,home,window,sides=[-1,1]){
  const [u,v,w,h,d]=home.door
  const [sx,sy]=scales(home)
  const offset=w*sx+4
  for(const sign of sides){
    let [x,y]=local(home,[u,v])
    x+=offset*sign
    y-=(d*offset*sign/sx+h*.78)*sy
    x=Math.round(x);y=Math.round(y)
    const edge=0x392636,metal=0xa26936
    s.stroke(x,y+5,x-1,y+2,edge)
    s.rect(x-2,y-2,5,6,edge)
    s.rect(x-1,y-2,3,5,metal)
    s.stroke(x-2.5,y-2,x+2.5,y-2,edge)
    s.stroke(x-2,y+2,x+2,y+2,edge)
    s.stroke(x-2,y-2,x,y-4,edge)
    s.stroke(x,y-4,x+2,y-2,edge)
    s.stroke(x-1,y-2.5,x+1,y-2.5,0xf3b24d)
    s.illuminated(()=>{
      s.rect(x-1,y-1.5,3,3.5,0xff9634)
      s.rect(x-.5,y-1,2,2,0xffde60)
      s.speck(x,y-.5,0xfffeca)
    })
    window(x,y)
  }
}

export const castles={citadel:everyone('citadel',citadels)}

const range=measured('barracks',barracks).map(home=>proportion('barracks',home))
export const aim=range.map(home=>local(home,home.target))
export const targets=points(range,'target')
export const decks=points(measured('catapult',platforms),'deck')

export function watch(s,n,turf,window,smoke,pennant){
  const place=street(s,n,turf,window,smoke,pennant,'garrison')
  place(62,'picket',[224,236],40,picket)
  const guardhouse=place(12,'post',[200,200],42,post)
  // One lamp beside the door; the other side holds the spears.
  torch(s.frame(12),guardhouse,window,[1])
  place(50,'catapult',[200,200],50,platforms)
  place(35,'barracks',[276,264],55,barracks)
  place(36,'fort',[252,300],42,towers)
  const citadel=place(37,'citadel',[340,340],69,citadels)
  torch(s.frame(37),citadel,window)
  place(63,'quartermaster',[264,258],51,stores)
}
