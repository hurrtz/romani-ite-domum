import {sheet,cues,at} from './yard.mjs'
import {stake} from './forge.mjs'
import {keyed,person,pictures,bar,shape,along,hammer,tongs,sparks,steam,swing,tap,shadow,litter,glowing,blend,noise,shade,
  timber,ironware,steelware,brass,edge,fine,ease,mix,clamp,round,sin,cos,PI,abs,floor,min,max} from './handwork.mjs'

// A smith forges a sword (owner, 2026-12-23): two heats with heavy blows, the
// blade grows on the anvil, is quenched and gets its hilt. A blow takes ten
// pictures. A stretch from one blow to the next can be played again, so all
// that changes for good changes with a blow outside of those stretches.
const COUNT=256,BLOW=10
const FORGE=-33,STAND=-10,FLOOR=3
const FACE=-16.4,HIT=9
// Pictures: fire, blows, fire, blows, quench, hilt, a look at it, the rack.
const RAKE=8,ONE=36,AGAIN=80,TWO=108,DIP=156,HILT=198,LOOK=220,GO=233,SET=248
const FIRST=[0,1,2,3].map(i=>ONE+BLOW*i),SECOND=[0,1,2,3].map(i=>TWO+BLOW*i)
const BLOWS=[...FIRST,...SECOND],TAPS=[0,1,2].map(i=>HILT+8*i)
const BED=[FORGE,-15.5],TUB=[30,4],BLOCK=[18,10],RACK=[45,-1]
const LENGTH=15,PLUNGE=SECOND[3]+6

