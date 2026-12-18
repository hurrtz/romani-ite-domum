import {skiff,hamper} from './fishing.mjs'
import { palette } from './pixels.mjs'
import {Stage} from './stage.mjs'
import {backbone,span,stepMast} from './shipwright.mjs'
import {boards,sailor,fittings,seams,carving} from './deck.mjs'

// A projected wooden hull with a raised bow, sheer strakes and deck furniture.
// One function draws the fishing boat, the trading vessel and all yard stages.
const ink=0x291e32, gold=0xffce61, light=0xfff6bb, rope=0x503038
const cedar=palette('352333 552833 74332a 8e4632 b75c31 da843b f4ae55 ffd286')
const linen=palette('5d393a 955344 b37550 db9d5a f4bb6a ffd882 fff1b4 fffff0')
const bronze=palette('522932 7b3830 9f5832 c8813d e19a43 ffb954 ffe672 fff7b7')
const paint=[
  palette('44213b 612236 852833 a33330 ca4329 e65f32 fd8b42 ffc251'),
  palette('242239 2b2655 3c3779 464793 535dba 747cde a4aff4 e7d7f8'),
  palette('13273a 152f45 174964 1c5d72 217e88 33a89e 6cd0b4 b5f0c3'),
  palette('451f38 621d33 802536 ab2c30 c03b24 e05c2b f38332 ffb535')
]
const clamp=(x,lo,hi)=>Math.max(lo,Math.min(x,hi))
const wave=f=>Math.sin(f*Math.PI*2/8)
const mix=(a,b,t)=>a+(b-a)*t

export function model(s,heritage,type) {
  // The crossing panel uses the same artists and rig at a smaller scale.
  const source=new Stage(160,176,1,1,[80,128])
  source.embed=true
  hull(source,heritage,type,-.5,2,true)
  for(let y=0;y<176;y++)for(let x=0;x<160;x++){
    const i=(y*2+1)*source.stride+1+(x*2+1)*4
    if(source.data[i+3])s.dot(x-80,y-128,source.data.readUIntBE(i,3),source.data[i+3])
  }
}

