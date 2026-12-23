import {sheet,cues,at as place,ease,mix,clamp} from './yard.mjs'
import {track,noise,drift,rod,limb,along,shadow,fall,stream,tipped,walk,stroll,person,lathe,mouth,tub,basket,wicker,pine,oakwood,willow,terracotta} from './homestead.mjs'

// A small press for the yard beside the great one of the house: a frame of
// beams, a wooden screw and a cage of staves. The bar is pulled round, drawn
// out and put into the next hole; the juice runs off the stone into a tub and
// goes from there into the jar, one ladle after the other.
const {round,floor,sin,cos,abs,max,min,hypot,sqrt,PI}=Math
const COUNT=288,LAST=COUNT-2
const STONE=[-15,3],BEAM=-43,HOME=[33,1],FRUIT=[45,4],TUB=[-2,13],JAR=[27,14],LADLES=[9,6]
const LIFTS=7,TIP=16,BACK=31,PULL=64,STROKE=14,STROKES=8,LADLE=PULL+STROKE*STROKES+8,SCOOP=14,SCOOPS=6,CLOSE=LADLE+SCOOP*SCOOPS
const top=STONE[1]-8,rock=[0x24222a,0x47454b,0x68666a,0x89857f,0xa8a398,0xc7c0ae,0xe5dcc6]
const juice=[0x6d2417,0x9c3f1d,0xc8652a,0xe99346,0xffc77d,0xffe3b0,0xffe3b0]
const reds=[0x4c1518,0xa32222,0xd83a2c,0xf98a5c]
function apple(s,x,y,r=2.4){
  s.fine(()=>{
    const u=round(2*x),v=round(2*y),w=round(r)
    for(let j=-w-1;j<=w+1;j++)for(let i=-w-1;i<=w+1;i++){
      const d=hypot(i,j)
      if(d<=r+.9)s.dot(u+i,v+j,d>r?reds[0]:i+j>1.6?reds[1]:i+j<-1.9?reds[3]:reds[2])
    }
  })
}
function pile(s,x,y,rx,count,high,seed=0){
  const list=[]
  for(let i=0;i<count;i++){const r=sqrt((i+.5)/count),a=i*2.4+seed;list.push([r*cos(a)*rx,r*sin(a)*rx*.33-(1-r)*high])}
  list.sort((p,q)=>p[1]-q[1]).forEach(([u,v])=>apple(s,x+u,y+v))
}

// The plate sinks fast at first and then bites; the third and the sixth pull
// press out juice and nothing gives, so they can be played again.
const DOWN=[-24,-20.5,-17.6,-17.6,-15.9,-14.8,-14.8,-14.1,-13.6]
const work=f=>{
  const u=f-PULL,k=max(0,min(STROKES,floor(u/STROKE))),v=u<0?0:k<STROKES?u-k*STROKE:0,go=k<STROKES&&u>=0?ease(0,7.5,v):0
  return {k,v,plate:mix(DOWN[k],DOWN[min(STROKES,k+1)],go),turned:(k+go)*66*PI/180,go}
}
// The plate reaches the fruit in the second pull.
const STOP=PULL+STROKE*STROKES,FLOW=PULL+STROKE+5,HOLE=[4,7]
const LONG=19
const barAt=(plate,a)=>[STONE[0]+LONG*cos(a),plate-4+.42*LONG*sin(a)]

