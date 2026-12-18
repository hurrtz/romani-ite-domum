import {readFileSync} from 'node:fs'
import {Sheet} from './pixels.mjs'
import {rgba} from './source.mjs'

// The warehouse, flag and arms all read one sprite. Check the runtime
// lookup before packing so a misplaced source cannot silently swap wares.
const wares=['village','sources','armoury'].flatMap(file=>
  JSON.parse(readFileSync(new URL('wares/'+file+'.json',import.meta.url))).requests.map(r=>r.piece))
const brush=readFileSync(new URL('../game/view/brush.gd',import.meta.url),'utf8')
const items=JSON.parse(brush.match(/const ITEMS := (\[[^\]]+\])/)[1])
if(new Set(wares).size!==80||JSON.stringify(items)!==JSON.stringify(wares))
  throw Error('Goods order differs from brush.gd')
const g=new Sheet(40,40,4,20,[20,20])
for(const [i,name] of wares.entries()){
  const data=rgba('wares/'+name+'.png',40,40)
  g.frame(i)
  for(let y=0;y<40;y++)for(let x=0;x<40;x++){
    const p=(y*40+x)*4
    if(data[p+3])g.dot(x-20,y-20,data.readUIntBE(p,3),data[p+3])
  }
}
g.save('goods')
