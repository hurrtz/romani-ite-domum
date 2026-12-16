import {palette, tint} from './pixels.mjs'

// A small articulated cast. All gestures use the same feet, pelvis, shoulders,
// elbows and grip points, including the rear three-quarter views.
const outline=0x332332, boot=0x633535, leather=0x98482c, brass=0xed9840, gold=0xffdb70
const dyes=[
  '552737 933132 c23d2c ef5930 ffaa54', // cinnabar
  '163441 205260 197779 31a49a 87d4ab',
  '592934 91402c d07626 f2af31 ffe16b',
  '412542 753459 a94263 e26b71 ffa28f',
  '293137 475338 688137 93ac40 e3d268',
  '252541 363972 4559a2 7187cd b1c7e9',
  '563338 9e6552 c69565 e5c087 fff0bd',
  '2f273d 554461 806190 b787b9 f2bdd6',
  '332739 683538 985042 cb7650 eea763',
  '31303b 50495a 786b6c aba196 e0d9ba',
  '1e3440 235461 386974 5da3a3 9fcbba',
  '40213b 752342 991d3a c5333d f06349'
].map(palette)
const faces=[
  '702d30 b2583e e38358 ffad70 ffd594',
  '542734 853634 b65235 db7544 f9a663',
  '472439 6a2c2d 8f4133 b95d3a e68a52',
  '3e2232 54232b 733433 984533 c96a41',
  '692e30 a64d31 d17141 ee9755 ffc478'
].map(palette)
const locks=[
  '301f2f 502b2b 703532 9c5030',
  '46242b 7e3829 b45e2a e38f3d',
  '281c2d 3e2331 572e35 6e3a32',
  '412635 884324 b97530 f7ba49',
  '281e2d 302133 452a39 5e3740',
  '412938 765056 ab8571 e7c699'
].map(palette)
export const lineages=[
  {file:'aurelia',colors:[0,1,6,3,4,5,8,2,1,6,4,11],trim:2,skin:[1,4,0,1,2,4,1,0,2,4,1,4],hair:[0,2,1,4,2,5,0,1,4,2,0,2]},
  {file:'saffron',colors:[5,2,1,3,0,6,9,2,5,1,8,5],trim:2,skin:[3,2,3,1,2,3,2,3,3,2,2,3],hair:[4,4,2,4,4,5,4,2,4,4,2,4]},
  {file:'fjord',colors:[1,11,4,6,5,2,9,1,8,6,10,1],trim:6,skin:[0,4,1,0,0,4,0,4,0,1,4,0],hair:[1,3,2,1,3,5,1,3,0,1,0,3]},
  {file:'jade',colors:[11,1,6,3,5,4,8,2,10,6,5,11],trim:1,skin:[4,0,4,1,0,4,4,1,4,4,1,4],hair:[4,2,4,4,2,5,4,2,4,2,2,4]}
]
// Second bank. Use another cut of cloth, hair and silhouette, while
// preserving each community's palette and the same articulated pose rig.
const uniforms=[
  [7,10,5,4,0,2,11,0,11,6,9,2],
  [1,8,7,5,11,6,5,5,10,6,9,2],
  [2,3,7,10,5,8,1,1,10,6,9,2],
  [0,5,7,4,11,3,11,1,11,6,9,2]
]
const second=[2,10,4,3,0,5,1,8,7,1,6,9]
export const poses={walk:0,laden:1,idle:2,strike:3,stir:4,tow:5,greet:6}
const swing=[5,3,1,-2,-5,-4,0,3]
const round=Math.round
const delta=(a,b,k)=>round(a+(b-a)*k)
export function complexion(nation,id){
  const actor=id<12?id:second[id-12]
  return faces[lineages[nation].skin[actor]]
}

