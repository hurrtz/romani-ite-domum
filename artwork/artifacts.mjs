// What the player brings home from the campaign for good: the five
// keepsakes in route order, then the five buried finds (core/artifacts.gd).
// Same cells as the relics, five to a row. And the cairn that marks a
// buried find, before and after the digging, in summer and in winter.
import {readFileSync} from 'node:fs'
import {Sheet} from './pixels.mjs'
import {rgba} from './source.mjs'
import {cabinet} from './shrink.mjs'

const source=JSON.parse(readFileSync(new URL('./artifacts/sources.json',import.meta.url)))
const size=96
const picture=name=>rgba('artifacts/'+name+'.png',size,size)
const pieces=source.requests.filter(r=>!r.cairn&&!r.stone).map(r=>r.piece)
if(pieces.length!==10)throw Error('Expected five keepsakes and five finds')
const sheet=new Sheet(500,2*(100+50+32),1,1)
sheet.frame(0)
cabinet(sheet,pieces.map(picture),size,5)
sheet.save('artifacts')

// Two picture pixels to a world unit. The rows are summer and winter.
const cairn=new Sheet(size,size,2,2)
for(const [i,name] of ['cairn','cairn-open','cairn-winter','cairn-open-winter'].entries()){
  const data=picture(name)
  cairn.frame(i)
  for(let y=1;y<size-1;y++)for(let x=1;x<size-1;x++){
    const n=(y*size+x)*4
    if(data[n+3])cairn.dot(x,y,data.readUIntBE(n,3),data[n+3])
  }
}
cairn.save('cairn')

// The pedestal beside the Hall.
const stone=new Sheet(48,48,1,1)
stone.frame(0)
const block=rgba('artifacts/pedestal.png',48,48)
for(let n=0;n<48*48;n++)if(block[n*4+3])stone.dot(n%48,Math.floor(n/48),block.readUIntBE(n*4,3),block[n*4+3])
stone.save('pedestal')
