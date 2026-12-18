import {rgba} from './source.mjs'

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

// Enlarge short facades around their existing sill. Keep the plot and
// approach fixed, and snap every attachment to the same half-unit grid.
// The great hall and the occupied ramparts have their own fitted masonry.
export function scales(home){
  if(!home.door||home.shore||home.watch||home.axle?.length>2)return [1,1]
  if(home.scale)return home.scale
  const [,,width,height]=home.door
  const sy=Math.max(1,Math.min(1.58,26/height))
  return [Math.min(1.18,Math.max(1,Math.min(7.5/width,sy),1+(sy-1)*.27)),sy]
}

export function local(home,point){
  const scale=scales(home),anchor=home.door??home.pivot
  return point.map((v,i)=>Math.round(anchor[i]-home.pivot[i]+(v-anchor[i])*scale[i])*.5)
}

// Sample backwards from the enlarged canvas. Nearest neighbour keeps
// the source palette intact even at the edge of a window or a snow mask.
function axis(size,scale,origin,anchor){
  const start=Math.round(anchor-origin+(-.5-anchor)*scale+.5)
  const end=Math.round(anchor-origin+(size-.5-anchor)*scale+.5)
  return Array.from({length:end-start},(_,i)=>{
    const at=i+start
    return [at*.5,Math.min(size-1,Math.max(0,Math.round(anchor+(at+origin-anchor)/scale)))]
  })
}

export function elevation(s,id,n,turf,window,smoke,file,home){
  const [ox,oy]=home.pivot
  const [cols,rows]=home.size??[240,248]
  const scene=rgba(file,cols,rows)
  const omit=home.cable??home.trim
  const {roof,bare=[],glass=[],lanterns=[],fire=[]}=home
  s.frame(id);turf(home.radius??47)
  const [sx,sy]=scales(home)
  const [u,v]=home.door??home.pivot
  const xs=axis(cols,sx,ox,u),ys=axis(rows,sy,oy,v)
  for(const [dy,y] of ys)for(const [dx,x] of xs){
    const i=4*(y*cols+x),opacity=scene[i+3]
    if(!opacity||omit&&inside(x,y,omit))continue
    if(home.matte && y>=home.matte.from && scene.readUIntBE(i,3)===home.matte.color)continue
    const light=scene[i]*.54+scene[i+1]*.40+scene[i+2]*.06
    const pane=glass.some(([u,v,w,h,d])=>Math.abs(x-u)<w&&Math.abs(y-v-d*(x-u))<h)
    const lamp=lanterns.some(([u,v])=>(x-u)**2+(y-v)**2<24)
    const top=roof.some(p=>inside(x,y,p))&&!bare.some(p=>inside(x,y,p))
    const bright=home.bright??(n===1&&pane?99:128)
    const flame=fire.some(([u,v,w,h])=>((x-u)/w)**2+((y-v)/h)**2<1)
    s.exposed=top
    if(opacity>=216){
      if((pane&&light>bright)||(lamp&&light>118))s.exposed=2
      if(flame&&light>92)s.exposed=3
    }
    if(Math.abs(dx)>=104||dy<=-184||dy>=56)throw Error('Clipped '+file+' at '+[dx,dy])
    s.speck(dx,dy,scene.readUIntBE(i,3),opacity)
  }
  s.exposed=false
  let fit=null
  if(home.door){
    const width=Math.floor(home.door[2]*sx*4)*.25
    const height=home.door[3]*sy,slope=home.door[4]*sy/sx
    const door=(x,z)=>[(u-ox)*.5+x,(v-oy)*.5-slope*x-z]
    if(s.rear)(home.back??balcony)(s,door,width,height,n,window,slope)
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
