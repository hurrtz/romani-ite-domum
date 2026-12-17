import {actor,at,rivet,sheet,shaft,beam,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,ease,mix,point} from './yard.mjs'
import {flecks} from './shopfloor.mjs'
import {bench,tub} from './workyard.mjs'
import {crests} from './heraldry.mjs'

const scarlet=0xe03c3a,red=0xbc213b,shadow=0x621d36,berry=0x902157
const white=0xfffaeb,gold=0xffc246,leaf=0x498e39,tip=0xafcc32

function tuft(s,x,y,t=0){
  at(s,x,y,()=>s.fine(()=>{
    for(let i=0;i<5;i++){
      const u=(i-2)*6,v=-18+6*cos(i*tau*.3)+sin(i+t*tau*4)
      s.line(0,0,u,v,ink);s.line(1,0,u+1,v,leaf)
      s.poly([[u,v],[u-7,v-4],[u-2,v+2],[u,v+3]],0x28552c,0x203531)
      s.poly([[u,v],[u+6,v-7],[u+4,v-1]],leaf,0x203531)
      s.line(u+1,v-1,u+4,v-6,tip)
      if(i%2)s.ellipse(u,v-3,2,2,light)
    }
  }))
}

function roots(s,x,y,tied=false){
  at(s,x,y,()=>s.fine(()=>{
    for(let i=0;i<8;i++){
      const u=i*2-6,v=i*13%9+14
      s.poly([[u*.4,0],[u,5],[u+1,12],[u+3,v],[u-1,12],[u-3,6]],i%2?scarlet:red,ink)
      s.line(u*.4,1,u,6,sun);s.line(u,7,u+2,v-2,scarlet)
    }
    if(tied){
      s.rect(-7,1,14,4,wood);s.line(-7,3,6,2,gold)
      s.dot(-1,4,shine);s.line(0,3,-4,9,light)
    }
  }))
}

function basket(s,x,y,filling){
  at(s,x,y,()=>{
    s.ellipse(0,0,13,3,0x211c33,122)
    s.ellipse(0,-10,11,4,ink);s.ellipse(0,-10,10,3,wood)
    if(filling)filling()
    s.fine(()=>{
      s.poly([[-22,-20],[-13,-15],[3,-13],[21,-19],[16,-3],[3,0],[-13,-2]],wood,ink)
      for(let j=0;j<4;j++)for(let i=-9;i<10;i++){
        const u=(i*2)*(1-j*.07),v=-15+3*j-.065*i*i
        s.line(u,v,u+2,v,(i+j)%3?sun:oak);s.dot(u,v+1,(i+j)%3?oak:wood)
        if((i+j)%2===0)s.dot(u+1,v-1,light)
        if(!j)s.dot(u,v-1,light)
      }
      for(const u of [-12,11])s.line(u,-16,u*.84,-3,light)
    })
  })
}

