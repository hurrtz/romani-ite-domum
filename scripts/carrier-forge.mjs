// A wardrobe test for the offline viewer. Try the same three residents
// as smiths without changing the game's workshop crews or hiring rules.
import {Sheet,palette} from '../artwork/pixels.mjs'
import {swing,beats,impact,shaft,face} from './forge-swing.mjs'
import {paint} from '../artwork/carriers/costume.mjs'
import {wardrobe} from '../artwork/carriers/wardrobe.mjs'
const designs=wardrobe[0]
import {local,flatPalette} from '../artwork/carriers/ink.mjs'

const hide=flatPalette('281923 45212b 663138 86412f ae6039 d99250')

// A bib tied at the shoulder and a leather skirt over the working side of
// the tunic. Let the depth of the moving arms decide where it is visible.
function apron(r,p,cut){
  r.group=13
  const shoulder=local(p.base,p.Rs),belt=local(p.waist,p.Rp),hip=local(p.hips,p.Rp)
  const rows=[]
  for(let i=0;i<=10;i++){
    const u=i/5-1,fold=1-u*u,w=u*cut.girth
    const end=hip(10*w,-16+Math.abs(u),10+5*fold+(i%2))
    const row=[shoulder(5*w,8,7.3+2*fold),belt(8*w,0,6+4*fold),hip(9*w,-2,7+4*fold),end]
    rows.push(row.map(v=>[...v,.14-.6*u-.18*(i%2)]))
    if(i===0||i===10){
      r.cord(shoulder(6*w,13,3),row[0],1.35,hide)
      r.ball(row[0],1.3,1.3,1.3,0xffcb65)
    }
    if(!i)continue
    for(let j=0;j<3;j++){
      const a=rows[i-1],b=rows[i]
      r.triangle(a[j],b[j],a[j+1],hide)
      r.triangle(b[j],a[j+1],b[j+1],hide)
    }
    r.cord(rows[i-1][1],row[1],1.2,hide[0])
    r.cord(rows[i-1][3],row[3],.65,hide[1])
  }
}

const [edge,coal,iron,steel,glint,shine]=palette('251c2b 363045 5d5364 978b8c d9c9ae fff2cc')
const [wood,bark,oak,honey]=palette('4b2531 76332b a4512e eda451')
const [fire,copper,hot,white]=palette('ac3621 f67124 ffc746 fff3aa')

// A tall, iron-bound stump. The horn extends to the right of the flat.
function anvil(s){
  const [x,y]=impact
  s.ellipse(x,2,21,5,0x231e21,100)
  s.ellipse(x,1,14,4,edge)
  s.rect(x-14,-19,29,21,edge)
  for(let i=-13;i<=13;i++){
    const c=i%5===0?wood:i>7?bark:i<0&&i%3===0?honey:oak
    s.line(x+i,-18,x+i,Math.round(4-i*i/58),c)
  }
  for(const z of [-14,-4]){
    for(let i=-13;i<=13;i++){
      const t=z-Math.round(i*i/64)
      s.line(x+i,t,x+i,t+3,edge)
      s.line(x+i,t+1,x+i,t+2,i<-7?steel:i<3?iron:coal)
    }
    for(const i of [-10,-2,7])s.dot(x+i,z+1-Math.round(i*i/64),glint)
  }
  s.ellipse(x,-19,14,4,edge)
  s.ellipse(x,-19,13,3,oak)
  s.poly([[25,-17],[26,-20],[32,-23],[32,-26],[24,-28],[23,-33],[51,-33],[50,-28],
    [43,-26],[43,-23],[49,-20],[49,-17]],iron,edge)
  s.poly([[43,-30],[50,-32],[50,-28],[43,-26],[43,-23],[49,-20],[49,-18],[43,-18],[40,-21]],coal)
  s.line(26,-29,41,-29,steel)
  s.line(27,-20,32,-22,glint)
  s.line(32,-25,32,-23,steel)
  s.line(26,-19,43,-19,steel)
  s.poly([[50,-32],[63,-31],[60,-29],[51,-26]],steel,edge)
  s.line(51,-31,59,-31,glint)
  s.poly([[23,-33],[27,-35],[49,-35],[51,-33],[50,-31],[24,-31]],steel,edge)
  s.line(24,-33,49,-33,glint)
  s.line(25,-32,41,-32,shine)
  // Top of the billet coincides with the tool's bottom face at contact.
  s.rect(x-9,y,19,4,fire)
  s.line(x-9,y+2,x+8,y+2,copper)
  s.line(x-8,y+1,x+8,y+1,hot)
  s.line(x-6,y,x+6,y,white)
}

