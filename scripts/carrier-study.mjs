// Run from the project root. Compare the packed game frames in a local
// browser, with no editor launch, save folder or game window.
import {execFileSync} from 'node:child_process'
import {readFileSync,writeFileSync,mkdirSync,mkdtempSync,rmSync} from 'node:fs'
import {join,resolve} from 'node:path'
import {pathToFileURL} from 'node:url'
import {Sheet} from '../artwork/pixels.mjs'
import {rgba} from '../artwork/source.mjs'
import {forgeTrial} from './carrier-forge.mjs'
import {checkForge} from './check-forge.mjs'
import {beats} from './forge-swing.mjs'
import {poseFor,pose} from '../artwork/carriers/road.mjs'
import {drop,strides} from '../artwork/carriers/stride.mjs'
import {request} from '../artwork/folk.mjs'
import {poses} from '../artwork/identity.mjs'

const root=resolve('.'),out=join(root,'logs/carriers')
mkdirSync(out,{recursive:true})
const scratch=mkdtempSync(join(out,'sheets-'))
const before=process.argv[2]||'322e9ad8'
const lastMoves=execFileSync('git',['show',before+':game/art/holds.gd'],{encoding:'utf8'}).includes('AURELIA_STEP_Y')
const art=file=>join(root,'game/art',file)
const ids=[0,1,2],slots=[1,0,3]
const encode=b=>'data:image/png;base64,'+b.toString('base64')
const assets={}
function save(name,sheet){
  sheet.save(name)
  assets[name]=encode(readFileSync('game/art/'+name+'.png'))
}

// Recover the original cell and pivot from the stored trim and gutter,
// including the extra size bits for buildings larger than 256 pixels.
function unpack(name,prior=false,suffix=''){
  function read(file){
    if(!prior)return art(file)
    const tmp=join(scratch,file)
    writeFileSync(tmp,execFileSync('git',['show',prior+':game/art/'+file],{cwd:root,maxBuffer:32*1024*1024}))
    return tmp
  }
  const meta=readFileSync(read(name+'_atlas.gd'),'utf8')
  const frames=meta.split('const FRAMES := [')[1].split(']')[0].match(/-?\d+/g).map(Number)
  const file=read(name+suffix+'.png'),hdr=readFileSync(file)
  const width=hdr.readUInt32BE(16),data=rgba(pathToFileURL(file),width,hdr.readUInt32BE(20))
  return (sheet,i,cell,shift=0)=>{
    const a=frames[i*2],b=frames[i*2+1],bits=a>>12&15
    const x=(b&255)+((bits&1)<<8),y=(b>>>8&255)+((bits&2)<<7)
    const w=(b>>>16&255)+((bits&4)<<6),h=(b>>>24)+((bits&8)<<5)
    if(!w||!h||x+w>sheet.w||y-shift<0||y-shift+h>sheet.h)throw Error('Incorrect cell for '+name+' '+i)
    sheet.frame(cell)
    for(let j=0;j<h;j++){
      const src=4*((a&4095)+((a>>>16)+j)*width)
      data.copy(sheet.data,1+sheet.stride*(sheet.y+y-shift+j)+4*(sheet.x+x),src,src+w*4)
    }
  }
}

function actors(suffix,prior=false){
  // Register each revised pose before scaling the street. Reapply the
  // shift in whole display pixels so downsampling never changes a face.
  const moving=suffix==='New'||(suffix==='Old'&&lastMoves)
  const shift=f=>moving?drop[f]||0:0
  // Today's sheet leaves eight rows more above the heads.
  const room=prior?0:8
  const people=unpack('aurelia',prior),laden=unpack('porters',prior)
  const wrist=unpack('porter_arms',prior),rest=unpack('breaks',prior)
  const road=new Sheet(96,96,28,24),arms=new Sheet(96,96,12,24),pause=new Sheet(96,104,16,12)
  for(const id of ids){
    const slot=slots[id]
    for(let dir=0;dir<8;dir++){
      const row=id*8+dir
      for(let f=0;f<8;f++){
        people(road,id*448+dir*8+f,row*28+f,shift(f)+room)
        people(road,id*448+128+dir*8+f,row*28+8+f,room)
      }
      for(let f=0;f<12;f++){
        const i=(slot*8+dir)*24+f
        laden(road,i,row*28+16+f,shift(f))
        wrist(arms,i,row*12+f,shift(f))
      }
    }
    for(let f=0;f<64;f++)rest(pause,slot*64+f,id*64+f)
  }
  save('people'+suffix,road)
  save('arms'+suffix,arms)
  save('rest'+suffix,pause)
}

