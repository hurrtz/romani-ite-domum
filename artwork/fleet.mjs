import {Sheet} from './pixels.mjs'
import {hull} from './hull.mjs'

// Two directions and eight simulated cloth phases for each stage.
for (let culture=0;culture<4;culture++){
  const s=new Sheet(208,192,8,16,[104,151])
  for(let stage=0;stage<8;stage++)for(let direction=0;direction<2;direction++){
    for(let f=0;f<8;f++){
      s.frame((stage*2+direction)*8+f)
      hull(s,culture,stage,direction===0?-.5:.5,f)
    }
  }
  s.save(['fleet_aurelia','fleet_saffron','fleet_fjord','fleet_jade'][culture])
}
