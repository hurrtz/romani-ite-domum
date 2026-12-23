import {appendFileSync} from 'node:fs'
import {at,sheet,shaft,ink,wood,oak,sun,light,steel,shine,tau,round,sin,cos,ease,mix,clamp} from './yard.mjs'
import {table} from './shopfloor.mjs'
import {wrap,smooth,keys,walking,person,rod} from './gestures.mjs'

// The exchange at nine pictures a second (owner, 2026-12-23). The packer ties
// the load down with five pulls, the seller writes the bill, the customer
// pays and goes off with the cart, both hands on its shafts.
const COUNT=240,HAUL=14
const indigo=0x293653,rope=0xedb568,red=0xcd3c2a
const axles=[]

function wheel(s,x,y,t){
  at(s,x,y,()=>s.fine(()=>{
    for(const [r,c] of [[12,ink],[11,steel],[10,wood],[9,sun],[8,ink],[7,oak]])s.ellipse(0,0,r,r,c)
    for(let i=0;i<7;i++){
      const a=i/7*tau+t
      s.line(0,0,9*cos(a),9*sin(a),ink)
      s.line(0,-1,8*cos(a),8*sin(a)-1,light)
    }
    s.ellipse(0,0,4,4,ink);s.ellipse(0,-1,3,3,steel)
    s.line(-2,-2,0,-3,shine);s.dot(1,0,indigo)
  }))
}

function cart(s,x,y,phase,tie){
  at(s,x,y,()=>{
    s.ellipse(0,0,15,2,ink,105)
    wheel(s,5,-8,phase)
    shaft(s,[-17,-18],[8,-13],wood,sun)
    // A projecting rim and a folded cloth side keep the bales distinct
    // from the darker wood below, even when the cart is half size.
    s.poly([[-13,-11],[-16,-14],[-16,-29],[-12,-31],[-12,-12]],0x945039,ink)
    s.line(-15,-27,-15,-15,0xc9793d);s.line(-14,-29,-14,-13,sun)
    for(const d of [-1,1]){
      const a=d*6
      s.rect(a-6,-30,13,22,ink)
      s.rect(a-5,-29,11,18,0xc17c4d)
      s.rect(a-5,-26,9,13,0xe5ae63)
      s.poly([[a-6,-27],[a-4,-30],[a+4,-30],[a+6,-27]],light,wood)
      s.line(a-4,-29,a+2,-29,shine)
      s.fine(()=>{
        const u=a*2
        for(let i=0;i<5;i++){
          for(let j=0;j<20;j+=3)s.dot(u-9+j+(i%2),-51+i*5,0xffdb94,178)
          s.line(u-8+i*3,-59,u-11+i*3,-55,i%2?0xc68a4b:shine)
        }
        s.line(u-10,-53,u+8,-53,shine);s.line(u-10,-24,u+9,-24,wood)
        s.line(u-9,-52,u-9,-25,0xffdb94);s.line(u+9,-53,u+9,-25,oak)
        for(const y of [-55,-26]){
          s.line(u-10,y,u+10,y,wood);s.line(u-9,y+1,u+10,y+1,red)
          for(let x=-9;x<8;x+=4)s.line(u+x,y,u+x+1,y+1,light)
        }
      })
      if(tie>0){
        const h=round(-10-20*tie)
        s.line(a+5,-10,a+5,h,wood)
        s.line(a+4,-10,a+4,h,light)
        s.line(a+4,h,-1,h-1,shine)
      }
    }
    for(const d of [-12,11])s.rect(d,-24,2,17,wood)
    s.rect(-13,-12,27,6,ink);s.rect(-12,-11,25,4,oak)
    s.line(-12,-11,12,-11,light);s.line(-12,-9,12,-9,sun)
    s.line(-12,-7,11,-7,wood)
    for(const a of [-11,2,11])s.line(a,-10,a,-8,steel)
    shaft(s,[-19,-15],[-11,-10],oak,light)
    wheel(s,-5,-5,phase)
    if(tie===1){
      s.line(-2,-30,-7,-32,wood);s.line(0,-29,-7,-32,shine)
      s.line(1,-30,5,-32,wood);s.line(1,-29,5,-32,light)
      s.ellipse(0,-29,3,2,wood);s.ellipse(0,-30,2,1,red);s.dot(-1,-30,shine)
      s.line(-3,-27,-1,-30,red)
    }
  })
}

