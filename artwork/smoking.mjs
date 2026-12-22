import {actor,at,sheet,shaft,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,ease,point} from './yard.mjs'
import {drip,amber,gold,cream} from './preserves.mjs'
import {bench} from './workyard.mjs'

const spit=-26,table=26
function grill(s,t,hot){
  at(s,spit,0,()=>{
    s.ellipse(0,0,22,4,0x211c33,103)
    s.fine(()=>{
      for(const row of [0,1]){
        for(let i=0;i<5;i++){
          const x=-35+14*i,y=-8*row
          s.rect(x,y-7,15,8,ink);s.rect(x+1,y-6,13,6,iron)
          s.line(x+2,y-6,x+12,y-6,steel);s.line(x+2,y-5,x+2,y-3,silver)
          if(!row)s.line(x+9,y-1,x+13,y-1,wood)
        }
      }
      s.poly([[-35,-15],[-25,-20],[32,-20],[35,-15]],iron,ink)
      for(let i=0;i<18;i++){
        const x=i*3-26,y=-14-i%4
        const c=hot?[0xd14822,wood,amber,0x932625][i%4]:[ink,iron,wood,iron][i%4]
        s.ellipse(x,y,4,3,c)
        if(hot){
          const h=round(8+sin(t*tau*37+i*.83)*5)
          s.line(x,y,x+1,y-h,0xde421e);s.line(x+1,y,x+1,y-h*.72,0xff8420)
          if(i%3)s.line(x+1,y,x,y-h*.3,gold)
          s.dot(x+1,y,cream)
        }
      }
      for(const x of [-30,31]){
        s.rect(x-2,-38,5,26,ink);s.line(x-1,-35,x-1,-14,steel)
        s.line(x+1,-33,x+1,-27,iron)
        s.line(x-4,-40,x-1,-35,iron);s.line(x+4,-40,x+1,-35,silver)
      }
    })
    if(hot){
      for(let i=0;i<17;i++){
        const age=(t*8+i/17)%1,u=round(-11+23*(i%4)/4+6*age+2*sin(8*age+i))
        const v=round(-10-28*age)
        s.ellipse(u,v,round(1+age*4),round(1+age*4),i%3?0xffeed9:0xe9bf91,round(86*(1-age)))
      }
    }
  })
}

// A joint with a rim of fat and its bone, turning on the spit. Two strings
// hold it; ale leaves it brown and glossy.
function roast(s,x,y,t){
  at(s,x,y,()=>s.fine(()=>{
    const turn=t>.134&&t<.53?cos((t-.134)/.396*tau*3):1
    const cooked=t>.41
    const [back,side,lit,fat,glaze]=cooked?[0x5e2320,0xa8481f,0xe07a2c,0xf6c878,0xffeb91]:[0x7d2430,0xb5352f,0xe9705a,0xffe6c4,0xfff4e4]
    const profile=p=>[p[0],round(p[1]*turn)]
    s.rect(-34,-1,76,3,ink);s.line(-34,0,41,0,silver)
    s.poly([[13,-3],[21,-4],[24,-6],[27,-3],[25,0],[27,3],[24,5],[21,3],[13,3]].map(profile),cream,ink)
    s.line(...profile([15,-1]),...profile([23,-1]),shine)
    s.poly([[-17,-3],[-13,-9],[-4,-12],[6,-10],[14,-5],[16,1],[12,6],[2,10],[-9,9],[-16,4]].map(profile),side,ink)
    for(let i=-14;i<=13;i++){
      const high=round(-9.5+Math.pow((i+3)/5.2,2)),low=round(8-Math.pow((i+2)/5.4,2))
      s.line(...profile([i,high]),...profile([i,high+2]),fat)
      s.line(...profile([i,low-2]),...profile([i,low]),back)
      if(i%5===0)s.dot(...profile([i,high+1]),glaze)
    }
    s.line(...profile([-10,-3]),...profile([-2,-5]),lit);s.line(...profile([-7,1]),...profile([6,-1]),lit)
    s.line(...profile([0,4]),...profile([9,2]),lit);s.dot(...profile([-1,-5]),glaze)
    for(const i of [-7,5]){
      s.line(...profile([i,-10]),...profile([i+1,8]),wood);s.dot(...profile([i,-5]),cream);s.dot(...profile([i+1,3]),cream)
    }
    if(t>.3&&t<.58){
      for(let i=-11;i<10;i+=5)s.line(...profile([i,-6]),...profile([i-2,-2]),gold)
    }
  }))
}

