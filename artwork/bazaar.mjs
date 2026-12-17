import {appendFileSync} from 'node:fs'
import {actor,at,sheet,shaft,ink,wood,oak,sun,light,steel,shine,tau,round,sin,cos,ease,mix,point} from './yard.mjs'
import {grip,complexion} from './stage.mjs'
import {table} from './shopfloor.mjs'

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

function shell(s,x,y){
  at(s,x,y,()=>s.fine(()=>{
    s.ellipse(0,0,6,5,ink);s.ellipse(0,-1,5,4,0xe79450)
    for(const u of [-4,-2,0,2,4])s.line(0,3,u,-4+Math.abs(u)*.55,shine)
    s.line(-2,3,2,3,light);s.dot(-3,-3,0xffffff)
  }))
}

function bazaar(s,n,f,t){
  table(s,-18,-11,11,12)
  s.rect(-28,-14,8,3,indigo);s.line(-27,-14,-22,-14,light)
  if(!f)return
  const tie=ease(.08,.38,t)
  const reach=ease(.33,.51,t)
  const till=ease(.51,.68,t)
  const away=ease(.735,1,t)
  const step=sin(t*tau*7)
  const cx=round(19+away*28),cy=round(11-6*away)
  if(!n)axles.push([cx,cy])
  // Two parcels always ride on the cart. The packer pulls the cord tight
  // then steps back from the turning wheel as the customer takes hold.
  const back=ease(.51,.69,t)
  const check=ease(.65,.78,t)-ease(.86,1,t)
  const px=round(34-back*20+check*2)
  const l=point([25+step,-6-12*tie],[px-6,-21+step*2],back)
  const r=point([21,-10-9*tie],[px-9,-18],back)
  actor(s,n,13,f,[px,0],{near:l,far:r,dip:5-4*tie,lean:3,nod:1,left:true,step:back>0&&back<1})
  cart(s,cx,cy,away*28/6,tie)
  if(back<.6){
    s.line(...l,18,cy-11-18*tie,rope)
    grip(s,r,complexion(n,13),false);grip(s,l,complexion(n,13))
  }
  const tillHand=point([-25+step*1.5,-17],[-21,-17],reach-till)
  const taken=point([-21,-17],[-25,-14],till)
  const lean=ease(.25,.5,t)-ease(.55,.7,t)
  actor(s,n,3,f,[-36+lean*3,-1],{near:tillHand,far:[tillHand[0]+2,-21-step],dip:2+step,lean:2+lean,nod:lean,grips:1},()=>{
    if(t>=.51)shell(s,...taken)
    if(t<.27){
      s.line(-20,-14,tillHand[0],tillHand[1]-8,wood)
      s.line(tillHand[0]-1,tillHand[1]-6,tillHand[0]+2,tillHand[1]-10,shine)
    }
  })
  // A visitor crosses the apron. Only the two residents have crew seats.
  const arrive=ease(.03,.34,t),push=ease(.54,.735,t)
  const gx=round(-51+39*arrive+5*push+28*away)
  const gy=round(-6+17*arrive-6*away)
  const left=t>.30&&t<.62
  const side=left?-1:1
  const near=point([gx+side*6,gy-16],[gx+side*9,gy-28],reach-till)
  const gripA=point(near,[cx-19,cy-15],push)
  const gripB=point([near[0]+side*3,near[1]-4],[cx-17,cy-18],push)
  const cast=s.cast
  s.cast=null
  actor(s,n,7,round((gx+51)*.37),[gx,gy],{near:gripA,far:gripB,left,step:t<.3||push>.15,lean:1+push,dip:2+step,grips:1},()=>{
    if(t<.51)shell(s,gripA[0]+side,gripA[1]-1)
    if(push>=1)shaft(s,gripA,[cx-12,cy-11])
  })
  s.cast=cast
}

sheet('bazaar',128,bazaar)
appendFileSync('game/art/bazaar_atlas.gd','\nconst AXLES := [null,'+axles.map(p=>'Vector2('+p+')').join(',')+']\n')
