import {readFileSync} from 'node:fs'
import {Sheet} from './pixels.mjs'
import {ashlar} from './ashlar.mjs'
import {rgba} from './source.mjs'

// The warehouse, flag and arms all read one sprite. Check the runtime
// lookup before packing so a misplaced source cannot silently swap wares.
const wares=['village','sources','armoury'].flatMap(file=>
  JSON.parse(readFileSync(new URL('wares/'+file+'.json',import.meta.url))).requests.map(r=>r.piece))
const brush=readFileSync(new URL('../game/view/brush.gd',import.meta.url),'utf8')
const items=JSON.parse(brush.match(/const ITEMS := (\[[^\]]+\])/)[1])
// Preserve atlas addresses across upgrades. The retired fitting and the
// salted meat have empty cells and no longer resolve to a picture.
const retired=['peg','cured']
const active=wares.map(name=>retired.includes(name)?'':name)
if(new Set(wares).size!==80||JSON.stringify(items)!==JSON.stringify(active))
  throw Error('Goods order differs from brush.gd')
// Reserve a texel on all four sides. Keep native pixels on every
// other frame, including small outlines and the handles of the tools.
function pack(sheet,i,file,size){
  const data=rgba(file,size,size)
  const edge=n=>n===0||n===size-1
  let margin=0
  for(let n=0;n<size*size;n++){
    if(data[n*4+3]&&(edge(n%size)||edge(Math.floor(n/size))))margin=1
  }
  const span=size-margin*2
  const source=n=>Math.floor((n+.5)*size/span)
  sheet.frame(i)
  for(let y=0;y<span;y++)for(let x=0;x<span;x++){
    const p=(source(y)*size+source(x))*4
    if(data[p+3])sheet.dot(x+margin,y+margin,data.readUIntBE(p,3),data[p+3])
  }
}

const g=new Sheet(40,40,4,20,[0,0])
for(const [i,name] of active.entries()){
  if(name==='stone'){
    // One dressed slab, including on the ledger and forestry road.
    g.frame(i)
    ashlar({dot:(x,y,color,a)=>g.dot(x+20,y+20,color,a)},5.75,3.25,4,{sink:2,lewis:false})
  }else if(name)pack(g,i,'wares/'+name+'.png',40)
}
g.save('goods', {retired: retired.map(name=>wares.indexOf(name))})