function press(s,f,part){
  const {plate,turned}=work(f),[x,y]=STONE,packed=f<TIP+4?0:ease(TIP+4,BACK-3,f)
  if(part==='back'){
    shadow(s,x+3,y+2,44,12,.4)
    lathe(s,x,y,16,()=>27,rock,{flat:.34,skin:(a,j)=>(j===8?-1.4:0)+(noise(floor(a*5)+(j>8?3:0),j>8?1:0)-.5)*1.3+(noise(floor(a*22),j)>.86?-.8:0)})
    const wet=f>=FLOW
    mouth(s,x,top,27,rock,1,(p,q,i,j)=>{const d=hypot(p,q);return d>.74&&wet?juice[drift(i*.2+f*.4,j*.5)>.55?3:2]:d>.72?rock[2]:rock[noise(i>>1,j)>.7?5:4]},{flat:.34,lip:3})
    for(const d of [-16,16])limb(s,[[x+d,y+1],[x+d,BEAM+1]],[4,3.4],pine,1.4)
    // Diagonal struts carry the pull of the bar.
    for(const d of [-1,1])rod(s,[x+d*15,BEAM+9],[x+d*8,BEAM+1],1.8,pine)
  }
  if(part==='cage'){
    const cage=18,h=18,front=packed>0
    // Fruit first, then the staves before it.
    mouth(s,x,top-h/2,cage,oakwood,8,()=>oakwood[1])
    if(front){
      const level=max(top-1.5-7*packed,plate+4)
      const crushed=ease(FLOW,PULL+STROKE*4,f)
      if(crushed<.5)pile(s,x,level,7.4,round(8+10*packed),1.6*(1-crushed*2))
      else s.fine(()=>{for(let j=-6;j<=6;j++)for(let i=-16;i<=16;i++)if(hypot(i/16,j/5.6)<=1)s.dot(2*x+i,2*level+j,noise(i>>1,j)>.6?juice[2]:noise(i,j>>1)>.4?reds[1]:0x7b2a1c)})
    }
    board(s,x,plate,cage-2)
    lathe(s,x,top,h,()=>cage,oakwood,{flat:.34,skin:(a,j)=>{
      const k=((a/PI*13)%1+1)%1,band=abs(j-4)<1.5||abs(j-14)<1.5
      if(band)return -1.4
      return k<.24?-9:k<.4?.6:0
    }})
    // What shows between the staves: the red of the fruit, then its juice.
    if(front)s.fine(()=>{
      const full=round(h*packed*(plate>top-h/2?clamp((top-plate-2)/(h/2)):1))
      for(let q=0;q<13;q++){
        const a=-PI/2+PI*(q+.12)/13,i=round(cage*sin(a)),z=cos(a)
        for(let j=1;j<max(2,full);j++)if(abs(j-4)>=1.5&&abs(j-14)>=1.5){
          const run=f>=FLOW-3&&noise(q,floor((j+f*1.3)/3))>.55
          s.dot(2*x+i,2*top-j+.34*cage*z,run?juice[3]:reds[noise(q,j>>1)>.5?2:1])
        }
      }
    })
    screw(s,x,plate,turned)
    limb(s,[[x-20,BEAM],[x+20,BEAM]],[5,5],pine,1.6)
    s.fine(()=>{for(const d of [-16,16])for(const e of [-2,2]){s.ellipse(2*(x+d)+e,2*BEAM,1,1,pine[1])}})
    screwTop(s,x,plate,turned)
  }
}
const board=(s,x,y,r)=>{
  lathe(s,x,y+2,5,()=>r,pine,{flat:.34})
  s.fine(()=>{for(let j=-6;j<=6;j++)for(let i=-r;i<=r;i++){const d=hypot(i/(r+.3),j/(.34*r));if(d<=1)s.dot(2*x+i,2*y-1+j,d>.9?pine[j<0?3:6]:abs(i)%7===3?pine[3]:pine[5])}})
}
function screw(s,x,plate,turned){
  const from=plate+.5,h=round(2*(from-BEAM))
  lathe(s,x,from,h,()=>4,oakwood,{flat:.3,skin:(a,j)=>((j-turned*3.473-a*1.2)%4+4)%4<1.5?-1.9:.4})
  // The head with a hole for the bar on every side.
  lathe(s,x,plate-1.6,9,()=>7,pine,{flat:.3,skin:(a,j)=>{const k=(((a+turned)/(66*PI/180))%1+1)%1;return j>2&&j<7&&k<.3?-4:j===0||j===8?-1:0}})
}
function screwTop(s,x,plate,turned){
  const rise=max(6,round(2*(BEAM-(plate-26.5))))
  lathe(s,x,BEAM-2,min(rise,14),()=>4,oakwood,{flat:.3,skin:(a,j)=>((j-turned*3.473-a*1.2+1)%4+4)%4<1.5?-1.9:.4})
}
const bar=(s,a,b)=>rod(s,a,b,1.8,pine,1.5)
const LEANS=[[4.5,8],[6.5,-20]]

