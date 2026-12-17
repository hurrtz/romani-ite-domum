import {actor,at,rivet,sheet,shaft,beam,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,ease,mix,point} from './yard.mjs'
import {flecks,toolstroke,tap} from './shopfloor.mjs'
import {bench,winch} from './workyard.mjs'
import {page,inkwell,sheetWhite} from './paper.mjs'
import {hearth} from './hotplate.mjs'

const green=[0x12313a,0x195351,0x098575,0x07ba95,0x6ff5bb]
const glow=[0xb5332c,0xfa561e,0xff8622,0xffcc37,0xffffa7]
const copper=[0x601d2b,0x9f3631,0xe15d35,0xfe9863,0xffdb9e]

function ore(s,x,y){
  at(s,x,y,()=>s.fine(()=>{
    s.poly([[-10,1],[-6,-7],[3,-12],[10,-5],[7,4],[-3,7]],green[1],ink)
    s.poly([[-9,0],[-5,-6],[2,-10],[3,-4],[-3,1]],green[3],green[2])
    s.poly([[-3,1],[3,-3],[8,-4],[6,0],[-1,4]],green[2])
    s.line(-7,-3,1,-9,green[4]);s.line(-4,1,7,-5,light)
    s.line(-3,2,7,-4,sun);s.line(-5,-1,-1,-5,green[4])
    s.line(-5,4,-2,5,green[2]);s.dot(1,-8,sheetWhite)
  }))
}

function bank(s,hits){
  at(s,-6,1,()=>{
    s.ellipse(2,0,20,5,0x211c33,112)
    for(const [x,y,r] of [[3,-8,11],[10,-4,7],[-8,-4,6]])at(s,x,y,()=>s.fine(()=>{
      s.poly([[-r*2,4],[-r*1.6,-r],[0,-r*2],[r*1.5,-r],[2*r,1],[r,9],[-r,7]],iron,ink)
      s.poly([[-r*2,2],[-r*1.5,-r],[-1,-r*2+1],[r,-r],[1,-r*.55]],steel)
      s.poly([[-r,-r],[0,-r*2+1],[r,-r]],silver)
      s.line(-r,-r,-r+4,2,0x746775)
      s.line(6,-r,1,-r*.55,ink);s.line(1,-r*.55,-2,4,0x654958)
      for(let j=0;j<12;j++){
        const a=j*7%(r*2)-r,v=j*13%r
        s.dot(a,v-r*.66,j%3?steel:light)
      }
    }))
    for(let i=hits;i<4;i++)ore(s,(i*7%13)-5,-4-i*3)
  })
}

function cage(s,x,y,loads){
  at(s,x,y,()=>{
    s.ellipse(0,0,10,3,ink)
    s.poly([[-10,-11],[10,-11],[8,0],[-8,0]],wood,ink)
    s.ellipse(0,-11,11,3,ink);s.ellipse(0,-11,10,2,0x241d2d)
    if(loads)ore(s,-4,-11)
    if(loads>1)ore(s,3,-12)
    if(loads>2)ore(s,0,-15)
    for(let i=-9;i<=8;i+=3){
      s.line(i,-8,i*.86,0,oak)
      s.line(i+1,-8,i*.86+1,0,sun)
    }
    for(let y of [-10,-3]){
      s.rect(-9,y,19,3,ink);s.line(-9,y+1,9,y+1,steel)
      for(let i=-6;i<=6;i+=6)s.dot(i,y+1,shine)
    }
    for(const d of [-1,1]){
      s.line(10*d,-9,0,-21,ink);s.line(9*d,-9,0,-20,silver)
    }
    rivet(s,0,-20)
  })
}

