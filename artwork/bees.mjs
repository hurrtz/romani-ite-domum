import {actor,at,beam,sheet,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,ease,point} from './yard.mjs'
import {honey,drip,amber,deep,gold,cream} from './preserves.mjs'
import {bench} from './workyard.mjs'
import {resting} from './livestock.mjs'
import {wearer} from './identity.mjs'
import {cloud} from './emberwork.mjs'

const hive=-28,board=27
// The Roman keeper has hives of clay tubes lying on a bench, as Varro and
// Columella tell (2026-12-23). The Saffron League keeps the same kind, known
// along the Nile. The others have the straw basket.
function tubes(s,open){
  const clay=[0x8c5f43,0xb98a5e,0xd9b584,0xeed6a8,0xfbeecb]
  at(s,hive,0,()=>{
    s.ellipse(0,1,18,4,0x211c33,103)
    s.fine(()=>{
      for(const x of [-18,15]){
        s.rect(x,-14,6,16,ink);s.rect(x+1,-13,4,14,oak);s.line(x+1,-9,x+1,-1,sun)
      }
      s.rect(-27,-15,54,10,ink);s.rect(-26,-13,52,6,oak);s.line(-26,-12,25,-12,sun)
      const tube=(x,y,r,len,lid)=>{
        // The far end is round; coils of clay run round the wall.
        s.ellipse(x-len,y,6,r+1,ink)
        for(let u=-len;u<=0;u++){
          s.line(x+u,y-r-1,x+u,y+r+1,ink)
          for(let v=-r;v<=r;v++){
            const d=v/r,shade=d<-.75?3:d<-.3?4:d<.2?3:d<.62?2:1
            s.dot(x+u,y+v,clay[Math.max(0,shade-Number((u-round(2*Math.sqrt(1-d*d))+60)%8===0))])
          }
        }
        s.ellipse(x-len,y,5,r,clay[2]);s.line(x-len-3,y-4,x-len-3,y+3,clay[3])
        s.ellipse(x,y,6,r+1,ink);s.ellipse(x,y,5,r,clay[lid?2:0])
        if(lid){
          s.ellipse(x-1,y-1,3,r-3,clay[3]);s.ellipse(x+1,y+r-3,1,1,ink)
        }else{
          s.ellipse(x,y,4,r-2,wood)
          for(let v=-4;v<5;v+=3){s.line(x-2,y+v,x+2,y+v+1,gold);s.dot(x-1,y+v,shine)}
        }
      }
      tube(-6,-25,8,17,true);tube(17,-24,8,16,true)
      tube(8,-42,9,25,open<.01)
      // A withy across the stack keeps the tubes from rolling.
      for(const x of [-13,3]){s.line(x,-51,x,-34,wood);s.line(x+1,-51,x+1,-34,sun)}
      if(open>=.01){
        // The clay lid comes off the end and lies on the upper tube.
        const x=round(9-15*open),y=round(-42-13*sin(open*Math.PI*.5)),h=round(9-6*open),w=round(5+3*open)
        s.ellipse(x,y,w+1,h+1,ink);s.ellipse(x,y,w,h,clay[2]);s.ellipse(x-1,y-1,w-2,Math.max(1,h-2),clay[3])
      }
    })
  })
}
const tubed=n=>wearer(n)<2
function skep(s,open){
  at(s,hive,0,()=>{
    s.ellipse(0,1,18,4,0x211c33,103)
    s.fine(()=>{
      for(const x of [-18,15]){
        s.rect(x,-14,6,16,ink);s.rect(x+1,-13,4,14,oak);s.line(x+1,-9,x+1,-1,sun)
      }
      s.rect(-27,-15,54,10,ink);s.rect(-26,-13,52,6,oak);s.line(-26,-12,25,-12,sun)
      for(let i=0;i<7;i++){
        const r=23-round(i*i*.26),y=-17-i*5
        s.ellipse(0,y,r+1,9,ink)
        s.ellipse(0,y,r,8,wood)
        for(let x=-r+1;x<r;x++){
          const a=x/r,b=round(y+7*Math.sqrt(1-a*a))
          s.line(x,b-4,x,b-1,x<-3?0xffbc47:a<.4?0xdb8022:0xb55426)
          if(x%4===0)s.line(x,b-1,x+1,b-4,x<-3?0xf9a348:0x9a4226)
          if((x+i)%3===0)s.dot(x,b-4,x<-1?shine:sun)
        }
      }
      s.ellipse(0,-47,15,6,ink);s.ellipse(0,-47,14,5,light);s.ellipse(0,-47,12,4,wood)
      for(let dx=-9;dx<10;dx+=5){
        s.line(dx,-48,dx+2,-45,gold);s.dot(dx,-48,shine)
      }
      for(const x of [-13,12]){
        s.line(x,-42,x*1.6,-14,wood);s.line(x+1,-42,x*1.6+1,-14,light)
      }
      s.ellipse(7,-17,7,7,deep);s.ellipse(7,-16,5,6,ink)
      s.rect(-1,-12,19,3,ink);s.line(0,-11,16,-11,light)
      // Tip the cap on its rear edge while removing a comb. It drops
      // back into place under its own weight as the frame clears it.
      if(open<.01){
        s.ellipse(0,-47,17,7,ink);s.ellipse(0,-48,16,6,sun);s.ellipse(-1,-50,13,5,light)
        s.ellipse(0,-54,5,5,ink);s.ellipse(0,-54,4,4,oak);s.ellipse(-1,-56,2,1,shine)
      }else{
        const j=-1.52*open,c=cos(j),d=sin(j)
        const pin=(x,y)=>[-16+(x+16)*c-y*d,-47+(x+16)*d+y*c]
        s.poly([pin(-16,0),pin(-11,-7),pin(6,-9),pin(16,-4),pin(16,3),pin(8,6),pin(-7,6)],sun,ink)
        for(let i=-16;i<=16;i++){
          const r=round(7*Math.sqrt(1-(i/16)**2))
          s.line(...pin(i,-r-3),...pin(i,r),sun)
          s.dot(...pin(i,-r-3),ink);s.dot(...pin(i,r),ink)
          if(r>0){
            s.line(...pin(i,-r-2),...pin(i,r-1),sun)
            s.line(...pin(i,-r-1),...pin(i,-r+1),light)
            if(r>3)s.line(...pin(i,1),...pin(i,r-2),oak)
          }
        }
        s.ellipse(...pin(0,-7),4,4,ink);s.ellipse(...pin(0,-7),3,3,oak)
        s.dot(...pin(-1,-8),cream)
      }
    })
  })
}

