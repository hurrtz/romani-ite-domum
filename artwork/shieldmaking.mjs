import {sheet,cues} from './yard.mjs'
import {trestle} from './timber-frame.mjs'
import {keyed,person,bar,shape,hammer,mallet,hatchet,drawknife,ribbon,falling,chips,litter,shadow,noise,shade,blend,tint,swing,tap,
  timber,fresh,ironware,hide,steelware,edge,fine,ease,mix,clamp,round,sin,cos,PI,abs,floor,min,max} from './handwork.mjs'

// A round shield of boards (owner, 2026-12-23). It lies flat on a low trestle,
// so that every tool works downwards on it: two loads of boards are pegged
// edge to edge, shaved, hewn round a quarter at a time, bound with a strip of
// rawhide that is nailed on, and get the iron boss. Then it is stood up in the
// rack. Strokes that can be played again change nothing for good.
const COUNT=288
const LAY=[17,35],PEG=[44,52],SHAVE=64,HEW=[94,104,116,128,138,150],WRAP=166,NAIL=[186,194,206],BOSS=[224,232,240],LIFT=244,GO=250,SET=270
const TABLE=[5,2],TOP=-11.6,PILE=[-36,3],CHEST=[4,11],RACK=[40,0]
const HOME=[-9,4],R=9,FLAT=.42
const middle=[TABLE[0],TOP-.4]

// ---- the shield ----
// Seen as an ellipse: `tilt` is its height for a width of one, .42 while it
// lies and nearly one when it stands. `turn` is how far it was turned.
export function shield(s,[cx,cy],{tilt=FLAT,turn=0,boards=5,clean=1,trim=[1,1,1,1],rim=1,nails=1,boss=1,loose=0}={}){
  const x0=2*cx,y0=2*cy,r=2*R,ry=r*tilt,thick=tilt>.8?1:2,c=cos(turn),d=sin(turn)
  const face=(x,y)=>{
    const u=(x-x0)/r,v=(y-y0)/ry
    const p=u*c+v*d,q=v*c-u*d,far=Math.hypot(u,v)
    if(q>-1+.4*boards||abs(q)>1)return null
    const board=min(4,floor((q+1)*2.5)),end=.97+.09*noise(board,6)
    if(abs(p)>end)return null
    // Each corner is hewn away in its turn.
    const corner=(p>0?0:1)+(q>0?0:2)
    if(far>mix(1.45,1,trim[[0,1,3,2][corner]]))return null
    if(rim>0&&far>.84){
      const a=((Math.atan2(q,p)/(2*PI))%1+1)%1
      if(a<rim)return shade(hide.slice(1),.45+.4*(-u-v)*.7+(far>.94?-.12:.1))
    }
    const seam=((q+1)*2.5)%1
    if((seam<.13||seam>.985)&&q>-.98)return 0x53301e
    // Long quiet fibres along the board, the next board a little darker.
    const grain=noise(floor(p*2.6+board*3.7),floor(seam*3)+board*3)
    const wood=tint(blend(0xd29a55,0xe8bd78,noise(board,9)),(grain<.25?-16:grain>.8?12:0)+(seam<.33?9:0)-round((u+v)*7))
    return clean>=1-(p+1)/2*1?wood:blend(wood,0x8a6a4c,.55)
  }
  shape(s,[x0-r*1.1,y0-ry*1.45,x0+r*1.1,y0+ry*1.45+thick],(x,y)=>{
    const top=face(x,y)
    if(top!==null)return top
    for(let i=1;i<=thick;i++){const over=face(x,y-i);if(over!==null)return tint(over,-62)}
    return null
  })
  // A place on the shield in the picture, `lift` fine pixels above it.
  const at=(rad,a,lift=0)=>{const u=rad*cos(a),v=rad*sin(a);return [x0+(u*c-v*d)*r,y0+(u*d+v*c)*ry-lift]}
  s.fine(()=>{
    if(nails>0)for(let i=0;i<12*nails;i++){
      const [x,y]=at(.9,(i+.5)*PI/6)
      s.dot(x,y,steelware[4]);s.dot(x+1,y,ironware[2]);s.dot(x,y+1,ironware[1])
    }
  })
  if(boss>0){
    const up=mix(3.4,0,clamp((tilt-FLAT)/(1-FLAT))),h=mix(3.6,5.4,clamp((tilt-FLAT)/(1-FLAT)))
    shape(s,[x0-8,y0-8-up,x0+8,y0+8],(x,y)=>{
      const a=(x-x0)/5.2,b=(y-(y0-up*.7))/h,dome=a*a+b*b
      if(dome<=1&&(y<=y0+1||tilt>.8))return shade(ironware.slice(1),.62-.42*a-.45*b)
      const f=((x-x0)/7.2)**2+((y-y0)/(7.2*max(.45,tilt)))**2
      return f<=1?(f>.6&&(x+y)%5===0?steelware[4]:ironware[2]):null
    })
  }
  return at
}

