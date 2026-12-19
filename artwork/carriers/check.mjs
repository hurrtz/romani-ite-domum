import {readFileSync} from 'node:fs'
import assert from 'node:assert/strict'
import {Sheet} from '../pixels.mjs'
import {request} from '../folk.mjs'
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

let checked=0
for(const id of carriers){
  const body=sheet(),arm=sheet(),bank={people:[{resident:id,slot:0}]}
  dressPorters(body,bank,clips,directions,false)
  dressPorters(arm,bank,clips,directions,true)
  let cell=0
  for(let d=0;d<8;d++)for(const [action,count] of clips)for(let f=0;f<count;f++){
    const name=[action,d,f].join('/'),label=id+' '+name
    const pose=poseFor(id,name)
    const single=action==='carry'||action==='lift'
    const rear=single&&[2,3,7].includes(d)
    const near=pose[d%2?'L':'R'].hand
    const palm=single?pose.L.hand.map((v,i)=>(v+pose.R.hand[i])/2):near
    // A parcel rests above the palms. A pole hangs below one hand.
    const [x,y]=holds[action][d][f].map(v=>2*v)
    assert(Math.abs(palm[0]-x)<=.5,label+' lateral grip')
    assert(Math.abs(palm[1]-y)<=(single?3.5:2.5),label+' vertical grip')
    if(!single)assert(palm[1]<y,label+' pole under wrist')

    body.frame(cell);arm.frame(cell++)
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
console.log('PASS three distinct walk silhouettes in eight directions and '+checked+' cargo contacts and foreground masks')
