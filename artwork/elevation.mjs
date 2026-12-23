import {rgba} from './source.mjs'
import {furnish} from './appendix.mjs'
import {lattice} from './posticum.mjs'
import {readFileSync,existsSync} from 'node:fs'
import {shores,kin,cultures} from './identity.mjs'

// Measurements taken again on a redrawn picture: its door, windows, lamps,
// roofs, chimney and yard props, by source file. They replace the values
// of the module's table when the facade is drawn.
export const measures=JSON.parse(readFileSync(new URL('./measures.json',import.meta.url),'utf8'))
// Points exported for the game (beacons, fire mouths, pulleys) must follow
// the picture that is drawn: merge each shore's measured entry into its row.
const named=new Map(Object.entries(measures).map(([file,entry])=>[file.split('/').pop(),entry]))

// A community without a picture of its own for a kind stands in the
// picture of the look it wears (the Celts in Aurelia's) until one is drawn.
export function picture(folder,kind,culture,separator='-'){
  const own=folder+'/'+kind+separator+shores[culture]+'.png'
  if(existsSync(new URL(own,import.meta.url)))return own
  return folder+'/'+kind+separator+shores[kin(culture)]+'.png'
}

// A row borrowed from another community's picture keeps only what is not
// measured in pixels of that picture: its lot radius. The picture of its
// own brings everything else through measures.json.
export function borrow(home){
  return 'radius' in home?{radius:home.radius}:{}
}

// The row of one community: its own, or the row of its look, emptied
// when it has a picture of its own to measure.
export function row(folder,kind,rows,culture,separator='-'){
  if(rows[culture])return rows[culture]
  const base=rows[kin(culture)]
  return picture(folder,kind,culture,separator)===picture(folder,kind,kin(culture),separator)?base:borrow(base)
}

// Every community's row with its picture's measurements merged in, for
// points exported to the game (beacons, fire mouths, pulleys).
export function measured(kind,rows){
  return shores.map((shore,n)=>{
    const own=named.get(kind+'-'+shore+'.png')
    if(rows[n])return {...rows[n],...(own??{})}
    const base=rows[kin(n)]
    return own?{...borrow(base),...own}:{...base,...(named.get(kind+'-'+shores[kin(n)]+'.png')??{})}
  })
}

// Rows for every community without the measurements of the four drawn
// looks, as the tables stand: only a borrowed row takes its picture's.
export function everyone(kind,rows){
  const all=measured(kind,rows)
  return all.map((home,n)=>rows[n]??home)
}
export {cultures}

// Register doors, roof snow, lamp light, furnaces and smoke using the same
// pivot as the source illustration. All input coordinates are native pixels
// except the measured widths and heights of the moving doors, in world units.
function inside(x,y,polygon){
  let hit=false
  for(let i=0,j=polygon.length-2;i<polygon.length;j=i,i+=2){
    const u=polygon[i],v=polygon[i+1],a=polygon[j],b=polygon[j+1]
    if((v>y)!==(b>y)&&x<u+(y-v)*(a-u)/(b-v))hit=!hit
  }
  return hit
}

// Pack every facade at its native size, one source pixel to one texel,
// so buildings share a pixel size with people and trees and none rivals
// the Hall. Older tables still carry a scale; it is no longer applied.
export function scales(home){
  return [1,1]
}

// These kinds were once trimmed around the doorway to stand smaller. No
// picture is resampled now: each is drawn at the size it stands in the
// game, with a doorway a resident fits through, and only its lot shadow
// keeps the smaller radius.
const mass={
  cordwainer:.74,bowyer:.74,sandpit:.71,claypit:.71,house:.84,pier:.75,well:.78,
  kiln:.79,mine:.79,coalpit:.79,goldpit:.79,granitepit:.79,pan:.78,apiary:.78,picket:.78,copperpit:.70,reedbed:.72,dyeplot:.72,
  post:.78,fort:.78,brew:.84,inn:.84,loom:.84,wharf:.84,yard:.84
}
export function proportion(kind,home){
  if(!(kind in mass))return home
  return {...home,radius:Math.round((home.radius??47)*mass[kind])}
}

// Each axis is linear inside the jambs and separately linear outside.
// Invert that same mapping for nearest-neighbour sampling, so the winch,
// lamps, cables, snow and smoke remain attached to the original pixels.
function axis(home,i){
  const anchor=(home.door??home.pivot)[i],origin=anchor-home.pivot[i]
  const scale=scales(home)[i],outside=scale*(home.body?.[i]??1)
  const span=home.door?2*home.door[i+2]+2:0
  const edge=span*scale
  const forward=x=>origin+Math.max(-span,Math.min(span,x-anchor))*(scale-outside)+(x-anchor)*outside
  const back=x=>anchor+Math.max(-edge,Math.min(edge,x-origin))*(1/scale-1/outside)+(x-origin)/outside
  return {
    place:x=>Math.round(forward(x))*.5,
    sample(size){
      const start=Math.round(forward(-.5)+.5),end=Math.round(forward(size-.5)+.5)
      return Array.from({length:end-start},(_,j)=>{
        const at=j+start
        return [at*.5,Math.min(size-1,Math.max(0,Math.round(back(at))))]
      })
    }
  }
}

