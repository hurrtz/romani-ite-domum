import {Stage} from './stage.mjs'
import {hull} from './hull.mjs'
import {cultures,look,peoples} from './identity.mjs'

// Two directions and eight simulated cloth phases for each stage.
for (let culture=0;culture<cultures;culture++){
  const s=new Stage(208,192,8,18,[104,151])
  s.embed=true                // the ship keeps its size: its crew is put aboard smaller
  for(let stage=0;stage<9;stage++)for(let direction=0;direction<2;direction++){
    for(let f=0;f<8;f++){
      s.frame((stage*2+direction)*8+f)
      hull(s,look(culture),stage,direction===0?-.5:.5,f)
    }
  }
  s.save('fleet_'+peoples[culture])
}
