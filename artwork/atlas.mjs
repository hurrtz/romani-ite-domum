// Cut transparent margins only after a pose has been drawn. The operating
// hand and the ground contact still live in the original cell coordinates.
import { createHash } from 'node:crypto'
import { appendFileSync, writeFileSync } from 'node:fs'
import { Sheet } from './pixels.mjs'
import { banks, drawn, look } from './identity.mjs'

function bounds(sheet, index) {
  sheet.frame(index)
  const {w,h,stride,x,y,data}=sheet
  let left=w, top=h, right=-1, bottom=-1
  for(let j=0;j<h;j++){
    const row=(y+j)*stride+1+x*4
    for(let i=0;i<w;i++){
      if(!data[row+i*4+3])continue
      left=Math.min(left,i)
      top=Math.min(top,j)
      right=Math.max(right,i)
      bottom=Math.max(bottom,j)
    }
  }
  if(right<left) throw new Error('Empty frame '+index)
  if(left===0||top===0||right>=w-1||bottom>=h-1) throw new Error('Clipped artwork in frame '+index+' at '+[left,top,right,bottom]+' of '+[w,h])
  return {x:left,y:top,w:right-left+1,h:bottom-top+1}
}

// Put similar heights in the same row. The sequence is stable even when
// the same image is used at different offsets in more than one gesture.
function arrange(images,width) {
  const rows=[]
  let height=0
  for(const image of images){
    const w=image.w+2,h=image.h+2
    let row=rows.find(r=>r.next+w<=width)
    if(!row){
      row={next:0,y:height}
      rows.push(row)
      height+=h
    }
    image.u=row.next+1
    image.v=row.y+1
    row.next+=w
  }
  return height
}

// A retired frame keeps its number and holds one clear pixel.
function bank(sheet,name,start,count,retired=[]) {
  const {stride,data}=sheet
  const seen=new Map(), slots=[]
  for(let i=start;i<start+count;i++){
    const gone=retired.includes(i-start)
    const cut=gone?{x:sheet.w>>1,y:sheet.h>>1,w:1,h:1}:bounds(sheet,i)
    const raw=Buffer.alloc(cut.w*cut.h*4)
    for(let j=0;j<cut.h;j++){
      const row=(sheet.y+cut.y+j)*stride+1+(sheet.x+cut.x)*4
      data.copy(raw,j*cut.w*4,row,row+cut.w*4)
    }
    const key=cut.w+'-'+createHash('sha256').update(raw).digest('base64')
    if(!seen.has(key))seen.set(key,{w:cut.w,h:cut.h,raw})
    slots.push({cut,image:seen.get(key)})
  }
  const images=Array.from(seen.values()).sort((a,b)=>b.h-a.h||b.w-a.w)
  const area=images.reduce((sum,r)=>sum+(r.w+2)*(r.h+2),0)
  const width=Math.min(4096,Math.max(256,Math.ceil(Math.sqrt(area)/128)*128))
  const height=arrange(images,width)
  if(height>4096)throw new Error(name+' exceeds 4096 on a side')
  const out=new Sheet(width,height,1,1)
  for(const image of images){
    const {w,h,u,v,raw}=image
    for(let j=0;j<h;j++)raw.copy(out.data,(v+j)*out.stride+u*4+1,j*w*4,(j+1)*w*4)
  }
  const entries=[]
  for(const [i,{cut,image}] of slots.entries()){
    const {x,y,w,h}=cut
    const {u,v}=image
    // Nine bits hold each number of a cut. The cell itself may be larger.
    if(Math.max(x,y,w,h)>511)throw new Error(name+' frame '+i+' exceeds 511 pixels')
    const high=(x>>8)|((y>>8)<<1)|((w>>8)<<2)|((h>>8)<<3)
    const xywh=(h<<24)|((w&255)<<16)|((y&255)<<8)|(x&255)
    entries.push((v<<16)|(high<<12)|u,xywh)
    if(!process.env.ALDER_CHECK_FRAMES)continue
    sheet.frame(start+i)
    for(let j=0;j<h;j++){
      const a=(sheet.y+y+j)*stride+1+(sheet.x+x)*4
      const b=(v+j)*out.stride+u*4+1
      if(!data.subarray(a,a+w*4).equals(out.data.subarray(b,b+w*4)))
        throw new Error('Pixel mismatch in '+name+' frame '+i)
    }
  }
  out.save(name)
  if(process.env.ALDER_STATS)console.log(name,count,'frames ->',images.length,'cells',width+'x'+height,
    'RGBA',(width*height/262144).toFixed(2),'MiB')
  return entries
}

