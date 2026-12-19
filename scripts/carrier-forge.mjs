// A wardrobe test for the offline viewer. Try the same three residents
// as smiths without changing the game's workshop crews or hiring rules.
import {Stage,poses} from '../artwork/stage.mjs'
import {palette} from '../artwork/pixels.mjs'
import {key,request} from '../artwork/folk.mjs'
import {hammer,stake,strap} from '../artwork/forge.mjs'
import {at} from '../artwork/yard.mjs'
import {paint,designs} from '../artwork/carriers/costume.mjs'
import {poseFor} from '../artwork/carriers/road.mjs'
import {local} from '../artwork/carriers/ink.mjs'

const hide=palette('281923 45212b 663138 86412f ae6039 d99250')

// A bib tied at the shoulder and a leather skirt over the working side of
// the tunic. Let the depth of the folded arms decide where it is visible.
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

export function forgeTrial(people,prior){
  const s=new Stage(60,55,8,3,[24,43])
  for(const [id,cut] of designs.entries())for(let f=0;f<8;f++){
    const cell=id*8+f
    s.frame(cell)
    const p=poseFor(id,key(request(0,id,0,poses.strike,f)))
    if(prior)people(s,id*448+poses.strike*64+f,cell)
    else{
      const ink=paint(p,cut)
      apron(ink,p,cut)
      s.fine(()=>ink.stamp(s))
    }
    at(s,12,9,()=>stake(s))
    strap(s,[16,-8],.97-.2*(f>=5),.2+.65*(f>=5))
    // Project the shaft through both wrists, then put the fingers back
    // over the handle. The hammer meets the iron on frame five.
    const [x,y]=p.R.hand,[u,v]=p.L.hand
    const keep=[]
    for(const [a,b] of [[x,y],[u,v]])for(let j=-2;j<=2;j++)for(let i=-2;i<=2;i++){
      const k=1+(s.y+86+Math.round(b)+j)*s.stride+4*(s.x+48+Math.round(a)+i)
      if(s.data[k+3])keep.push([k,s.data.readUInt32BE(k)])
    }
    const tip=[[11,-24],[11,-32],[8.5,-37.5],[13,-29],[17,-16],[16,-10],[16,-15],[14,-19]][f]
    hammer(s,[(x-(f===2?1.5:0))/2,y/2],tip,f===5?.017:-1)
    if(f===6)s.fine(()=>{
      for(const [a,b] of [[11,-23],[21,-28],[43,-29],[50,-24],[53,-20]]){
        s.line(a,b,a+(a>32?2:-2),b-1,0xf38728)
        s.dot(a,b,0xffdc5d)
      }
    })
    for(const [k,value] of keep)s.data.writeUInt32BE(value,k)
  }
  return s
}