function madder(s,n,f,t){
  s.ellipse(4,4,29,6,0x241d2c,119)
  s.poly([[-18,-9],[25,-9],[34,2],[-10,2]],0x643a2b,ink)
  for(let i=0;i<29;i++){
    const u=i*17%40-12,v=i*13%9-8
    s.line(u,v,u+3,v,i%2?0xa35e37:0x462737)
    if(i%5===0)s.dot(u,v-1,sun)
  }
  for(const a of [14,22,27])tuft(s,a,-2,t)
  shaft(s,[-11,3],[34,3]);shaft(s,[-11,3],[-18,-5])
  for(const a of [-10,13,32])rivet(s,a,3)
  const pull=ease(.465,.653,t)
  const gather=ease(.667,.806,t)
  const stop=ease(.78,.89,t)
  const rise=ease(.884,1,t)
  const pos=point([0,-4],[-5,-20],pull)
  pos[0]+=round(15*stop+3*rise)
  pos[1]+=round(5*stop-4*rise)
  for(const a of [-8,7])tuft(s,a,-4,t)
  if(!f){tuft(s,0,-4);basket(s,22,7);return}
  if(t<.472){
    const cycle=t/.47*4
    const u=cycle%1,hit=ease(.16,.47,u)-ease(.62,.95,u)
    const x=round(-22+11*t/.47)
    const pointX=x+round(9+5*hit)
    const pointY=round(-11+11*hit)
    const near=[pointX-6,pointY-15],far=[pointX-3,pointY-9]
    tuft(s,0,-4,t)
    actor(s,n,7,f,[x,3],{near,far,lean:2+3*hit,dip:5*hit,nod:1,grips:2,step:u<.19},()=>{
      shaft(s,[pointX-8,pointY-23],[pointX-1,pointY-7])
      shaft(s,[pointX-5,pointY-7],[pointX+3,pointY-7],iron,silver)
      for(let i=-4;i<=3;i+=3){
        const a=pointX+i
        s.line(a,pointY-7,a+2,pointY,ink)
        s.line(a+1,pointY-6,a+3,pointY-1,silver)
      }
      if(u>.39&&u<.72)flecks(s,7,[pointX+1,-2],u*3,11,8,[wood,oak,sun])
    })
    basket(s,22,7)
    return
  }
  const x=round(pos[0]-10-2*pull),y=round(2-3*pull)
  const wrist=[pos[0]-3+round(3*sin(gather*tau)),pos[1]+round(2*cos(gather*tau))]
  actor(s,n,7,f,[x,y],{near:wrist,far:[pos[0]+1,pos[1]-3],lean:3,dip:6-6*pull,grips:2,nod:1,step:stop>0&&stop<1},()=>{
    if(pull>.13)roots(s,...pos,gather>.54)
    tuft(s,...pos,t)
    if(gather>0&&gather<1)s.line(...wrist,pos[0]+3,pos[1]+3,shine)
    if(pull>.26&&pull<.8)flecks(s,7,[pos[0],pos[1]+7],pull,10,3,[wood,oak,sun])
  })
  basket(s,22,7,t>.91?()=>{roots(s,0,-16,true);tuft(s,0,-16,t)}:null)
}
sheet('madder',160,madder)
// Colour follows each thread across the waterline. The dark edge
// stays wet while the worker pulls the cloth up to the drying rail.
function fabric(s,a,b,sag,soaked,flutter=0){
  s.fine(()=>{
    const len=Math.max(22,Math.ceil(Math.abs(a[0]-b[0])*2))
    const pt=(u,j)=>[
      round(2*mix(a[0],b[0],u)+.09*j+flutter*sin(u*tau+.14*j)),
      round(2*mix(a[1],b[1],u)+j+2*sag*4*u*(1-u)+1.4*sin(u*9+j*.03))
    ]
    for(let j=0;j<=16;j++){
      for(let i=0;i<len;i++){
        const u=i/len
        const hue=soaked>=(Math.abs(.5-u)*1.5+(16-j)/64)
        const pulse=sin(u*19+j*.08-.9)
        const palette=hue?[shadow,berry,red,scarlet,0xff8259]:[iron,0xab8584,0xe8c196,0xffe6bc,white]
        const col=j===0||j===16?ink:j===2||j===14?hue?gold:light:palette[round(2+pulse*1.52)]
        s.line(...pt(u,j),...pt(u+1/len,j),col)
      }
    }
  })
}

function rack(s,x,y){
  for(const a of [-13,13]){
    beam(s,x+a-2,y,4,36)
    shaft(s,[x+a,y-12],[x+a-6,y-2])
    s.line(x+a-1,y-15,x+a-1,y-32,light)
    s.line(x+a+1,y-12,x+a+1,y-31,wood)
  }
  shaft(s,[x-17,y-34],[x+17,y-34])
  for(const a of [-13,13])rivet(s,x+a,y-34)
}