// ---- furniture ----
const BRICK=[0x371b19,0x74301f,0x97432a,0xb75a35,0xd88a56]
function forge(s,glow,k,period){
  shadow(s,FORGE,3,13,3)
  s.fine(()=>{
    const x0=2*FORGE-23,x1=2*FORGE+22,top=-27
    // The front, course by course, with a few darker and burnt bricks.
    for(let y=top;y<=5;y++)for(let x=x0;x<=x1;x++){
      const row=floor((y-top)/6),shift=row%2?5:0,col=floor((x-x0+shift)/10),own=noise(col,row)
      const joint=(y-top)%6===5||(x-x0+shift)%10===9
      let c=joint?BRICK[0]:shade(BRICK.slice(1),.35+.45*own-((y-top)%6>3?.18:0)+((y-top)%6===0?.2:0)-(x>x1-8?.2:0))
      if(x===x0||x===x1||y===5)c=BRICK[0]
      s.dot(x,y,c)
    }
    // Its left end in the shade: depth runs to the upper left.
    for(let d=1;d<=11;d++)for(let y=top-d;y<=5-d;y++){
      const row=floor((y+d-top)/6),joint=(y+d-top)%6===5||(d+(row%2?3:0))%6===0
      s.dot(x0-d,y,d===11||y===5-d||joint?BRICK[0]:shade(BRICK.slice(1),.05+.25*noise(floor(d/6),row+3)))
    }
    // A slab with a rim around the bed of charcoal, and a low wind wall.
    for(let i=0;i<11;i++)s.line(x0-i,top-1-i,x1-i,top-1-i,i===0?0x3c3532:i===1?0x9c8f80:i===10?0x4a413c:0x776b61)
    // The wall keeps the wind off and stands on the back edge of the slab.
    for(let y=0;y<13;y++)for(let x=x0-11;x<=x1-12;x++){
      const row=floor(y/6),col=floor((x+(row%2?5:0)+200)/10),joint=y%6===5||(x+(row%2?5:0)+200)%10===9
      const out=x===x0-11||x===x1-12||y===12
      s.dot(x,top-11-y,out||joint?BRICK[0]:shade(BRICK.slice(1),.2+.4*noise(col,row+7)+(y%6===4?.15:0)))
    }
  })
  const [bx,by]=BED.map(fine)
  shape(s,[bx-19,by-5,bx+19,by+5],(x,y)=>{
    const u=(x-bx)/18,v=(y-by)/4.6,d=u*u+v*v
    if(d>1)return null
    const lump=noise(floor((x+(floor(y/2)%2))/3),floor(y/2)),beat=.12*sin(2*PI*k/period+lump*6)
    const heat=glow*(1.12-d*.85)+beat*glow+(lump-.5)*.5
    return heat<.24?(lump>.6?0x47414a:0x2a262d):glowing(clamp(heat*.95))
  },0x1f1a1f)
}
function flames(s,glow,k,period){
  if(glow<.25)return
  const [bx,by]=BED.map(fine)
  s.fine(()=>{
    for(let i=-9;i<=9;i++){
      const wave=sin(2*PI*k/period+i*1.7)+.7*sin(4*PI*k/period-i*2.3)
      const h=round((glow*(9-abs(i)*.75)+2)*(.62+.3*wave))
      for(let j=0;j<h;j++){
        const u=j/h,x=bx+round(i*1.35+u*sin(2*PI*k/period+i)*1.5)
        s.dot(x,by+1-j,u<.3?0xfff0a0:u<.62?0xffb236:0xe85a1a)
        if(u<.5)s.dot(x+1,by+1-j,u<.25?0xffdf78:0xf98324)
      }
    }
    // Embers climb out of the bed and go out.
    for(let i=0;i<5;i++){
      const age=((k/period+i/5)%1+1)%1
      if(age<.75*glow+.1)s.dot(bx+round((noise(i,3)-.5)*22+3*sin(age*7+i)),by-6-round(age*26),glowing(.85-age*.7))
    }
  })
}
function tub(s,part){
  const [x,y]=TUB.map(fine)
  if(part==='back'){
    shadow(s,TUB[0]+.5,TUB[1]+1,8.5,2.6)
    shape(s,[x-14,y-24,x+14,y-13],(a,b)=>{
      const u=(a-x)/13.5,v=(b-y+18.5)/4.6,d=u*u+v*v
      return d>1?null:d>.76?(b<y-18?timber[2]:timber[3]):b<y-19?0x1f4258:(a+b*3)%17<5?0x8fc4c9:0x3f7f93
    },timber[0])
    return
  }
  shape(s,[x-14,y-19,x+14,y+4],(a,b)=>{
    const u=(a-x)/13.5
    if(abs(u)>1)return null
    const bow=4.4*Math.sqrt(1-u*u),low=y+bow-1-abs(u)*0,high=y-18.5+bow
    if(b<high||b>low||abs(a-x)>13.5-(b-y+19)*.07)return null
    const hoop=[4,14].find(h=>b-high>=h&&b-high<h+2.6)
    if(hoop!==undefined)return shade(ironware.slice(1),.62-.55*u)
    const stave=floor((a-x+14)/4)
    return (a-x+14)%4<1?timber[1]:shade(timber.slice(1),.72-.5*u+.18*(noise(stave,2)-.5)+(b-high<1?.3:0))
  },timber[0])
}
function rack(s,sword){
  const [x,y]=RACK
  shadow(s,x,y+1,9,2.4)
  for(const d of [-7,7])bar(s,[x+d,y+1],-PI/2,20,1,timber)
  bar(s,[x-7.5,y-3],0,15,.9,timber)
  bar(s,[x-8.5,y-18],0,17,1.2,timber)
  for(const d of [-5,-1,3])bar(s,[x+d,y-18.6],-.9,2,.5,timber)
  if(sword)weapon(s,[x+1,y-20.4],PI/2+.02,{length:LENGTH,heat:0,hilt:1,taper:1})
}
// The block under the point of the blade while the hilt goes on.
function block(s){
  const [x,y]=BLOCK
  shadow(s,x,y,4.5,1.6)
  bar(s,[x,y],-PI/2,3,3,timber,{paint:(u,v)=>u>2.2?timber[4]:null})
}

