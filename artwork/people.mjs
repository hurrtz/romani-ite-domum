import {pack} from './atlas.mjs'
import {Sheet} from './pixels.mjs'
import {citizen,lineages} from './figure.mjs'

for(let n=0;n<lineages.length;n++){
  const sheet=new Sheet(48,48,64,12*7,[24,43])
  for(let id=0;id<24;id++)for(let pose=0;pose<7;pose++)
    for(let dir=0;dir<4;dir++)for(let f=0;f<8;f++){
      sheet.frame(((id%12)*7+pose)*64+Math.floor(id/12)*32+dir*8+f)
      citizen(sheet,n,id,dir,pose,f)
      sheet.rim(0xffdf8f,id>=6&&id<=10||id>20?136:88)
    }
  pack(sheet,lineages[n].file)
}