function receipt(s,x,y){
  at(s,x,y,()=>s.fine(()=>{
    s.poly([[-5,-4],[4,-5],[6,3],[-4,5]],0xffe6aa,ink)
    s.line(-3,-2,2,-3,wood);s.line(-2,0,3,-1,wood)
    s.ellipse(2,2,2,2,0x8e3831);s.dot(2,1,0xfc945d)
  }))
}
function purse(s,x,y){
  s.fine(()=>{const X=round(2*x),Y=round(2*y);s.ellipse(X,Y+2,5,5,ink);s.ellipse(X,Y+2,4,4,0x9c4b2c);s.ellipse(X-1,Y+1,2,2,0xc9713f);s.line(X-3,Y-3,X+3,Y-3,rope);s.line(X-3,Y-5,X-1,Y-3,0xc9713f);s.line(X+3,Y-5,X+1,Y-3,0x9c4b2c)})
}
// How the cart rolls: somebody has to get it going first.
const away=f=>f<176?0:keys(f,[176,0],[186,.12,'fast'],[222,.94,'even'],[232,1,'slow'])
const tied=f=>f<6?0:[0,1,2,3,4].reduce((a,k)=>a+.2*keys(f,[6+k*HAUL+3,0],[6+k*HAUL+9,1]),0)
const AXLE=[19,11]