// ---- furniture ----
function pile(s,left){
  const [x,y]=PILE
  shadow(s,x,y-1,12,3)
  for(let i=0;i<left;i++){
    const row=floor(i/2),side=i%2
    bar(s,[x-10+side*1.5+row%2,y-2.2*row-1-(1-side)*1.6],-.03,20,1,timber,{paint:(u)=>u>19.2?fresh[3]:null})
  }
}
// Tools and the boss lie in a low chest before the trestle.
function chest(s,boss){
  const [x,y]=CHEST
  shadow(s,x,y,8.5,1.8)
  for(const [dx,a] of [[-4,-.5],[-1,-1.9],[4,-1.1]])bar(s,[x+dx,y-3],a,4.5,.5,timber)
  if(boss)shape(s,[2*x+4,2*y-14,2*x+16,2*y-5],(a,b)=>((a-2*x-9)/5)**2+((b-2*y+7)/5)**2>1?null:shade(ironware.slice(1),.55-(a-2*x-9)*.07-(b-2*y+7)*.09))
  shape(s,[2*x-15,2*y-9,2*x+15,2*y+1],(a,b)=>{
    const l=a-2*x+15,h=b-2*y+9
    return h===0?timber[4]:(l<2||l>28)&&h<9?timber[2]:h===5?timber[1]:shade(timber.slice(1),.45+.25*(noise(floor(l/7),h>5?1:0)-.5)-(h>7?.2:0))
  },timber[0])
}
function rack(s,placed){
  const [x,y]=RACK
  shadow(s,x,y+1,11,2.5)
  for(const d of [-9,9])bar(s,[x+d,y+1],-PI/2,16,.9,timber)
  bar(s,[x-10,y-11.5],0,20,.9,timber)
  if(placed)shield(s,[x,y-11],{tilt:.97,turn:PI/2})
  // The lower rail has a lip that keeps the shield from rolling off.
  bar(s,[x-10,y-1.6],0,20,1.1,timber)
}
function peg(s,x,deep){bar(s,[x,TOP+.8],-PI/2,3.4-1.6*deep,.8,timber)}

// ---- what happens when ----
const last=(f,list)=>list.filter(t=>t<=f).at(-1)
const since=(f,list)=>{const t=last(f,list);return t===undefined?-99:f-t}
const TURNS=[[106,112],[118,124],[140,146],[152,158],[WRAP,WRAP+16],[196,202],[208,214]]
const quarter=[.5,.5,.5,.5,1,.5,.5]
const spun=f=>TURNS.reduce((sum,[a,b],i)=>sum+PI*quarter[i]*ease(a,b,f),0)
function make(f){
  const hewn=HEW.filter(t=>t<=f).length
  // Blows two and five only loosen the corner that the next one takes off.
  const corners=[0,0,1,2,2,3,4][hewn]
  return {turn:spun(f)+.0,boards:f<LAY[0]?0:f<LAY[1]?2:5,clean:ease(SHAVE+12,SHAVE+22,f),
    trim:[0,1,2,3].map(i=>i<corners?1:0),rim:ease(WRAP,WRAP+16,f),nails:NAIL.filter(t=>t<=f).length/3*1,boss:f>=BOSS[0]-6?1:0}
}

function scene(s,n,f,people){
  const put=f>=SET
  rack(s,put)
  pile(s,f<8?6:f<27?4:1)
  litter(s,[-3,8],[16,4],30,f&&f<SHAVE+22?max(1-.65*ease(1,LAY[1],f),f>SHAVE+10?.6:0):1,{seed:2})
  litter(s,[14,8],[11,4],26,f&&f<HEW[5]?max(1-.75*ease(1,LAY[1],f),f>=HEW[1]?.6:0):1,{seed:5,chips:true})
  s.fine(()=>trestle(s,2*TABLE[0],2*TOP+3,20,21))
  const work=make(f)
  const lying=f>0&&f<LIFT
  if(f&&f<GO&&f>=LAY[0]&&!(people&&!lying))shield(s,middle,work)
  if(f>=LAY[1]&&f<HEW[0]-8)peg(s,TABLE[0]+10.4,f>=PEG[1]?1:f>=PEG[0]?.5:0)
  if(!f||!people){chest(s,f<BOSS[0]-9);return}
  maker(s,n,f,work)
}