function dyepots(s,n,f,t){
  rack(s,32,4)
  const dip=ease(.03,.14,t)-ease(.372,.551,t)
  const rinse=ease(.567,.645,t)-ease(.749,.826,t)
  const take=ease(.476,.626,t),hang=ease(.802,.96,t)
  const redEnd=ease(.045,.393,t)
  const angle=t*tau*5
  const stir=1-ease(.479,.614,t)
  const draw=ease(.51,.667,t)
  const left=round(-36+6*draw)
  const a=[-21+round(cos(angle)*3*stir+2*draw),-21+round(3*sin(angle)*stir-6*draw)]
  const lead=point(a,[-16,-24],draw)
  const rinseX=round(-5+23*take+23*hang)
  const rinseY=round(-21+7*dip+8*rinse-9*hang+2*sin(2*angle)*rinse)
  const over=round(-21+18*take+22*hang)
  const top=round(-21+7*dip+8*rinse-9*hang-6*sin(Math.PI*take))
  const clothA=[over,top],clothB=[rinseX,rinseY]
  const drawCloth=()=>fabric(s,clothA,clothB,1+4*dip+3*rinse,redEnd,2*hang*sin(angle))
  tub(s,-14,-9,shadow,0xfe6444,()=>{
    if(t<.51&&dip>.71&&f)at(s,14,9,drawCloth)
    if(f&&t<.53)for(let i=0;i<5;i++){
      const u=angle+i*tau/5
      s.line(cos(u)*7,sin(u)*2,cos(u)*7+1,sin(u)*2,scarlet)
    }
  })
  tub(s,12,-9,0x337892,0x87d9cd,()=>{
    if(rinse>.71)at(s,-12,9,drawCloth)
  })
  if(!f)return
  const pole=[-15+round(4*sin(angle)*stir),-10-round(draw*5)]
  actor(s,n,4,f,[left,3],{near:a,far:point(lead,pole,.39),lean:3+sin(angle),dip:1+dip*2-draw,grips:2,nod:1},()=>{
    if(t<.62){
      shaft(s,[a[0]-3,a[1]-5],pole)
      s.line(pole[0]-1,pole[1]-5,...pole,red)
      if(t<.49)flecks(s,6,[-11,-10],t*9,8,6,[red,scarlet,light])
    }else{
      const h=round(-20-4*sin((t-.62)*9))
      fabric(s,[left+7,h],[left+21,h+3],6,1)
      for(let i=0;i<5;i++){
        const u=(t*8+i*.23)%1
        s.line(-16+i*2,-11-u*6,-16+i*2,-12-u*6,scarlet)
      }
    }
  })
  const foot=[round(rinseX+11-4*hang),round(4+3*sin(Math.PI*take)-2*hang)]
  const near=point(clothB,[36,-26],ease(.96,1,t))
  const far=point([clothB[0]-4,clothB[1]-2],[33,-26],ease(.96,1,t))
  actor(s,n,12,f,foot,{near,far,lean:3+rinse,dip:2+3*dip-5*hang,grips:1,left:true,nod:1-2*hang,step:take>0&&take<1||hang>0&&hang<.86},()=>{
    if(dip<=.71&&rinse<=.71)drawCloth()
    else s.line(...clothB,clothB[0]-4,clothB[1]+4,redEnd>.4?scarlet:light)
    if(t>.55&&t<.805)flecks(s,5,[9,-10],t*11,8,6,[0x57c2ce,0x8febee,white])
    if(t>.923)for(const x of [22,39]){
      s.rect(x,-32,2,5,ink);s.line(x,-32,x,-29,sun)
    }
  })
}
sheet('dyepots',144,dyepots)
// Two blades about one pin. The hand closes the loops, the pivot
// travels along the selvage and the two edges meet on the cut.
function shears(s,x,y,t){
  at(s,x,y,()=>s.fine(()=>{
    for(const d of [1,-1]){
      const z=round(d*(1+t*5))
      s.poly([[1,0],[12,-d],[25,z],[11,d*3]],d<0?steel:silver,ink)
      s.line(10,0,23,z,white)
      s.line(6,0,-1,-z,wood);s.line(5,-1,-1,-1-z,gold)
      s.ellipse(-3,-z,5,4,ink);s.ellipse(-3,-z,4,3,gold);s.ellipse(-3,-z,2,2,wood)
    }
    s.ellipse(6,0,3,3,ink);s.ellipse(6,0,2,2,oak);s.dot(5,-1,shine)
  }))
}

function spool(s,x,y){
  at(s,x,y,()=>s.fine(()=>{
    s.rect(-5,-21,11,19,ink)
    s.rect(-4,-19,9,16,light)
    for(let i=0;i<8;i++){
      s.line(-4,-17+i*2,4,-18+i*2,sun)
      s.dot(-2,-18+i*2,shine)
    }
    for(const j of [0,-19]){
      s.ellipse(0,j,7,3,ink);s.ellipse(0,j-1,6,2,sun)
      s.line(-4,j-2,4,j-2,shine)
    }
    s.ellipse(0,-20,2,1,wood)
  }))
}

