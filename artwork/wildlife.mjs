import {Sheet} from './pixels.mjs'
import {clip,contact,footing,gait,stamp} from './herd.mjs'

// Stag, hind and hare. Rows of sixteen frames, by kind:
//  0-11  standing and looking round, grazing, running to the lower right,
//        falling, four rows for each kind
// 12-14  running to the upper right
// 15-23  running right, down and up, three rows for each direction
// A run is one round of the gait. fauna.gd plays it by the ground covered.
const kinds=['stag','hind','hare']
const rounds={
  'stag-east':[4,16],'stag-south-east':[5,16],'stag-north-east':[4,13],'stag-south':[4,13],'stag-north':[1,9],
  'hind-east':[2,15,0,1],'hind-south-east':[6,16],'hind-north-east':[3,16],'hind-south':[3,11],'hind-north':[8,16],
  'hare-east':[3,10],'hare-south-east':[8,16],'hare-north-east':[7,16],'hare-south':[1,10],'hare-north':[8,16]
}
const views=['south-east','north-east','east','south','north']
// How far the hooves reach up the picture from the nearest one, and how
// wide the animal stands, per view: across, slanting, towards or away.
const stance={
  east:[2,1],'south-east':[6,.8],'north-east':[6,.8],south:[5,.5],north:[5,.5]
}
const broad=[29,27,15]
const s=new Sheet(160,144,16,24,[80,124])
function put(row,f,kind,view,feet,{picture,x=0,y=0},spread=1){
  const [depth,width]=stance[view]
  const small=kind===2?.4:1
  s.frame(row*16+f)
  contact(s,0,1-Math.round(depth*small*.5),Math.round(broad[kind]*width*spread),kind===2?3:5)
  stamp(s,picture,feet,x,y)
}
const ground=(p,kind,view)=>footing(p,Math.round(stance[view][0]*(kind===2?.4:1)),view==='east'?9:kind===2?5:14)
kinds.forEach((name,kind)=>{
  const alert=clip(name+'-alert'),graze=clip(name+'-graze'),fall=clip(name+'-fall')
  const stands=ground(alert[0],kind,'east')
  // The head goes down in the first five frames and stays there.
  const bow=kind===2?[0,1,1,2,2]:[0,1,2,3,4]
  for(let f=0;f<16;f++){
    put(kind*4,f,kind,'east',stands,{picture:alert[f]})
    put(kind*4+1,f,kind,'east',ground(graze[0],kind,'east'),{picture:graze[f<5?bow[f]:kind===2?f-3:f]})
    put(kind*4+3,f,kind,'east',ground(fall[0],kind,'east'),{picture:fall[Math.min(f,8)]},1+.35*Math.min(1,f/6))
  }
  views.forEach((view,i)=>{
    const run=clip(name+'-'+view),feet=ground(run[0],kind,view)
    const row=i===0?kind*4+2:9+3*i+kind
    gait(run,rounds[name+'-'+view],16).forEach((step,f)=>put(row,f,kind,view,feet,step))
  })
})
s.save('wildlife')
