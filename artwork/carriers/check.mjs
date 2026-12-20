import {readFileSync} from 'node:fs'
import assert from 'node:assert/strict'
import {inflateSync} from 'node:zlib'
import {Sheet} from '../pixels.mjs'
import {key,request} from '../folk.mjs'
import {drop,stride,strides} from './stride.mjs'
import {Ink,add,sub,mul,flatPalette} from './ink.mjs'
import {designs} from './costume.mjs'
import {poses} from '../identity.mjs'
import {poseFor,drawing,dressPorters,residentPose,roadRim} from './road.mjs'

const source=JSON.parse(readFileSync(new URL('../porters/sources.json',import.meta.url)))
const {pivot,clips,directions,holds}=source
const carriers=[0,1,2],cols=clips.reduce((n,[,count])=>n+count,0)
const sheet=()=>new Sheet(...source.cell,cols,directions.length,pivot)
const slot=(s,x,y)=>1+(s.y+y)*s.stride+(s.x+x)*4
const dim=(s,k)=>s.data[k+3]===0

// At map scale successive samples can be two source pixels apart.
// Any path from surface colour to transparency must cross opaque ink,
// including the raised boot at the bottom of the cell.
function checkOutline(s,label){
  const steps=[-8,-4,4,8,-2*s.stride,-s.stride,s.stride,2*s.stride]
  let black=0
  for(let y=0;y<s.h;y++)for(let x=0;x<s.w;x++){
    const i=slot(s,x,y)
    if(dim(s,i))continue
    if(s.data[i+3]!==255)assert.fail(label+' translucent rim at '+[x,y])
    if(!(s.data.readUInt32BE(i)>>>8)){black++;continue}
    if(steps.some(d=>dim(s,i+d)))assert.fail(label+' missing black outline at '+[x,y])
  }
  assert(black>0,label+' missing ink')
}
assert.deepEqual(flatPalette('112233 221100 000000 4080c0 80c800 ffffff'),
  [0x112233,0x221100,0x081018,0x4080c0,0x78bf18,0xffffff])

// A section through a pose, using the same two IDs for a sleeve and
// forearm as the costume. Both surfaces use the same dye on purpose.
function overlap(back,front,layer){
  const r=new Ink(),s=new Sheet(24,24,1,1,[12,12])
  for(let y=-4;y<=4;y++)for(let x=-5;x<=5;x++){
    r.group=x<0?back:front
    r.dab(x,y,x<0?0:5,0xa06040)
  }
  r.stamp(s,layer)
  return [-3,-2,-1,0].map(x=>s.data.readUInt32BE(slot(s,12+x,12)))
}
const dye=0xa06040ff,black=0x000000ff,shade=0x503020ff
for(const [sleeve,wrist] of [[8,10],[9,11]]){
  assert.deepEqual(overlap(2,wrist),[dye,shade,black,dye],'hand against tunic')
  assert.deepEqual(overlap(2,wrist,[wrist]),[0,0,black,dye],'hand edge over cargo')
  assert.deepEqual(overlap(sleeve,wrist),[dye,dye,dye,dye],'unbroken elbow')
  assert.deepEqual(overlap(4,sleeve),[dye,dye,dye,dye],'unmarked face')
}
for(const [back,front] of [[6,2],[7,6],[6,7],[10,11]])
  assert.deepEqual(overlap(back,front),[dye,dye,black,dye],'hem or crossing limbs')
console.log('PASS cloth shadows, limb edges, elbow continuity and hand layers')

// An adapter shared by all three designs must keep a distinct silhouette
// in each walk. A mere palette swap fails even if the colours look good.
for(let d=0;d<8;d++)for(let f=0;f<8;f++){
  const masks=carriers.map(id=>{
    const s=new Sheet(...source.cell,1,1,pivot)
    assert(residentPose(s,request(0,id,d,poses.walk,f)))
    const mask=[]
    for(let y=0;y<s.h;y++)for(let x=0;x<s.w;x++)
      if(!dim(s,slot(s,x,y)))mask.push(y*s.w+x)
    assert(mask.length>0)
    return mask.join(',')
  })
  assert.equal(new Set(masks).size,carriers.length,'Repeated walk silhouette '+[d,f])
}
for(const [n,id] of [[0,3],[1,0],[2,1],[3,2]])
  assert.equal(residentPose(null,request(n,id,0,poses.walk,0)),false)