function packer(s,n,f,[cx,cy]){
  const c=wrap(f-6,HAUL),busy=f<6+HAUL*5,back=keys(f,[92,0],[118,1,'even']),x=mix(35,8,back),y=mix(0,-3,back)
  // Each pull starts at the arms and ends with the weight thrown back.
  const pull=busy&&f>=6?keys(c,[0,0],[3,.05],[9,1,'slow'],[11,1],[14,0]):0,knot=f>=76&&f<92?1:0,q=tau*(f-76)/8
  const top=[cx+6,cy-29],wave=f>180&&f<226?keys(f,[180,0],[186,1],[220,1],[226,0]):0
  const near=back>0?[mix(top[0]+3,x+7+wave*(1+1.5*sin(tau*f/14)),smooth(back*4)),mix(-15,y-14-13*wave,smooth(back*4))]:knot?[top[0]+3+1.6*cos(q),top[1]+2+1.4*sin(q)]:[top[0]+3+5.5*pull,top[1]+1+4.5*pull]
  const far=back>0?[x+(back<1?-6:5),y-14]:knot?[top[0]+3-1.6*cos(q),top[1]+3-1.4*sin(q)]:[near[0]+2.4,near[1]+1.6]
  if(!back)s.fine(()=>{const p=[2*top[0]-10,2*top[1]+2];s.line(...p,2*near[0],2*near[1],ink);s.line(p[0],p[1]-1,2*near[0],2*near[1]-1,rope)})
  person(s,n,13,f,[x+2.4*pull,y],{near,far,left:back<1,lean:2.6-5*pull-1.6*back,dip:1.6*(1-back)+1.6*pull,nod:2-2*pull,grips:back>0?0:2,step:back>0&&back<1,boots:back>0?undefined:[[4+2.4*pull,0,0],[-4.6+2.4*pull,0,0]]},()=>{})
}
function seller(s,n,f){
  const write=1-keys(f,[62,0],[68,1]),c=wrap(f,28),dip=keys(c,[20,0],[23,1],[25,1],[28,0]),give=keys(f,[96,0],[104,1])*(1-keys(f,[126,0],[134,1])),count=keys(f,[140,0],[146,1])*(1-keys(f,[200,0],[208,1]))
  const nib=[mix(-25+wrap(c,10)*.45,-20,dip),mix(-15+(c>=10?.8:0),-17.5,dip)-1.6*Math.sin(Math.PI*dip)]
  const hand=write>0?[mix(-27,nib[0]-3.4,write),mix(-15,nib[1]-3.2,write)]:give>0?[mix(-27,-19.5,give),mix(-15,-19,give)]:[-26+count*(3+1.6*sin(tau*f/14)),-15+count*(1.4*Math.abs(cos(tau*f/14))-.6)]
  person(s,n,3,f,[-35,1],{near:hand,far:[-27,-13.5],lean:1.6+give+.8*write,dip:.8+.4*count,nod:mix(1,2,Math.max(write,count)),grips:1},()=>{
    if(write>.4)s.fine(()=>{s.line(2*nib[0],2*nib[1],2*hand[0]-5,2*hand[1]-9,ink);s.line(2*nib[0]+1,2*nib[1]-1,2*hand[0]-4,2*hand[1]-9,sun)})
    if(give>.05&&f>=122)purse(s,hand[0]+1,hand[1]+1)
    if(f>=134&&f<140)purse(s,hand[0]+1,hand[1]+1)
  })
  if(f>=140){purse(s,-17,-14.5);s.fine(()=>{for(let i=0;i<Math.min(6,(f-140)/9);i++){s.ellipse(-46+i*3-(i>2?8:0),-28-(i>2?2:0),2,1,ink);s.line(-47+i*3-(i>2?8:0),-29-(i>2?2:0),-45+i*3-(i>2?8:0),-29-(i>2?2:0),0xffc23a)}})}
}
// A visitor crosses the apron. Only the two residents have crew seats.
function customer(s,n,f,[cx,cy]){
  const roll=away(f),x=keys(f,[4,-54],[44,-13,'even'],[140,-13],[152,-8,'even'])+28*roll,y=keys(f,[4,-5],[44,11,'even'])-6*roll
  const pay=keys(f,[84,0],[94,1])*(1-keys(f,[124,0],[132,1])),grip=keys(f,[152,0],[162,1]),lean=f>=164?keys(f,[164,0],[176,1])*(1-.35*keys(f,[186,0],[222,1])):0
  const left=f>=46&&f<140,talk=left&&!pay?.5+.5*sin(tau*f/28):0,d=left?-1:1
  const walk=walking(f,[4,44],[140,152])
  const hand=pay>0?[mix(x-6,-19,pay),mix(-6,-17.5,pay)]:[mix(x+d*(6+2.5*talk),cx-19,grip),mix(y-14-4*talk,cy-15.5,grip)]
  const other=[mix(x+d*5,cx-17,grip),mix(y-13,cy-18,grip)],stride=roll>0&&roll<1
  const cast=s.cast
  s.cast=null
  person(s,n,7,stride?round((x+60)*.62):f,[x-1.5*lean*(roll<=0?1:.5),y],{near:hand,far:other,left,lean:1+4.4*lean,dip:1+1.6*lean,nod:1+lean,grips:grip>.5?2:1,step:walk||stride},()=>{
    if(f>=62&&f<124&&pay>0)purse(s,hand[0]-1,hand[1]+1)
    if(f>=124&&f<150)receipt(s,hand[0]+d*2,hand[1]-1)
  })
  s.cast=cast
}

function bazaar(s,n,f){
  table(s,-18,-11,11,12)
  s.fine(()=>{
    s.rect(-56,-30,20,6,ink);s.rect(-55,-29,18,4,0xffe6aa)
    const rows=!f?0:Math.min(6,f/11)
    for(let i=0;i<rows;i++)s.line(-53+i%3*6,-28+Math.floor(i/3)*2,-50+i%3*6,-28+Math.floor(i/3)*2,indigo)
    s.ellipse(-39,-31,3,3,ink);s.ellipse(-39,-32,2,1,0x2f6f78)
  })
  if(!f)return
  const roll=away(f),at_=[AXLE[0]+28*roll,AXLE[1]-6*roll],tie=tied(f)
  if(!n)axles.push(at_.map(v=>round(v*2)/2))
  packer(s,n,f,AXLE)
  cart(s,...at_,28*roll/6,f>=76?1:Math.min(.99,tie))
  seller(s,n,f)
  customer(s,n,f,at_)
}

sheet('bazaar',COUNT,bazaar)
appendFileSync('game/art/bazaar_atlas.gd','\nconst AXLES := [null,'+axles.map(p=>'Vector2('+p+')').join(',')+']\n')
