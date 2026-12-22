import {street,local,points,measured} from './street.mjs'
import {torch} from './garrison.mjs'

// Register the open firelight and the warm windows of each workshop
// on the source pixels. The two halves of a shutter leave a dark mullion.
const lodges=[
  {
    pivot:[62,101],door:[110,125,6.25,24,.47],scale:[1,1],
    roof:[[18,56,49,6,113,36,81,85]],glass:[[62,97,6,7,.49]]
  },{
    pivot:[62,98],door:[110,122,6,22,.46],scale:[1.07,1.08],
    roof:[[20,62,50,16,114,43,80,89]],lanterns:[[67,94]]
  },{
    pivot:[68,103],door:[116,127,7,23,.47],scale:[1,1.04],
    roof:[[9,56,51,9,115,40,79,95]],glass:[[39,92,6,8,.46]]
  },{
    pivot:[65,95],door:[113,119,6,21,.48],scale:[1.08,1.13],
    roof:[[26,65,53,16,118,44,87,91],[18,87,35,68,57,79,43,100]],lanterns:[[136,86]]
  }
]

const saddleries=[
  {
    pivot:[102,153],door:[150,177,6.25,19,.49],chimney:[92,38],
    roof:[[45,102,79,54,154,89,119,138],[155,89,190,103,175,102]],
    bare:[[82,49,100,49,100,83,92,87,82,82]],
    glass:[[68,138,3,7,.47],[75,141,3,7,.47]],bright:18
  },{
    pivot:[103,149],door:[151,173,5.75,18,.47],chimney:[90,45],
    roof:[[75,70,117,43,157,65,123,89],[61,86,114,58,173,91,122,113]],
    glass:[[70,138,3,7,.46],[76,141,3,7,.46]],bright:17
  },{
    pivot:[106,151],door:[154,175,5.75,18,.47],chimney:[91,31],
    roof:[[40,109,77,39,155,80,121,153,60,127],[163,91,191,119,179,117]],
    bare:[[79,31,100,32,100,81,88,87,80,83]],
    glass:[[79,142,3,7,.47],[85,145,3,7,.47]],bright:14
  },{
    pivot:[101,152],door:[149,176,6,18,.48],chimney:[91,31],
    roof:[[32,84,70,38,158,79,139,115,107,136,60,116,42,101],
      [158,80,183,95,201,87,190,101,174,99]],
    bare:[[82,35,102,35,103,52,92,54]],
    glass:[[69,137,4,8,.48],[78,141,4,8,.48]],bright:16,lanterns:[[187,118]]
  }
]

const joineries=[
  {
    pivot:[105,148],door:[153,172,5.75,20,.48],
    roof:[[21,102,45,68,65,76,48,118],[44,102,91,37,163,75,120,142],
      [165,76,190,106,180,102]],
    glass:[[70,137,5,9,.46],[81,142,5,9,.46],[92,146,4,9,.46],[104,151,5,9,.46]]
  },{
    pivot:[102,148],door:[150,172,5.75,18,.47],
    roof:[[75,54,112,32,144,52,108,76],[58,85,115,60,172,86,122,112],
      [39,122,58,113,80,125,64,134]],
    glass:[[92,141,5,9,.48],[103,145,4,9,.48],[111,149,4,8,.48]]
  },{
    pivot:[105,151],door:[153,175,5.75,19,.46],
    roof:[[45,109,80,48,152,78,115,144,58,121],[159,87,192,115,181,114]],
    glass:[[75,141,5,7,.47],[89,149,6,8,.46],[106,155,5,6,.45]]
  },{
    pivot:[107,154],door:[155,178,6,19,.47],
    trim:[48,187,78,185,87,192,107,196,122,201,141,196,153,191,165,190,175,182,193,172,212,162,210,210,48,210],
    roof:[[33,79,71,40,161,80,132,126,104,132,61,113],
      [160,80,182,98,200,84,191,102,174,101],[25,117,45,115,57,110,54,121,34,123]],
    glass:[[74,141,4,8,.46],[85,146,4,9,.46],[95,151,4,8,.46],[105,156,4,8,.46]],
    lanterns:[[135,153]]
  }
]

const ironmongers=[
  {
    pivot:[109,156],door:[157,180,5.75,18,.47],chimney:[98,45],
    roof:[[51,113,85,65,162,100,124,148],[162,100,194,111,186,115],
      [43,131,57,124,71,129,62,132]],
    bare:[[88,58,107,58,106,91,94,96,89,89]],
    glass:[[69,146,4,6,.45],[114,167,4,6,.45]],fire:[[81,165,6,5]]
  },{
    pivot:[106,156],door:[154,180,6,18,.46],chimney:[96,42],
    roof:[[79,70,122,50,164,74,122,98],[64,92,111,73,180,95,129,124]],
    fire:[[76,163,8,7]]
  },{
    pivot:[115,159],door:[163,183,6,18,.47],chimney:[133,29],
    roof:[[44,109,82,45,160,81,125,151,60,120],[166,82,200,119,189,117],
      [95,81,122,71,136,99,111,124]],
    bare:[[75,107,96,86,110,120]],fire:[[71,160,9,10]]
  },{
    pivot:[112,158],door:[160,182,5.75,17,.47],chimney:[98,37],
    roof:[[38,92,82,46,164,88,131,137,113,143,59,121],
      [166,88,185,103,205,93,194,108,179,109]],
    bare:[[89,42,110,42,109,86,97,91,87,85]],
    lanterns:[[46,114],[130,153],[193,117]],fire:[[77,164,9,7]]
  }
]

const fires=measured('fitter',ironmongers).map(home=>({...home,mouth:home.fire[0].slice(0,2)}))
export const forges=points(fires,'mouth')
export const openings=fires.map(home=>local(home,home.mouth))

export function woodtrades(s,n,turf,window,smoke,pennant){
  const place=street(s,n,turf,window,smoke,pennant,'woodtrades')
  const hut=place(49,'hunter',[160,160],33,lodges)
  if(!hut.glass&&!hut.lanterns)torch(s,hut,window,[-1])
  const store=place(52,'saddler',[232,232],45,saddleries)
  // Fit four small oiled panes inside the open saddle-shop shutters.
  // Leave their original jambs and one rail of dark timber between panes.
  for(const [x,y,w,h,d] of store.glass){
    const [u,v]=local(store,[x,y])
    s.illuminated(()=>{
      for(let j=1-h;j<h;j++)for(let i=1-w;i<w;i++){
        if(j===0)continue
        const hue=j>0?0xba6a31:i===1-w?0xe6a348:0xe9b864
        s.speck(u+i*.5,v+(j+Math.round(i*d))*.5,hue)
      }
    })
  }
  place(53,'joiner',[232,232],49,joineries)
  place(54,'fitter',[244,244],50,ironmongers)
}
