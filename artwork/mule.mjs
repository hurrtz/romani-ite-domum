import {palette} from './pixels.mjs'
import {Picture,added,clip,contact,dye,footing,gait,light,stamp} from './herd.mjs'

// The donkey of the roads and of the stables. A row of a sheet holds one
// round of the trot, eight frames of rest and eight in which it stretches
// its head forward to a hand or into the manger.
//  0 to the lower right, 1 to the lower left, 2 to the upper right,
//  3 to the upper left, 8 right, 9 left, 10 down, 11 up.
// Four more is the same donkey in the red of a harness team.
const {round,floor,abs,min,max}=Math
const [ink,bronze,brass,gold]=palette('2a1c14 895128 de8730 ffd369')
const sides={
  'south-east':{round:[3,16,1,-1],depth:6,wide:20,head:[56,6],saddle:[18,8,66,62]},
  'north-east':{round:[7,16],depth:6,wide:20,head:[60,4],saddle:[16,8,66,66]},
  east:{round:[1,16,2,1],depth:2,wide:27,head:[70,6],saddle:[20,12,64,58]},
  south:{round:[3,12],depth:5,wide:12,head:[30,6],saddle:[0,14,104,62]},
  north:{round:[6,15],depth:5,wide:12,head:[30,6],saddle:[0,14,104,62]}
}
const order=['south-east','south-east','north-east','north-east',,,,,'east','east','south','north']
const channels=c=>[c>>16,(c>>8)&255,c&255]
const strap=c=>{const [r,g,b]=channels(c);return r>140&&g>45&&g<118&&b<62}
const pale=c=>light(c)>188

// The halter holds the ring where the noseband meets the chin.
function halter(p,view){
  const [x0,y0]=sides[view].head
  const found=fits=>{
    const list=[]
    for(let y=y0;y<62;y++)for(let x=x0;x<p.w;x++)if(p.at(x,y)>=0&&fits(p.at(x,y)))list.push([x,y])
    return list
  }
  const mean=list=>[0,1].map(i=>list.reduce((n,q)=>n+q[i],0)/list.length)
  const band=found(strap)
  const low=max(...band.map(q=>q[1]))
  const ring=mean(band.filter(q=>q[1]>=low-1)).map(round)
  if(view==='north'){
    const nape=mean(band).map(round)
    return {ring:nape,nose:nape}
  }
  const muzzle=found(pale).filter(([x,y])=>abs(y-low)<11&&(view==='south'?abs(x-52)<9:x>=ring[0]-3))
  const front=view==='south'?mean(muzzle)[0]:max(...muzzle.map(q=>q[0]))
  const lips=muzzle.filter(q=>view==='south'||q[0]>=front-3)
  const nose=[round(front),round(mean(lips)[1])+(view==='south'?4:1)]
  return {ring:view==='south'?nose:ring,nose}
}

// How far the back has moved from where it is on the standing donkey.
// Follow the coat under the saddle, not the legs or the head.
function sway(plain,p,[x0,y0,x1,y1]){
  let best=[Infinity,0,0]
  for(let dy=-4;dy<=4;dy++)for(let dx=-4;dx<=4;dx++){
    let cost=(abs(dx)+abs(dy))*.5
    for(let y=y0;y<y1;y+=2)for(let x=x0;x<x1;x++){
      const a=plain.at(x,y),b=p.at(x+dx,y+dy)
      if(a<0&&b<0)continue
      cost+=a<0||b<0?90:min(90,abs(light(a)-light(b)))
    }
    if(cost<best[0])best=[cost,dx,dy]
  }
  return best.slice(1)
}

const red=dye(palette('3c0f1c 732036 a3262d c8412f e8724a'),[14,110],([r,g,b])=>b>r+6&&g>r)
const book=Object.fromEntries(Object.entries(sides).map(([view,{round:cycle,depth,saddle}])=>{
  const rest=clip('donkey-rest-'+view),feet=footing(rest[0],depth,view==='east'?9:13)
  const trot=clip('donkey-'+view)
  // The hooves of the trot fall where those of the standing donkey are.
  const shift=footing(trot[0],depth,view==='east'?9:13).map((v,i)=>v-feet[i])
  const bow=view==='east'?clip('donkey-feed-east'):view.endsWith('-east')?clip('donkey-greet-'+view):rest
  const nods=view==='east'?[0,1,2,3,5,7,2,1]:[0,1,2,3,4,5,6,7]
  const still=picture=>({picture,x:0,y:0})
  const steps=[...gait(trot,cycle,8).map(s=>({...s,x:s.x-shift[0],y:s.y-shift[1]})),
    ...rest.slice(0,8).map(still),...nods.map(f=>still(bow[f]))]
  // The saddle was drawn onto a picture eight rows shorter.
  const source=clip('saddle-'+view)[0]
  const dressed=new Picture(rest[0].w,rest[0].h)
  source.data.forEach((c,i)=>{dressed.data[i+8*source.w]=c})
  const tack=added(rest[0],dressed,saddle.map((v,i)=>i%2?v+8:v))
  return [view,{feet,tack,steps:steps.map(({picture,x,y})=>{
    const [dx,dy]=sway(rest[0],picture,[26,20,62,48])
    return {picture,x,y,back:[dx+x,dy+y],...halter(picture,view)}
  })}]
}))

export function mule(s,dir,frame,saddled=true){
  const view=order[dir>=12?dir-4:dir>=8?dir:dir%4],fitted=dir%8>=4
  const {feet,tack,steps}=book[view],step=steps[frame]
  s.flip=dir%2&&view!=='north'?-1:1
  const place=([x,y])=>[(x-feet[0]+step.x)*s.flip/2,(y-feet[1]+step.y)/2]
  const [ring,nose]=[step.ring,step.nose].map(place)
  contact(s,0,1-sides[view].depth/2|0,sides[view].wide,4)
  stamp(s,step.picture,feet,step.x,step.y)
  const [u,v]=[step.ring[0]-feet[0]+step.x,step.ring[1]-feet[1]+step.y]
  if(view.endsWith('east')){
    s.rect(u-1,v,3,3,ink);s.dot(u-1,v+1,brass);s.dot(u+1,v+1,bronze);s.dot(u,v,gold);s.dot(u,v+2,brass)
  }
  const wear=(x,y)=>stamp(s,tack,feet,x,y,fitted?red:null)
  if(Array.isArray(saddled)){
    // The keeper can lift the saddle from its stand onto the animal. It
    // lies at these offsets, in the units of the tether; at none it is on
    // the back and moves with it.
    const [x,y]=saddled.map(v=>round(2*v))
    if(x||y)wear(x,y);else wear(...step.back)
  }else if(saddled)wear(...step.back)
  const top=tack.bounds()
  return {ring,nose,saddle:[((top.x0+top.x1)/2-feet[0]+step.back[0])*s.flip/2,(top.y0+7-feet[1]+step.back[1])/2]}
}
