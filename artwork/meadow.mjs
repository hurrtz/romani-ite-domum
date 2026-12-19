// Sixteen kinds of open ground. Small plants use the same upper-left
// daylight as the buildings. Every group fits between two road centres.
import {rnd, pick, reseed} from './pixels.mjs'
import {GREEN,COOL,GOLD,STRAW,tuft,grass,flowers,fern,mushroom,oats,litter,drift} from './sward.mjs'

// Plants further up the frame are drawn first, so nearer ones overlap them.
function scatter(count,place,rx=22,ry=7){
  const spots=[]
  for(let i=0;i<count*6&&spots.length<count;i++){
    const x=rnd(-rx,rx),y=rnd(-ry,ry)
    if(spots.every(([u,v])=>Math.abs(u-x)>5||Math.abs(v-y)>2))spots.push([x,y])
  }
  spots.sort((a,b)=>a[1]-b[1])
  for(const [x,y] of spots)place(x,y)
}

export function meadow(s){
  reseed(795911)
  for(const [i,kind] of ['poppy','buttercup','foxglove','daisy'].entries()){
    s.frame(24+i)
    grass(s,-13,-5,10);grass(s,12,3,11)
    scatter(kind==='foxglove'?5:7,(x,y)=>flowers(s,x,y,kind,kind==='foxglove'?rnd(2,4):rnd(4,7),pick([GREEN,COOL])))
  }
  s.frame(28);fern(s,-13,-3,19,COOL);grass(s,13,-5,9,false,[6,11]);fern(s,5,5,24,GREEN)
  s.frame(29);fern(s,5,-5,19,COOL);fern(s,-10,3,22,GREEN);mushroom(s,9,6,0);mushroom(s,16,3,1);mushroom(s,-21,7,2);mushroom(s,4,8,2)
  s.frame(30);fern(s,13,-2,20,COOL);oats(s,-10,2,30,GREEN,rnd(7,10));grass(s,6,7,10,true,[6,11])
  s.frame(31);oats(s,-17,-4,26,GREEN,rnd(7,10));oats(s,-1,4,34,GOLD,rnd(8,11));oats(s,16,1,24,GREEN,rnd(7,9));grass(s,7,8,8)
  for(let j=0;j<3;j++){
    s.frame(32+j)
    scatter(7,(x,y)=>grass(s,x,y,rnd(5,9),j===1,[6,13],pick([GREEN,COOL])),24,8)
  }
  s.frame(35);litter(s,0,0,50,16,60);fern(s,-9,-2,19,GOLD);grass(s,13,4,9,false,[5,10],GOLD)
  s.frame(36);litter(s,0,0,48,15,54);oats(s,1,-2,26,GOLD,rnd(7,10));mushroom(s,-13,5,0);mushroom(s,-5,8,1);mushroom(s,14,-1,2);mushroom(s,18,4,1)
  s.frame(37);litter(s,0,0,50,16,58);grass(s,-15,-3,11,false,[6,12],GOLD);oats(s,6,3,28,GOLD,rnd(7,10))
  for(let j=0;j<2;j++){
    s.frame(38+j)
    scatter(5,(x,y)=>{
      if(j)oats(s,x,y,rnd(16,24),STRAW,rnd(4,6))
      else tuft(s,x,y,rnd(9,15),STRAW,rnd(6,9))
      drift(s,x+2,y+1,rnd(17,27))
      tuft(s,x+rnd(3,6),y+1.5,rnd(4,8),STRAW,rnd(3,5),false)
    },20,6)
  }
}