export function local(home,point){
  return point.map((v,i)=>axis(home,i).place(v))
}

// Where roof tiles differ in colour from the walls, a loose outline
// and their range of hues tell the roof from gables, railings, lanterns
// and ridge figures pixel by pixel. Dark joints between tiles close up
// where tiles surround them. Without a measured range of hues, take the
// hue most of the outline shows and widen the outline by a few pixels,
// so a measured roof keeps its snow on a redrawn picture.
function tiled(scene,cols,rows,roof,range,door){
  const hueAt=i=>{
    const r=scene[i],g=scene[i+1],b=scene[i+2]
    const high=Math.max(r,g,b),low=Math.min(r,g,b)
    if(scene[i+3]<216||high<56||high-low<high*.2)return -1
    const hue=high===r?(g-b)/(high-low):high===g?2+(b-r)/(high-low):4+(r-g)/(high-low)
    return (hue*60+360)%360
  }
  let under=new Uint8Array(cols*rows),area=0
  for(let y=0;y<rows;y++)for(let x=0;x<cols;x++)
    if(scene[4*(y*cols+x)+3]>=216&&roof.some(p=>inside(x,y,p))){under[y*cols+x]=1;area++}
  let [from,to]=range??[0,0]
  if(!range){
    const bins=new Array(36).fill(0)
    for(let n=0;n<cols*rows;n++)if(under[n]){const h=hueAt(4*n);if(h>=0)bins[Math.floor(h/10)]++}
    const peak=bins.indexOf(Math.max(...bins))
    let a=peak,b=peak
    while(b-a<8&&bins[(a+35)%36]>=bins[peak]*.18)a--
    while(b-a<8&&bins[(b+1)%36]>=bins[peak]*.18)b++
    let kept=0;for(let k=a;k<=b;k++)kept+=bins[(k+36)%36]
    if(kept<area*.45)return null
    from=a*10;to=b*10+10
    const wide=under.slice()
    for(let y=0;y<rows;y++)for(let x=0;x<cols;x++){
      if(!under[y*cols+x])continue
      for(let j=-6;j<=6;j++)for(let i=-6;i<=6;i++){
        const u=x+i,v=y+j
        if(u>=0&&v>=0&&u<cols&&v<rows&&scene[4*(v*cols+u)+3]>=216)wide[v*cols+u]=1
      }
    }
    under=wide
    // Never let the widened outline reach the door and its frame.
    if(door){
      const [u,v,w,h,d]=door,half=w*2+3
      for(let y=0;y<rows;y++)for(let x=0;x<cols;x++){
        const dx=x-u,base=v-d*dx
        if(Math.abs(dx)<=half&&y<=base+3&&y>=base-h*2-6)under[y*cols+x]=0
      }
    }
  }
  let mask=new Uint8Array(cols*rows)
  for(let n=0;n<cols*rows;n++){
    if(!under[n])continue
    const h=hueAt(4*n)
    if(h<0)continue
    if(from<0?(h>=from+360||h<=to):to>360?(h>=from||h<=to-360):(h>=from&&h<=to))mask[n]=1
  }
  for(let pass=0;pass<3;pass++){
    const next=mask.slice()
    for(let y=1;y<rows-1;y++)for(let x=1;x<cols-1;x++){
      const n=y*cols+x
      if(mask[n]||!under[n])continue
      let near=0
      for(let j=-1;j<=1;j++)for(let i=-1;i<=1;i++)near+=mask[n+j*cols+i]
      if(near>=5)next[n]=1
    }
    mask=next
  }
  return mask
}

