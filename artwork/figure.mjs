import {palette} from './pixels.mjs'
import {features} from './features.mjs'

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
const swing=[5,3,0,-3,-5,-4,0,4]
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
  const lowered=gesture?.sit?4:0
  const hipY=-14+bounce-tall+lowered, shoulder=-23+bounce+breath-tall+lowered, top=shoulder-6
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
    const stride=walk?swing[index]:side,lift=walk?[0,0,0,0,0,2,4,2][index]:0
    const sit=gesture?.sit
    const x=gesture?.playing?side*6:sit?5+side*2:side*(walk?1:2)+stride
    const y=(near?0:-2)-lift+(walk?round(stride*.23*back):0)
    const kneeX=gesture?.playing?side*4+2:sit?6+side*2:side*2+round(stride*.54)+lift+round(bounce*.6)
    const kneeY=sit?hipY-1:round((hipY+y)/2)+(lift>2?-1:0)
    tube(side*2,hipY,kneeX,kneeY,outline,near?0x684758:0x432d3c,near?0x886273:0x56384b)
    const bare=nation===0&&!guard
    tube(kneeX,kneeY+1,x,y-2,outline,bare?skin[near?2:1]:near?boot:0x402834,bare?skin[near?3:2]:near?leather:0x62322a)
    const toe=walk?[-1,0,0,0,1,1,1,0][index]:0
    s.rect(x-2,y-2,4,3,outline);s.line(x-1,y-2,x+1,y-2,near?leather:boot)
    s.line(x+1,y-1,x+3,y-1+toe,outline);s.line(x+1,y,x+3,y+toe,outline)
    s.line(x-1,y-1,x+2,y-1+toe,near?leather:boot);s.dot(x-1,y,outline)
    s.line(x-1,y-3,x+1,y-3,near?boot:0x412b37);s.dot(x+2,y-1+toe,near?0xe19048:0x804639)
    s.line(kneeX-1,kneeY+1,kneeX+1,kneeY+1,near?brass:leather)
  }
  function arm(near){
    const side=near?-1:1, x=lean+side*4, y=shoulder+1+(near?1:0)
    let gripX=x+2+(walk?side*swing[frame]:0), gripY=y+10-(walk?round(Math.abs(swing[frame])*.4):0)
    if(holding){gripX=front+(near?2:8);gripY=-14+bounce+(near?1:0)}
    if(tow){gripX=x-(near?5:6);gripY=-11+bounce}
    if(pose===poses.strike){
      gripX=lean+[4,3,1,4,8,9,7,6][frame]+side*2
      gripY=[-17,-22,-24,-18,-11,-9,-11,-13][frame]+(near?1:0)
    }
    if(pose===poses.stir){gripX=lean+round(7+Math.sin(beat)*3)+side*2;gripY=-13+round(Math.cos(beat)*2)+side}
    if(salute&&near){gripX=x-5;gripY=y-7+round(Math.cos(beat)*2)}
    if(gesture)[gripX,gripY]=near?gesture.near:gesture.far
    let ex=round((x+gripX)*.5)-2,ey=round((y+gripY)*.5)+2
    if(!gesture&&!work&&!salute&&!holding&&!tow){
      ex=x+(walk?side*round(swing[frame]*.58):0)-1
      ey=y+5-(walk?round(Math.abs(swing[frame])*.18):0)
    }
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
  const hem=hipY+(dress?5:2), waist=hipY-2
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
  function headBox(x,y,w,h,tone){s.rect(head+x,t+4+y,w,h,tone)}
  const e=(x,y,w,h,tone)=>s.ellipse(head+x,t+4+y,w,h,tone)
  const l=(x,y,u,v,tone)=>s.line(head+x,t+4+y,head+u,t+4+v,tone)
  const dot=(x,y,tone)=>s.dot(head+x,t+4+y,tone)
  features(s,head,t,id,nation,skin,hair,c,trim,{
    rear,female,beard,guard,curl,hood,blink:pose===poses.idle&&frame===6,sway:walk?round(Math.sin(beat)):0
  })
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
