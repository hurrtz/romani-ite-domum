import {rgba} from './source.mjs'
import {rnd,reseed} from './pixels.mjs'

// Cut the same face down to six lower benches. Leave the foot, loose
// stones and crevices fixed. A lighter chipped edge marks each fresh break.
const slabs=Array.from({length:8},(_,i)=>rgba('granite/'+i+'.png',144,108))

function bank(s,index,stage,scale){
  const pixels=slabs[index]
  const cut=[0,37,44,52,61,68,76][stage]
  for(let x=0;x<144;x++){
    const u=x-72
    const vein=Math.floor((x+index*11+stage*3)/17)
    const tilt=(vein%2?.28:-.24)
    const seam=cut+Math.round(3*Math.sin(vein*4.76)+(x%17-8)*tilt+Math.abs(u)*.13)
    for(let y=stage?seam:0;y<108;y++){
      const offset=(144*y+x)*4
      const alpha=pixels[offset+3]
      if(!alpha)continue
      const face=stage?y-seam:99
      let color=pixels.readUIntBE(offset,3)
      const depth=6+Math.round(2*Math.cos(x*.19+vein))
      if(face<depth){
        const chip=(x*31+y*73)%17
        const plane=vein%3===0?0xa9a7a5:vein%3===1?0xc1bdac:0xd9d3be
        color=face===0?0x464152:chip<2?plane-0x181818:face===depth-1?0xeee7d2:plane
      }
      s.exposed=face<depth||pixels[offset+1]>135
      s.speck(u*scale,(y-77)*scale,color,alpha)
    }
  }
  s.exposed=false
}

export function outcrop(s,index,grass,stage=0){
  reseed(915+index*1981)
  s.ellipse(4,0,38,12,0x293628,100-9*stage)
  s.ellipse(2,1,29,9,0x233434,136-12*stage)
  grass(-28,0,11);grass(26,3,11)
  bank(s,index,stage,.5)
  grass(-17,11,9,index%4===0)
  grass(rnd(2,10),14,7)
  grass(26,9,8,index%3===0)
}

export function pebbles(s){
  bank(s,1,0,.17)
}