// ---- the piece of work, from the end that the tongs or the hand hold ----
function weapon(s,p,angle,{length,heat=0,hilt=0,taper=0,roll=0,wide=1,glint=-1,waterline=Infinity}){
  const half=u=>{
    const body=mix(1.35,1.05,taper)*wide*(1+.25*sin(PI*roll)),left=length-u
    return left<4.5*taper?max(.25,body*Math.sqrt(left/(4.5*taper+.01))):body
  }
  bar(s,p,angle,length,half,steelware,{line:heat>.35?0x4a1712:edge,floor:waterline,paint:(u,v)=>{
    const here=clamp(heat*(.55+.6*u/length))
    const cold=abs(v)<.22&&u<length-4?steelware[1]:v*cos(angle)<0||abs(cos(angle))<.2&&v>0?steelware[4]:steelware[2]
    if(glint>=0&&abs(u-glint*length)<1.4)return 0xffffff
    if(heat<=.02)return cold
    const hot=glowing(here*(roll>.2&&roll<.8?.86:1)+(v*cos(angle)<0?.1:-.06))
    return blend(cold,hot,min(1,heat*3))
  }})
  if(hilt<=0)return
  handle(s,along(p,angle,-7*(1-hilt)),angle)
}
// Guard, grip and pommel, from the guard back.
function handle(s,p,angle){
  bar(s,along(p,angle,-4),angle,4,.7,[edge,0x3f211c,0x6d3a28,0x8f5133,0xb9744a],{paint:u=>floor(u*2)%2?0x54291f:null})
  bar(s,along(p,angle,-.2,-2.4),angle+PI/2,4.8,.6,brass)
  const [a,b]=along(p,angle,-4.8).map(fine)
  shape(s,[a-3,b-3,a+3,b+3],(x,y)=>(x-a)**2+(y-b)**2>5?null:x+y<a+b-1?brass[4]:x+y<a+b+2?brass[3]:brass[2])
}