// Check the walk independently of the raster. Project the shoe back
// onto the road and advance the walker at a constant ground speed.
// The heel must stay put until the foot rolls flat, and the toe must
// stay put from that point until push-off.
assert.deepEqual(drop,[1,0,-1,0,1,0,-1,0])
const dot=(a,b)=>a.reduce((v,n,i)=>v+n*b[i],0)
const up=[0,-Math.sqrt(.75),.5]
for(const id of carriers)for(let d=0;d<8;d++){
  const base=poseFor(id,key(request(0,id,d,poses.walk,0)))
  const cycle=drop.map((_,f)=>stride(base,base,id,d,f,true,false))
  for(const [which,start] of [['L',0],['R',4]]){
    const steps=drop.map((_,f)=>cycle[(start+f)%8][which])
    const front=steps[1].foot[2],travel=strides[id]/8
    for(const [f,{hip,knee,ankle,foot,sh,hand}] of steps.entries()){
      const label='resident '+[id,d,which,f]
      const leg=sub(ankle,hip),thigh=sub(knee,hip)
      const reach=dot(sub(hand,sh),front)
      const forward=dot(leg,front)
      if(f===0||f===4)assert(reach*forward<0 && Math.abs(reach)>6,label+' counter swing')
      if(f===2)assert(Math.hypot(...sub(thigh,mul(leg,.46)))<.1,label+' bent support leg')
      assert(dot(thigh,front)<9.5,label+' high knee')
      const sole=(depth,end,radius)=>{
        const centre=add(ankle,add(mul(foot[1],-depth),mul(foot[2],end)))
        return {height:dot(centre,up)+drop[f]/up[1]-radius,place:dot(centre,front)+travel*f-end}
      }
      const heel=sole(2.77,-1.7,1.89),toe=sole(2.32,5.1,2.34)
      if(f<5){
        const plant=f===0?heel:toe
        assert(Math.abs(plant.height)<.001 && Math.abs(plant.place-2*travel)<.001,label+' sliding foot')
        if(f===0)assert(toe.height>1,label+' heel first')
        if(f===1||f===2)assert(Math.abs(heel.height)<.001,label+' flat sole')
        if(f===4)assert(heel.height>2,label+' push off')
      }else{
        const gap=Math.min(heel.height,toe.height)
        assert(gap>=1 && gap<=2,label+' low swing')
        assert(forward>dot(sub(steps[f-1].ankle,hip),front),label+' foot reversal')
      }
    }
  }
}
console.log('PASS heel and toe plants, weight transfer, knee height and arm opposition in 24 walks')

// Test the *rendered* pixels, including transparent edges and highlights.
// Register the eight cels to the prescribed movement in whole rows.
// A motionless head or an extra pixel anywhere on the crown must fail.
let cycles=0
function steady(s,start,label,id,dir,frames,anchor=frames[0],free=false){
  // The shirt, belt, face and hair must also be stable below the crown.
  // Allow the space swept by each limb between adjacent poses, including
  // its rim and the one-pixel seam it can cast onto another surface.
  const limbs=new Sheet(s.w,s.h,8,1,pivot)
  const face=new Sheet(s.w,s.h,8,1,pivot)
  const braced=anchor.startsWith('carry/')
  for(const [f,name] of frames.entries()){
    const ink=drawing(id,name,anchor,free,{dir,f})
    // Hair, beard and head coverings have their own layer. Bare skin
    // must contain only one flat colour, regardless of tilt or gesture.
    for(let i=0;i<ink.part.length;i++)if(ink.part[i]===4)
      assert.equal(ink.colour[i],designs[id].skin[3],label+' facial detail')
    ink.stamp(face.frame(f),[4,5])
    ink.stamp(limbs.frame(f),braced?[6,7]:[6,7,8,9,10,11])
  }
  const moving=(f,x,y)=>{
    const at=slot(limbs.frame(f),x,y)
    return [0,4,-4,limbs.stride,-limbs.stride].some(d=>!dim(limbs,at+d))
  }
  const read=(x,y)=>s.data.readUInt32BE(slot(s,x,y))
  s.frame(start)
  let top=s.h
  for(let y=0;y<top;y++)for(let x=0;x<s.w;x++)if(read(x,y)&255)top=y
  assert(top<s.h/3,label+' missing face')
  const rows=(from,to)=>Buffer.concat(Array.from({length:to-from},(_,i)=>{
    const at=slot(s,0,i+from)
    return s.data.subarray(at,at+4*s.w)
  }))
  const crown=rows(2,top+18),steps=new Set()
  for(let f=0;f<8;f++){
    s.frame(start+f)
    const delta=drop[f]-drop[0]
    assert(rows(2+delta,top+18+delta).equals(crown),label+' unstable crown on frame '+f)
    for(let y=0;y<s.h;y++){
      const a=slot(face.frame(f),0,y),b=a-4*f*s.w
      assert(face.data.subarray(a,a+4*s.w).equals(face.data.subarray(b,b+4*s.w)),label+' face at '+[f,y])
    }
    const previous=(f+7)%8,offset=4*s.w*(previous-f)+s.stride*(drop[previous]-drop[f])
    for(let y=1;y<s.h-1;y++)for(let x=1;x<s.w-1;x++){
      const i=slot(s,x,y+drop[f])
      if(s.data.readUInt32BE(i)===s.data.readUInt32BE(i+offset))continue
      if(!moving(f,x,y)&&!moving(previous,x,y))
        assert.fail(label+' changed a stationary pixel at '+[x,y]+' on frame '+f)
    }
    steps.add(rows(s.h-24,s.h).toString('base64'))
  }
  assert(steps.size>=6,label+' lost the footwork')
  cycles++
}
for(const id of carriers){
  const moves=Object.keys(JSON.parse(inflateSync(readFileSync(new URL(id+'.motion',import.meta.url)))))
    .filter(name=>name.startsWith('{')).map(name=>JSON.parse(name)).filter(a=>a.pose==='step')
  function checkCycle(frames,label){
    const s=new Sheet(...source.cell,8,1,pivot)
    assert.equal(frames.length,8,label)
    for(const frame of frames){
      s.frame(frame.f)
      assert(residentPose(s,frame))
      roadRim(s,frame.n,id,88)
      checkOutline(s,id+' '+label+' '+frame.f)
    }
    const sorted=frames.sort((a,b)=>a.f-b.f).map(key)
    const {pose,dir}=frames[0]
    const anchor=pose==='step'?key(request(0,id,dir,poses.walk,0)):sorted[0]
    steady(s,0,id+' '+label,id,dir,sorted,anchor,pose==='walk')
  }
  for(let d=0;d<8;d++)for(const type of ['walk','tow','laden']){
    checkCycle(Array.from({length:8},(_,f)=>request(0,id,d,poses[type],f)),type+' '+d)
  }
  for(let d=0;d<4;d++)for(const front of [true,false]){
    checkCycle(moves.filter(a=>a.dir===d&&(a.near[0]>0)===front),'rein '+d+' '+front)
  }
}