// Somebody who bends down to the chest and comes up with something else.
const bend=(f,a)=>ease(a,a+3,f)-ease(a+4,a+7,f)
const HAND=[-3,-14.5],OTHER=[-1.5,-15]

function maker(s,n,f,work){
  const box=()=>chest(s,f<BOSS[0]-9)
  if(f<PEG[0]-8){box();carrying(s,n,f);return}
  const front=[TABLE[0]+R*cos(.75),middle[1]+R*FLAT*sin(.75)]
  const rimAt=a=>[middle[0]+R*cos(a),middle[1]+R*FLAT*sin(a)]
  // The far hand goes along the back of the rim while the near one draws the front.
  const pushing=u=>{const q=rimAt(-2+1.2*u);return [q[0],q[1]-.5]}
  const p={at:HOME,boots:[[-5,1,0],[4.5,-1,0]],lean:4,dip:1.5,nod:1}
  let tool=()=>{},after=()=>{}
  const strike=(list,table,period,target,reach,draw,far)=>{
    // Winds up for the first blow, then follows the beat from contact to contact.
    const first=list[0],k=f<first?f-first+10*period:since(f,list)
    if(f>=first&&k>=period+2&&f>last(f,list)+period-1&&f<list.at(-1))return
    const v=table(f<first?k:k)
    p.near=[target[0]-reach+v[0],target[1]-1.6+v[1]];p.far=far
    p.lean=3+v[3]*.7;p.dip=1+v[4]*.6;p.nod=v[5]
    tool=near=>draw(s,near,v[2])
  }
  const fetch=(a,from,to)=>{
    // Down into the chest with one tool and up with the next.
    const b=bend(f,a)
    p.near=keyed(f,[[a,HAND],[a+3,[2,5]],[a+4,[2,5]],[a+7,HAND]]);p.far=keyed(f,[[a,OTHER],[a+3,[4,-12.5]],[a+4,[4,-12.5]],[a+7,OTHER]])
    p.lean=3+6*b;p.dip=1+4*b
    tool=near=>(f<a+3?from:f>a+4?to:null)?.(near)
  }
  if(f<PEG[1]+4){
    strike(PEG,k=>tap(k,1.6),8,[TABLE[0]+10.4,f>=PEG[1]?TOP-1:TOP-2],7.5,(s,h,a)=>mallet(s,h,a),[0,-13])
    p.at=[HOME[0]+3,HOME[1]];p.lean+=2
  }else if(f<SHAVE-3)fetch(PEG[1]+4,h=>mallet(s,h,-.9),h=>drawknife(s,h,[h[0]+2,h[1]-3]))
  else if(f<HEW[0]-17){
    // Long pulls towards the body: reach out, bite, and lean back into it.
    const k=((f-SHAVE)%12+12)%12
    const x=keyed(k,[[0,[11,-12.2,7,3]],[1,[11,-12.2,7,3.2]],[7,[-1,-12.2,1,1.5],'even'],[8,[-2,-13.5,1,1]],[12,[11,-12.2,7,3]]])
    p.near=[x[0]-2,x[1]+2];p.far=[x[0]+2,x[1]-3.4];p.lean=x[2];p.dip=x[3]
    if(k>7&&k<12){p.near[1]-=1.5;p.far[1]-=1.5}
    tool=near=>drawknife(s,near,p.far.map(round))
    after=()=>{
      if(k>=1&&k<8)ribbon(s,[x[0]-1,x[1]-.4],(k-1)/6)
      // It breaks off at the end of the pull, some narrow ones before.
      if(k>=8)falling(s,k-7,[-3.4,TOP-1.4],8,{seed:9,drift:-6,big:true,life:5})
      for(const [i,from,d] of [[0,2,5],[1,4,2],[2,6,-1]])if(k>=from)falling(s,k-from+1,[d-3,TOP+.6],8,{seed:i+3,drift:-5,big:i===1,life:12-from})
    }
  }else if(f<HEW[0]-10)fetch(HEW[0]-17,h=>drawknife(s,h,[h[0]+2,h[1]-3]),h=>hatchet(s,h,-.8))
  else if(f<HEW[5]+10){
    const turning=TURNS.find(([a,b])=>f>=a-1&&f<=b)
    if(turning){
      // Both hands push the rim a quarter round. The axe stays in the fist.
      const u=ease(turning[0],turning[1],f),a=.45+PI/2*u
      p.near=rimAt(a);p.near[1]+=.4;p.far=pushing(u);p.lean=5-2*u;p.dip=2
      tool=near=>hatchet(s,near,-.95)
    }else{
      const next=HEW.find(t=>t>f),k=since(f,HEW)
      const beat=k>=0&&k<2?k:next!==undefined?10-(next-f):k
      const v=swing(beat,.62)
      p.near=[front[0]-8+v[0],front[1]-1.4+v[1]];p.far=[-2.5,-13];p.lean=3.5+v[3]*.7;p.dip=1+v[4]*.6
      if(next===undefined&&k>3)p.near=[mix(front[0]-9,HAND[0],ease(3,8,k)),mix(-15,HAND[1],ease(3,8,k))]
      tool=near=>hatchet(s,near,next===undefined&&k>2?-.7:v[2])
      if(k>=0&&k<10)after=()=>chips(s,k,[front[0]+1,front[1]],8,{seed:last(f,HEW),count:7})
    }
  }else if(f<WRAP+18){
    // The strip runs through his hands as the shield goes round.
    const u=clamp((f-WRAP)/16),g=(f-WRAP)%8
    if(f<WRAP)fetch(WRAP-7,h=>hatchet(s,h,-.8),h=>strip(s,h,1))
    else{
      const a=.35+PI/2*(g<5?g/5:1-(g-5)/3)
      p.near=rimAt(a);p.far=pushing(g<5?g/5:1-(g-5)/3);p.lean=4.5+sin(g*PI/4);p.dip=2
      tool=()=>strip(s,rimAt(.5),1-u)
    }
  }else if(f<BOSS[0]-13){
    const turning=TURNS.slice(5).find(([a,b])=>f>=a-1&&f<=b)
    if(f<NAIL[0]-8)fetch(NAIL[0]-9,null,h=>hammer(s,h,-.8,{reach:6}))
    else if(turning){
      const u=ease(turning[0],turning[1],f),a=.45+PI/2*u
      p.near=rimAt(a);p.far=pushing(u);p.lean=5-2*u;p.dip=2
      tool=near=>hammer(s,near,-.95,{reach:6})
    }else{
      const next=NAIL.find(t=>t>f),k=since(f,NAIL),beat=k>=0&&k<2?k:next!==undefined?8-(next-f):k,v=tap(beat,1.2)
      p.near=[front[0]-6.5+v[0],front[1]-1.8+v[1]];p.far=[front[0]-3.5,front[1]+.6];p.lean=5+v[3]*.5;p.dip=2+v[4]*.5;p.nod=2
      tool=near=>hammer(s,near,v[2],{reach:6,head:[1.8,1.3]})
    }
  }else if(f<BOSS[0]-6)fetch(BOSS[0]-13,h=>hammer(s,h,-.8,{reach:6}),h=>hammer(s,h,-.8))
  else if(f<LIFT-1){
    const next=BOSS.find(t=>t>f),k=since(f,BOSS),beat=k>=0&&k<2?k:next!==undefined?8-(next-f):min(3,k),v=tap(beat,1.7)
    p.near=[middle[0]-8+v[0],middle[1]-4.6+v[1]];p.far=[-1.5,-13.4];p.lean=3+v[3]*.6;p.dip=1+v[4]*.6
    tool=near=>hammer(s,near,v[2])
  }else{finish(s,n,f,p,work,box);return}
  person(s,n,8,f,p,near=>tool(near))
  after()
  box()
}
// Rawhide that still hangs from the hand.
function strip(s,[x,y],length){
  if(length<=.02)return
  s.fine(()=>{
    for(let i=0;i<20*length;i++){
      const px=round(2*x+2.5*sin(i*.35)*min(1,i/6)),py=round(2*y+i)
      s.dot(px-1,py,edge);s.dot(px,py,hide[3]);s.dot(px+1,py,hide[2]);s.dot(px+2,py,edge)
    }
  })
}

