import {street} from './street.mjs'
import {torch} from './garrison.mjs'

// Per-shore pairs share two atlas frames. A taller portal stays in
// proportion with the building, centred on the same sill as a cottage.
const works=[
  [
    ['cistern',233,272,7,23,[
      [100,119,108,76,151,46,181,47,226,76,236,121,176,139],
      [69,135,97,103,158,142,116,169],[179,196,212,159,268,187,209,211]
    ],{matte:{from:235,color:0xffffff}}],
    ['forum',240,253,8,24,[
      [51,86,99,36,187,50,207,36,257,81,237,91,283,117,198,158,73,125],
      [32,132,72,97,201,158,162,183]
    ],{arch:4}]
  ],[
    ['suncourt',234,257,8,24,[
      [106,48,124,27,145,45,129,61],[245,111,270,77,293,104,273,129],
      [152,166,171,122,189,165,170,174],[38,142,110,106,141,137,94,153]
    ]],
    ['indigo',233,252,9,24,[
      [106,71,168,34,232,69,169,102],[87,116,143,93,217,119,167,151,107,130]
    ],{glass:[[116,181,5,9,.5],[227,167,5,9,-.5]]}]
  ],[
    ['tidehall',241,232,9,24,[
      [48,142,109,45,241,104,193,206,125,155],[87,172,111,130,151,182,132,198],
      [177,87,215,49,236,97]
    ],{arch:6,chimney:[110,58]}],
    ['keelhouse',257,260,7,24,[
      [42,172,109,142,158,31,266,79,194,204,115,151],[20,187,99,148,104,161,39,194]
    ],{scale:[1,1.09],bare:[[139,88,203,105,185,158,127,137]],glass:[[226,227,6,9,-.48],[290,193,6,8,-.5]]}]
  ],[
    ['archive',201,220,7,19,[
      [117,92,169,55,222,90,170,107],[105,127,168,100,234,130,171,150],
      [93,163,168,135,249,163,171,186]
    ],{lanterns:[[170,120],[114,111],[226,109],[170,157],[103,145],[238,143],[170,203],[95,170],[244,172]]}],
    ['granaries',220,243,7,23,[
      [92,96,189,45,250,104,169,138],[73,142,166,91,276,127,171,187],
      [30,164,59,139,92,168,61,181],[257,148,286,118,309,146,283,171],
      [138,218,162,204,185,225,164,234]
    ],{lanterns:[[167,145],[162,197]]}]
  ],[
    // The Celts' standing stones stand here and at their Hall, nowhere else.
    ['stonecircle',200,282,7,22,[
      [224,146,244,146,241,160,277,180,300,205,298,220,270,233,233,238,195,234,165,222,162,205,180,185,215,162,224,158]
    ]],
    ['grove',176,238,9,24,[
      [176,95,150,105,125,120,108,140,103,155,110,170,140,182,176,188,212,182,240,170,248,155,243,138,225,120,200,105]
    ]]
  ]
]

export const civicFrames=Object.fromEntries(works.flatMap(pair=>pair.map(([key],slot)=>[key,slot])))
export function monuments(s,start,n,turf,window,smoke,pennant){
  const place=street(s,n,turf,window,smoke,pennant,'monuments')
  const culture=s.culture??n
  for(const [index,[kind,x,y,w,h,roof,details]] of works[culture].entries()){
    const home={pivot:[x-48,y-24],door:[x,y,w,h,.47],roof,...details}
    place(start+index,kind,[336,332],66,{[culture]:home})
    // The street hangs the lamp of a Roman building where its picture needs one.
    if(culture!==0&&!home.lanterns)torch(s.frame(start+index),home,window)
  }
}