let checked=0
for(const id of carriers){
  const body=sheet(),arm=sheet(),bank={people:[{resident:id,slot:0}]}
  dressPorters(body,bank,clips,directions,false)
  dressPorters(arm,bank,clips,directions,true)
  let cell=0
  for(let d=0;d<8;d++)for(const [action,count] of clips)for(let f=0;f<count;f++){
    if(f===0&&count===8)steady(body,cell,id+' '+action+' '+d,id,d,
      Array.from({length:8},(_,phase)=>[action,d,phase].join('/')))
    const name=[action,d,f].join('/'),label=id+' '+name
    const held=action==='carry'?0:f
    const pose=poseFor(id,[action,d,held].join('/'))
    const single=action==='carry'||action==='lift'
    const rear=single&&[2,3,7].includes(d)
    const dy=action==='carry'?drop[f]:0
    const near=pose[d%2?'L':'R'].hand
    const palm=single?pose.L.hand.map((v,i)=>(v+pose.R.hand[i])/2):near
    // A parcel rests above the palms. A pole hangs below one hand.
    const [x,y]=holds[action][d][held].map(v=>2*v)
    assert(Math.abs(palm[0]-x)<=.5,label+' lateral grip')
    assert(Math.abs(palm[1]-y)<=(single?3.5:2.5),label+' vertical grip')
    if(!single)assert(palm[1]<y,label+' pole under wrist')

    body.frame(cell);arm.frame(cell++)
    checkOutline(body,label)
    if(action==='carry'&&!rear){
      const offset=4*arm.w*f+arm.stride*(dy-drop[0])
      for(let y=0;y<arm.h-2;y++){
        const a=slot(arm,0,y),b=a+4*arm.w
        assert(arm.data.subarray(a,b).equals(arm.data.subarray(a-offset,b-offset)),label+' shifting forearm')
      }
    }
    let visible=0,front=0,distance=Infinity
    for(let y=0;y<body.h;y++)for(let x=0;x<body.w;x++){
      const i=slot(body,x,y)
      if(!dim(body,i))visible++
      if(dim(arm,i))continue
      assert.equal(arm.data.readUInt32BE(i),body.data.readUInt32BE(i),label+' mismatched foreground')
      front++
      distance=Math.min(distance,Math.hypot(x-pivot[0]-near[0],y-pivot[1]-near[1]-dy))
    }
    assert(front>0&&visible>0,label+' empty layer')
    assert.equal(front===visible,rear,label+' occlusion order')
    if(!rear)assert(distance<=4,label+' fingers outside foreground '+distance)
    checked++
  }
}
console.log('PASS plain faces and solid black contours on free, loaded and driver poses')
console.log('PASS '+cycles+' cycles with whole-pixel rise and stable faces, costumes and braced arms')
console.log('PASS three distinct walk silhouettes in eight directions and '+checked+' cargo contacts and foreground masks')