export function hull(s,heritage,type,angle,frame,preview=false,progress=1){
  const small=type<=2||type===8, merchant=type===3||type===4, large=type>=5&&type<=7
  const build=type===5?progress:1
  const rigged=type===6?progress:1, unfurled=type===7?progress:1
  const bare=type===5||rigged<.045, furled=[0,2,4,6,8].includes(type)
  const size=small?35:merchant?53:preview?52:69
  const beam=small?10:merchant?16:21
  const height=small?8:merchant?14:18
  const cosine=Math.cos(angle), sine=Math.sin(angle)
  const colour=paint[heritage], accent=heritage===3?paint[2]:colour
  const nordic=heritage===2, sahel=heritage===1, jade=heritage===3
  const cabin=!small && !bare && !nordic
  const rail=small?4:6
  // The axis and beam are vertical-plane lengths in a 2:1 projection.
  const at=(u,v,z)=>[u*cosine-v*sine,(u*sine+v*cosine)*.49-z]
  const taper=u=>Math.pow(Math.max(0,1-Math.pow(Math.abs(u/size),2.3)),nordic?.78:.61)
  const sheer=u=>height+Math.pow(Math.abs(u/size),3.7)*size*(nordic?.25:sahel?.2:jade?.14:.18)
  const edge=(u,d,z=0)=>at(u,beam*d*taper(u),sheer(u)+z)
  const segment=(a,b,c)=>s.line(...a,...b,c)
  const polygon=(points,c,border=c)=>s.poly(points,c,border)
  const line=(u,v,z,p,q,h,c)=>segment(at(u,v,z),at(p,q,h),c)
  const railLine=(start,end,d,z,c)=>{
    for(let i=start;i<end;i++)segment(edge(i,d,z),edge(i+1,d,z),c)
  }
  function barrel(x,y,r){
    s.ellipse(x,y,r,Math.round(r*.4),ink)
    s.rect(x-r,y-2*r,2*r+1,2*r,ink)
    for(let i=-r+1;i<r;i++){
      s.line(x+i,y-2*r+1,x+i,y-1,cedar[i<0?5:3])
    }
    for(const dy of [-1,-2*r+2]){
      s.line(x-r+1,y+dy,x+r-1,y+dy,rope);s.line(x-r+1,y+dy,x-1,y+dy,0xaa9580)
    }
    s.ellipse(x,y-2*r,r,Math.round(r*.5),ink)
    s.ellipse(x,y-2*r,r-1,Math.round(r*.3),cedar[6])
    s.dot(x+1,y-2*r,woodTone)
  }
  const woodTone=cedar[2]

  if(build<1)backbone(s,at,plank,edge,size,build)
  const deckEnd=Math.round(mix(-size,size,span(build,.68,.94)))
  const strips=span(build,.385,.865)*(height+rail)

  // Far gunwale. The near side later conceals sailors below the waist.
  for(let i=-size;i<deckEnd;i++){
    const a=edge(i,-1,rail)
    const b=edge(i+1,-1,rail)
    polygon([a,b,edge(i+1,-1,-1),edge(i,-1,-1)],cedar[Math.abs(i)%6===1?2:4])
    segment(a,b,ink)
  }
  railLine(-size,deckEnd,-1,rail-1,cedar[7])
  for(let i=-size;i<deckEnd;i++){
    const a=edge(i,-1), b=edge(i+1,-1), c=edge(i+1,1), d=edge(i,1)
    polygon([a,b,c,d],cedar[(i+size)%5===0?3:(Math.abs(i)%7<3?5:6)])
    if((i+size)%5===0)segment(a,d,cedar[4])
  }
  for(const d of [-1,1])railLine(-size,deckEnd,d*.72,1,cedar[3])
  for(let i=-size+6;i<deckEnd-4;i+=small?7:10){
    const w=beam*taper(i)
    line(i,-w,sheer(i)+1,i,w,sheer(i)+1,ink)
    line(i,-w,sheer(i)+2,i,w,sheer(i)+2,cedar[7])
    if(bare){
      for(const d of [-1,1])line(i,d*w,sheer(i),i,d*w,sheer(i)+10,cedar[2])
    }
  }

  function cabinHouse(){
    const a=-size*.87,b=-size*.53,w=beam*.52
    const base=height+3, top=height+(large?20:17)
    const side=[at(a,w,base),at(b,w,base),at(b,w,top),at(a,w,top)]
    polygon(side,cedar[3],ink)
    const short=sine>0?b:a
    polygon([at(short,w,base),at(short,-w,base),at(short,-w,top),at(short,w,top)],cedar[4],ink)
    for(let i=a+2;i<b-2;i+=5){
      line(i,w,base+2,i,w,top-1,ink)
      for(let j=1;j<=3;j++)line(i+j,w,base+5,i+j,w,top-2,j===1?0xffdb73:0xdd7235)
    }
    for(let i=-w+2;i<w;i+=4)line(short,i,base+2,short,i,top-1,cedar[2])
    const ridge=top+(sahel?3:jade?9:6)
    for(let u=a-3;u<=b+3;u++){
      const n=(u-a+3)/(b-a+6), curl=jade?Math.pow(2*n-1,4)*6:0
      const shade=sahel && Math.round(u-a)%6<2?linen:accent
      const row=Math.round(u-a+3)%4
      line(u,-w-3,top+curl,u,0,ridge+curl,shade[row===0?3:5])
      line(u,0,ridge+curl,u,w+3,top+curl,shade[row===0?2:4])
      line(u,w+3,top+curl,u,w+3,top+curl-2,ink)
      line(u,w+3,top+curl-1,u+1,w+3,top+curl-1,shade[6])
    }
    line(a-2,0,ridge+1,b+2,0,ridge+1,gold)
  }

  let outside
  if(!bare){
    if(cabin && rigged>.075)cabinHouse()
    if(small){
      barrel(...at(-23,1,sheer(-23)),4)
      outside=skiff(s,heritage,type,at,frame)
      hamper(s,at)
    } else {
      if(rigged>.112)fittings(s,at,size,height,large)
      if(rigged>.14)barrel(...at(19,5,sheer(19)),5)
      if(rigged>.16)barrel(...at(25,2,sheer(25)),4)
      if(type!==6){
        sailor(s,heritage,2,at,sheer,size,merchant&&!nordic?size*.54:-size*.32,9,frame,true,large&&!nordic)
        if(large||nordic)sailor(s,heritage,3,at,sheer,size,size*.59,6,frame,false)
        if(nordic&&!merchant)sailor(s,heritage,5,at,sheer,size,-size*.7,-2,frame,false)
      }
    }
  }

  // Rounded hull. The painted strakes taper into the water at either end.
  function plank(u,row,d=1){
    const ratio=u/size
    const keel=size*0.84*ratio
    const width=beam*taper(u)*(.58+.42*row)
    const bottom=-1+size*.06*ratio**4
    return at(mix(keel,u,row),d*width,mix(bottom,sheer(u)+rail,row))
  }
  for(let j=0;j<strips;j++){
    const r=j/(height+rail), v=(j+1)/(height+rail)
    const band=j>height-2 && j<height+3
    const end=Math.round(mix(-size,size,Math.min(strips-j,1)))
    for(let i=-size;i<end;i++){
      const texture=Math.floor((i+size+7*j)/18)%2
      let c=cedar[clamp(2+texture+Math.floor(r*2)-(j%4===0?2:0),0,6)]
      if(j===0)c=ink
      if(band && !bare)c=colour[clamp(2+texture+(j%3),1,6)]
      if(j===height-3)c=bare?cedar[6]:bronze[5]
      if(j===height+3)c=ink
      polygon([plank(i,r),plank(i+1,r),plank(i+1,v),plank(i,v)],c)
    }
  }
  if(build<.86)return
  for(const [z,c] of [[rail,ink],[rail-1,light],[rail-2,cedar[5]],[rail-3,cedar[3]]]){
    railLine(-size,deckEnd,1,z,c)
  }
  for(let i=-size+5;i<deckEnd-5;i+=7){
    const [x,y]=plank(i,.67)
    s.rect(x-1,y-1,3,2,ink)
    s.dot(x-1,y-1,sunTone())
  }
  if(build<.955)return
  boards(s,plank,edge,size,height,rail,small,bare)
  if(!small&&!bare) {
    for(let i=-size+14;i<size-10;i+=nordic?11:14){
      const [x,y]=plank(i,.68)
      if(nordic){
        s.ellipse(x,y,5,5,ink);s.ellipse(x,y,4,4,colour[3])
        s.line(x-3,y,x+3,y,gold);s.line(x,y-3,x,y+3,gold)
        s.ellipse(x,y,2,2,cedar[1]);s.dot(x,y,light)
      }else{
        s.rect(x-2,y-2,5,5,ink);s.rect(x-1,y-1,3,2,linen[4]);s.dot(x-1,y-1,light)
      }
    }
  }
  function sunTone(){return bare?cedar[5]:gold}
  for(let d of [-1,1]){
    const [x,y]=edge(d*size,d,rail)
    const [a,b]=plank(d*size,0)
    for(let i=-2;i<=2;i++)s.line(a+i,b,x+i,y-3,[ink,bronze[5],cedar[5],cedar[3],ink][i+2])
    s.line(x-2,y-3,x+2,y-3,ink)
    if(nordic && !bare){
      const up=small?12:19
      s.poly([[x-3,y],[x-3,y-up+5],[x+1,y-up],[x+d*8,y-up+1],[x+d*9,y-up+6],[x+2*d,y-up+6],[x+1,y]],bronze[4],ink)
      s.line(x-d,y-2,x-d,y-up+3,bronze[6])
      carving(s,x,y,d,small,colour)
    }else if(!small && d>0 && !bare){
      s.line(x-4,y,x+13,y-12,ink);s.line(x-4,y-1,x+13,y-13,bronze[6])
      s.line(x-2,y+5,x+12,y-11,cedar[2])
      s.ellipse(x+1,y-2,3,3,ink);s.ellipse(x+1,y-2,2,2,gold)
    }
  }
  const tie=bare?null:rig({s,heritage,type,frame,at,edge,size,beam,height,colour,small,merchant,large,furled,preview,rigged,unfurled})
  if(outside)outside()
  return tie
}
// Curved cloth is built from material coordinates. Seams, stripes and crests
// move with the cloth as the reflected light shifts across each inflated panel.
function rig({s,heritage,type,frame,at,edge,size,beam,height,colour,small,merchant,large,furled,preview,rigged,unfurled}){
  const jade=heritage===3, lateen=heritage===1, nordic=heritage===2
  const head=small?64:merchant?125:preview?104:139
  function streamer(x,y,long){
    const len=long?26:16
    for(let i=0;i<len;i++){
      const n=i/len
      const top=y+2+Math.round(1.7*n*wave(frame+i*.37))
      const hem=top+Math.round((long?8:6)*(1-n*.68))
      s.line(x-i,top,x-i,hem,colour[4])
      s.dot(x-i,top,colour[6]);s.dot(x-i,hem,colour[1])
      if((i===4||i===5)&&hem-top>3)s.line(x-i,top+1,x-i,hem-1,gold)
    }
  }
  function spar(x,y,h){
    s.rect(x-2,y,4,h+1,ink)
    s.line(x-1,y,x-1,y+h,cedar[6]);s.line(x,y,x,y+h,cedar[3])
    for(let z=8;z<h;z+=19){
      s.rect(x-2,y+z,4,2,rope);s.rect(x-1,y+z,2,1,bronze[5])
    }
    s.ellipse(x,y-1,2,2,ink);s.ellipse(x,y-1,1,1,bronze[6])
  }

  function sail(x,y,w,h,top,variant=heritage) {
    const triangle=variant===1, fan=variant===3, square=variant===2
    const turn=Math.round(wave(frame)*2)
    if(furled){
      const tack=span(rigged,top?.58:.785,top?.785:.96)
      if(tack<=0)return
      if(tack<1){
        const lift=at(0,0,height+10)[1]-y
        s.line(x,y,x,y+lift*(1-tack)+6,rope)
        y+=lift*(1-tack)
      }
      const drop=small?9:14
      for(let i=0;i<w;i++){
        const px=x-w*.5+i, v=y+drop-i*.17
        const shade=fan?colour:linen
        s.line(px,v-4,px,v+4,ink)
        s.line(px,v-3,px,v+3,shade[4]);s.line(px,v-2,px,v+1,shade[6])
        if(i%6===0)s.line(px,v-3,px+1,v+2,rope)
      }
      return
    }
    if(unfurled<1){
      // A reef opens from the yard down. The projection of the crest,
      // stays, fan and seams follows the length of the released cloth.
      h*=.05+.95*unfurled
    }
    const tx=(u,t)=>{
      const bulge=4.5*Math.sin(Math.PI*t)+3.0*Math.sin(Math.PI*u)
      const wavelet=Math.sin(6.283*u-frame*.785+t*1.6)
      const fullness=(bulge+turn*1.2 + wavelet*1.8)*Math.sin(Math.PI*t)
      let span=mix(.88,1,t)*w
      let pos=x+(u-.49)*span
      let drop=t*h+(0.5-u)*w*.15+(t*t)*2.5*Math.sin(Math.PI*u)
      if(triangle){
        span=w*(.1+.9*t)
        pos=x+(.4-t*.8)*w+(u-.5)*span
        drop=t*h+(1-u)*7*t
      }else if(fan){
        span=w*(.7+.3*Math.sin(t*2.15))
        pos=x+(u-.4)*span+Math.sin(t*4.2)*3
        drop=t*h+(0.5-u)*w*(.38-.23*t)
      }
      return [pos+fullness, y+drop]
    }
    const inkLine=(a,b,c)=>s.line(...a,...b,c)
    const cuts=Math.ceil(w)
    const segments=Math.ceil(h*.7)
    for(let j=0;j<segments;j++){
      const t=j/segments, v=(j+1)/segments
      for(let i=0;i<cuts;i++){
        const u=i/cuts, next=(i+1)/cuts
        const stripe=Math.floor(u*7)
        const border=(t<.066 || t>.92 || u<.05 || u>.95)
        const stitched=i%9===2||j%12===0
        let cloth=linen
        if(variant===0 && (border || (top&&u>.82)))cloth=colour
        if(triangle)cloth=border||u>.72?colour:linen
        if(square)cloth=stripe%2===0?colour:linen
        if(fan)cloth=border?bronze:colour
        const fold=Math.round(Math.sin(u*6.28+.3*wave(frame))*.8+Math.sin(t*Math.PI)*.65)
        let shade=clamp(4+fold+(u<.07?-1:0)+(stitched?-1:0),1,7)
        if(fan && j%6===0)shade=1
        if(triangle && (Math.floor((u+t*.5)*12)%2===0) && t>.81 && t<.89)cloth=colour
        const c=cloth[shade]
        s.poly([tx(u,t),tx(next,t),tx(next,v),tx(u,v)],c,c)
      }
    }
    // A stitched moulding on the spar, and a narrow dark hem.
    for(let i=0;i<cuts;i++){
      const a=i/cuts,b=(i+1)/cuts
      inkLine(tx(a,1),tx(b,1),ink)
      inkLine(tx(a,0),tx(b,0),ink)
    }
    for(let j=0;j<segments;j++){
      const a=j/segments,b=(j+1)/segments
      for(const side of [0,1])inkLine(tx(side,a),tx(side,b),ink)
    }
    if(!small)seams(s,tx,w,h,top,variant,colour,linen)
    if(fan){
      for(let k=1;k<7;k++){
        const a=tx(0,k/7), b=tx(1,k/7)
        inkLine(a,b,rope);s.line(a[0],a[1]-1,b[0],b[1]-1,colour[6])
        s.dot(a[0]-1,a[1],ink)
      }
    }
    const p0=tx(0,0),p1=tx(1,0),p2=tx(0,1),p3=tx(1,1)
    if(triangle){
      for(let k=0;k<3;k++)s.line(p2[0]-3+k,p2[1]+3,p1[0]+k,p1[1]-5,[ink,bronze[5],rope][k])
    }else{
      for(let k=0;k<3;k++)s.line(p0[0]-3,p0[1]-k,p1[0]+3,p1[1]-k,[ink,cedar[5],gold][k])
    }
    if(!top && !small && variant===0 && unfurled>.36){
      const [x0,y0]=tx(.43,.5), r=Math.max(2,Math.round(w*.12*unfurled))
      s.ellipse(x0,y0,r,r,colour[2]);s.ellipse(x0,y0,r-1,r-1,colour[4])
      s.ellipse(x0-1,y0-1,r-3,r-3,bronze[5])
      for(let i=0;i<10;i++){
        const dx=Math.cos(i*.628),dy=Math.sin(i*.628)
        s.line(x0+r*dx,y0+r*dy,x0+(r+3)*dx,y0+(r+3)*dy,colour[4])
      }
    }
    if(!top && !small && jade && unfurled>.54){
      const [x0,y0]=tx(.46,.51)
      s.poly([[x0,y0-10],[x0+7,y0],[x0,y0+10],[x0-7,y0]],bronze[5],bronze[3])
      s.poly([[x0,y0-6],[x0+4,y0],[x0,y0+6],[x0-4,y0]],colour[3])
      s.ellipse(x0,y0,1,2,light)
    }
    if(!small){
      for(let side of [-1,1]){
        const end=side<0?p2:p3
        const foot=edge(side*size*.65,1,5)
        s.line(...end,...foot,0x563137,196)
      }
    }
  }

  const masts=large && !nordic?[-size*.42,size*.12]:[size*.19]
  let tie
  for(const u of masts){
    const aft=u<0
    const h=Math.round(head*(aft?.78:1))
    const raised=span(rigged,aft?.34:.123,aft||nordic?.58:.34)
    if(!raised)continue
    if(raised<1){
      tie=stepMast(s,at,u,height+2,h,raised)
      continue
    }
    const [x,y]=at(u,0,h)
    const bottom=at(u,0,height+2)
    spar(x,y,Math.round(bottom[1]-y))
    if(!tie)tie=[x,y+8]
    for(const dir of [-1,1]){
      const target=edge(dir*size*.92,-1,6)
      s.line(x,y+8,...target,rope,225)
      if(!small && dir<0){
        const foot=edge(u-size*.24,.94,7)
        s.line(x,y+9,...foot,rope)
        for(let i=1;i<=9;i++){
          const a=.43+i*.048,low=mix(y+9,foot[1],a)
          s.line(mix(x,foot[0],a),low,x,low-2,cedar[3])
        }
      }
    }
    if(rigged>.93)streamer(x,y+1,!small&&!aft)
    if(aft)sail(x-1,y+17,preview?24:30,Math.round(h*.36),true)
    else if(large&&!lateen&&!jade&&!nordic){
      sail(x,y+12,Math.round(size*.54),Math.round(h*.20),true)
      sail(x+2,y+h*.325,Math.round(size*.88),Math.round(h*.29),false)
    }else{
      const width=small?26:Math.round((nordic?1.09:lateen?1.02:.91)*size)
      const tall=small?24:Math.round((lateen?.37:nordic?.394:.383)*h)
      const centre=x+(lateen?3:2)
      sail(centre,y+(small?12:jade?24:17),width,tall,false)
    }
  }
  return tie
}