function mine(s,n,f,t){
  const swing=ease(0,.485,t)*5
  const hits=Math.min(4,Math.floor(swing))
  const blow=swing%1,fall=ease(.34,.61,blow)-ease(.77,1,blow)
  const transfer=Math.min(3,Math.max(0,(t-.49)/.25*3))
  const drop=Math.floor(transfer),part=transfer-drop
  const lift=ease(.749,.99,t)
  const h=round(4-21*lift)
  bank(s,hits)
  beam(s,14,2,6,46)
  shaft(s,[17,-27],[31,-41])
  shaft(s,[9,-43],[43,-43])
  shaft(s,[13,-14],[8,0])
  for(let i=13;i<=21;i+=2)s.line(i,-44,i,-41,light)
  s.line(33,-41,33,h-21,ink);s.line(34,-41,34,h-21,light)
  s.line(15,-17,30,-43,wood);s.line(16,-17,31,-43,light)
  s.ellipse(33,-42,5,5,ink);s.ellipse(33,-42,4,4,oak)
  s.ellipse(33,-42,3,3,wood);rivet(s,33,-42)
  cage(s,33,h,drop)
  const theta=lift*tau*2.35
  winch(s,14,-16,theta)
  for(let i=drop;i<hits-1;i++)ore(s,3+6*cos(i*tau/3),-3+2*sin(i*tau/3))
  if(!f)return
  if(t<.493){
    const shift=ease(.412,.49,t)
    const foot=round(-26+15*shift)
    const hand=[foot+8+3*fall,-25+12*fall]
    const end=[hand[0]+5+4*fall,hand[1]-10+17*fall]
    const head=point(hand,end,1.08)
    actor(s,n,10,f,[foot,4],{near:hand,far:point(hand,end,.47),lean:1+4*fall,dip:5*fall,nod:fall,grips:2,step:shift>0},()=>{
      shaft(s,point(hand,end,-.45),head)
      at(s,...head,()=>{
        const x=round(6*(1-fall)),y=round(5*fall)
        s.poly([[-x-2,-y],[1,-2],[x+2,y],[0,2]],steel,ink)
        s.line(-x-1,-y,1,-1,silver);s.dot(1,0,wood)
        s.line(1,-2,x+3,y,shine)
      })
      if(blow>.55&&blow<.905)flecks(s,12,head,blow*2,14,11,[silver,steel,green[3],light])
    })
    return
  }
  const moving=transfer<3
  const u=ease(.02,.56,part)-(drop<2?ease(.58,1,part):0)
  const toss=ease(.075,.75,part)
  const foot=moving?-10+14*u:2+4*cos(theta)
  const hand=moving?[1+17*u,-7-12*sin(Math.PI*u*.73)]:[14+8*cos(theta),-16+8*sin(theta)]
  const far=moving?[hand[0]+3,hand[1]-4]:[13,-15]
  actor(s,n,10,f,[foot,4],{near:hand,far,lean:3,dip:moving?5-4*u:2+2*sin(theta),grips:1,step:moving,nod:1},()=>{
    if(moving){
      ore(s,1+29*toss,-6-12*sin(toss*Math.PI)-5*toss)
      if(toss>.75)flecks(s,4,[30,-12],toss,8,7,[light,green[3]])
    }else{
      winch(s,14,-16,theta)
      if(t>.94)s.dot(32,-37,shine)
    }
  })
}
sheet('verdigris',176,mine)
function bar(s,x,y,t){
  at(s,x,y,()=>s.fine(()=>{
    const c=t>.2?copper:glow
    s.poly([[-15,-4],[8,-13],[15,-9],[16,-6],[-8,4],[-16,1]],c[1],ink)
    s.poly([[-14,-4],[8,-12],[14,-9],[-8,0]],c[3],c[2])
    s.line(-12,-5,7,-12,c[4]);s.line(-7,-1,11,-8,c[4])
    s.line(-14,-3,-9,0,c[2]);s.line(-15,0,-9,3,c[3])
    s.line(4,-4,9,-6,c[2]);s.dot(12,-7,shine)
  }))
}

