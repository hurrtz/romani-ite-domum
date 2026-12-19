import {Sheet} from './pixels.mjs'
import {citizen,poses} from './citizen.mjs'
import {pack} from './atlas.mjs'
import {cultures,look} from './identity.mjs'

// The competitors set down their shields and brace their feet. Hands
// stay at rope height while elbows, shoulders and knees take the strain.
const arena=new Sheet(96,96,16,4*cultures,[48,86])
const roles=[18,11,20,19]
for(let slot=0;slot<cultures;slot++)for(const [row,id] of roles.entries())
  for(let dir=0;dir<2;dir++)for(let f=0;f<8;f++){
    const nation=look(slot)
    arena.frame((slot*4+row)*16+dir*8+f)
    const lean=[1,0,-1,-3,-4,-3,-2,0][f]
    const pull=[2,2,1,-1,-2,-2,-1,1][f]
    const grip=5+pull
    citizen(arena,nation,id,dir,poses.stir,f,false,{
      playing:true,lean,dip:[1,2,2,1,1,1,2,1][f],nod:Math.sign(lean),
      near:[grip,-12],far:[grip+5,-12],raised:true
    })
    arena.rim(0xffdf8f,136)
  }
pack(arena,'games',2)
