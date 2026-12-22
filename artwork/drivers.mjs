import {Stage,worker,poses} from './stage.mjs'
import {round,sin,cos} from './yard.mjs'
import {banks,cultures,staged} from './identity.mjs'

const roles=[1,0,3,2,4,5,12,13,14,15,16,17]
const steps=96
export function rein(ahead,f){
  const t=f*Math.PI/4,swing=round(4.5*cos(t)),dip=-round(.75*(sin(t)**2))
  const far=[4+swing,-14+dip-Math.abs(swing)*.25]
  const near=[ahead?7:-6,(ahead?-17:-15)+dip+sin(t)]
  return {near,far,lean:.75,dip,nod:0,raised:true}
}
// Hold the rein at the side closest to the animal. When stationary
// there are three possible heights for the muzzle relative to the hand.
export function drivers(noses){
  const s=new Stage(48,52,16,12*cultures*steps/16,[24,44])
  s.roadCrew=true
  const fingers=[]
  for(let shore=0;shore<cultures;shore++)for(const [slot,id] of roles.entries()){
    const n=staged(shore)
    for(let i=0;i<steps;i++){
      s.frame((shore*12+slot)*steps+i)
      const moving=i<64,greeting=i>=72,f=i%8,t=f*Math.PI/4
      const dir=moving?Math.floor(i/8)%4:greeting?0:i%4
      const ahead=(moving?i<32:i<68)
      let near=ahead?[7,-17]:[-6,-15]
      if(greeting){
        const off=[8,6,-6][Math.floor((i-72)/8)]
        // A scratch under the chin. For the other side the whole
        // gesture mirrors at draw time, including the knotted line.
        const [u,v]=noses[(off<0?2:0)*24+16+f]
        near=[28-u*.84,v*.84-off+1+Math.cos(3*t)*.7]
      }
      const xy=worker(s,n,id,dir,moving?poses.walk:poses.idle,f,false,moving?rein(ahead,f):{
        near,far:[4,-14],lean:greeting?1.5:0,dip:greeting?1:0,nod:greeting?.5:0,raised:true
      })
      const grip=[xy[0]*(dir%2?-1:1),xy[1]]
      if(shore===0&&slot===0)fingers.push(grip)
      else if(grip[0]!==fingers[i][0]||grip[1]!==fingers[i][1])
        throw new Error('Rein anchor differs by driver '+id+' on step '+i)
    }
  }
  s.save('drivers',banks)
  return fingers
}