// Two loads from the pile, carried before the body and laid edge to edge.
function carrying(s,n,f){
  const from=[-21,5]
  const way=f<LAY[0]?[[1,0],[5,0],[9,0],[13,1],[LAY[0],1]]:[[LAY[0],1],[LAY[0]+2,1],[LAY[0]+6,0],[LAY[0]+9,0],[LAY[1]-4,1],[LAY[1],1]]
  const u=keyed(f,way.map(([t,v])=>[t,[v],'even']))[0],goal=LAY.find(t=>t>f)??PEG[0]
  const moving=keyed(f+.5,way.map(([t,v])=>[t,[v],'even']))[0]!==keyed(f-.5,way.map(([t,v])=>[t,[v],'even']))[0]
  const at=[mix(from[0],HOME[0],u),mix(from[1],HOME[1],u)]
  const grab=goal===LAY[0]?6:LAY[0]+8,left=f<grab+1||f>LAY[0]+1&&f<grab+1||f>=LAY[1]&&false
  const down=(a,b,c,d)=>ease(a,b,f)-ease(c,d,f)
  const stoop=goal===LAY[0]?down(1,grab-1,grab+1,grab+4):down(LAY[0]+4,grab-1,grab+1,grab+4)
  const laying=down(goal-4,goal-1,goal,goal+3)
  const p={at,left,lean:1+6*stoop+4*laying,dip:5*stoop+1.5*laying,nod:1}
  if(moving)p.walk=f
  const side=left?-1:1
  if(f>LAY[1]+1){
    // Pushed together, then the hand goes for the mallet on the trestle.
    const v=ease(LAY[1]+1,PEG[0]-8,f)
    p.near=[mix(5,TABLE[0]+2,v)-4*v,mix(-13,-18,v)];p.far=[mix(8,0,v),-14];p.boots=[[-5,1,0],[4.5,-1,0]];p.at=[HOME[0]+3*v,HOME[1]]
    person(s,n,8,f,p,near=>{if(v>.55)mallet(s,near,-.9)});return
  }
  const hold=f>=grab&&f<goal&&!(f>=LAY[0]&&f<grab)
  if(stoop>.05&&f<=grab+4){
    const w=stoop
    p.near=[at[0]+side*mix(5,9,w),at[1]+mix(-15,-7,w)];p.far=[at[0]+side*mix(7,11,w),at[1]+mix(-16,-8,w)]
  }else{
    p.near=[at[0]+side*mix(6,11,laying),mix(at[1]-15,TOP-1,laying)];p.far=[at[0]+side*mix(9,14,laying),mix(at[1]-16,TOP-2.6,laying)]
  }
  const load=()=>{
    if(!hold)return
    const x=(p.near[0]+p.far[0])/2,y=(p.near[1]+p.far[1])/2+.6
    for(let i=0;i<(goal===LAY[0]?2:3);i++)bar(s,[mix(x-9.5,middle[0]-9,laying),y-1+i*1.3],mix(.05,0,laying),19,.75,timber,{paint:u=>u>18.3?fresh[3]:null})
  }
  person(s,n,8,f,p,load)
}

