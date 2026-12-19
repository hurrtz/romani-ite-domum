// Small plants remain buildable. Distinguish places by flower, leaf and
// prevailing wind at the same scale as the canopies above them.
import {reseed} from './pixels.mjs'
import {GOLD,RUSH,grass,plumes,rushes,driftwood} from './sward.mjs'

export function undergrowth(s){
  reseed(13270)
  s.frame(2);plumes(s,-11,-4,40,6);grass(s,2,-1,8,false,[6,11],GOLD);plumes(s,11,3,48,7)
  s.frame(3);rushes(s,-10,-3,44,9);grass(s,3,1,7,false,[7,13],RUSH);rushes(s,10,3,52,10)
  s.frame(14);grass(s,-14,-3,6);driftwood(s,0,1);grass(s,9,5,6,true);grass(s,-16,6,4)
}