// ---- what happens when ----
const last=(f,list)=>list.filter(t=>t<=f).at(-1)
// Heat and length change with a blow only, so the stretches can repeat.
function metal(f){
  const drawn=BLOWS.filter(t=>t<=f).length,now=last(f,BLOWS)
  const grow=n=>[6,6,7,8.5,10,10,12,13.5,LENGTH][n]
  const length=now===undefined?6:mix(grow(drawn-1),grow(drawn),clamp((f-now+1)/1.5))
  let heat=.55+.45*ease(1,RAKE,f)
  if(f>=ONE)heat=[1,1,.9,.8,.7][FIRST.filter(t=>t<=f).length]
  if(f>76)heat=mix(.7,1,ease(76,AGAIN,f))
  if(f>=TWO)heat=[1,1,.9,.82,.72][SECOND.filter(t=>t<=f).length]
  if(f>SECOND[3]+4)heat=mix(.72,.6,ease(SECOND[3]+4,DIP,f))
  if(f>=DIP)heat=.6*(1-ease(DIP,DIP+5,f))
  return {length,heat,taper:clamp((drawn-4)/4)}
}
function smith(s,n,f,people){
  const {length,heat,taper}=metal(f)
  // Hammer, tongs and blade are in somebody's hands or lie where they belong.
  const blow=last(f,BLOWS),age=blow===undefined?-1:f-blow
  const raking=f<24||f>=78&&f<96
  const loop=f<ONE?[f-RAKE,12]:f<AGAIN-2?[f-ONE,10]:f<TWO-8?[f-AGAIN,12]:f<DIP?[f-TWO,10]:f<HILT-16?[f-DIP,12]:[f-HILT,8]
  const blaze=raking?.55+.45*max(ease(2,RAKE,f)*(1-ease(20,28,f)),ease(76,AGAIN,f)*(1-ease(92,100,f))):f<DIP?.55:mix(.55,.4,ease(DIP,SET,f))
  const placed=f>=SET
  rack(s,placed)
  forge(s,f?blaze:.4,...loop)
  flames(s,f?blaze-.1:.3,...loop)
  shadow(s,HIT+.5,1,8,3)
  at(s,5,0,()=>stake(s))
  litter(s,[HIT-4,4],[13,3],26,1,{seed:4,chips:true,ramp:[0,0x241f24,0x3a343a,0x4c464c,0x5b5358]})
  if(f>=HILT-14&&f<GO+2||!f)block(s)
  if(f<PLUNGE||!people){tub(s,'back');tub(s,'front')}
  if(!people||!f){still(s,f,{length,heat,taper});return}

  // The place where he stands.
  const home=[STAND,FLOOR],water=[17,8],hilting=[5,9],store=[35,5]
  const w1=SECOND[3]+6,w2=w1+pictures(home,water),w3=HILT-16,w4=w3+5
  let feet=home,walk,boots=[[-4.5,.5,0],[5,-.5,0]]
  const way=(a,b,t0,t1)=>{const u=clamp((f-t0)/(t1-t0));feet=[mix(a[0],b[0],u),mix(a[1],b[1],u)];if(u>0&&u<1){walk=f-t0+1;boots=undefined}}
  if(f>=w1)way(home,water,w1,w2)
  if(f>=w3)way(water,hilting,w3,w4)
  if(f>=GO)way(hilting,store,GO,SET-4)
  if(f<4)boots=undefined
  const atFire=f<26||f>=73&&f<97
  const p={at:feet,walk,boots,left:atFire||walk!==undefined&&f>=w3&&f<=w4}

  // Which way the tongs point: to the fire, round in front of him, to the anvil.
  const turn=f<40?ease(22,31,f):f<90?1-ease(69,78,f):ease(93,102,f)
  const phi=PI*(1-turn)
  if(f<w1){
    const lying=turn>=1,k=blow===undefined?f-ONE:f-blow
    const pulse=raking?sin(2*PI*loop[0]/12):0
    // The hand with the tongs: at the rim of the forge, before the body, at the anvil.
    const lift=2.5*sin(PI*turn)
    const hand=[mix(-21.5-.8*pulse,-3.5,turn),mix(-17,-17.2,turn)-lift+(turn>0&&turn<1?2:0)]
    if(f<6)hand[0]=mix(-16,-21.5,ease(1,5,f))
    const strike=lying&&f<FIRST[3]+3+(f>90?TWO-ONE:0)||f>=ONE-8&&f<ONE||f>=TWO-8&&f<TWO
    const reach=9.5,tip=[hand[0]+reach*cos(phi),hand[1]+.5+4.2*sin(phi)+(turn<.2?1.2*(1-turn*5):0)]
    // The billet is turned a quarter while the hammer is up.
    const roll=strike&&k>=2&&k<=7?(k-2)/5:0
    if(lying&&roll)tip[1]-=.6
    let other,angle,contact=false
    if(strike){
      const q=f<ONE?f-(ONE-BLOW):f<TWO&&f>90?f-(TWO-BLOW):k,v=swing(q)
      const grip=[HIT-8.5+v[0],FACE-1.7+v[1]]
      other=grip;angle=v[2]
      Object.assign(p,{lean:v[3],dip:v[4],nod:v[5]})
      // He takes the hammer up from the anvil for the first blow of a heat.
      const up=f<ONE?ease(ONE-10,ONE-6,f):f>90&&f<TWO?ease(TWO-10,TWO-6,f):1
      if(up<1)other=[mix(5,grip[0],up),mix(-18.5,grip[1],up)]
      contact=q===0
    }else if(raking){
      const u=keyed(f<30?f:f-(AGAIN-RAKE),[[2,[-17,-15]],[RAKE,[-22,-20]],[RAKE+4,[-17.5,-21.5]],[RAKE+7,[-20,-23]],[RAKE+12,[-22,-20]],[RAKE+15,[-17.5,-21]],[RAKE+18,[-17,-17]],[RAKE+24,[-2,-15]]])
      other=u
      Object.assign(p,{lean:1+.8*pulse,dip:1+.5*pulse,nod:1})
    }else{
      // The hammer goes down on the anvil, the arm follows the body round.
      const g=f<90?ease(FIRST[3]+3,FIRST[3]+7,f):ease(SECOND[3]+3,SECOND[3]+6,f)
      other=f<90?keyed(f,[[FIRST[3]+3,[1,-19]],[FIRST[3]+7,[5,-18.5]],[74,[-9,-15]],[78,[-17,-16]]]):keyed(f,[[SECOND[3]+3,[1,-19]],[SECOND[3]+6,[5,-18.5]]])
      if(f<40&&f>=26)other=keyed(f,[[26,[-6,-15]],[30,[5,-18.5]]])
      if(f>=97&&f<TWO)other=keyed(f,[[97,[-6,-15]],[101,[5,-18.5]]])
      Object.assign(p,{lean:2-1.5*g,dip:1,nod:1})
    }
    // On the left the camera sees his left arm, on the right his right one.
    p.near=atFire?hand:other;p.far=atFire?other:hand
    const metalwork=()=>{
      const place=turn<=0?[tip[0]+1.5*pulse,tip[1]]:tip
      weapon(s,place,phi===0?0:Math.atan2(4.2*sin(phi),9.5*cos(phi)),{length:length*max(.45,abs(cos(phi))),heat,taper,roll,wide:turn>0&&turn<1?1:1})
      tongs(s,hand.map(round),place,.4)
    }
    const poker=raking&&f>=4&&f<24||f>=AGAIN-2&&f<AGAIN+16
    const inFire=turn<=0
    if(inFire){metalwork();flames(s,blaze*.55,...loop)}
    if(!strike&&!(f>=FIRST[3]&&f<FIRST[3]+3)&&!(f>=SECOND[3]&&f<SECOND[3]+3))lyingHammer(s)
    if(turn>=.8)metalwork()
    person(s,n,6,f,p,(near,far)=>{
      if(turn>0&&turn<.8)metalwork()
      if(poker){const q=far;bar(s,along(q,PI-.1,-2),PI+.16,14,.3,ironware);bar(s,along(q,PI+.16,12),PI*.62,2,.35,ironware)}
      if(strike)hammer(s,near,angle)
    })
    if(age>=0&&age<BLOW&&lying)sparks(s,age,[HIT+1,FACE],{seed:blow,ground:3,count:20,power:.75+.5*heat})
    void contact
    return
  }
  finish(s,n,f,p,{length,heat,taper},{w1,w2,w3,w4,feet})
}
function lyingHammer(s){hammer(s,[5,-17.4],-.02,{reach:7})}