const level=f=>f<FLOW?0:f<LADLE?.9*clamp((f-FLOW-3)/(STOP-FLOW)):.9-.62*(min(SCOOPS,floor((f-LADLE)/SCOOP))+ease(2,4,(f-LADLE)%SCOOP)*(f<CLOSE?1:0))/SCOOPS
function vessels(s,f){
  const [x,y]=TUB,{k,v}=work(f),runs=f>=FLOW&&f<LADLE+6
  // A spout of bark leads from the stone.
  rod(s,[-6.5,top+3.6],[-3,top+6],2.4,oakwood,2)
  if(runs)s.fine(()=>{for(let i=0;i<8;i++){const p=along([-6.5,top+3.2],[-3,top+5.6],i/7);s.dot(2*p[0],2*p[1]-1,juice[3]);s.dot(2*p[0]+1,2*p[1]-1,juice[(i+f)%4?4:5])}})
  const l=level(f)
  s.stand(x,y,7)
  tub(s,x,y,14,13,pine,{depth:8-6*l,paint:l>.02?(p,q,i,j)=>juice[drift(i*.25+f*.2,j*.6)>.62?4:3]:null,bands:[.2,.8],count:9})
  if(runs)stream(s,f,[-2.8,top+6.4],[-2.2,y-6+2*(1-l)],f>=LADLE?.4:.6+1.5*(ease(1,5,v)-ease(8,13,v)),[juice[1],juice[2],juice[3],juice[4],juice[5]])
  const [u,w]=JAR,full=f<LADLE?.1:min(1,.1+.9*(f-LADLE)/(CLOSE-LADLE))
  shadow(s,u+1.5,w+1,18,5,.34)
  lathe(s,u,w,27,j=>j<20?6+7.4*sin(PI*(.1+j/27*.9))**.8:track(j,[20,7.4],[22,6],[25,7.4],[26,8]),terracotta,{flat:.32,skin:(a,j)=>j===17||j===19?-1.2:0})
  mouth(s,u,w-13.5,8,terracotta,5-4*full,full>.15?()=>juice[3]:null)
}
function heap(s,f){
  const away=f>=5&&f<BACK+13
  shadow(s,56,2.5,19,6,.32)
  creel(s,57,1.5,1)
  if(!away){s.stand(...FRUIT,7);creel(s,...FRUIT,f<5?1:0)}
}
function creel(s,x,y,full){
  basket(s,x,y,14,14,{depth:6,paint:()=>0x3a1f1a})
  if(full>0)pile(s,x,y-7.4+1.6*(1-full),5,round(3+9*full),2.4*full)
}