function stitch(s,from,to,phase){
  const u=round(from[0]+sin(phase*tau)*2),v=round((from[1]+to[1])/2)+2
  s.line(...from,u,v,wood);s.line(u,v,...to,wood)
  s.line(from[0],from[1]-1,u,v-1,shine);s.line(u,v-1,to[0],to[1]-1,light)
  s.line(to[0]-2,to[1]-3,to[0]+2,to[1]+2,ink)
  s.line(to[0]-1,to[1]-3,to[0]+3,to[1]+2,silver)
  s.dot(to[0]+3,to[1]+2,white)
}

function coat(s,x,y,length){
  at(s,x,y,()=>s.fine(()=>{
    const v=round(11+length*17)
    s.poly([[-6,-1],[-11,-3],[-11,-7],[-6,-10],[6,-10],[10,-7],[10,-3],[6,-1]],light,ink)
    s.poly([[-8,-5],[-5,-8],[4,-8],[8,-5],[0,9]],0x312438,wood)
    for(const d of [-1,1]){
      const a=i=>round(i*.79)*d
      s.poly([[a(9),-5],[a(20),-1],[a(22),9],[a(15),12],[a(16),v-4],[a(3),v],[0,v-5],[0,10]],red,ink)
      s.poly([[a(9),-5],[a(13),-4],[a(9),7],[a(2),15],[0,8]],0xffe6aa,wood)
      s.line(a(4),10,a(4),v-4,gold);s.line(a(5),11,a(5),v-7,0xff8844)
      s.line(a(13),3,a(13),v-4,shadow);s.line(a(11),8,a(11),v-5,scarlet)
      s.line(a(4),v-2,a(15),v-6,gold)
      s.line(a(17),3,a(19),8,sun);s.line(a(16),4,a(18),10,light)
      for(let j=12;j<v-4;j+=6){
        s.ellipse(a(8),j,2,2,shadow);s.dot(a(8),j-1,white);s.dot(a(8),j,gold)
      }
    }
    s.line(-7,-9,4,-9,shine);s.dot(1,7,white)
  }))
}

function twist(t,u,v,stitches){
  const p=ease(u,v,t)*stitches
  return {count:Math.floor(p),cycle:p%1,pull:sin(p*Math.PI)**2}
}

function tailor(s,n,f,t){
  bench(s,-3,-12,22,14)
  spool(s,11,-14)
  rack(s,30,1)
  s.line(27,-32,27,-26,ink)
  s.line(28,-32,28,-26,light)
  shaft(s,[17,-22],[27,-27],iron,silver)
  shaft(s,[27,-27],[37,-22],iron,silver)
  if(!f)return
  const cut=ease(0,.27,t)
  const {count,cycle,pull}=twist(t,.32,.78,6)
  const sew=ease(.275,.345,t)
  const move=ease(.763,.959,t)
  const clear=ease(.967,1,t)
  const x=round(-11+9*sew+29*move)
  const y=round(-20-4*move-5*sin(Math.PI*move))
  const pos=[-25+13*cut,-16+sin(t*tau*16)]
  const seam=[x-7+2*count,-16]
  const grip=point(pos,[seam[0]-5*pull,seam[1]-11*pull],sew)
  const hand=point(grip,[x-9-clear*5,y+5],ease(.75,.828,t))
  const far=point([-11+4*cut,-17],[x-3-clear*6,y+1],ease(.73,.85,t))
  const walk=round(-28+13*cut-2*pull+28*move-clear*6)
  if(t<.316){
    fabric(s,[-15,-16],[6,-16],.5,1)
    for(let i=0;i<12;i++){
      const u=i*13%19-14,v=i*7%5-17
      s.ellipse(u,v,2,1,0xd78f66);s.ellipse(u,v-1,2,1,shine);s.dot(u-1,v-1,white)
    }
  }
  actor(s,n,16,f,[walk,3+3*sin(Math.PI*move)],{near:hand,far,lean:3+sin(t*tau*5),dip:2-2*pull-3*move,grips:1,nod:1-move,step:cut<1||move>0&&move<1||clear>0},()=>{
    if(t<.31){
      shears(s,...hand,(1-cos(t*tau*19))*.5)
      flecks(s,6,[hand[0]+10,hand[1]],t*11,8,4,[gold,white,light])
    }else{
      coat(s,x,y,ease(.744,.85,t))
      if(t<.786)stitch(s,seam,hand,cycle)
    }
  })
}
sheet('tailoring',160,tailor)
function festivalFlag(s,n,x,y,t,h,pattern){
  at(s,x,y,()=>s.fine(()=>{
    const height=round(14+32*h)
    for(let i=0;i<height;i++){
      const flutter=i/height*2*sin(i*.157-t*tau*5)*h
      for(let j=-13;j<=13;j++){
        const point=height-i-round((13-Math.abs(j))*(.33+.67*h))
        if(point<0)continue
        const hue=[shadow,berry,red,scarlet][round(1.7+1.25*cos(j*.4-flutter*.44))]
        const stitch=crests[n][i-8]?.[j+5]==='#'&&i<7+pattern*12
        const col=i===0||Math.abs(j)===13||point===0?ink:
          i===2||Math.abs(j)===11||point===1?gold:stitch?shine:hue
        s.dot(j+flutter,i,col)
      }
    }
    for(const a of [-9,9]){
      s.ellipse(a,1,3,3,ink);s.ellipse(a,0,2,2,sun)
      s.dot(a-1,-1,white);s.dot(a,1,wood)
    }
  }))
}