// Split the large yards by community. A scene can load one bank while
// preserving all logical indices from the original full sheet.
// A sheet saved with the community banks holds one bank per drawn look.
// Each community gets its own file, cut from the bank of its look.
export function pack(sheet,name,density=1,suffixes=[''],retired=[]) {
  const {w,h,cols,rows,pivot}=sheet
  // The ninth bit of each local measurement sits in the spare
  // nibble of the first origin coordinate. A gutter keeps cuts <512.
  const communities=suffixes===banks
  const count=cols*rows/(communities?drawn:suffixes.length)
  if(!Number.isInteger(count))throw new Error('Uneven atlas banks: '+name)
  const files=suffixes.map(suffix=>name+suffix)
  const entries=files.flatMap((file,i)=>bank(sheet,file,(communities?look(i):i)*count,count,retired))
  manifest({w,h,cols,rows:count*files.length/cols,pivot},name,density,files,count,entries,sheet.folk)
}

// Build one independent sheet at a time when the transparent margins in
// the untrimmed collection would occupy far more space than the result.
export function packSeparate(make,name,density,suffixes){
  const files=suffixes.map(suffix=>name+suffix)
  let cell, count, folk=false
  const entries=[]
  const made=new Map()
  for(const [index,file] of files.entries()){
    // Communities sharing a look share one drawing.
    const source=suffixes===banks?look(index):index
    if(!made.has(source))made.set(source,make(source))
    const s=made.get(source)
    folk=folk||!!s.folk
    const shape={w:s.w,h:s.h,cols:s.cols,rows:s.rows,pivot:s.pivot}
    if(index && JSON.stringify(shape)!==JSON.stringify(cell))throw new Error('Uneven bank: '+file)
    if(s.w>512||s.h>512)throw new Error('Atlas cell exceeds 512 on a side')
    cell=shape
    count=s.cols*s.rows
    entries.push(...bank(s,file,0,count))
    if(suffixes!==banks)made.delete(source)
  }
  manifest({...cell,rows:cell.rows*files.length},name,density,files,count,entries,folk)
}

function manifest({w,h,cols,rows,pivot},name,density,files,count,entries,folk=false){
  if(!Number.isInteger(rows))throw new Error('Banks of '+name+' end inside a row')
  if(process.env.ALDER_SHEETS)appendFileSync(process.env.ALDER_SHEETS,name+' '+(folk?'folk':'full')+' '+process.argv[1].split('/').pop()+'\n')
  const lines=[
    '# Generated by artwork/atlas.mjs. See view/frames.gd.',
    'extends RefCounted','',
    'const TEXTURES := ['+files.map(file=>'"res://art/'+file+'.png"').join(',')+']',
    'const PER_BANK := '+count,
    'const DENSITY := '+density+'.0',
    // People are shown at three quarters of the size they are made at: a sheet with people on it is drawn
    // smaller as a whole (view/frames.gd).
    'const FOLK := '+(folk?'true':'false'),
    'const PIVOT := Vector2('+pivot.join(',')+')',
    'const SIZE := Vector2('+w+','+h+')',
    'const COLUMNS := '+cols,
    'const ROWS := '+rows,
    'const FRAMES := ['
  ]
  for(let i=0;i<entries.length;i+=16)lines.push('\t'+entries.slice(i,i+16).map(n=>n|0).join(',')+',')
  lines.push(']','')
  writeFileSync('game/art/'+name+'_atlas.gd',lines.join('\n'))
}