// He tips it up by the rim, takes it by both sides and walks round the front.
function finish(s,n,f,p,work,box){
  const up=ease(LIFT,LIFT+5,f),u=clamp((f-GO)/(SET-5-GO)),down=ease(SET-5,SET,f)
  const path=[[HOME[0],HOME[1]],[8,15],[RACK[0]-14,5]]
  const [a,b,w]=u<.55?[path[0],path[1],u/.55]:[path[1],path[2],(u-.55)/.45]
  p.at=[mix(a[0],b[0],w),mix(a[1],b[1],w)]
  if(u>0&&u<1){p.walk=f-GO;p.boots=undefined}
  const held=[p.at[0]+10,p.at[1]-14]
  const place=f<GO?[mix(middle[0],held[0],up),mix(middle[1],held[1],up)]:[mix(held[0],RACK[0],down),mix(held[1],RACK[1]-11,down)-2.5*sin(PI*down)]
  const tilt=mix(FLAT,.97,up),turn=mix(spun(LIFT),spun(LIFT)+PI/2-(spun(LIFT)%(PI/2)),up)
  p.near=[place[0]-R*.72,place[1]+R*tilt*.62];p.far=[place[0]-R*.45,place[1]-R*tilt*.8]
  p.lean=mix(4,1.5,up)+3*down;p.dip=mix(1.5,0,up)+down
  if(f>=SET){p.near=[place[0]-R*.8,place[1]+mix(4,2,ease(SET,SET+4,f))];p.lean=3-1.5*ease(SET,SET+4,f)}
  if(u===0)box()
  if(f<SET)shield(s,place,{...work,tilt,turn})
  if(u>0)box()
  person(s,n,8,f,p)
}

sheet('bucklers',COUNT,(s,n,f)=>scene(s,n,f,true),(s,f)=>scene(s,0,f,false))
const heard=p=>(p-1)/(COUNT-2)
cues('bucklers',COUNT,[...LAY.map(p=>['planks',heard(p)]),...PEG.map(p=>['mallet',heard(p)]),['scrape',heard(SHAVE+1)],['scrape',heard(SHAVE+13)],
  ...HEW.map(p=>['chop',heard(p)]),['stitch',heard(WRAP+3)],...NAIL.map(p=>['hammer',heard(p)]),...BOSS.map(p=>['anvil',heard(p)]),['planks',heard(SET)]])