function crucible(s,x,y,angle){
  const atPoint=(a,b)=>[a*cos(angle)-b*sin(angle),a*sin(angle)+b*cos(angle)]
  at(s,x,y,()=>s.fine(()=>{
    const pt=(a,b)=>atPoint(2*a,2*b)
    const shape=coords=>coords.map(([a,b])=>pt(a,b))
    s.poly(shape([[-9,-5],[10,-5],[6,4],[3,6],[-5,6],[-8,3]]),iron,ink)
    s.poly(shape([[-7,-3],[7,-3],[4,4],[-4,4]]),0x6a3641)
    for(let i=0;i<4;i++){
      s.line(...pt(-6+i*.5,i),...pt(3,i),glow[3-i])
    }
    s.poly(shape([[-9,-5],[-5,-7],[6,-7],[9,-4],[4,-2],[-7,-3]]),glow[2],ink)
    s.line(...pt(-7,-5),...pt(5,-5),glow[4])
    s.line(...pt(-3,-6),...pt(8,-5),glow[3])
    s.line(...pt(-8,-4),...pt(-6,2),silver)
  }))
  const [u,v]=atPoint(9,-5)
  return [x+u,y+v]
}

function pour(s,n,f,t){
  hearth(s,-15,2,f?t:-1)
  bench(s,17,-10,17,13)
  const cast=ease(.55,.764,t)
  const remove=ease(.816,.949,t)
  const align=ease(.039,.419,t)
  const m=round(14+9*(1-align))
  const batch=[[m-5,-12],[m+6,-16]]
  const pickup=point(batch[1],[31,-23],remove)
  const clamp=point([m+10,-12],pickup,ease(.753,.84,t))
  const moulds=()=>{
    for(const [i,[u,v]] of batch.entries()){
      at(s,u,v,()=>{
        s.poly([[-9,0],[4,-6],[10,-3],[-4,3]],iron,ink)
        s.line(-6,0,5,-5,steel);s.line(-3,1,7,-4,silver)
        s.line(-4,0,5,-4,ink)
        if(cast>i*.5+.07){
          const end=Math.min(1,(cast-i*.5)*2)
          for(let j=0;j<=9*end;j++)s.line(j-5,-1-j*.45,j-4,1-j*.45,glow[2+j%3])
          if((i===0&&cast>.54)||(i===1&&cast>.85&&!remove))bar(s,0,-2,t-.64)
        }
      })
    }
  }
  moulds()
  if(!f)return
  const charge=ease(.01,.204,t)
  const carry=ease(.335,.554,t)
  const lift=ease(.352,.469,t)
  const angle=.8*(ease(.554,.65,t)-ease(.756,.859,t))
  const retreat=ease(.815,.99,t)
  const potX=round(-18+16*carry+8*cast-20*retreat)
  const potY=round(-21-5*lift+2*cast+5*retreat)
  const hand=[potX-9,potY+3]
  const far=[potX-5,potY]
  const u=[-36+16*charge,round(-14-7*charge-7*sin(Math.PI*charge))]
  const load=point([u[0]-6,u[1]+1],hand,ease(.175,.29,t))
  actor(s,n,22,f,[potX-17-12*(1-charge),3+4*sin(Math.PI*carry)],{near:load,far:point(u,far,ease(.21,.32,t)),lean:3,dip:2-lift*2,grips:2,step:charge<1||carry>0&&carry<1||retreat>0},()=>{
    if(t<.346){
      if(t<.19)ore(s,...u)
      shaft(s,load,[u[0]+3,u[1]+2],steel,silver)
      if(t>.175)flecks(s,14,[-16,-19],t*9,13,16,glow)
    }else{
      shaft(s,hand,[potX+1,potY+2],iron,silver)
      const lip=crucible(s,potX,potY,angle)
      if(angle>.26){
        const target=[round(7+14*cast),round(-13-5*cast)]
        for(const z of [-1,0,1])s.line(lip[0]+z,lip[1],target[0]+z,target[1],glow[z===0?4:2])
        flecks(s,10,target,t*15,11,8,glow)
      }
    }
  })
  const foot=[round(m+20+9*remove),4]
  actor(s,n,9,f,foot,{near:clamp,far:[clamp[0]-4,clamp[1]-3],left:true,dip:4-4*remove,lean:3,grips:1,step:remove>0&&remove<1},()=>{
    shaft(s,clamp,[clamp[0]-6,clamp[1]-2],iron,silver)
    if(remove)bar(s,pickup[0]-5,pickup[1]-2,.3)
  })
}
sheet('casting',144,pour)
// The shallow dial rests on a wedge. As the lid goes on, the
// magnetised end of the needle swings and settles on the north mark.
function dial(s,x,y,t){
  at(s,x,y,()=>s.fine(()=>{
    s.ellipse(0,-12,4,4,ink);s.ellipse(0,-12,3,3,sun);s.ellipse(0,-12,2,2,wood)
    s.ellipse(0,0,14,11,ink)
    s.ellipse(0,-1,13,10,copper[1]);s.ellipse(0,-2,13,10,copper[3])
    s.ellipse(0,-3,12,10,copper[4]);s.ellipse(0,-3,11,9,wood)
    s.ellipse(0,-3,10,8,t>.3?0x203353:0xb0432b)
    s.ellipse(0,-3,9,7,t>.3?0x1f5669:oak)
    if(t<.3)return
    for(let i=0;i<16;i++){
      const a=i/16*tau
      const u=round(cos(a)*9),v=round(sin(a)*7)
      s.line(u,-3+v,u*(i%4?.86:.69),-3+v*(i%4?.87:.65),i%4?silver:light)
    }
    if(t>.612){
      const theta=ease(.621,.98,t)
      const tilt=(.64+theta*.86)*Math.PI+.71*sin(theta*18)*(1-theta)
      const u=cos(tilt)*7,v=sin(tilt)*6
      s.poly([[-u,-3-v],[2,-2],[u,-3+v],[-2,-4]],sheetWhite,ink)
      s.line(0,-3,u,-3+v,0xff4738)
      s.ellipse(0,-3,2,2,oak);s.dot(0,-4,shine)
    }
    if(t>.885){
      s.line(-8,-6,-3,-9,0xa7fbff);s.line(-6,-5,-3,-8,0xe5fffe)
      s.line(4,3,8,1,0x52e6f4);s.dot(8,-4,sheetWhite)
      s.dot(-7,-6,shine)
    }
  }))
}

