// The same eye line anchors every face. Hair, jaw, nose and headwear
// break the silhouette without changing the height of the shoulders.
const ink=0x332332,brass=0xe49849,gold=0xffdc78,linen=0xffebbc
const round=Math.round
export function features(s,x,y,id,nation,skin,hair,c,trim,opts){
  const {rear,female,beard,guard,curl,hood,blink,sway}=opts
  const p=(a,b,ch)=>s.dot(x+a,y+b,ch)
  const l=(a,b,u,v,ch)=>s.line(x+a,y+b,x+u,y+v,ch)
  const box=(a,b,w,h,ch)=>s.rect(x+a,y+b,w,h,ch)
  const e=(a,b,w,h,ch)=>s.ellipse(x+a,y+b,w,h,ch)
  const [sh,dark,mid,high,lit]=skin
  // Neck, ear, temple, brow and cheek in a three-quarter view.
  box(-2,1,5,6,ink);box(-1,2,3,4,dark);l(0,4,0,6,mid)
  e(0,-1,4,5,ink);box(-4,-3,9,5,ink)
  e(-1,-1,3,4,hair[1]);e(-2,1,2,2,hair[1])
  if(!rear){
    l(0,-3,3,-3,dark);box(0,-2,4,6,mid)
    l(3,-2,3,2,high);l(0,-2,2,-2,lit)
    l(0,1,1,1,high);l(1,2,3,2,mid)
    p(1,-1,hair[1]);p(0,-1,hair[1]);p(2,-1,dark)
    if(blink)l(1,0,2,0,dark)
    else {p(0,0,dark);p(1,0,ink);p(2,0,linen);p(4,0,ink)}
    p(3,0,lit);p(4,1,lit);p(5,1,ink);p(4,2,dark)
    l(-2,0,-1,0,high);l(-2,1,-1,2,mid);p(-1,1,dark)
    if(female){p(-2,2,gold);p(-2,3,brass)}
    l(1,3,3,3,dark);p(3,3,sh);l(1,4,3,4,mid);p(2,4,lit);l(1,5,3,5,ink)
    if(beard){
      l(-1,2,1,5,hair[1]);l(0,2,1,3,hair[1])
      l(1,2,3,2,hair[2]);l(1,4,4,4,hair[1])
      l(1,5,3,5,hair[0]);l(0,3,1,4,hair[2]);p(3,3,hair[0]);p(2,4,hair[2])
    }
    l(-1,-3,-1,-1,hair[2])
  }else{
    for(let i=-3;i<3;i+=2)l(i,-2,i+1,2,hair[2])
    l(-2,2,1,3,hair[0]);l(3,0,3,2,mid);p(3,0,high)
    if(female)p(3,2,gold)
  }
  for(const [a,b] of [[-3,-2],[-2,-4],[0,-4],[2,-4],[3,-3]]){
    e(a,b,1,curl?2:1,hair[1]);l(a-1,b-1,a,b-1,hair[3]);p(a+1,b,hair[2])
  }
  if(female&&!guard){
    if(nation===0||nation===3||id===16){
      e(-4,-4,2,2,ink);e(-4,-4,1,1,hair[2]);p(-5,-5,hair[3])
      l(-5,-2,-3,-3,c[4])
    }else{
      for(let j=0;j<4;j++){
        const a=-4+round(sway*j/3)
        e(a,2+j*2,1,2,ink);l(a,1+j*2,a,2+j*2,hair[2]);p(a-1,2+j*2,hair[3])
      }
      l(-5+sway,8,-3+sway,8,c[4])
    }
  }
  if(guard){
    if(id===18||id===19){
      for(const [i,j] of [[-4,-6],[-3,-7],[-2,-8],[0,-8],[2,-7]]){
        e(i+sway,j,1,2,c[0]);l(i+sway,j-1,i+sway,j,c[3]);p(i+sway,j-1,c[4])
      }
      l(-3,-6,-6+sway,-4,c[1]);p(-6+sway,-5,c[3])
    }else if(nation===3||nation===0){
      e(-1,-6,2,2,ink);l(-3,-6,0,-7,c[3]);l(-3,-6,-5,-4,c[2]);p(-1,-7,gold)
    }
    e(0,-3,5,4,ink);e(0,-3,4,3,0x646370)
    l(-3,-5,1,-6,0xe3debd);l(2,-5,3,-4,0xb3ada2)
    box(-4,-3,9,3,0x3a394b);l(-4,-3,4,-3,brass);l(-4,-4,-1,-4,gold)
    if(!rear){l(-1,-2,-1,2,0x625364);l(-2,-2,-2,2,brass);p(-1,2,gold)}
    if(id===20||id===19){l(-4,-3,4,-3,gold);l(0,-6,0,-3,brass);p(0,-5,linen)}
  }else if(id===21){
    for(const [a,b] of [[-4,-5],[-2,-7],[1,-7],[4,-5]]){
      e(a,b,2,2,ink);e(a,b,1,1,linen);p(a,b-1,0xfff9e3)
    }
    box(-4,-6,9,4,0xe4cc9d);l(-4,-5,4,-5,linen);l(-4,-3,4,-3,trim[2])
  }else if(id===22){
    e(-1,-4,5,3,ink);e(-1,-4,4,2,0x595c6a);l(-3,-5,0,-6,0xada99d)
    box(-5,-4,10,2,0x38344b);l(-4,-4,3,-4,0x877b74)
    e(2,-4,2,2,ink);e(2,-4,1,1,brass);p(2,-5,linen)
  }else if(id===23){
    for(const a of [-6,5]){l(a,-2,a,6,ink);l(a+1,-2,a+1,6,0xe4cc9a)}
    for(let i=0;i<5;i++)l(-5+i*2,-2,-4+i*2,5,0x9a8463)
    l(-6,6,5,6,linen);l(-5,7,5,7,0xb18a66)
    e(0,-4,8,2,ink);e(0,-4,7,1,gold);e(0,-6,4,2,brass)
    l(-3,-6,0,-7,linen);l(-6,-4,5,-4,linen);l(-3,-5,4,-5,0x8e4529)
  }else if([4,6,8,12].includes(id)){
    const scarf=id===6?[0x173b4b,0x20686c,0x46b1b8,0x91ded7]:id===8?[0x74312e,0xb86621,0xf5af3e,0xffe87b]:
      id===4?[0x562b40,0xb24b47,0xf39f75,0xffebad]:[c[0],c[2],c[3],c[4]]
    e(-1,-4,5,3,ink);e(-1,-5,4,2,scarf[1])
    l(-4,-6,0,-7,scarf[3]);l(-4,-5,3,-6,scarf[2])
    box(-5,-4,10,3,scarf[0]);l(-4,-4,4,-4,scarf[2]);l(-5,-3,4,-3,scarf[3])
    l(-5,-2,-7+sway,2,ink);l(-5,-4,-6+sway,1,scarf[2]);p(-6,-3,gold)
  }else if([13,7].includes(id)||id===2&&nation===3){
    e(0,-3,7,2,ink);e(0,-4,6,1,brass)
    e(-1,-5,4,2,0x8e4529);e(-1,-6,3,1,brass);l(-3,-6,0,-7,gold)
    if(nation===3){l(-6,-4,0,-8,brass);l(0,-8,5,-4,brass);l(-5,-4,0,-8,gold)}
    else {l(-4,-5,3,-5,c[2]);l(-4,-6,1,-6,c[4])}
    l(-6,-3,6,-3,gold);l(-5,-4,-2,-4,linen)
  }else if(id===14){
    l(-4,-2,3,-4,c[2]);l(-4,-3,3,-5,c[4])
    e(-3,-4,2,2,0xac2933);p(-3,-4,linen);p(-4,-5,0xff9473);p(-2,-4,0xff6a5a)
  }else if(id===15||id===17){
    e(0,-5,5,2,ink);e(0,-5,4,1,c[2])
    if(id===15){
      l(-3,-5,-6,-4,c[1]);e(-5,-4,1,1,c[2]);p(-5,-5,c[3])
      l(-4,-4,4,-4,trim[3]);l(-4,-3,4,-3,trim[1]);p(3,-3,gold)
    }else{
      l(-3,-6,2,-6,c[4]);l(-4,-5,2,-5,c[3]);l(-4,-3,4,-3,c[0])
      l(3,-4,6,-4,ink);l(0,-4,5,-4,trim[3]);p(-3,-4,trim[4])
    }
  }else if(id===16){
    for(const a of [-3,-1,1,3]){e(a,-4,1,2,hair[1]);l(a-1,-5,a,-5,hair[3]);p(a+1,-4,hair[2])}
    e(-3,-6,2,2,ink);e(-3,-6,1,1,trim[3]);l(-5,-6,-2,-7,brass)
    l(-5,-3,-1,-6,brass);p(-5,-3,gold)
  }else if(nation===1&&id!==1&&id!==9){
    e(0,-4,5,3,ink);e(0,-4,4,2,c[2]);e(-2,-6,3,2,c[3])
    l(-3,-7,0,-7,c[4]);l(-4,-4,3,-5,c[1]);l(-4,-3,4,-4,c[4]);l(-5,-4,-1,-3,trim[3])
    if(id===3){e(-4,-6,1,2,trim[3]);p(-5,-6,trim[4])}
  }else if(hood||id===10||id===2&&nation!==0){
    e(-1,-4,5,3,ink);e(-1,-4,4,2,c[2]);l(-4,-5,0,-6,c[4])
    box(-5,-3,11,2,c[0]);l(-4,-3,4,-3,trim[3]);l(-3,-4,-1,-5,c[4])
    if(hood)e(-5,-6,1,1,trim[4])
  }else if(nation===3&&!female){
    e(-2,-6,2,2,ink);l(-3,-6,-2,-7,hair[2]);l(-4,-5,0,-5,trim[3])
    l(-4,-3,4,-4,c[3]);l(-4,-2,1,-3,c[1]);p(2,-3,trim[4])
  }else if(id!==5){
    l(-4,-2,4,-3,c[1]);l(-4,-3,4,-4,c[3]);p(-3,-4,c[4]);p(2,-3,gold)
    if(!female){l(-4,-3,-6,0,c[3]);l(-5,-2,-6,1,c[1])}
  }
}