export function citizen(s,nation,id,dir,pose,frame,seated=false,gesture=null){
  let hand
  const style=lineages[nation]
  const actor=id<12?id:second[id-12]
  const c=dyes[id<12?style.colors[id]:uniforms[nation][id-12]],trim=dyes[style.trim]
  const skin=complexion(nation,id),hair=locks[id===16?5:style.hair[actor]]
  const rear=dir>=2, female=[1,3,4,7,9,12,14,16,18,20,21,23].includes(id), beard=[0,5,6,8,15,19,22].includes(id)
  const worker=id>=6 && id<11 || id>=21, guard=id===11||id>=18&&id<=20
  const walk=pose===poses.walk||pose===poses.laden||pose===poses.tow
  const work=pose===poses.strike||pose===poses.stir
  const holding=pose===poses.laden, salute=pose===poses.greet, tow=pose===poses.tow
  const beat=frame*Math.PI/4, push=pose===poses.strike ? [0,-1,-1,0,2,2,1,0][frame] : work?Math.sin(beat):0
  const back=rear?-1:1, breath=pose===poses.idle?Math.round(.6*Math.sin(beat)):0
  const bounce=gesture?gesture.dip:walk?[0,0,-1,0,0,0,-1,0][frame] : Math.max(0,round(push))
  const lean=gesture?gesture.lean:round(push)+(tow?2:0)+(holding?1:0)
  const tall=[13,16,18,19,22].includes(id)?1:([12,17,20].includes(id)?-1:0)
  const hipY=-10+bounce-tall, shoulder=-17+bounce+breath-tall, top=shoulder-7
  const front=lean+1, head=lean+(gesture?gesture.nod:round(push*.5)), t=top
  const dress=female || nation===1
  const curl=nation===1||nation===0 && [0,2,3,5,10,13,16,18].includes(id)
  const hood=nation===2 && [0,4,6,9,11,13,16,18,19,20].includes(id)
  s.flip=dir%2?-1:1
  function tube(x,y,u,v,rim,tone,edge,rad=1){
    const steps=Math.max(Math.abs(x-u),Math.abs(y-v),1)
    for(let i=0;i<=steps;i++)s.ellipse(delta(x,u,i/steps),delta(y,v,i/steps),rad+1,rad+1,rim)
    for(let i=0;i<=steps;i++)s.ellipse(delta(x,u,i/steps),delta(y,v,i/steps),rad,rad,tone)
    s.line(x-1,y,u-1,v-1,edge)
  }
  function foot(near){
    const side=near?-1:1
    const index=walk?(frame+(near?0:4))%8:0
    const stride=walk?swing[index]:side,lift=walk?[0,0,0,0,0,2,3,2][index]:0
    const sit=gesture?.sit
    const x=gesture?.playing?side*5:sit?5+side*2:side*(walk?1:2)+stride, y=(near?0:-2)-lift+round(stride*.28*back)
    const kneeX=gesture?.playing?side*3+2:sit?6+side*2:side*2+round(stride*.48)+lift, kneeY=sit?hipY-1:round((hipY+y)/2)+1
    tube(side*2,hipY,kneeX,kneeY,outline,near?0x624252:0x432d3c,near?0x886273:0x56384b)
    tube(kneeX,kneeY,x,y-1,outline,near?boot:0x402834,near?leather:0x62322a)
    s.rect(x-2,y-2,6,3,outline);s.line(x-1,y-2,x+2,y-2,near?leather:boot)
    s.line(x+1,y-1,x+3,y-1,near?leather:boot)
    s.line(x-1,y-4,x+1,y-4,near?brass:leather);s.dot(x+2,y-2,near?0xe19048:0x804639)
    if(nation===0&&!guard){s.line(x-1,y-3,x+1,y-3,skin[near?2:1]);s.dot(x,y-2,skin[2])}
  }
  function arm(near){
    const side=near?-1:1, x=lean+side*5, y=shoulder+1+(near?1:0)
    let gripX=x+side+(walk?side*round(swing[frame]*.86):0), gripY=y+6-(walk?round(Math.abs(swing[frame])*.35):0)
    if(holding){ gripX=front+(near?2:8);gripY=y+4+(near?1:0)}
    if(tow){ gripX=x-(near?6:5);gripY=y+4 }
    if(pose===poses.strike){
      gripX=lean+[4,3,1,4,8,9,7,6][frame]+side*2
      gripY=y+[-2,-6,-8,-3,3,5,4,2][frame]+(near?1:0)
    }
    if(pose===poses.stir){gripX=lean+round(7+Math.sin(beat)*3)+side*2;gripY=y+3+round(Math.cos(beat)*2)+side}
    if(salute&&near){gripX=x-3;gripY=y-7+round(Math.cos(beat)*2)}
    if(gesture)[gripX,gripY]=near?gesture.near:gesture.far
    let ex=round((x+gripX)*.5)-1,ey=round((y+gripY)*.5)+1
    if(!walk&&!work&&!salute){ex=x+side;ey=y+4}
    const sleeve=guard?dyes[9]:c
    tube(x,y,ex,ey,outline,sleeve[near?2:1],sleeve[near?3:2])
    s.ellipse(x,y,2,2,sleeve[near?3:1]);s.line(x-1,y-1,x+1,y-1,sleeve[near?4:2])
    const long=nation!==0 && !worker
    const fabric=long?sleeve:skin
    tube(ex,ey,gripX,gripY,outline,fabric[near?2:1],fabric[near?3:2])
    s.ellipse(gripX,gripY,2,2,outline)
    s.ellipse(gripX,gripY,1,1,skin[near?3:2])
    s.line(gripX,gripY-1,gripX+1,gripY-1,skin[near?4:3])
    if(long) s.dot(gripX-1,gripY-2,trim[3])
    if(near) hand=[gripX,gripY]
  }
  if(!seated){foot(false);foot(true)}
  arm(false)
  const hem=hipY+(dress?4:2), waist=hipY-1
  s.poly([[lean-4,shoulder-1],[lean+4,shoulder-1],[lean+6,shoulder+2],[5,waist],[6,hem-1],[2,hem+1],[-5,hem],[-6,hem-2],[-4,waist],[lean-6,shoulder+2]],c[1],outline)
  s.poly([[lean-3,shoulder],[lean+4,shoulder+1],[4,waist],[4,hem-1],[-2,hem],[-3,waist]],c[2])
  s.line(lean,shoulder+1,1,waist-1,c[3]);s.line(lean+1,shoulder+1,2,waist-2,c[3])
  for(const dx of [-3,0,3])s.line(dx,waist+1,dx+1,hem-1,dx===3?c[1]:c[3])
  s.line(-4,hem-1,2,hem,c[4]);s.line(2,hem,5,hem-1,trim[3])
  if(nation===3||nation===0){
    s.line(lean-3,shoulder,4,waist-1,trim[1]);s.line(lean-3,shoulder+1,3,waist,trim[4])
    if(nation===3)s.line(lean+4,shoulder,1,shoulder+4,trim[4])
  }else if(nation===1){
    for(let j=0;j<2;j++)s.line(front-1+j,shoulder+1,j,waist-1,trim[j+2])
    for(const x of [-3,1,4])s.dot(x,hem-2,gold)
  }else{
    s.line(lean+3,shoulder,-4,waist,leather)
    s.line(lean+4,shoulder,-3,waist,brass)
  }
  if(worker&&!rear){
    const ap=[9,21,23].includes(id)?dyes[6]:id===22?dyes[9]:dyes[8]
    s.line(lean-1,shoulder,0,waist,ap[3]);s.line(lean+4,shoulder+2,4,waist,ap[3])
    s.poly([[lean-1,shoulder+3],[lean+4,shoulder+3],[5,hem-1],[-1,hem]],ap[2],ap[0])
    s.line(1,waist,2,hem-1,ap[3]);s.dot(2,hem-1,ap[4])
  }
  s.line(-4,waist,4,waist,outline);s.line(-4,waist-1,4,waist-1,boot)
  if(!rear)s.rect(1,waist-1,2,2,gold)
  s.ellipse(-4,waist+1,2,2,outline);s.rect(-5,waist,3,3,leather);s.line(-5,waist,-3,waist,brass)
  if(id>=12&&id<18){
    // Folded sling, short scarf or a satchel. Keep sleeves free to swing.
    const wrap=dyes[[1,8,6,5,2,11][id-12]]
    s.line(lean+3,shoulder,-4,waist,wrap[0])
    s.line(lean+4,shoulder,-3,waist,wrap[3])
    if(id%2){
      s.rect(-6,waist-3,6,6,outline);s.rect(-5,waist-2,4,4,leather)
      s.line(-5,waist-1,-2,waist-1,brass);s.dot(-3,waist,gold)
    }else{
      const k=walk?round(Math.sin(beat)):0
      s.poly([[lean-5,shoulder-2],[lean-6,shoulder+3],[-9+k,hem],[-5+k,hem-2],[lean-2,shoulder]],wrap[2],wrap[0])
      s.line(lean-4,shoulder,-8+k,hem-1,wrap[4])
      s.line(-8+k,hem-2,-6+k,hem-3,wrap[3])
    }
  }
  if(guard||hood){
    s.poly([[lean-4,shoulder],[lean-6,shoulder+3],[-7+round(Math.sin(beat)),hem-2],[-2,hem-4],[lean-1,shoulder]],c[1],c[0])
    s.line(lean-5,shoulder+2,-6,hem-3,c[3])
  }
  s.ellipse(lean,shoulder-1,6,2,outline)
  s.ellipse(lean,shoulder-1,5,1,hood?0xc89164:trim[3])
  s.line(lean-4,shoulder-2,lean+2,shoulder-1,hood?0xffdda1:trim[4])
  if(guard)s.rect(lean+3,shoulder-1,2,2,gold)
  if(pose!==poses.strike && !salute && !gesture?.raised)arm(true)
  function headBox(x,y,w,h,tone){s.rect(head+x,t+y,w,h,tone)}
  const e=(x,y,w,h,tone)=>s.ellipse(head+x,t+y,w,h,tone)
  const l=(x,y,u,v,tone)=>s.line(head+x,t+y,head+u,t+v,tone)
  const dot=(x,y,tone)=>s.dot(head+x,t+y,tone)
  // Soft cheek and chin over the collar. The eyelid has a separate rest beat.
  const blink=pose===poses.idle && frame===6
  e(0,0,6,6,outline);e(0,0,5,5,hair[1]);e(-2,1,4,4,hair[1])
  if(female){
    if(id!==12 && id!==18 && (nation===3||nation===0||id===16)){
      e(-4,-5,3,3,outline);e(-4,-5,2,2,hair[2]);l(-5,-6,-3,-7,hair[3]);l(-7,-3,-3,-4,c[4])
    }else{
      const k=walk?round(Math.sin(beat)):0
      for(let j=0;j<4;j++){e(-5+k,2+j*2,2,2,outline);e(-5+k,2+j*2,1,1,hair[2]);dot(-5+k,1+j*2,hair[3])}
      l(-6+k,8,-4+k,8,c[4])
    }
  }
  if(!rear){
    e(2,0,4,5,skin[1]);e(2,0,4,4,skin[2])
    headBox(0,-2,6,5,skin[3]);headBox(2,3,3,2,skin[3])
    l(1,-2,4,-2,skin[4]);l(0,1,1,1,skin[4])
    e(-2,1,1,2,skin[2]);l(-3,0,-2,0,skin[4]);dot(-2,1,skin[1])
    headBox(0,-1,2,1,hair[1]);dot(5,-1,hair[1])
    if(!blink){dot(1,0,outline);dot(1,1,outline);dot(2,0,0xffecc1);dot(5,0,outline);dot(0,0,skin[1])}
    else l(0,1,2,1,hair[0])
    l(4,1,6,1,skin[4]);dot(6,2,skin[2]);dot(4,2,skin[2]);l(0,2,1,2,tint(skin[2],4))
    if(beard){
      l(-1,2,0,4,hair[1]);headBox(0,4,5,2,hair[1]);l(2,6,4,6,hair[0]);l(2,5,3,5,hair[2])
      l(1,3,5,3,hair[2]);dot(4,3,hair[0]);dot(0,3,hair[2])
    }else{l(3,3,4,3,skin[0]);dot(5,3,skin[1]);dot(3,4,skin[4])}
    if(female)dot(-2,3,gold)
    l(-2,-3,-1,0,hair[2]);l(-2,-3,1,-2,hair[2])
  }else{
    l(5,0,5,2,skin[2]);dot(5,1,skin[3]);l(-4,3,1,5,hair[0])
    for(let j=-4;j<=2;j+=2)l(j,-2,j+1,2, j===2?hair[1]:hair[2])
    if(female)l(-5,0,-3,0,c[4])
  }
  for(const [x,y] of [[-4,-2],[-3,-4],[0,-5],[2,-4],[4,-4]]){
    e(x,y,curl?2:1,2,hair[1]);l(x-1,y-1,x,y-1,hair[3]);dot(x+1,y,hair[2])
  }
  if(guard){
    if(id===18||id===19){
      const k=walk?round(Math.sin(beat)):0
      for(const [x,y] of [[-5,-8],[-3,-9],[-1,-10],[1,-10],[3,-9]]){
        e(x+k,y,2,2,c[0]);e(x+k,y,1,1,c[3]);dot(x+k,y-1,c[4])
      }
      l(-4,-7,-7+k,-6,c[1]);l(-6+k,-6,-8+k,-5,c[3])
    }else if(nation===3||nation===0){
      e(-1,-8,3,2,outline);e(-2,-8,3,1,c[3]);l(-4,-8,-7,-5,c[2]);l(-7,-6,-7,-4,c[1]);dot(-2,-9,gold)
    }
    e(0,-4,6,4,outline);e(0,-4,5,3,0x787581);l(-3,-6,1,-7,0xdedbc3)
    l(-5,-3,5,-3,0x3a394b);l(-5,-4,4,-4,brass);l(-5,-5,-2,-5,gold)
    if(!rear){l(-1,-2,-1,2,0x615764);l(-2,-2,-2,2,brass);dot(-1,2,gold)}
    if(id===20||id===19){
      l(-5,-4,5,-4,gold);l(0,-7,0,-3,brass)
      l(0,-6,0,-5,0xffefb8)
    }
  }else if(id===21){
    for(const [x,y] of [[-5,-6],[-2,-8],[2,-8],[5,-6]]){
      e(x,y,3,3,outline);e(x,y,2,2,0xffefb7);l(x-1,y-1,x,y-2,0xfff9d6)
    }
    headBox(-5,-6,11,4,0xe4c99d);l(-5,-4,5,-4,0xfff4c9)
    l(-5,-3,5,-3,trim[1]);dot(3,-3,gold)
  }else if(id===22){
    e(-1,-5,6,3,outline);e(-1,-5,5,2,0x596071);l(-4,-6,0,-7,0xa9a4a0)
    headBox(-6,-4,12,2,0x38344b);l(-4,-4,4,-4,0x877b74)
    e(2,-4,2,2,outline);e(2,-4,1,1,brass);dot(2,-5,0xffef9c)
  }else if(id===23){
    for(const x of [-7,6]){l(x,-2,x,6,outline);l(x+1,-2,x+1,6,0xe4cc9a)}
    for(let i=0;i<5;i++)l(-5+i*2,-2,-5+i*2,5,0x9a8463)
    l(-7,6,6,6,0xffe6af);l(-6,7,5,7,0xb18a66)
    e(0,-5,10,3,outline);e(0,-5,9,2,brass);e(0,-7,5,3,brass)
    l(-4,-8,0,-9,gold);l(-7,-5,8,-5,0xffeb9f);l(-4,-6,4,-6,leather)
  }else if(id===6){
    // Cool head wrap keeps the digger distinct from red clay or brown bark.
    e(-1,-5,6,4,outline);e(-1,-5,5,3,c[2])
    l(-5,-5,-1,-8,c[4]);l(-2,-7,4,-5,c[3])
    headBox(-6,-5,13,3,outline);l(-5,-5,5,-5,0x4ab6bc);l(-6,-4,5,-4,0xbce7d1)
    l(-7,-3,-9,2,outline);l(-6,-4,-8,2,0x63adab);dot(-7,-4,gold)
  }else if(id===8||id===4){
    // Bright folded kerchief for the press, saw and dairy.
    const wrap=id===8?dyes[2]:dyes[6]
    e(-2,-6,5,3,outline);e(-2,-6,4,2,wrap[2])
    l(-5,-6,1,-7,wrap[4]);l(-5,-5,4,-6,wrap[3])
    headBox(-6,-5,13,3,outline);l(-6,-5,5,-5,wrap[4]);l(-6,-4,6,-4,wrap[3])
    l(-6,-3,-9,-5,outline);l(-7,-4,-10,-1,wrap[3]);dot(-8,-3,0xffefb7)
  }else if(id===12){
    e(-4,-4,4,4,outline);e(-4,-4,3,3,c[2]);l(-6,-6,-3,-7,c[4])
    l(-6,-5,3,-7,c[3]);l(-6,-4,4,-6,c[1]);l(-6,-3,4,-5,c[4])
    dot(-2,-3,gold);dot(-4,8,gold)
  }else if(id===13||id===7||id===2 && nation===3){
    e(0,-3,8,2,outline);e(0,-4,7,1,brass)
    e(-1,-5,5,2,leather);e(-1,-6,4,2,brass);l(-4,-7,0,-8,gold)
    if(nation===3){l(-6,-4,0,-9,brass);l(0,-9,6,-4,brass);l(-5,-5,0,-9,gold)}
    else {l(-5,-5,4,-5,c[2]);l(-3,-5,1,-5,c[4])}
    l(-7,-3,7,-3,gold);l(-7,-4,-2,-4,0xffeba0)
  }else if(id===14){
    // Flower at the temple.
    l(-6,-2,4,-5,c[2]);l(-6,-3,4,-6,c[4])
    for(const [x,y] of [[-5,-4],[-3,-4],[-4,-3],[-4,-5]]){
      e(x,y,1,1,0xc5333d);dot(x,y,0xff8870)
    }
    dot(-4,-4,0xffee8f)
  }else if(id===15||id===17){
    e(0,-5,6,3,outline);e(0,-5,5,2,c[2])
    if(id===15){
      l(-4,-6,-7,-4,c[1]);e(-6,-4,2,2,c[2]);dot(-7,-4,c[3])
      l(-6,-4,5,-4,trim[3]);l(-6,-3,5,-3,trim[1]);dot(4,-4,gold)
    }else{
      l(-3,-7,2,-7,c[4]);l(-5,-6,3,-6,c[3]);l(-5,-3,6,-3,c[0])
      l(3,-4,8,-4,outline);l(1,-5,7,-5,trim[3]);dot(-4,-5,trim[4])
    }
  }else if(id===16){
    for(const x of [-4,-2,0,2]){e(x,-5,2,2,hair[1]);l(x-1,-6,x,-6,hair[3]);dot(x+1,-5,hair[2])}
    e(-4,-7,3,2,outline);e(-4,-7,2,1,hair[3]);l(-6,-6,-3,-7,trim[3])
    l(-7,-4,-1,-7,brass);dot(-7,-4,gold)
  }else if(nation===1&&id!==1&&id!==6&&id!==9){
    e(0,-4,6,4,outline);e(0,-4,5,3,c[2]);e(-2,-6,4,2,c[3])
    l(-4,-7,0,-7,c[4]);l(-4,-3,4,-6,c[1]);l(-4,-2,5,-5,c[4]);l(-6,-4,0,-3,trim[3])
    if(id===3){e(-4,-7,3,2,trim[3]);l(-6,-7,-3,-8,trim[4])}
  }else if(hood||id===10||id===2&&nation!==0){
    e(-1,-5,6,3,outline);e(-1,-5,5,2,c[2]);l(-5,-6,-1,-7,c[3])
    headBox(-6,-4,13,2,c[0]);l(-5,-4,5,-4,trim[3]);l(-4,-5,-1,-5,c[4])
    if(hood)e(-6,-7,1,1,trim[4])
  }else if(nation===3&&!female){
    e(-2,-7,2,2,outline);l(-3,-7,-2,-8,hair[2]);l(-4,-6,0,-6,trim[3])
    l(-6,-3,5,-4,c[3]);l(-5,-2,2,-3,c[1]);dot(3,-4,trim[4])
  }else if(id!==5&&id!==8){
    l(-5,-2,5,-4,c[1]);l(-5,-3,4,-5,c[3]);l(-4,-3,-1,-4,c[4]);dot(3,-4,gold)
    if(!female){l(-5,-3,-7,-1,c[3]);l(-6,-2,-7,1,c[1])}
  }
  if(pose===poses.strike || salute || gesture?.raised)arm(true)
  if(guard&&!gesture?.playing){
    if(nation===0||nation===3){
      headBox(-9,6,10,13,outline);headBox(-8,7,8,11,brass);headBox(-7,8,6,9,c[1])
      l(-7,7,-3,7,gold);l(-8,8,-8,12,gold)
    }else{
      e(-4,12,6,6,outline);e(-4,12,5,5,brass);e(-4,12,4,4,c[1]);l(-8,10,-6,8,gold)
    }
    if(nation===0){l(-4,9,-4,15,c[3]);l(-6,12,-2,12,c[3])}
    if(nation===1){l(-7,12,-4,9,trim[4]);l(-4,9,-1,12,trim[3]);l(-6,13,-4,15,trim[4]);l(-4,15,-2,13,trim[3])}
    if(nation===2){l(-7,10,-2,15,c[4]);l(-7,14,-2,9,c[3])}
    if(nation===3){l(-6,10,-2,10,trim[4]);l(-6,13,-2,13,trim[3]);l(-4,9,-4,15,trim[4])}
    e(-4,12,1,1,gold);dot(-4,11,0xffeba9)
  }
  return hand
}