function glass(s,x,y){
  at(s,x,y,()=>s.fine(()=>{
    s.ellipse(0,0,11,8,0x57cde4,88)
    s.ellipse(0,0,9,7,0x92eeff,94)
    s.line(-10,0,-8,-4,0xb7f9ff);s.line(-8,-4,-4,-7,sheetWhite)
    s.line(-6,-4,-3,-6,0x7ad4df)
    s.line(-3,-1,4,-6,sheetWhite)
    s.line(2,7,8,4,0xb4ffff);s.line(6,3,8,1,0xafd9ef)
  }))
}

function compass(s,n,f,t){
  bench(s,1,-11,23,14)
  bar(s,14,-14,1)
  s.line(4,-13,11,-14,silver)
  if(!f)return
  const lift=ease(.76,.922,t),show=ease(.91,1,t)
  const x=round(-6-3*show),y=round(-16-4*show)
  const {wrist,down,head}=toolstroke([x-2,y-2],t/.332*5)
  const rub=ease(.35,.68,t)*4
  const u=sin(tau*rub)
  const hand=[x-3+4*u,-18-2*cos(tau*rub)]
  const grip=point(wrist,hand,ease(.292,.36,t))
  const lid=[round(12-18*lift),round(-17-12*sin(Math.PI*lift)-2*lift)]
  const near=point(grip,[lid[0]-6-3*show,lid[1]+1],ease(.65,.756,t))
  const far=point([x+1,y+1],[lid[0]+1-4*show,lid[1]-1],ease(.65,.756,t))
  const cross=ease(.62,.757,t)-ease(.77,.951,t)
  const foot=round(-21+16*cross-3*show)
  if(cross>.38)dial(s,x,y,t)
  actor(s,n,8,f,[foot,3],{near,far,lean:3,dip:2-2*sin(lift*Math.PI),grips:1,nod:1,step:cross>0&&cross<1},()=>{
    if(cross<=.38)dial(s,x,y,t)
    if(t<.329){
      tap(s,{wrist,head},true)
      if(down>.89)flecks(s,6,head,t*14,7,5,copper)
    }else if(t<.692){
      const [a,b]=near
      s.line(x-6,y-2,x+7,y-4,silver)
      shaft(s,[a-3,b-4],[a+6,b-4],0xba3b38,0xff8557)
      for(const d of [-3,6])s.rect(a+d-1,b-5,3,4,steel)
    }else if(t<.911)glass(s,...lid)
  })
}
sheet('compasses',176,compass)

