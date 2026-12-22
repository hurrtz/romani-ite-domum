import {appendFileSync} from 'node:fs'
import {Stage} from './stage.mjs'
import {packSeparate} from './atlas.mjs'
import {hull} from './hull.mjs'
import {banks,staged} from './identity.mjs'

// A berth stays on one bearing from laying the keel to launch. Decode
// only that angle and nation, including the first sheets of full sail.
const tackles=[]
packSeparate(id=>{
  const s=new Stage(208,192,8,18,[104,151])
  s.embed=true                // the ship keeps its size: anybody aboard is put there smaller
  s.trade='carpenter'
  const heritage=staged(id>>1), bearing=id%2?.5:-.5
  for(let i=0;i<144;i++){
    s.frame(i)
    const type=i<64?5:i<128?6:7
    const f=i<128?((i%64)+1)/64:(i-127)/16
    const tip=hull(s,heritage,type,bearing,i%8,false,f)
    if(type===6)tackles.push(tip?'Vector2('+tip.map(Math.round).join(',')+')':'null')
  }
  s.pivot=s.pivot.map(n=>2*n)
  return s
},'shipbuilding',2,banks.flatMap(label=>[label,label+'_south']))

// Pick up the rigger's working line at the same pin as the artwork.
appendFileSync('game/art/shipbuilding_atlas.gd','\nconst TACKLES := [\n'+
  Array.from({length:tackles.length/8},(_,i)=>'\t'+tackles.slice(i*8,(i+1)*8).join(',')).join(',\n')+'\n]\n')
