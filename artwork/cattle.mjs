import {at,round} from './yard.mjs'
import {wearer} from './identity.mjs'
import {clip,contact,footing,stamp} from './herd.mjs'

// Every people keeps cattle of its own: a grey-white draught cow, a red
// zebu, a long-coated dun, a golden cow and a small black shorthorn. The
// feet share their ground with the people, at two pixels per world unit.
const breeds=['white','zebu','shaggy','golden','black']
const herd=breeds.map(name=>{
  const feed=clip('cow-'+name+'-feed'),idle=clip('cow-'+name+'-idle')
  return {feed,idle,feet:footing(feed[0],2)}
})
// The head is down after so many pictures. From there on the cow chews,
// back and forth through the rest of them.
const down=5,chews=11

// beat counts the pictures shown so far, bow says how low the head is. The
// hooves stay where they are. Returns where the lips are.
export function cow(s,nation,x,y,beat,bow=0){
  const {feed,idle,feet}=herd[wearer(nation)]
  const chew=beat%(2*chews-2)
  const p=bow>=1?feed[down+(chew<chews?chew:2*chews-2-chew)]:bow>0?feed[round(bow*down)]:idle[beat%16]
  at(s,x,y,()=>s.fine(()=>{
    contact(s,0,-1,33,5)
    stamp(s,p,feet)
  }))
}
