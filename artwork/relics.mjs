// The eight treasures of each island and the seal of the four shores.
// Atlas order matches Landmarks.RELICS. A find from home is never offered.
import {readFileSync} from 'node:fs'
import {Sheet} from './pixels.mjs'
import {rgba} from './source.mjs'

const source=JSON.parse(readFileSync(new URL('./relics/sources.json',import.meta.url)))
if(source.requests.length!==9)throw Error('Expected eight relics and the seal')
const size=96
// The showcase, a list and a small badge each have a drawing of their own
// size, three to a row, one block below the other. The game never scales
// them far, and nearest sampling would drop whole lines of the larger one.
const sizes=[100,50,32]
const sheet=new Sheet(300,3*(100+50+32),1,1)
sheet.frame(0)

// Each pixel is the average of the part of the picture it covers, and is
// there when at least half of that part is.
function shrink(data,to){
  const k=size/to,out=[]
  const span=n=>{
    const list=[]
    for(let i=Math.floor(n*k);i<(n+1)*k-1e-9;i++)list.push([i,Math.min((n+1)*k,i+1)-Math.max(n*k,i)])
    return list
  }
  for(let y=0;y<to;y++)for(let x=0;x<to;x++){
    let r=0,g=0,b=0,cover=0
    for(const [j,h] of span(y))for(const [i,w] of span(x)){
      const p=(j*size+i)*4,a=data[p+3]/255*w*h
      r+=data[p]*a;g+=data[p+1]*a;b+=data[p+2]*a;cover+=a
    }
    if(cover>=k*k/2)out.push([x,y,Math.round(r/cover)<<16|Math.round(g/cover)<<8|Math.round(b/cover)])
  }
  return out
}

for(const [i,{piece}] of source.requests.entries()){
  const data=rgba('relics/'+piece+'.png',size,size)
  let top=0
  for(const cell of sizes){
    const margin=cell===100?2:1
    for(const [x,y,colour] of shrink(data,cell-2*margin))
      sheet.dot(i%3*cell+margin+x,top+Math.floor(i/3)*cell+margin+y,colour)
    top+=3*cell
  }
}
sheet.save('relics')