// Quench, hilt, a look along the blade and the walk to the rack.
function finish(s,n,f,p,work,{w1,w2,w3,w4,feet}){
  const rel=(x,y)=>[feet[0]+x,feet[1]+y]
  const deep=ease(DIP-1,DIP+3,f)*(1-ease(w3-7,w3-3,f))
  const [x,y]=TUB,k=f-DIP
  if(f<w3){
    // Point first, both hands at the tongs.
    const stir=f>=DIP+3&&f<w3-7?.8*sin(2*PI*k/12):0
    const hand=keyed(f,[[w1,[-3.5,-17.2]],[w1+4,rel(7,-19)],[w2,rel(8,-20)],[DIP-1,[27,-22]],[DIP+3,[28,-15]],[w3-7,[28,-15]],[w3-3,[27,-23]],[w3,rel(8,-20)]])
    const angle=keyed(f,[[w1,0],[w1+4,-.55],[w2,-.4],[DIP-2,1.25],[DIP+3,1.35],[w3-7,1.35],[w3-3,1.2],[w3,-.3]])
    hand[1]+=stir
    const tip=along(hand.map(round),angle,6.5)
    p.near=[hand[0]-2,hand[1]];p.far=hand
    if(f<w1+5)p.near=keyed(f,[[w1,[5,-18.5]],[w1+5,[hand[0]-2,hand[1]]]])
    Object.assign(p,{lean:1+3*deep,dip:1+2.5*deep,nod:1})
    lyingHammer(s)
    tub(s,'back')
    const draw=()=>{weapon(s,tip,angle,{...work,waterline:deep>0?mix(40,y-8.6,min(1,deep*8)):Infinity});tongs(s,hand.map(round),tip,.4)}
    if(f<DIP-2)person(s,n,6,f,p,draw)
    if(f>=DIP-2){draw();tub(s,'front');person(s,n,6,f,p,()=>tongs(s,hand.map(round),tip,.4))}else tub(s,'front')
    if(f>=DIP)steam(s,[x-1,y-10],k,12,{power:clamp((f-DIP+2)/3)*(1-ease(w3-9,w3+1,f)),count:18,rise:48})
    return
  }
  tub(s,'back');tub(s,'front')
  if(f<GO){
    // The point stands on the block. The hilt slides over the tang, then the
    // tang is riveted over the pommel with light blows.
    const [bx,by]=BLOCK
    const base=by-3-LENGTH
    const on=ease(HILT-7,HILT-3,f),tapAge=last(f,TAPS)===undefined?-1:f-last(f,TAPS)
    const up=ease(LOOK,LOOK+4,f)
    const grip=keyed(f,[[w3,rel(8,-20)],[w4,[bx,base]],[LOOK,[bx,base]],[LOOK+4,[feet[0]+9,feet[1]-20]],[GO,[feet[0]+9,feet[1]-19]]])
    const angle=keyed(f,[[w3,-.3],[w4,PI/2],[LOOK,PI/2],[LOOK+4,-1.1],[GO,-1.25]])
    p.far=f<LOOK?[grip[0]-1,grip[1]+3]:along(grip,angle,-2)
    let tapping=f>=HILT-6&&f<LOOK-3,q=tapAge<0?((f-HILT)%8+8)%8:tapAge%8
    const t=tap(q),contact=[bx-7.5,base-8]
    p.near=f<HILT-7?keyed(f,[[w3,rel(6,-19)],[w4,rel(5,-14)],[w4+3,rel(3,-13)],[HILT-8,[bx,base-9]],[HILT-7,[bx,base-9]]])
      :tapping?[contact[0]+t[0],contact[1]+t[1]]:keyed(f,[[LOOK-3,contact],[LOOK,rel(5,-13)],[LOOK+4,rel(5,-13)]])
    if(f>=HILT-7&&f<HILT-5)p.near=[bx,base-9+7*on]
    Object.assign(p,{lean:f<LOOK?2+(q===0&&tapping?1:0):0,dip:f<LOOK?1.5+(q===0&&tapping?.5:0):0,nod:f<LOOK?1:-.5})
    if(!tapping||f<HILT-5)lyingHammer(s)
    const hilt=f<HILT-7?0:max(.001,on),bringing=f>=w4+3&&f<HILT-7
    const sword=()=>weapon(s,grip,angle,{...work,heat:0,hilt:f<LOOK?hilt:1,glint:f>=LOOK+4?(f-LOOK-4)/5:-1})
    sword()
    person(s,n,6,f,p,near=>{
      if(f>=LOOK)sword()
      if(bringing)handle(s,[near[0],near[1]+2],PI/2)
      if(tapping&&f>=HILT-5)hammer(s,near,t[2],{reach:7,butt:1.5})
    })
    return
  }
  // To the rack with it, and in between the pegs.
  lyingHammer(s)
  if(f>=SET){
    p.far=[RACK[0]+keyed(f,[[SET,0],[SET+4,-2]]),RACK[1]-21];p.near=rel(5,-15);p.lean=2
    person(s,n,6,f,{...p,grips:1});return
  }
  const arrive=ease(SET-5,SET-1,f)
  const grip=[mix(feet[0]+9,RACK[0]+1,arrive),mix(feet[1]-19,RACK[1]-20.4,arrive)-3*sin(PI*arrive)]
  const angle=mix(-1.25,PI/2,arrive)
  p.far=along(grip,angle,-2);p.near=[p.far[0]-4,p.far[1]+3];p.lean=1+arrive
  person(s,n,6,f,p,()=>weapon(s,grip,angle,{...work,heat:0,hilt:1}))
}

// Nobody is there: the metal lies in the coals, on the anvil or in the rack.
function still(s,f,work){
  lyingHammer(s)
  if(!f||f<26||f>=76&&f<97){
    weapon(s,[BED[0]+2,BED[1]-.6],PI,{...work,heat:f?work.heat:.4})
    tongs(s,[-21,-17],[BED[0]+2,BED[1]-.4],.4)
  }else if(f<HILT-3){
    weapon(s,[3,FACE-.6],0,{...work,heat:f<DIP?work.heat:0});tongs(s,[-4,FACE-.8],[3,FACE-.6],.4)
  }else if(f<SET)weapon(s,[3,FACE-.6],0,{...work,heat:0,hilt:1})
}

sheet('blades',COUNT,(s,n,f)=>smith(s,n,f,true),(s,f)=>smith(s,0,f,false))
const heard=p=>(p-1)/(COUNT-2)
cues('blades',COUNT,[['fire',heard(RAKE)],...FIRST.map(p=>['anvil',heard(p)]),['fire',heard(AGAIN)],...SECOND.map(p=>['anvil',heard(p)]),
  ['sizzle',heard(DIP+1)],...TAPS.map(p=>['hammer',heard(p)]),['coins',heard(SET)]])
