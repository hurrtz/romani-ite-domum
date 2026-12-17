import {rgba} from './source.mjs'

// A selected frame for each shore. All positions are in the native 240×248
// illustration until the final half-pace projection into the building bank.
// Trace the eaves, leave the flue proud of the snow, pick out panes behind
// their glazing bars and make the original door open at its own sill.
const homes=[
  {
    name:'aur',pivot:[113,183],chimney:[145,10],door:[179,205,6.6,25,.4],
    roof:[[41,74,127,28,216,67,216,72,126,101,41,77],[3,128,45,95,85,146,60,158,3,132]],
    bare:[[135,6,155,6,155,39,146,46,135,41]],
    glass:[[34,168,6,10,.5],[104,179,6,9,.5],[73,103,6,9,.5],[105,115,5,8,.5],[153,110,5,7,-.48],[186,101,5,7,-.48],[154,176,3,5,0]]
  },{
    name:'saffron',pivot:[109,179],chimney:[147,8],door:[149,206,7,28,.37],
    roof:[[20,89,52,77,93,76,122,93,93,122],[55,45,115,36,151,53,97,72,65,58],[27,148,52,139,68,148,50,157],[97,72,165,47,190,60,121,84]],
    bare:[[138,4,158,4,158,52,148,57,138,52]],
    glass:[[80,172,7,11,.46],[42,140,6,4,.46],[161,101,8,7,-.4]]
  },{
    name:'fjord',pivot:[114,187],chimney:[104,6],door:[170,211,8.5,26,.42],
    roof:[[31,79,79,23,177,54,136,121,33,83],[183,55,223,81,223,86,184,60,137,123,136,120]],
    bare:[[94,2,114,2,114,52,104,58,94,53]],
    glass:[[70,114,9,10,.46],[70,172,9,10,.46],[174,118,9,9,-.47],[174,83,5,4,-.54],[26,117,3,6,.45]]
  },{
    name:'jade',pivot:[117,179],chimney:[144,13],door:[174,192,8,22,.39],
    roof:[[67,82,91,59,101,44,114,43,133,29,152,34,168,44,197,58,219,59,202,73,137,101,126,100,66,79],[20,94,38,96,72,82,85,99,81,129,64,139,51,133,33,111],[101,37,136,62,132,95,83,80,74,76]],
    bare:[[134,9,155,9,155,47,145,54,134,48]],
    glass:[[48,150,6,7,.54],[99,163,6,9,.45],[116,170,6,9,.45],[97,114,6,8,.45],[113,121,6,8,.45]],
    lanterns:[[26,125],[135,121],[150,170],[212,149],[213,90]]
  }
]

function inside(x,y,polygon){
  let hit=false
  for(let i=0,j=polygon.length-2;i<polygon.length;j=i,i+=2){
    const u=polygon[i],v=polygon[i+1],a=polygon[j],b=polygon[j+1]
    if((v>y)!==(b>y)&&x<u+(y-v)*(a-u)/(b-v))hit=!hit
  }
  return hit
}

export function courtyard(s,id,n,turf,window,smoke){
  const home=homes[n]
  const [ox,oy]=home.pivot
  const scene=rgba('homes/'+home.name+'.png',240,248)
  const {roof,bare,glass,lanterns=[]}=home
  s.frame(id);turf(47)
  for(let y=0;y<248;y++)for(let x=0;x<240;x++){
    const i=4*(y*240+x),opacity=scene[i+3]
    if(!opacity)continue
    const light=scene[i]*.54+scene[i+1]*.40+scene[i+2]*.06
    const pane=glass.some(([u,v,w,h,d])=>Math.abs(x-u)<w&&Math.abs(y-v-d*(x-u))<h)
    const lamp=lanterns.some(([u,v])=>(x-u)**2+(y-v)**2<24)
    const top=roof.some(p=>inside(x,y,p))&&!bare.some(p=>inside(x,y,p))
    const bright=n===1&&pane?99:128
    s.exposed=opacity>=216&&((pane&&light>bright)||(lamp&&light>118))?2:top
    s.speck((x-ox)*.5,(y-oy)*.5,scene.readUIntBE(i,3),opacity)
  }
  s.exposed=false
  const [u,v,width,height,slope]=home.door
  const door=(x,z)=>[(u-ox)*.5+x,(v-oy)*.5-slope*x-z]
  if(s.rear) balcony(s,door,width,height,n,window)
  else s.entrances.register(s,door,width,()=>height,n,id)
  for(const [x,y] of glass.concat(lanterns))window((x-ox)*.5,(y-oy)*.5)
  const [x,y]=home.chimney
  smoke((x-ox)*.5,(y-oy)*.5-2)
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
