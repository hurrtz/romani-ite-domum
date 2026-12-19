import {readFileSync} from 'node:fs'
import assert from 'node:assert/strict'
import {inflateSync} from 'node:zlib'
import {Sheet} from '../pixels.mjs'
import {key,request} from '../folk.mjs'
import {paint,designs} from './costume.mjs'
import {poses} from '../identity.mjs'
import {poseFor,dressPorters,residentPose} from './road.mjs'

const source=JSON.parse(readFileSync(new URL('../porters/sources.json',import.meta.url)))
const {pivot,clips,directions,holds}=source
const carriers=[0,1,2],cols=clips.reduce((n,[,count])=>n+count,0)
const sheet=()=>new Sheet(...source.cell,cols,directions.length,pivot)
const slot=(s,x,y)=>1+(s.y+y)*s.stride+(s.x+x)*4
const dim=(s,k)=>s.data[k+3]===0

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

// Test the *rendered* pixels, including transparent edges and highlights.
// Register all eight cels at the feet. Real arm movement can overlap the
// collar, but no part of the crown or face may crawl during the stride.
let cycles=0
function steady(s,start,label,id,frames,anchor=frames[0],free=false){
  // The shirt, belt, face and hair must also be stable below the crown.
  // Allow the space swept by each limb between adjacent poses, including
  // its rim and the one-pixel seam it can cast onto another surface.
  const limbs=new Sheet(s.w,s.h,8,1,pivot)
  const fixed=poseFor(id,anchor)
  const braced=anchor.startsWith('carry/')
  for(const [f,name] of frames.entries()){
    paint(poseFor(id,name),designs[id],free,fixed).stamp(limbs.frame(f),braced?[6,7]:[6,7,8,9,10,11])
    limbs.rim(0xffdf8f,88)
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
  const crown=rows(0,top+18),steps=new Set()
  for(let f=0;f<8;f++){
    s.frame(start+f)
    assert(rows(0,top+18).equals(crown),label+' unstable head on frame '+f)
    const previous=(f+7)%8,offset=4*s.w*(previous-f)
    for(let y=1;y<s.h-1;y++)for(let x=1;x<s.w-1;x++){
      const i=slot(s,x,y)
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
  function stride(frames,label){
    const s=new Sheet(...source.cell,8,1,pivot)
    assert.equal(frames.length,8,label)
    for(const frame of frames){
      s.frame(frame.f)
      assert(residentPose(s,frame))
      s.rim(0xffdf8f,88)
    }
    const sorted=frames.sort((a,b)=>a.f-b.f).map(key)
    const {pose,dir}=frames[0]
    const anchor=pose==='step'?key(request(0,id,dir,poses.walk,0)):sorted[0]
    steady(s,0,id+' '+label,id,sorted,anchor,pose==='walk')
  }
  for(let d=0;d<8;d++)for(const type of ['walk','tow','laden']){
    stride(Array.from({length:8},(_,f)=>request(0,id,d,poses[type],f)),type+' '+d)
  }
  for(let d=0;d<4;d++)for(const front of [true,false]){
    stride(moves.filter(a=>a.dir===d&&(a.near[0]>0)===front),'rein '+d+' '+front)
  }
}

let checked=0
for(const id of carriers){
  const body=sheet(),arm=sheet(),bank={people:[{resident:id,slot:0}]}
  dressPorters(body,bank,clips,directions,false)
  dressPorters(arm,bank,clips,directions,true)
  let cell=0
  for(let d=0;d<8;d++)for(const [action,count] of clips)for(let f=0;f<count;f++){
    if(f===0&&count===8)steady(body,cell,id+' '+action+' '+d,id,
      Array.from({length:8},(_,phase)=>[action,d,phase].join('/')))
    const name=[action,d,f].join('/'),label=id+' '+name
    const held=action==='carry'?0:f
    const pose=poseFor(id,[action,d,held].join('/'))
    const single=action==='carry'||action==='lift'
    const rear=single&&[2,3,7].includes(d)
    const near=pose[d%2?'L':'R'].hand
    const palm=single?pose.L.hand.map((v,i)=>(v+pose.R.hand[i])/2):near
    // A parcel rests above the palms. A pole hangs below one hand.
    const [x,y]=holds[action][d][held].map(v=>2*v)
    assert(Math.abs(palm[0]-x)<=.5,label+' lateral grip')
    assert(Math.abs(palm[1]-y)<=(single?3.5:2.5),label+' vertical grip')
    if(!single)assert(palm[1]<y,label+' pole under wrist')

    body.frame(cell);arm.frame(cell++)
    if(action==='carry'&&!rear){
      const offset=4*arm.w*f
      for(let y=0;y<arm.h;y++){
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
      distance=Math.min(distance,Math.hypot(x-pivot[0]-near[0],y-pivot[1]-near[1]))
    }
    assert(front>0&&visible>0,label+' empty layer')
    assert.equal(front===visible,rear,label+' occlusion order')
    if(!rear)assert(distance<=4,label+' fingers outside foreground '+distance)
    checked++
  }
}
console.log('PASS '+cycles+' cycles with steady heads and clothing outside the moving limbs')
console.log('PASS three distinct walk silhouettes in eight directions and '+checked+' cargo contacts and foreground masks')