// A jug of ale beside the loaf, foam at the rim.
function jug(s,x,y,fill){
  at(s,x,y,()=>s.fine(()=>{
    s.ellipse(0,0,10,3,ink,130)
    s.ellipse(9,-10,5,6,ink);s.ellipse(9,-10,3,4,oak);s.ellipse(9,-10,2,3,ink)
    for(let i=0;i<19;i++){
      const radius=round(7-1.6*ease(8,18,i)+.8*sin(i*Math.PI/12))
      s.line(-radius,-i,radius,-i,ink)
      if(!i)continue
      const band=i===4||i===14
      for(let d=-radius+1;d<radius;d++){
        const a=d/radius
        s.dot(d,-i,band?(a<-.4?silver:a<.4?steel:iron):[oak,sun,light,sun,oak,wood][a<-.7?0:a<-.45?1:a<-.2?2:a<.15?3:a<.6?4:5])
      }
    }
    s.ellipse(0,-18,7,3,ink);s.ellipse(0,-18,6,2,light)
    s.ellipse(0,-18,5,1,fill>.3?gold:wood)
    if(fill>.6)for(let i=-4;i<5;i+=2)s.ellipse(i,-19-Math.abs(i)%3,2,1,cream)
  }))
}

function loaf(s,x,y){
  at(s,x,y,()=>s.fine(()=>{
    s.ellipse(0,-6,19,7,ink);s.ellipse(0,-6,18,6,wood)
    s.ellipse(0,-9,17,6,0xb05129);s.ellipse(-1,-10,15,5,0xe58835)
    s.line(-11,-13,7,-14,light)
    for(const dx of [-10,-4,2,8]){
      s.line(dx+2,-13,dx-2,-9,wood);s.line(dx+3,-13,dx-1,-9,shine)
    }
  }))
}

function ration(s,x,y,fold){
  at(s,x,y,()=>s.fine(()=>{
    s.poly([[-9,-3],[-3,-7],[6,-7],[11,-1],[6,1],[-6,1]],0xdab881,ink)
    s.rect(-7,-8,15,6,oak);s.line(-7,-8,6,-8,light)
    s.ellipse(0,-9,7,3,wood);s.ellipse(-1,-10,6,2,0xd95623)
    s.line(-3,-10,0,-12,gold)
    if(fold>0){
      const h=round(11*fold)
      s.rect(-8,-h-2,17,h+3,ink);s.rect(-7,-h,15,h,0xf1c583)
      s.line(-7,-h-1,7,-h-1,shine)
      s.line(4,-h,6,-1,0x9e562f)
      s.line(-7,-h,-3,-1,0xb36a38)
    }
    if(fold>.84){
      s.line(0,-12,0,-1,wood);s.line(-8,-6,7,-6,wood)
      s.line(1,-12,1,-1,0xbc5027);s.line(-7,-5,6,-5,0xc45c26)
      s.ellipse(1,-7,3,3,ink);s.ellipse(1,-7,2,2,0xc43823);s.dot(0,-8,gold)
    }
  }))
}

function portions(s,origin,y,t){
  for(let i=0;i<3;i++){
    const fold=ease(.779+.041*i,.832+.041*i,t)
    const gap=8+3*ease(.702+i*.017,.732+i*.017,t)
    ration(s,origin+(i-1)*gap,y,fold)
  }
}