try{
  process.chdir(scratch)
  actors('New')
  actors('Old',before)
  actors('First','4ce0aa58')
  const forge=forgeTrial()
  checkForge(forge)
  save('smithNew',forge)
  // The two comparison forge cycles only existed in the offline studies.
  assets.smithOld=encode(readFileSync(join(root,'artwork/carriers/322e9ad8-forge.png')))
  assets.smithFirst=encode(readFileSync(join(root,'artwork/carriers/first-forge.png')))
  // Only the earliest poses use the unmodified rig's foot plants.
  const priorStrides=ids.map(id=>{
    const foot=(side,f)=>poseFor(id,pose(request(0,id,4,poses.walk,f)))[side].ankle[0]
    return foot('L',0)-foot('L',4)+foot('R',4)-foot('R',0)
  })
  // The other nine carriers share the crossing. Only keep their walking
  // cycles for the lanes used in the scene.
  const town=new Sheet(96,96,8,9)
  const plain=unpack('aurelia'),guild=unpack('aurelia',false,'_guild')
  // A small offline gallery of the exact 24 map roles in all bearings.
  const cast=new Sheet(96,96,64,24)
  for(let id=0;id<24;id++)for(let d=0;d<8;d++)for(let f=0;f<8;f++){
    const pose=d*8+f
    ;(id<12?plain:guild)(cast,id*448+pose,id*64+pose,drop[f]+8)
  }
  cast.save('cast')
  const gallery=readFileSync(join(root,'scripts/roman-cast.html'),'utf8')
  writeFileSync(join(out,'cast.html'),gallery.replace('/* sprites */',()=>JSON.stringify({
    image:encode(readFileSync('game/art/cast.png')),drop,
  })))
  const others=[3,4,5,12,13,14,15,16,17]
  const bearings=[4,5,0,1,2,3,4,5,4]
  others.forEach((id,i)=>{
    const stamp=id<12?plain:guild
    for(let f=0;f<8;f++)stamp(town,id*448+bearings[i]*8+f,i*8+f,8)
  })
  save('neighbours',town)
  for(const [name,w,h,indices] of [
    ['houses',544,568,[0,1,4,7]],['grove',320,320,[0,4,8,12]],['thickets',124,100,[0,4,8,12]],
  ]){
    const sheet=new Sheet(w,h,indices.length,1),stamp=unpack(name)
    indices.forEach((frame,i)=>stamp(sheet,frame,i))
    save(name,sheet)
  }
  for(const name of ['flags','goods'])assets[name]=encode(readFileSync(art(name+'.png')))
  for(const [i,name] of ['madder','teal','ochre'].entries())
    assets['reference'+i]=encode(readFileSync(join(root,'artwork/carriers',name+'.png')))
  const gd=readFileSync(art('holds.gd'),'utf8').split('const SINGLE := [')[1].split('const SHARED')[0]
  const grips=Array.from(gd.matchAll(/Vector2\(([^,]+),([^)]+)\)/g),m=>[+m[1],+m[2]])
  if(grips.length!==8*12)throw Error('Missing load positions')
  const template=readFileSync(join(root,'scripts/carrier-study.html'),'utf8')
  const page=template.replace('/* assets */',()=>JSON.stringify({assets,grips,drop,strides,priorStrides,beats,lastMoves}))
  writeFileSync(join(out,'index.html'),page)
  console.log('Wrote',join(out,'index.html'))
}finally{
  process.chdir(root)
  rmSync(scratch,{recursive:true,force:true})
}