function chart(s,x,y,t){
  const rolled=ease(.835,.986,t)
  const width=round(34-32*rolled)
  at(s,x,y,()=>s.fine(()=>{
    s.poly([[-3,-23],[width*2-4,-23],[width*2,4],[0,4]],0xedac69,ink)
    s.poly([[-3,-23],[width*2-4,-23],[width*2-1,2],[0,2]],0xffedb5,wood)
    for(let j=-19;j<0;j++)for(let i=1;i<width*2-4;i++){
      const land=(x,y)=>(x-13)**2+2*(y+10)**2<45+17*cos(x*2+y*1.3)||
        (x-49)**2+4*(y+6)**2<67+sin(x*1.5+y)*51||x>51&&y<-12+x*.02+sin(x)
      const route=-12+5*sin((i-12)*.075)
      let col=0x40b8cd
      if(i>63*(.28+1.6*t))col=0xf9d796
      else if(land(i,j))col=j%4?0xf9c068:0xffe890
      else if(land(i-1,j)||land(i,j-1))col=0xd4fff4
      else if(t>.57&&i<7+55*ease(.576,.909,t)&&Math.abs(j-route)<1&&i%5<3)col=0xb3282c
      else if((i+j)%11===0)col=0x67d9df
      s.dot(i,j,col)
    }
    for(const a of [-2,width*2-2]){
      s.poly([[a-4,-25],[a+2,-25],[a+6,3],[a,3]],sheetWhite,wood)
      s.line(a,-22,a+3,1,light)
      s.ellipse(a+3,3,3,2,ink);s.ellipse(a+3,3,2,1,sun)
      s.dot(a+4,3,wood)
    }
    if(rolled>.91){
      s.line(-2,-13,7,-13,wood)
      s.line(-2,-12,7,-12,copper[2])
      s.dot(2,-11,shine)
    }
  }))
}

function feather(s,a,angle){
  const b=[a[0]+6*cos(angle),a[1]-9]
  const end=[b[0]+4,b[1]-5]
  s.poly([[a[0],a[1]],[b[0]-3,b[1]],end,[b[0]+2,b[1]+2]],sheetWhite,ink)
  s.line(...a,...end,sun)
  s.line(...a,a[0]-2,a[1]+4,iron)
  s.dot(b[0]-1,b[1]+1,shine)
}

function chartroom(s,n,f,t){
  bench(s,1,-10,29,13)
  inkwell(s,24,-12)
  if(!f){page(s,-8,-11,'blank',2);return}
  dial(s,-21,-15,1)
  const roll=ease(.835,.986,t)
  const mark=ease(.584,.906,t)
  const theta=t*tau*5.25
  const spread=round(4+3*sin(theta))
  const u=round(-8+4*sin(1.7*theta)+6*mark)
  const hold=[u,-24+3*sin(theta*1.4)]
  const hand=point(hold,[-9,-17],ease(.854,.944,t))
  const draw=[round(14+6*cos(theta*1.3)),round(-20+4*sin(theta*1.3))]
  const right=point(draw,[19-26*roll,-16],ease(.796,.886,t))
  const turn=round(-11+roll*4)
  chart(s,turn,-12,t)
  actor(s,n,1,f,[u-12-7*mark,3],{near:hand,far:[u-4,-15],lean:3,dip:2-sin(theta),nod:1,step:mark>0&&mark<1},()=>{
    if(t<.895){
      for(const d of [-1,1]){
        const end=[u+spread*d,-14-3*mark]
        s.line(...hold,...end,ink)
        s.line(hold[0]+1,hold[1],end[0]+1,end[1],silver)
      }
      rivet(s,...hold)
    }
  })
  const foot=24-15*roll
  actor(s,n,16,f,[foot,5],{near:right,far:[right[0]+3,-14],lean:3,dip:1+sin(theta)*2,nod:1,left:true,grips:1,step:roll>0&&roll<1},()=>{
    if(t<.853)feather(s,right,.42+sin(theta)*.67)
    if(roll>.72)chart(s,turn,-12,t)
  })
}
sheet('charting',192,chartroom)