function counter(s,t,held){
  bench(s,table,-10,21,11)
  if(t<0)return
  if(t<.68){
    if(t<.556)jug(s,10,-10,1-ease(.33,.51,t))
    loaf(s,28,-11)
  }else if(t<.69){
    loaf(s,table,-11)
    roast(s,table,-20,t)
  }else if(t<.921||held)portions(s,table,-11,t)
}

function still(s,f,t){
  grill(s,t,false);counter(s,t,true)
  if(t<.68)roast(s,t<.642?spit:table,t<.642?-18:-20,t)
}

function smoke(s,n,f,t){
  grill(s,t,t>.079&&t<.608);counter(s,t,false)
  if(!f)return
  const enter=ease(.005,.121,t),fetch=ease(.558,.677,t)
  const cut=ease(.666,.732,t),wrap=ease(.757,.91,t),out=ease(.923,1,t)
  const x=round(37-33*enter+38*fetch-28*cut+20*wrap+8*out)
  const y=round(-4+9*enter-5*fetch-3*cut+5*wrap-5*out)
  const step=round(18+x*.35)
  const feet=[x,y]
  if(t<.278||t>=.542&&t<.68){
    const lift=ease(.547,.59,t)-ease(.644,.678,t)
    const fx=round(spit+38*(1-enter)+52*fetch),fy=round(-18-3*(1-enter)-8*lift-2*fetch)
    const turn=t>.134&&t<.53?(t-.134)/.396*tau*3:0
    const handle=[fx+20,fy+4*cos(turn)],brace=[fx+15,fy+1]
    actor(s,n,21,step,feet,{near:handle,far:brace,step:enter<1||fetch>0,left:true,
      dip:1+sin(turn),lean:3,nod:1,grips:2},()=>{
      roast(s,fx,fy,t)
      s.line(fx+20,fy,...handle,wood)
      s.ellipse(...handle,2,2,ink);s.dot(...handle,sun)
    })
  }else if(t<.542){
    roast(s,spit,-18,t)
    const reach=ease(.299,.374,t)-ease(.48,.535,t)
    const spoon=point([10,-21],[-16,-26],reach)
    spoon[0]+=sin(t*tau*12)*reach*4
    const wrist=point([1,-16],[-6,-18],reach)
    actor(s,n,21,step,feet,{near:wrist,far:[wrist[0]+3,wrist[1]+1],left:reach>.45,dip:2+sin(t*tau*8),lean:3},()=>{
      shaft(s,wrist,spoon)
      if(t>.349&&t<.485)drip(s,spoon,[spoon[0]-3,-19],(t-.349)/.136,t)
      s.ellipse(...spoon,3,2,wood);s.ellipse(spoon[0],spoon[1]-1,2,1,gold)
    })
  }else if(t<.921){
    const slice=ease(.721,.78,t)
    const u=t<.786?21+10*slice:15+22*wrap
    const blade=t<.786?Math.pow(cos((t-.704)*Math.PI/.047),6):1
    const wrist=[u-5,-23+7*blade]
    actor(s,n,21,step,feet,{near:wrist,far:[u+2,-16],left:false,step:cut<1,lean:3,dip:3*blade,grips:2},()=>{
      counter(s,t,false)
      if(t<.786){
        s.rect(u-1,wrist[1]-1,8,5,ink);s.rect(u,wrist[1],6,3,steel)
        s.line(u,wrist[1]+2,u+5,wrist[1]+2,shine)
        s.line(wrist[0],wrist[1],u,wrist[1],wood)
      }else s.line(...wrist,u,-14,light)
    })
  }else{
    const tx=26+17*out,ty=-10-6*out
    actor(s,n,21,step,feet,{near:[tx-5,ty+1],far:[tx+5,ty+1],left:out<.86,step:true,lean:2,grips:2},()=>{
      s.rect(tx-16,ty,33,3,ink);s.line(tx-15,ty+1,tx+15,ty+1,sun)
      portions(s,tx,ty,t)
    })
  }
}
sheet('kippering',224,smoke,still)
