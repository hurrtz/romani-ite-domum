import {Sheet} from './pixels.mjs'
import {resident} from './identity.mjs'
import {arm} from './limbs.mjs'
import {posture} from './posture.mjs'
import {citizen,poses} from './citizen.mjs'
import {pack} from './atlas.mjs'
const {round}=Math

const lifters=new Sheet(96,96,48,48,[48,86])
const arms=new Sheet(96,96,48,48,[48,86])
const roles=[1,0,3,2,4,5,12,13,14,15,16,17]
for(let n=0;n<4;n++)for(const [i,role] of roles.entries()){
  for(let d=0;d<4;d++)for(let f=0;f<12;f++){
    lifters.frame((n*12+i)*48+d*12+f)
    const walk=f<8,drop=walk?([2,6].includes(f)?-1:0):2*(f-7)
    const grip=drop-15,side=d>=2?-1:1
    const pose=walk?poses.walk:poses.idle
    const hands={near:[-2,grip+1-side],far:[5,grip+side*2],lean:1+round(drop*.4),dip:drop,nod:0,raised:true}
    citizen(lifters,n,role,d,pose,f%8,false,hands)
    const person=resident(n,role)
    const limb=posture(person,d,pose,f%8,hands).near
    arms.frame((n*12+i)*48+d*12+f).flip=lifters.flip
    arm(arms,person,limb,true)
    lifters.rim(0xffdf8f,101)
  }
}
pack(lifters,'lifters',2)
pack(arms,'grips',2)
