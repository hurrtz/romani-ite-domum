import {Stage} from './stage.mjs'
import {packSeparate} from './atlas.mjs'
import {hull} from './hull.mjs'

// A berth stays on one bearing from laying the keel to launch. Decode
// only that angle and nation, including the first sheets of full sail.
const labels=['','_saffron','_fjord','_jade']
packSeparate(id=>{
  const s=new Stage(208,192,8,18,[104,151])
  const heritage=id>>1, bearing=id%2?.5:-.5
  for(let i=0;i<144;i++){
    s.frame(i)
    const type=i<64?5:i<128?6:7
    const f=i<128?((i%64)+1)/64:(i-127)/16
    hull(s,heritage,type,bearing,i%8,false,f)
  }
  s.pivot=s.pivot.map(n=>2*n)
  return s
},'shipbuilding',2,labels.flatMap(label=>[label,label+'_south']))