function swarm(s,t,scatter,count){
  s.fine(()=>{
    for(let i=0;i<count;i++){
      const speed=t*tau*(2+(i*3)%4)+i*2.675
      const u=round(hive*2+8+cos(speed)*(19+7*(i%3)+scatter*9))
      const v=round(-37+12*sin(speed*2)+i%4*3+12*cos(speed)-scatter*10)
      s.ellipse(u,v,3,2,ink);s.rect(u-1,v-1,2,3,gold);s.dot(u-2,v,light)
      const dir=cos(speed)>0?-1:1
      s.dot(u+dir*3,v-1,ink)
      s.line(u,v-2,u-dir*3,v-2-round(2*sin(speed*3)),0xfffeed,202)
    }
  })
}

// Columella's smoke pot: a jar of clay with a narrow spout for the smoke and
// an opening at the other end to blow into (2026-12-23; the keeper used to
// carry a tin with bellows, which nobody had before the nineteenth century).
function smoker(s,x,y,puff){
  at(s,x,y,()=>s.fine(()=>{
    const clay=[0x7a4a30,0xa5673f,0xc98a58,0xe8b681]
    for(let u=-18;u<=13;u++){
      const r=u<-8?2+round((u+18)*.28):u>9?round(8-(u-9)*1.2):round(8.4*Math.sqrt(1-((u-1)/15)**2))
      for(let v=-r-1;v<=r+1;v++){const q=v/(r+1);s.dot(u,v-(u<-8?round((-8-u)*.45):0),Math.abs(v)>r?ink:clay[q<-.55?2:q<-.1?3:q<.45?1:0])}
    }
    s.ellipse(-18,-5,2,3,ink);s.dot(-18,-5,puff>.4?0xff9a3c:0x8a3a20);s.ellipse(13,0,2,4,ink)
    s.line(-6,-8,8,-8,clay[0]);for(const u of [-3,1,5])s.ellipse(u,1,1,1,puff>.4?0xffb347:0x5c2a1c)
    // The handle on top.
    s.line(-2,-10,-2,-13,ink);s.line(5,-10,5,-13,ink);s.line(-2,-14,5,-14,ink);s.line(-1,-13,4,-13,clay[2])
  }))
}

function comb(s,x,y,amount,j){
  at(s,x,y,()=>s.fine(()=>{
    const transform=(u,v)=>[cos(j)*u-sin(j)*v,sin(j)*u+cos(j)*v]
    const edge=[[-14,-10],[14,-10],[12,3],[8,8],[6,6],[1,11],[-6,9],[-12,5]]
    s.poly(edge.map(a=>transform(...a)),0xd96e12,wood)
    for(let i=-1;i<3;i++)for(let k=-2;k<3;k++){
      const a=5*k+2*(i%2),b=i*4-2
      if(Math.abs(a)>10||b>4&&Math.abs(a)>7)continue
      const col=(i+2+3*k+6)%4/4<amount?gold:0xb9511d
      const p=transform(a,b)
      s.ellipse(...p,2,2,col);s.dot(p[0]-1,p[1]-1,col===gold?cream:light)
    }
    for(let v=-12;v<=-8;v++)s.line(...transform(-16,v),...transform(16,v),[ink,light,sun,oak,ink][v+12])
  }))
}