function tongs(s,hand){
  const [x,y]=hand
  for(const sign of [-1,1]){
    const a=[x-3,y-1+sign*2],b=[22,-38],c=[26,-35-sign*2]
    s.line(a[0],a[1]+1,b[0],b[1]+1,edge)
    s.line(...a,...b,steel)
    s.line(...b,...c,edge)
    s.line(c[0],c[1],29,c[1]+1,iron)
  }
  s.rect(21,-39,3,3,edge)
  s.dot(22,-38,glint)
}

function hammer(s,{grip,eye,angle}){
  // Sample the rigid tool on one grid. A bright chamfer belongs to its
  // face and must never detach into a second line when the head turns.
  const a=Math.cos(angle),b=Math.sin(angle)
  const left=Math.floor(Math.min(grip[0],eye[0])-11),right=Math.ceil(Math.max(grip[0],eye[0])+11)
  const top=Math.floor(Math.min(grip[1],eye[1])-11),bottom=Math.ceil(Math.max(grip[1],eye[1])+11)
  for(let y=top;y<=bottom;y++)for(let x=left;x<=right;x++){
    const dx=x-eye[0],h=(eye[1]-y)/Math.sqrt(.75)
    const u=dx*a+h*b,v=dx*b-h*a
    if(u>=-shaft-5&&u<=0&&Math.abs(v)<2.05)
      s.dot(x,y,Math.abs(v)>1.16||u<-shaft-4?edge:v<0?honey:oak)
    if(v<-7||v>face+.0001)continue
    const width=v<-2?4+.36*(v+2):v<4?3.9-.16*v:4.3
    if(Math.abs(u)>width)continue
    let colour=u<-1?steel:u<1?iron:coal
    if(v<-3.5)colour=u<.8?steel:iron
    if(v>3)colour=v<4.4?coal:v<5.6?steel:v<6.65?glint:shine
    if(Math.abs(u)<1.3&&Math.abs(v)<1.2)colour=u<0?honey:wood
    if(v<-6||v>face-.84||Math.abs(u)>width-1.05)colour=edge
    s.dot(x,y,colour)
  }
}

function sparks(s,f){
  // Flecks leave the struck surface and fall away with gravity.
  if(f>6)return
  const t=f/24,[x,y]=impact
  for(let i=0;i<11;i++){
    const sign=i%3?-1:1,speed=33+(i*29)%65
    const a=x+sign*(3+speed*t),b=y-(48+(i*47)%74)*t+325*t*t
    if(b>y)continue
    s.line(a-sign,b+1,a,b,f<3?hot:copper)
    if(f<3)s.dot(a,b,white)
  }
}

export function forgeTrial(){
  const s=new Sheet(108,124,8,3*beats/8,[32,108])
  for(const [id,cut] of designs.slice(0,3).entries())for(let f=0;f<beats;f++){
    s.frame(id*beats+f)
    const strike=swing(id,f),p=strike.p
    s.ellipse(0,1,18,5,0x231e21,94)
    const ink=paint(p,cut)
    apron(ink,p,cut)
    ink.stamp(s)
    anvil(s)
    tongs(s,p.L.hand)
    hammer(s,strike)
    ink.stamp(s,[10,11])
    sparks(s,f)
  }
  s.checkFrames('forge')
  return s
}