function scene(s,n,f,people){
  const {k,v,plate,go}=work(f),pulling=f>=PULL&&f<PULL+STROKE*STROKES
  heap(s,f)
  press(s,f,'back');press(s,f,'cage')
  const fetch=people?f<PULL?ease(PULL-4,PULL,f):1-ease(STOP,STOP+4,f):0
  if(f<PULL-4||f>=STOP+4||!people)bar(s,...LEANS)
  if(!f||!people){vessels(s,f);if(f)rest(s,f);return}
  if(f<PULL){
    const [bx,by]=FRUIT
    if(f<LIFTS||f>=BACK+9){
      const back=f>=BACK+9,u=back?f-BACK-9:f
      if(back&&u>=8){return barred(s,n,f,fetch,[[BACK+17,...HOME],[PULL-4,...HOLE]])}
      const p=back?track(u,[0,[HOME[0]+8,-7]],[4,FRUIT]):track(u,[1,[HOME[0]+7,-5]],[4,[bx,by]],[LIFTS,[HOME[0]+8,-7]])
      const b=back?ease(0,4,u)-ease(4.5,8,u):ease(1,4,u)-ease(4,LIFTS,u),holds=back?u<4:u>=5
      const q=back&&u>=4?track(u,[4,FRUIT],[8,[HOME[0]+5,-3]]):p
      person(s,n,8,0,HOME,{near:[q[0]-5,q[1]-5.5],far:[q[0]+5,q[1]-6.5],lean:1+2.6*b,dip:1+4.4*b,nod:1,grips:2},()=>{if(holds)creel(s,...p,back?0:1)})
      vessels(s,f);return
    }
    const at=f<TIP?walk(f,[[LIFTS,...HOME],[TIP-1,8,6]]):f<BACK?{x:8,y:6,moving:false,beat:0,left:true}:walk(f,[[BACK,8,6],[BACK+9,...HOME]])
    const d=f<BACK?-1:1,u=f-TIP
    const up=f<TIP?ease(LIFTS+3,TIP,f):f<BACK?1-ease(12,15,u):0,tip=f<TIP||f>=BACK?0:-1.9*ease(1,6,u)*(1-ease(11,14.5,u)),shake=u>7&&u<11?.7*sin(u*PI):0
    const p=[at.x+d*(8+1.6*abs(tip)),at.y-13-14*up+shake+.7*abs(sin(at.beat*PI/4))]
    person(s,n,8,at.beat,[at.x,at.y],{near:[p[0]-d*4.5,p[1]+1.5],far:[p[0]+d*2,p[1]+3.5*up-1],left:d<0,step:at.moving,lean:up*2.4,dip:.6,nod:0,grips:2},()=>{
      if(abs(tip)<.1)creel(s,p[0],p[1]+3.5,f<BACK?(f<TIP+3?1:.2):0)
      else tipped(s,p,tip,{r:14,height:14,ramp:willow,spread:.26,skin:wicker()})
      if(tip&&u<9)for(let i=0;i<4;i++)if(noise(i,7)*9>u-2)apple(s,p[0]-3.5-i,p[1]-1.5+i*.9)
    })
    for(let i=0;i<20;i++){
      const born=3.5+i*.42,age=u-born,over=[p[0]-6.6,p[1]+.4],land=[STONE[0]+(noise(i,3)-.5)*13,top-8]
      if(f<TIP||f>=BACK||age<0||age>3)continue
      const t=min(1,age/2.2);apple(s,mix(over[0],land[0],t),mix(over[1],land[1],t*t))
    }
    vessels(s,f);return
  }
  if(pulling){
    const y=plate,A=78*PI/180,B=12*PI/180
    // Pull, draw the bar out, swing it back over, push it into the next hole.
    const a=v<8?mix(A,B,ease(0,7.5,v)):mix(B,A,ease(9,12.4,v)),out=ease(7.6,9,v)-ease(12.2,13.8,v),lift=out*2.6
    const tip=barAt(y,a),dir=[cos(a),.42*sin(a)],end=[tip[0]+dir[0]*8*out,tip[1]+dir[1]*8*out-lift],root=[end[0]-dir[0]*(LONG-2),end[1]-dir[1]*(LONG-2)]
    const x=track(v,[0,3],[7.5,13.5],[9.5,13.5],[14,3]),strain=ease(0,2,v)-ease(6.5,8,v),walks=v>.5&&v<7||v>9.5&&v<13.5
    const near=[end[0]-dir[0]*1.2,end[1]-dir[1]*1.2],far=[end[0]-dir[0]*5.4,end[1]-dir[1]*5.4]
    person(s,n,8,((round((13.5-x)/2.1)%8)+8)%8,[x,7],{near,far,left:true,lean:v<8?1.6-4*strain:1.4,dip:.6+1.8*strain,nod:v<7?1:0,step:walks,grips:2},()=>{
      bar(s,root,end);
      if(out<.4){lathe(s,STONE[0],plate-1.6,9,()=>7,pine,{flat:.3,skin:(b,j)=>j===0||j===8?-1:0});bar(s,along(root,end,.3),end)}
    })
    vessels(s,f);rest(s,f);return
  }
  if(f<LADLE)return barred(s,n,f,fetch,[[STOP+4,...HOLE],[LADLE-1,...LADLES]])
  if(f<CLOSE+4){
    const u=(f-LADLE)%SCOOP,ends=f>=CLOSE,z=ends?0:u,wl=TUB[1]-6.5+4*(1-level(f))
    const left=z<6.2||z>12.4
    const hand=track(z,[0,[2,-6]],[2.6,[1,-3.5]],[4.4,[1.5,-10]],[6.2,[7,-14]],[8,[17,-12.5]],[10.8,[18.5,-12]],[12.4,[12,-14]],[14,[2,-6]])
    const bowl=track(z,[0,[-2,2]],[2,[-3.5,wl+1]],[2.8,[-1,wl]],[4.4,[-1,-2]],[6.2,[6,-4]],[8,[24.5,-4.5]],[10.8,[27,-5]],[12.4,[14,-4]],[14,[-2,2]])
    const full=z>=2.6&&z<9,down=ease(.5,2.4,z)-ease(3,5,z)
    const reach=ease(7,8.6,z)-ease(11,12.6,z)
    vessels(s,f)
    person(s,n,8,0,LADLES,{near:hand,far:left?[LADLES[0]-6,-8+2*down]:[LADLES[0]+6,-11],left,lean:left?2+2*down:1+2.6*reach,dip:1+3*down,nod:1,grips:1},()=>{
      rod(s,bowl,hand,1.1,pine);scoop(s,...bowl,full,z>2&&z<2.8)
    })
    if(z>=8.4&&z<11.4)stream(s,z,[bowl[0]+1.6,bowl[1]+.5],[JAR[0],JAR[1]-13],1.1,[juice[1],juice[2],juice[3],juice[4],juice[5]],{start:z>10.6?.5:0})
    fall(s,z,{from:4,to:7,count:3,origin:t=>[mix(-1,8,(t-4)/3),0],floor:TUB[1]-5,colors:[juice[3],juice[2]],rest:0,seed:f>>4})
    return
  }
  // A lid of wood on the jar, and he stretches his back.
  const u=f-CLOSE-4,p=track(u,[0,[LADLES[0]+3,-11]],[4,[JAR[0]-9,-6]],[8,[JAR[0]-8,-5]],[12,[LADLES[0]+4,-12.5]]),b=ease(0,4,u)-ease(8,12,u)
  vessels(s,f)
  rest(s,f)
  person(s,n,8,0,[mix(LADLES[0],LADLES[0]+4,ease(0,3,u)),LADLES[1]],{near:[p[0]+5*b,p[1]],far:[p[0]+7*b,p[1]-1],lean:3*b,dip:2.4*b,nod:b>.3?1:0,grips:b>.7?2:0})
  if(u>=6)lathe(s,JAR[0],JAR[1]-13,4,()=>8.6,pine,{flat:.32})
}
// He takes the bar from the post on the way and leaves it there afterwards.
function barred(s,n,f,share,marks){
  const at=walk(f,marks)
  if(share<=0){stroll(s,n,8,at,{left:true});vessels(s,f);rest(s,f);return}
  const end=barAt(work(f).plate,78*PI/180),a=along(LEANS[1],end,share),b=along(LEANS[0],[STONE[0]+2*cos(1.36),work(f).plate-4],share),l=hypot(a[0]-b[0],a[1]-b[1])
  const p=q=>along(a,b,q/l)
  person(s,n,8,0,HOLE,{near:p(1.2),far:p(5.4),left:true,lean:1.4,dip:.6,grips:2},()=>bar(s,b,a))
  vessels(s,f);rest(s,f)
}
function scoop(s,x,y,full,under){
  if(under)return
  lathe(s,x,y+1.6,6,j=>3+1.6*min(1,j/3),oakwood,{flat:.34})
  mouth(s,x,y-1.4,4.6,oakwood,1,full?()=>juice[4]:null,{lip:1})
}
// The ladle leans in the tub until it is wanted.
function rest(s,f){if(f<LADLE||f>=CLOSE+4)rod(s,[TUB[0]-3,TUB[1]-6],[TUB[0]-8,TUB[1]-15],1.1,pine)}

// Everything stands a little to the left of where it was measured.
const LEFT=-6
sheet('juicing',COUNT,(s,n,f)=>place(s,LEFT,0,()=>scene(s,n,f,true)),(s,f)=>place(s,LEFT,0,()=>scene(s,0,f,false)))
const at=f=>(f-1)/LAST
cues('juicing',COUNT,[['fall',at(TIP+5)],...Array.from({length:STROKES},(_,i)=>['press',at(PULL+STROKE*i+2)]),...Array.from({length:SCOOPS},(_,i)=>['pour',at(LADLE+SCOOP*i+9)])])