const aPos=board-8,bPos=board+6
function still(s,n,f,t,attended=false){
  const a=ease(.506,.621,t),b=ease(.67,.793,t)
  ;(tubed(n)?tubes:skep)(s,ease(.184,.236,t)-ease(.346,.405,t))
  bench(s,board,-10,19,11)
  if(!attended||t<.919){
    honey(s,aPos,-11,a,t>.849);honey(s,bPos,-11,b,t>.892)
  }
  if(!attended&&t>.265&&t<.807)comb(s,2,-4,1-.48*(a+b),0)
}

function work(s,n,f,t){
  // Benches and pots are the same for everybody.
  s.joinery=0
  still(s,n,f,t,!!f)
  if(!f)return
  const enter=ease(.002,.065,t),reach=ease(.17,.254,t),move=ease(.343,.479,t)
  const second=ease(.616,.692,t),cover=ease(.801,.853,t),leave=ease(.926,1,t)
  const x=round(12-19*enter-6*reach+20*move+12*second+7*cover+15*leave)
  const y=round(-5+8*enter-3*move+1*second-4*leave)
  const phase=sin(t*tau*16)
  const feet=[x,y],step=round(22+x*.32)
  if(t<.184){
    const pin=[x-7,y-14+round(phase*2)]
    actor(s,n,23,step,feet,{near:[pin[0]+4,pin[1]],far:[pin[0]-1,pin[1]+2],left:true,
      lean:3,nod:1,dip:2+phase,grips:2,step:enter<1},()=>smoker(s,...pin,(phase+1)/2))
    cloud(s,f,{x:x-16.5,y:y-17,from:15,to:41,every:.7,life:18,rise:16,drift:-30,size:12,color:0xe9e4d8,alpha:150,spread:1.5})
  }else if(t<.253){
    const p=ease(.183,.245,t)
    const grip=point([x-8,-22],[x-14,-26],p)
    actor(s,n,23,f,feet,{near:grip,far:[grip[0]+1,grip[1]+2],left:true,dip:1,lean:4,grips:2},()=>{})
  }else if(t<.808){
    const lift=ease(.248,.324,t)
    const tip=ease(.45,.503,t)-ease(.778,.811,t)
    const w=ease(.317,.433,t)
    // Lower the comb to chest height as the keeper turns. Clear the
    // brim and raise it again only once it is beside the first pot.
    const cx=round(x-12+22*w+2*tip)
    const cy=round(-20-7*lift+w+phase*tip+13*sin(Math.PI*w))
    const a=ease(.506,.621,t),b=ease(.67,.793,t)
    const high=[cx-4,cy-3],low=[cx+4,cy-2]
    actor(s,n,23,step,feet,{near:w>.55?high:low,far:w>.55?low:high,left:w<.55,
      step:move>0&&move<1||second>0&&second<1,lean:3,grips:2,nod:2*tip},()=>{
      if(t>.448)still(s,n,f,t,true)
      if(t>.506&&t<.635)drip(s,[cx+1,cy+4],[aPos,-19],(t-.506)/.129,t)
      if(t>.67&&t<.799)drip(s,[cx+1,cy+4],[bPos,-19],(t-.67)/.129,t)
      comb(s,cx,cy,1-.48*(a+b),tip*.35)
    })
  }else if(t<.919){
    const side=ease(.838,.893,t)
    const xy=[aPos+side*(bPos-aPos),-21+2*phase]
    actor(s,n,23,step,feet,{near:[xy[0]-2,xy[1]],far:[xy[0]+2,xy[1]],left:xy[0]<x,dip:1+sin(t*tau*18),grips:2},()=>{
      still(s,n,f,t,true)
      s.line(xy[0]-5,xy[1],xy[0]+5,xy[1],light)
    })
  }else{
    const tx=round(board-1+24*leave),ty=round(-10-3*leave)
    actor(s,n,23,step,feet,{near:[tx-5,ty+1],far:[tx+5,ty+1],step:leave>0,grips:2},()=>{
      s.rect(tx-12,ty,24,3,ink);s.line(tx-11,ty+1,tx+10,ty+1,sun)
      honey(s,tx-7,ty,1,true);honey(s,tx+7,ty,1,true)
    })
  }
  swarm(s,t*3,ease(.056,.16,t)-ease(.493,.73,t),5)
}
sheet('nectar',240,work,(s,f,t,n)=>{s.joinery=0;still(s,n,f,t)},true)
resting('hives',48,true,(s,n,f,t)=>{
  ;(tubed(n)?tubes:skep)(s,0);bench(s,board,-10,19,11)
  swarm(s,t,0,6)
})
