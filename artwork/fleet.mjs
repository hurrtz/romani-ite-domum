import {Stage} from './stage.mjs'
import {hull} from './hull.mjs'
import {cultures,staged,peoples} from './identity.mjs'

// Two directions and eight movement phases for each stage.
for (let culture=0;culture<cultures;culture++){
  const s=new Stage(208,192,8,20,[104,151])
  s.embed=true                // the ship keeps its size: its crew is put aboard smaller
  s.trade='docker'
  for(let stage=0;stage<9;stage++)for(let direction=0;direction<2;direction++){
    for(let f=0;f<8;f++){
      s.frame((stage*2+direction)*8+f)
      hull(s,staged(culture),stage,direction===0?-.5:.5,f)
    }
  }
  // Light hull taking shape on the boatbuilder's stocks.
  for(let d=0;d<2;d++)for(let f=0;f<8;f++){
    s.frame(144+d*8+f)
    hull(s,staged(culture),0,d===0?-.5:.5,0,false,(f+1)/8)
  }
  s.save('fleet_'+peoples[culture])
}