function loft(s,n,f,t){
  const cut=ease(0,.19,t),sew=ease(.17,.61,t)
  const {count,cycle,pull}=twist(t,.218,.647,6)
  const carry=ease(.599,.778,t),hoist=ease(.781,.98,t)
  const x=round(-5+36*carry),y=round(-20-4*sin(carry*Math.PI)-20*hoist)
  beam(s,16,2,5,48)
  shaft(s,[6,-44],[42,-44])
  shaft(s,[19,-33],[29,-43])
  shaft(s,[17,-13],[9,0])
  for(const a of [12,31]){
    s.ellipse(a,-44,3,3,ink);s.ellipse(a,-44,2,2,sun);rivet(s,a,-44)
  }
  s.line(12,-44,12,-8,ink);s.line(13,-44,13,-8,light)
  s.line(31,-44,31,carry===1?y:-20,ink);s.line(32,-44,32,carry===1?y:-20,sun)
  shaft(s,[22,carry===1?y:-20],[40,carry===1?y:-20])
  bench(s,-7,-12,16,15)
  spool(s,-16,-14)
  if(!f)return
  const p=[-19+9*cut,-14]
  const end=[x-6+2*count,-17+3*sew]
  const hand=point(p,[end[0]-pull*5,end[1]-pull*11],ease(.166,.22,t))
  const grip=point(hand,[x-5,y],ease(.613,.75,t))
  const rope=ease(.745,.81,t)
  const a=point(grip,[12,-13-10*sin(hoist*Math.PI*3)],rope)
  const b=point([x+2*sew-2,-18-5*sin(Math.PI*carry)],[12,-23+sin(hoist*Math.PI*3)*6],rope)
  const pos=round(-26+9*cut+27*carry-2*pull-9*rope)
  actor(s,n,4,f,[pos,3+3*sin(Math.PI*carry)],{near:a,far:b,lean:3,dip:2+sin(t*tau*4)-pull,grips:1,nod:1-hoist*2,step:carry>0&&carry<1},()=>{
    if(t<.19){
      fabric(s,[-11,-16],[7,-16],.5,1)
      shears(s,...p,.5+.48*sin(t*100))
    }else{
      festivalFlag(s,n,x,y,t,ease(.645,.914,t),sew)
      if(t<.658)stitch(s,end,hand,cycle)
      if(t>=.74){
        shaft(s,[21,y-2],[40,y-2])
        for(const z of [-5,5]){
          s.line(31+z,y-4,31+z,y+1,shine)
          s.dot(31+z+1,y+1,wood)
        }
      }
    }
  })
}
sheet('pennants',144,loft)
