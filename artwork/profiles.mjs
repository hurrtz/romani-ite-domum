import { tint, palette } from './pixels.mjs'

// A projected 3/4 face. All features are positioned from the eye line.
// The smaller far eye, offset jaw and ear turn with the head, not the coat.
const ink=0x291e2c,brass=0xe3963f,gold=0xffdb76,cream=0xffedc4
const bronze=palette('532632 814329 b96a30 e59e45 ffce65 fff0ab')
const steel=palette('282739 414051 666378 908b8c cccabe fff2ca')
const red=palette('582238 862638 c33931 f46435 ffa950')
export function profile(s,person,motion){
  const {id,nation,female,beard,guard,skin,hair,c,trim,curl,hood}=person
  const {rear,blink,sway,gaze}=motion
  const p=(a,b,ch)=>s.dot(a,b,ch)
  const l=(a,b,u,v,ch)=>s.line(a,b,u,v,ch)
  const box=(a,b,w,h,ch)=>s.rect(a,b,w,h,ch)
  const e=(a,b,w,h,ch)=>s.ellipse(a,b,w,h,ch)
  const poly=(ps,fill,edge)=>s.poly(ps,fill,edge)
  const stroke=(list,ch)=>list.slice(1).forEach((q,i)=>s.line(...list[i],...q,ch))
  const [sh,dark,mid,high,lit]=skin
  const [root,inside,lock,shine]=hair
  const old=id===5||id===16
  const fringe=tint(shine,20)
  // Under the hair, the skull and neck share a warm reflected light.
  poly([[-5,-4],[-1,-7],[4,-6],[6,-4],[6,2],[4,6],[1,7],[-4,4]],dark,ink)
  e(-1,-2,6,6,ink);e(-1,-2,5,5,inside)
  box(-4,-2,6,6,root)
  if(!rear){
    const nose=[5,11,16,22].includes(id)?1:0
    // Temple, cheek and lower lip. Some faces show a longer jaw.
    poly([[-2,-5],[4,-6],[5,-4],[5,4],[4,6],[1,6],[-1,4],[-2,1]],mid,dark)
    poly([[-1,-4],[4,-5],[5,-3],[5,3],[3,4],[-1,2]],high)
    l(-1,-4,3,-4,lit);l(0,-3,3,-3,lit)
    l(-1,-2,1,-2,inside);p(2,-2,dark);p(3,-1,mid)
    if(!female)l(-1,-1,1,-1,mid)
    p(4,-2,dark);p(5,-2,inside);p(6,-1,ink)
    if(blink){
      l(0,0,2,0,root);p(5,0,dark)
      l(0,1,2,1,mid)
    }else{
      l(-1,0,2,0,cream)
      const eye=gaze?0:1
      p(eye,0,0x231d28);p(eye,-1,root);p(eye-1,-1,sh)
      p(4,0,cream);p(5,0,ink);p(6,0,dark)
      if(old){p(0,1,dark);p(-1,0,mid)}
      if(female){p(-1,-1,inside);p(0,-1,root)}
    }
    l(3,0,4,1,lit);p(5,1,high)
    l(4,1,5+nose,2,lit);p(6+nose,2,ink)
    l(4,3,5+nose,3,dark);p(4,2,high);p(6+nose,1,ink)
    p(0,1,lit);l(1,2,2,2,lit);p(-1,2,mid);p(0,3,mid)
    l(1,4,4,4,sh);l(2,5,4,5,high);p(3,6,lit);p(5,5,dark)
    if(female){p(3,4,0xa53b3e);l(1,6,2,6,mid);p(4,6,mid)}
    // At the turn of the head the ear remains in front of the sideburn.
    e(-3,1,2,2,root);e(-3,1,1,1,mid);p(-3,1,dark);l(-4,0,-3,0,lit)
    if(female||id===2){l(-3,3,-3,5,brass);p(-4,4,gold);p(-4,3,cream)}
    if(beard){
      poly([[-1,1],[0,2],[1,4],[4,5],[6,5],[5,8],[2,9],[-1,7],[-2,4]],inside,root)
      l(-1,2,0,5,lock);p(-1,3,shine);l(0,5,2,7,shine)
      l(1,3,4,3,lock);l(3,3,6,4,inside)
      l(2,4,4,4,sh);p(4,5,mid)
      l(2,6,4,6,lock);p(3,7,shine);p(1,4,lock)
      if(id===5||id===19){
        l(1,8,2,11,root);l(3,8,3,11,lock);l(4,8,4,10,inside)
        if(id===19)l(1,10,4,10,brass)
      }
    }
  }else{
    poly([[-5,1],[2,0],[4,4],[1,6],[-3,5]],hair[1],root)
    e(4,1,1,2,sh);l(4,0,5,1,mid);p(4,0,high)
    l(6,-2,6,1,high)
    if(female){p(5,3,brass);p(5,2,gold)}
    for(let i=-5;i<3;i+=2){
      l(i,-2,i+1,3,inside);l(i-1,-1,i+1,1,lock);p(i,0,shine)
    }
    l(-2,4,1,3,inside);p(0,4,lock)
  }
  // Light separates the individual locks above the ear.
  if(curl){
    const ringlets=[[-5,-1],[-6,-4],[-4,-6],[-1,-7],[2,-7],[5,-5],[-3,-4]]
    if(rear)ringlets.push([-3,-1],[0,-3],[2,-1],[1,1],[-2,2])
    for(const [a,b] of ringlets){
      e(a,b,2,2,root);e(a,b,2,1,inside)
      l(a-1,b-1,a,b-2,shine);p(a+1,b-1,lock);p(a-1,b,lock)
    }
  }else{
    poly([[-7,-1],[-6,-5],[-2,-8],[3,-7],[6,-5],[4,-4],[-1,-4],[-2,-1],[-4,-2],[-5,2]],inside,root)
    stroke([[-6,-3],[-4,-6],[-1,-7],[3,-6]],shine)
    l(-4,-3,0,-6,lock);l(-4,-5,1,-7,lock);l(-6,-1,-5,-3,lock)
    l(-2,-4,2,-6,shine);p(-4,-5,fringe);p(-1,-6,fringe);p(-4,-2,shine)
    if(id===1||id===7||id===0||old)l(-2,-4,0,-5,root)
    if(!rear&&id!==1){l(-2,-3,-2,0,inside);p(-2,-2,lock)}
  }
  if(female&&!guard){
    if(nation===0||nation===3||id===16||id===3){
      e(-6,-5,3,3,root);e(-6,-5,2,2,inside);l(-8,-5,-6,-7,shine);p(-5,-6,lock)
      l(-6,-2,-4,-5,c[3]);p(-6,-3,c[4])
      if(nation===3){
        l(-9,-7,-4,-5,trim[3]);p(-9,-7,gold);l(-10,-8,-9,-8,cream)
      }
    }else{
      for(let j=0;j<7;j++){
        const a=-6+Math.round(sway*j/5)
        e(a,2+j*2,2,2,root);l(a-1,1+j*2,a+1,2+j*2,lock)
        p(a-1,1+j*2,shine);p(a+1,3+j*2,inside)
      }
      l(-8+sway,14,-4+sway,14,c[3]);p(-7+sway,14,c[4])
    }
  }else if(!guard&&nation===3&&id!==22){
    e(-2,-8,3,3,root);e(-2,-9,2,1,lock)
    l(-4,-9,-2,-10,shine);l(-6,-8,1,-9,trim[3]);p(-5,-8,cream)
  }
  function band(y,fabric,bow) {
    stroke([[-7,y+1],[-3,y+1],[4,y-1],[6,y-1]],fabric[0])
    stroke([[-7,y],[-3,y],[3,y-2],[6,y-2]],fabric[3])
    stroke([[-6,y-1],[-3,y-1],[2,y-3]],fabric[4])
    if(bow){
      poly([[-6,y-2],[-8,y],[-9+sway,3],[-7+sway,5],[-5,0]],fabric[2],fabric[0])
      l(-8,y,-8+sway,2,fabric[4])
      e(-6,y,1,1,fabric[3]);p(-6,y-1,cream)
    }
  }
  if(guard){
    if(id===18||id===19){
      const large=id===19
      const tufts=[[-8,-7],[-7,-9],[-6,-11],[-3,-12],[0,-12],[2,-11],[4,-9]]
      for(const [x,y] of tufts){
        const dx=Math.round(sway*(1-x/6)),dy=large?-1:0
        e(x+dx,y+dy,2,2,c[0])
        l(x+dx-1,y+dy-1,x,y+dy+2,c[2])
        l(x+dx-2,y+dy-1,x-1,y+dy+1,c[3])
        p(x+dx-1,y+dy-2,c[4])
      }
      stroke([[-10+sway,-7],[-10+sway,-5],[-7,-8]],c[2])
    }else if(nation===0||nation===3){
      e(-1,-10,3,2,ink);e(-1,-10,2,1,c[2])
      l(-2,-11,0,-11,c[4]);p(-3,-10,gold)
    }
    const a=nation===1||nation===0?bronze:steel
    e(0,-5,7,5,ink);e(-1,-5,6,4,a[2])
    l(2,-8,5,-5,a[1]);l(1,-8,4,-5,a[3])
    stroke([[-6,-5],[-4,-8],[0,-9],[2,-8]],a[4])
    l(-4,-7,-3,-8,a[5]);l(-4,-6,-2,-8,a[3])
    poly([[-7,-4],[7,-5],[7,-3],[2,-3],[-3,-1],[-8,-1]],a[1],ink)
    l(-7,-3,6,-5,brass);l(-5,-4,-1,-5,cream)
    if(!rear){
      poly([[-6,-2],[-2,-3],[-2,2],[0,6],[-4,5],[-6,2]],a[2],ink)
      l(-5,-1,-4,3,a[4]);l(-4,3,-2,5,a[3]);p(-4,0,a[5])
      l(-3,-1,-2,3,a[1]);p(-5,-2,cream)
    }else{
      l(-6,-1,-6,3,a[3]);l(-5,3,2,3,a[2]);l(3,-1,3,1,gold)
    }
    if(id===20||id===19){
      l(-7,-2,6,-4,gold);l(0,-9,2,-5,brass);p(0,-8,cream)
      e(3,-4,1,1,brass);p(3,-5,cream)
    }
  }else if(id===21){
    for(const [x,y] of [[-7,-7],[-4,-10],[0,-11],[4,-9],[6,-7]]){
      e(x,y,3,3,ink);e(x,y,2,2,0xdfb57b);e(x-.5,y-1,2,1,cream);p(x-1,y-2,0xffffef)
    }
    poly([[-7,-8],[6,-9],[6,-4],[-6,-2]],0xffe6ae,0xa06338)
    l(-6,-8,4,-9,0xffffe2);l(-6,-4,5,-6,0xe5bc80)
    for(const x of [-5,0,3])l(x,-8,x+1,-6,0xd5a769)
    l(-7,-3,6,-5,trim[3]);p(2,-5,trim[4])
  }else if(id===22){
    e(0,-5,7,5,ink);e(-1,-5,6,4,steel[2])
    stroke([[-6,-6],[-3,-8],[1,-9]],steel[4])
    box(-7,-5,14,3,steel[0]);l(-6,-5,5,-5,steel[3])
    e(3,-6,3,3,ink);e(3,-6,2,2,brass);e(3,-6,1,1,gold);p(2,-7,cream)
  }else if(id===23){
    for(const a of [-9,9]){
      l(a,-3,a,9,ink);l(a,-3,a+1,8,0xe5cf9a)
    }
    for(let i=0;i<6;i++)l(-8+i*3,-3,-6+i*3,8,0x92755b)
    l(-8,9,8,9,cream);l(-8,10,8,10,0xb18a66)
    e(0,-5,12,3,ink);e(0,-5,11,2,bronze[4]);e(-1,-7,7,4,bronze[2])
    l(-6,-8,0,-10,cream);l(-9,-5,8,-5,cream);l(-6,-6,6,-6,0x8e4529)
    l(-4,-9,3,-9,bronze[3]);p(-9,-4,bronze[3])
  }else if([4,6,8,12].includes(id)){
    const scarf=id===6?[0x173b4b,0x20686c,0x258789,0x46b1b8,0x91ded7]:id===8?bronze:
      id===4?[0x562b40,0xb24b47,0xd45748,0xf39f75,0xffebad]:c
    poly([[-8,-3],[-6,-9],[-4,-10],[1,-10],[6,-7],[6,-4],[-5,-2]],scarf[1],scarf[0])
    poly([[-7,-5],[-5,-8],[-1,-10],[3,-8],[5,-5]],scarf[2])
    l(-5,-9,-2,-10,scarf[4]);l(-4,-8,1,-9,scarf[3]);l(-6,-5,-3,-7,scarf[3])
    band(-4,scarf,true)
  }else if([13,7].includes(id)||id===2&&nation===3){
    e(0,-4,11,3,ink);e(0,-5,10,2,bronze[2])
    if(nation===3){
      poly([[-11,-5],[0,-12],[10,-5],[1,-4]],bronze[3],bronze[0])
      for(const x of [-6,-2,2,6])l(0,-11,x,-5,x>0?bronze[2]:bronze[4])
      l(-9,-6,-2,-11,gold)
    }else{
      e(-1,-7,7,4,bronze[1]);e(-2,-8,5,3,bronze[3])
      l(-5,-10,0,-11,bronze[5]);l(-5,-7,-4,-9,bronze[4])
      l(-7,-6,6,-6,c[1]);l(-7,-7,5,-7,c[3]);p(-5,-7,c[4])
    }
    stroke([[-10,-5],[-7,-4],[6,-4],[10,-5]],gold)
    l(-8,-5,-3,-5,cream)
  }else if(id===14){
    band(-4,trim,false)
    for(const [x,y] of [[-8,-4],[-6,-7],[-4,-6],[-5,-3]]){
      e(x,y,1,1,red[1]);p(x-1,y-1,red[4]);p(x,y,red[3])
    }
    p(-6,-5,cream)
  }else if(id===15||id===17){
    e(-1,-7,7,4,ink);e(-1,-7,6,3,c[2])
    if(id===15){
      poly([[-5,-9],[-9,-7],[-10,-2],[-7,-4],[-3,-6]],c[2],c[0])
      l(-8,-7,-5,-9,c[3]);e(-10,-2,1,1,cream)
      l(-6,-5,6,-6,trim[3]);l(-5,-4,6,-5,trim[1]);p(5,-6,gold)
    }else{
      l(-5,-9,2,-10,c[4]);l(-5,-8,3,-8,c[3]);l(-6,-5,5,-5,c[0])
      l(5,-5,10,-4,ink);l(0,-5,9,-5,trim[3]);p(-5,-5,trim[4])
    }
  }else if(id===16){
    for(const a of [-4,-2,0,2,4]){e(a,-6,2,2,inside);l(a-1,-7,a,-8,fringe);p(a+1,-6,lock)}
    e(-6,-8,3,3,ink);e(-6,-8,2,2,trim[3]);l(-8,-8,-4,-9,brass)
    l(-7,-5,-2,-8,brass);p(-7,-5,gold)
  }else if(nation===1&&id!==1&&id!==9){
    e(0,-6,8,5,ink);e(0,-6,7,4,c[1]);e(-2,-9,5,3,c[3])
    l(-5,-11,-1,-12,c[4]);l(-5,-7,4,-9,c[1]);l(-6,-5,6,-8,c[3]);l(-6,-5,-1,-3,trim[3])
    l(-4,-6,2,-8,c[2]);l(-6,-4,3,-6,c[4]);p(4,-5,trim[4]);l(-7,-6,-4,-9,trim[4])
    if(id===3){e(-6,-9,2,2,trim[3]);p(-7,-9,cream)}
  }else if(hood||id===10||id===2&&nation!==0){
    poly([[-7,-3],[-7,-8],[-4,-10],[1,-11],[6,-8],[7,-4]],c[2],c[0])
    l(-6,-8,-2,-10,c[4]);l(-3,-8,2,-10,c[3]);l(-6,-5,-4,-8,c[3])
    band(-4,trim,false)
    if(hood)e(-6,-10,2,1,trim[4])
  }else if(id!==5&&id!==9){
    band(-4,nation===3?trim:c,!female)
  }
}