export function elevation(s,id,n,turf,window,smoke,file,home){
  if(measures[file])Object.assign(home,measures[file])
  const [ox,oy]=home.pivot
  const [cols,rows]=home.size??[240,248]
  const scene=rgba(file,cols,rows)
  const omit=home.cable??home.trim
  const {roof,bare=[],glass=[],lanterns=[],fire=[],crag=[],plain=[]}=home
  const tiles=tiled(scene,cols,rows,roof,home.tiles,home.door)
  s.frame(id);turf(home.radius??47)
  const [sx,sy]=scales(home)
  const [u,v]=home.door??home.pivot
  const xs=axis(home,0).sample(cols),ys=axis(home,1).sample(rows)
  for(const [dy,y] of ys)for(const [dx,x] of xs){
    const i=4*(y*cols+x),opacity=scene[i+3]
    if(!opacity||omit&&inside(x,y,omit))continue
    if(home.matte && y>=home.matte.from && scene.readUIntBE(i,3)===home.matte.color)continue
    const light=scene[i]*.54+scene[i+1]*.40+scene[i+2]*.06
    // Pale plaster and limestone inside a window's outline stay wall: a
    // lit pane is saturated warm light or white-hot at its centre.
    const r=scene[i],g=scene[i+1],b=scene[i+2],high=Math.max(r,g,b)
    const plaster=high-Math.min(r,g,b)<high*.22&&light>150&&light<235
    // A pane painted dark carries its own threshold as a sixth value, so
    // that its glass lights while the frame around it stays dark.
    const sheet=plaster?null:glass.find(([u,v,w,h,d])=>Math.abs(x-u)<w&&Math.abs(y-v-d*(x-u))<h)
    const pane=!!sheet
    const lamp=lanterns.some(([u,v])=>(x-u)**2+(y-v)**2<24)
    const top=((tiles?tiles[y*cols+x]===1:roof.some(p=>inside(x,y,p)))||plain.some(p=>inside(x,y,p)))&&!bare.some(p=>inside(x,y,p))
    // A negative value lights the dark holes behind a lattice or a grille
    // instead, and the bars before them stay dark.
    const bright=sheet?.[5]??home.bright??(n===1&&pane?99:128)
    const flame=fire.some(([u,v,w,h])=>((x-u)/w)**2+((y-v)/h)**2<1)
    // A crag beside the building holds snow on its ledges, not as a roof.
    s.exposed=top?true:!bare.some(p=>inside(x,y,p))&&crag.some(p=>inside(x,y,p))?4:false
    if(opacity>=216){
      if((pane&&(bright<0?light<=-bright:light>bright))||(lamp&&light>118))s.exposed=2
      if(flame&&light>92)s.exposed=3
    }
    if(Math.abs(dx)>=s.pivot[0]*.5||dx>=(s.w-s.pivot[0])*.5||dy<=-s.pivot[1]*.5||dy>=(s.h-s.pivot[1])*.5)throw Error('Clipped '+file+' at '+[dx,dy])
    s.speck(dx,dy,scene.readUIntBE(i,3),opacity)
  }
  s.exposed=false
  furnish(s,home,local)
  s.exposed=false
  let fit=null
  if(home.door){
    const width=Math.floor(home.door[2]*sx*4)*.25
    const height=home.door[3]*sy,slope=home.door[4]*sy/sx
    const door=(x,z)=>[(u-ox)*.5+x,(v-oy)*.5-slope*x-z]
    if(s.rear)(home.back??(s.culture===0?lattice:balcony))(s,door,width,height,n,window,slope)
    else s.entrances.register(s,door,width,t=>height-(home.arch??0)*sy*(t/width)**2,n,id)
    fit={door,width,slope}
  }
  for(const [x,y] of glass.concat(lanterns,fire))window(...local(home,[x,y]))
  for(const [x,y] of home.chimneys??(home.chimney?[home.chimney]:[])){
    const [a,b]=local(home,[x,y])
    smoke(a,b-2)
  }
  return fit
}
// Project a recessed window and a planter into the measured opening of
// the far elevation. Keep the two-storey silhouette and its original trim.
function balcony(s,at,w,h,n,window){
  const wood=[0x884331,0x353461,0x603028,0xa42331][n]
  const ink=0x312232
  const sill=Math.floor(h*.38)
  const bar=(x,y,u,z,c)=>s.stroke(...at(x,y),...at(u,z),c)
  for(let i=-Math.floor(w);i<=w;i+=.5){
    bar(i,1,i,h,ink)
    if(Math.abs(i)<w-1){
      bar(i,2,i,sill+1,wood)
      s.illuminated(()=>bar(i,sill+1,i,h-2,Math.abs(i)>.6?0xecac61:0x502e31))
    }
    if(i%3===0)bar(i,sill+1,i,h-1,ink)
  }
  bar(-w,h*.72,w,h*.72,ink)
  bar(-w,1,w,1,0x49302a)
  bar(-w,2,w,2,0xf5c371)
  bar(-w-1,sill,w+1,sill,ink)
  bar(-w-2,sill+1,w+2,sill+1,0xf9cb85)
  for(let j=-Math.floor(w);j<w;j++){
    const [u,v]=at(j,sill)
    s.line(u,v,u,v-(j*j%3)-1,0x375124)
    s.dot(u,v-(j*j%3)-.5,j%3===1?0xf35235:0x87a536)
    if(j%3===0)s.speck(u,v-(j*j%3)-1,0xffe98a)
  }
  window(...at(0,h*.72))
}
