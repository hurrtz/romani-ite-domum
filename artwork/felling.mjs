import {appendFileSync} from 'node:fs'
import {Stage,worker,grip,poses,complexion} from './stage.mjs'
import {actor,ink,wood,sun,light,iron,steel,silver,shine,mix} from './yard.mjs'
import {cultures,staged} from './identity.mjs'

const s=new Stage(80,64,12,6*cultures,[40,49])
const contacts=[]
s.trade='wood'
// First palm, haft angle, lean and dip. Brace against the standing tree.
// Over the fallen trunk, turn the edge down and set the feet further apart.
const keys=[
  [0,5,-16,-51,1,1],
  [4,8,-20,-64,1,0],
  [6,9,-23,-75,1,0],
  [8,8,-27,-91,1,-1],
  [10,5,-30,-112,0,-1],
  [11,4,-30,-122,-1,-1],
  [12,6,-29,-106,0,-1],
  [13,9,-24,-82,1,0],
  [14,8,-19,-54,2,1],
  [15,4,-12,-38,3,3],
  [16,4,-12,-38,4,4],
  [18,4,-13,-42,3,3],
  [22,5,-15,-48,2,1],
  [24,5,-16,-51,1,1]
]

function swing(f,trim){
  const i=keys.findIndex(k=>k[0]>f)
  const a=keys[i-1],b=keys[i]
  let [,x,y,degrees,lean,dip]=a.map((v,j)=>mix(v,b[j],(f-a[0])/(b[0]-a[0])))
  if(trim){
    const t=Math.max(0,Math.min(1,(f-12)/3,(24-f)/6))
    degrees+=t*28
    x+=t
    y-=3*t
    lean+=t
  }
  const theta=degrees*Math.PI/180
  const p=(u,v)=>[x+u*Math.cos(theta)-v*Math.sin(theta),y+u*Math.sin(theta)+v*Math.cos(theta)]
  const edge=p(10,5)
  return {near:p(0,0),far:p(4.5,0),p,lean,dip,edge}
}

function axe(p){
  const at=(u,v)=>p(u,v).map(x=>2*x)
  const shape=(path,c,b=c)=>s.poly(path.map(q=>at(...q)),c,b)
  const line=(a,b,c)=>s.line(...at(...a),...at(...b),c)
  s.fine(()=>{
    shape([[-3,-.89],[9,-.91],[11,.14],[9.2,.92],[-3,1.02]],wood,ink)
    line([-2.7,-.38],[9,-.45],light)
    line([-2,.11],[9,.11],sun)
    shape([[8,-2.4],[11.3,-2.4],[11.8,1.5],[13.2,4.4],[10,5.25],[6.68,4.77],[8.65,1.48]],iron,ink)
    shape([[10,-1.96],[11,-1.96],[11.64,1.85],[12.35,4.1],[9.3,4.5]],steel)
    line([8.71,-1.9],[11.12,-1.9],silver)
    line([7.47,4],[12.47,3.8],silver)
    line([7.33,4.5],[9.84,4.85],shine)
    line([9.84,4.85],[12.81,4.11],silver)
    s.ellipse(...at(9.7,.0),2,2,ink)
    s.dot(...at(9.5,-.4),light)
  })
}

for(let slot=0;slot<cultures;slot++)for(let trim=0;trim<2;trim++){
  const nation=staged(slot)
  const contact=swing(15,trim).edge
  for(let f=0;f<24;f++){
    s.frame(slot*72+trim*24+f)
    const {near,far,lean,dip,p,edge}=swing(f,trim)
    const walking=!!trim && f<12
    actor(s,nation,6,Math.floor(f*8/12),[0,0],{near,far,lean,dip,nod:Math.min(1,dip),grips:2,step:walking},()=>axe(p))
    if(slot===0)contacts.push('Vector2('+edge.map(v=>v.toFixed(2)).join(',')+')')
    if(f<15)continue
    for(let i=0;i<6;i++){
      const t=(f-15)/9
      const x=contact[0]+(i%2?1:-1)*t*(5+1.6*i)
      const y=contact[1]+13*t*t-t*(15+i*3)
      s.fine(()=>{
        s.line(x*2,y*2,x*2+i%4,y*2+2,wood)
        s.line(x*2,y*2-1,x*2+i%4,y*2+1,i%3?light:sun)
        s.dot(x*2,y*2-2,shine)
      })
    }
  }
}
// Carry the tool in the forward hand. Keep it low while the tree tips.
for(let slot=0;slot<cultures;slot++)for(let gait=0;gait<3;gait++)for(let f=0;f<8;f++){
  const n=staged(slot)
  s.frame(slot*72+48+gait*8+f)
  const t=f*Math.PI/4
  const rest=gait===2
  const x=rest?6:5+Math.round(Math.sin(t))
  const y=rest?-12+Math.round(Math.cos(t)):-14+Math.round(Math.cos(t*2))
  const a=(rest?14+Math.sin(t)*6:-58+Math.sin(t)*8)*Math.PI/180
  const near=[x,y],far=[rest?5:3-Math.round(Math.sin(t)*4),-12]
  s.ellipse(0,0,9,2,0x291e34,115)
  worker(s,n,6,gait===1?2:0,rest?poses.idle:poses.walk,f,false,{
    near,far,lean:rest?-1:1,dip:0,nod:rest?-1:0,raised:true
  })
  axe((u,v)=>[x+u*Math.cos(a)-v*Math.sin(a),y+u*Math.sin(a)+v*Math.cos(a)])
  grip(s,near,complexion(n,6))
}
s.save('felling')
appendFileSync('game/art/felling_atlas.gd','\nconst EDGE := [\n\t'+contacts.slice(0,24).join(',')+',\n\t'+contacts.slice(24).join(',')+'\n]\n')
