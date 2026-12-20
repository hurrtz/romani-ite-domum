import {canvas,furled as reef} from './sailcloth.mjs'
import {skiff,hamper} from './fishing.mjs'
import { palette } from './pixels.mjs'
import {Stage} from './stage.mjs'
import {backbone,span,stepMast} from './shipwright.mjs'
import {boards,sailor,fittings,seams,carving,steering,strakes} from './deck.mjs'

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
  const build=type===5||small?progress:1
  const rigged=type===6?progress:1, unfurled=type===7?progress:1
  const bare=type===5||rigged<.045, furled=[0,2,4,6,8].includes(type)
  const size=small?35:merchant?53:preview?52:69
  const beam=small?13:merchant?19:24
  const height=small?8:merchant?14:18
  const cosine=Math.cos(angle), sine=Math.sin(angle)
  const colour=paint[heritage], accent=heritage===3?paint[2]:colour
  const nordic=heritage===2, sahel=heritage===1, jade=heritage===3
  const cabin=!small && !bare && !nordic
  const rail=small?4:6
  // The axis and beam are vertical-plane lengths in a 2:1 projection.
  const at=(u,v,z)=>[u*cosine-v*sine,(u*sine+v*cosine)*.49-z]
  // A broad transom on the trading vessels, fine ends on a longship.
  const taper=u=>{
    const f=u/size
    const shoulder=Math.pow(Math.max(0,1-Math.abs(f)**2.4),nordic?.82:.61)
    return (shoulder+(nordic?0:Math.min(0,f)**4*(small?.22:jade?.65:.47)))*(1-.14*f)
  }
  const sheer=u=>height+Math.pow(Math.abs(u/size),3.)*size*(nordic?.22:u<0?.045:sahel?.13:jade?.105:.145)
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
    const a=-size*.93,b=-size*.50,w=beam*.59
    const base=height+3, top=height+(large?18:14)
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

  if(build>.9&&!small)steering(s,at,plank,edge,size,small,colour)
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
  strakes(s,plank,edge,size,height,rail,small,heritage,colour,strips/(height+rail))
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
    if(nordic && !bare && d>0){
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
  const tie=bare||small?null:rig({s,heritage,type,frame,at,edge,size,beam,height,colour,small,merchant,large,furled,preview,rigged,unfurled})
  if(outside)outside()
  return tie
}
// Curved cloth is built from material coordinates. Seams, stripes and crests
// move with the cloth as the reflected light shifts across each inflated panel.
function rig({s,heritage,type,frame,at,edge,size,beam,height,colour,small,merchant,large,furled,preview,rigged,unfurled}){
  const jade=heritage===3, lateen=heritage===1, nordic=heritage===2
  const head=small?61:merchant?106:preview?103:128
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
    const triangle=variant===1, fan=variant===3
    const turn=wave(frame)*1.25
    if(furled){
      const tack=span(rigged,top?.58:.785,top?.785:.96)
      if(tack<=0)return
      if(tack<1){
        const lift=at(0,0,height+10)[1]-y
        s.line(x,y,x,y+lift*(1-tack)+6,rope)
        y+=lift*(1-tack)
      }
      reef(s,x,y,w,fan?colour:linen,small)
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
      const fullness=(bulge*.62+turn*.82+wavelet*1.25)*Math.sin(Math.PI*t)
      let span=mix(.86,1,t)*w
      let pos=x+(u-.49)*span
      let drop=t*h+(0.5-u)*w*.15+(t*t)*2.5*Math.sin(Math.PI*u)
      if(triangle){
        span=w*(.035+.965*t)
        pos=x+(.30-t*.40)*w+(u-.5)*span
        drop=t*h+(u-.5)*8*t
      }else if(fan){
        span=w*(.7+.3*Math.sin(t*2.15))
        pos=x+(u-.4)*span+Math.sin(t*4.2)*3
        drop=t*h+(0.5-u)*w*(.38-.23*t)
      }
      return [pos+fullness, y+drop]
    }
    const inkLine=(a,b,c)=>s.line(...a,...b,c)
    canvas(s,tx,w,h,top,variant,colour,bronze,frame,unfurled)
    if(!small)seams(s,tx,w,h,top,variant,colour,linen)
    if(fan){
      for(let k=1;k<7;k++){
        if(!top&&k>2&&k<5)continue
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
    if(aft)sail(x-1,y+11,preview?24:33,Math.round(h*.37),true)
    else if(large&&!lateen&&!jade&&!nordic){
      sail(x,y+12,Math.round(size*.65),Math.round(h*.217),true)
      sail(x+2,y+h*.325,Math.round(size*.92),Math.round(h*.31),false)
    }else{
      const width=small?34:Math.round((nordic?1.18:lateen?1.21:1.04)*size)
      const tall=small?28:Math.round((lateen?.48:nordic?.42:.43)*h)
      const centre=x+(lateen?1:2)
      sail(centre,y+(small?12:jade?24:17),width,tall,false)
    }
  }
  return tie
}
