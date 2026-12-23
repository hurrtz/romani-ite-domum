import {at,sheet,shaft,ink,wood,oak,sun,light,steel,tau,round,sin,cos,mix,clamp} from './yard.mjs'
import {bench} from './workyard.mjs'
import {mule} from './mule.mjs'
import {tint} from './pixels.mjs'
import {wrap,noise,smooth,keys,turning,walking,marked,person,sack,vessel,turned,shade,straw,woody,fall,steam} from './gestures.mjs'

// The five peoples grind in different places. These are the common places on
// the ground where the game takes over from the drawing when somebody leaves.
const miller=f=>[keys(f,[2,-41],[12,-28,'even'],[240,-28],[250,-41,'even']),3]
const mate=f=>[keys(f,[4,45],[15,29,'even'],[254,29],[265,45,'even']),3]

// Two mills in one sheet, with the same moments for the same two people
// (owner, 2026-12-23: hands that reach, a natural pace, nothing floats).
// Rome and the Torc Kindred turn an hourglass mill with a donkey, the other
// peoples turn a hand mill on a table. A sack of flour takes 28 seconds, so
// every picture stays on the screen for a ninth of a second.
const COUNT=272
const wheat=[0xb97a1c,0xe09a24,0xffba24,0xffd766]
const meal=[0xfff8d7,0xf3e6bd,0xe9d3a2]
// The donkey and the hand stone start and stop in the same pictures.
const GO=30,SPEEDUP=10,WORK=192,HALT=GO+WORK+SPEEDUP
function run(f){
  const u=f-GO,left=HALT-f
  if(u<=0||left<=0)return u<=0?0:WORK
  return u<SPEEDUP?u*u/2/SPEEDUP:left<SPEEDUP?WORK-left*left/2/SPEEDUP:u-SPEEDUP/2
}

// The Roman mill, as in the bakeries of Pompeii: an hourglass runner of lava
// over a bell-shaped stone on a masonry ring, turned by a donkey. It starts
// and ends behind the stone and walks four rounds. The miller stands on two
// steps and pours a little whenever the donkey is behind the mill. While it
// passes on the left and behind, the right side is free: the helper sweeps
// flour from the ring into a pan and shakes it out into the sack.
const lava=[0x27222b,0x3f3a45,0x595362,0x77717f,0x9c97a3]
const mill=[-4,-13],path=[21,10],bearings=[8,0,10,1,9,3,11,2]
// Eight pictures of its gait cover 22 units: a round is six strides.
const ROUND=48
const heading=f=>(run(f)/ROUND-.25)*tau
function ass(s,f){
  const a=heading(f),x=mill[0]+path[0]*cos(a),y=mill[1]+path[1]*sin(a)
  const step=f>GO&&f<HALT?Math.floor(run(f))%8:8+(f>>2)%8
  at(s,x,y,()=>s.fine(()=>mule(s,bearings[round((a/tau+.25)*8)%8],step,false)))
}
function pole(s,f,end){
  // The bar runs through the waist of the runner. The donkey pulls its end.
  const a=heading(f),height=-18
  shaft(s,[mill[0],mill[1]+height],[mill[0]+end*cos(a),mill[1]+height+end*sin(a)*path[1]/path[0]],wood,sun)
}
// Flour lies on the ring in an uneven wreath, thin where it was swept.
function wreath(s,x,y,rx,ry,much,thin=0){
  for(let i=0;i<360;i+=2){
    const a=i*tau/360,near=Math.max(0,cos(a-.35))**4
    const r=.74+.24*much*(1-thin*near)*(.65+.35*noise(i>>4,3))
    if(much>.03)for(let k=.7;k<r;k+=.035)s.dot(x+cos(a)*rx*k,y+sin(a)*ry*k,meal[k>r-.07?2:noise(i,round(k*40))<.2?1:0])
  }
}
function hourglass(s,turn,much,thin,grain){
  s.stand(mill[0],mill[1]+4,15)
  at(s,...mill,()=>s.fine(()=>{
    // The masonry ring with a tray for the flour.
    s.ellipse(0,1,30,11,0x211c33,110)
    s.ellipse(0,0,27,10,ink);s.rect(-27,-12,55,12,ink);s.ellipse(0,-12,27,10,ink)
    s.ellipse(0,-1,26,9,0x9b7a5c);s.rect(-26,-12,53,12,0x9b7a5c)
    for(let x=-26;x<=26;x++){
      const drop=round(9*Math.sqrt(1-(x/26.5)**2)),c=x<-14?0xe2c79c:x<8?0xc7a47a:0x9b7a5c
      s.line(x,-12+drop,x,-2+drop,c)
      s.dot(x,-7+drop,0x7c5a45)
    }
    for(const [x,row] of [[-21,0],[-9,0],[4,0],[16,0],[-15,1],[-2,1],[11,1],[21,1]]){
      const drop=round(9*Math.sqrt(1-(x/26.5)**2))
      s.line(x,(row?-6:-11)+drop,x,(row?-3:-8)+drop,0x7c5a45)
    }
    s.ellipse(0,-12,25,8,0xe8d3ac);s.ellipse(0,-12,22,7,0x6f6a72)
    wreath(s,0,-12,24,8,much,thin)
    // The runner: wide, narrow at the waist, wide again.
    const wide=v=>round(9+9*Math.abs(v-.47)**1.35*2.6)
    const tall=34
    for(let j=0;j<=tall;j++){
      const w=wide(j/tall),y=-13-j
      s.line(-w-1,y,w+1,y,ink)
    }
    s.ellipse(0,-13,wide(0)+1,5,ink)
    for(let j=0;j<=tall;j++){
      const w=wide(j/tall),y=-12-j
      for(let x=-w;x<=w;x++){
        const drop=j<5?round(4*Math.sqrt(1-(x/(w+.5))**2)):0
        const u=x/w,side=u<-.72?2:u<-.25?4:u<.2?3:u<.65?2:1
        // Pores of the lava turn with the stone.
        const a=Math.asin(Math.max(-1,Math.min(1,u))),grain=Math.floor((a-turn)*7+400)
        const pore=(grain*37+j*13+(grain*j)%11)%17
        s.dot(x,y+drop,lava[Math.max(0,side-(pore===0?2:pore<3?1:0))])
      }
    }
    // The bowl on top takes the grain.
    const top=-13-tall,w=wide(1)
    s.ellipse(0,top,w+1,6,ink);s.ellipse(0,top,w,5,lava[4]);s.ellipse(0,top,w-3,4,lava[1])
    if(grain>.05)s.ellipse(0,top+1-round(grain),round((w-4)*(.5+.5*grain)),3,wheat[2])
    // An iron band with the socket of the bar.
    const waist=-13-round(tall*.47)
    s.rect(-10,waist-3,21,7,ink);s.rect(-9,waist-2,19,5,wood);s.line(-9,waist-2,6,waist-2,sun)
    for(let k=0;k<4;k++){
      const b=turn+k*tau/4
      if(sin(b)>0)s.rect(round(cos(b)*8)-1,waist-1,3,3,steel)
    }
  }))
}

// Two steps of masonry beside the mill for the miller.
const STEPS=[[-37,4.5,6],[-29,5,13]]
function stairs(s){
  s.stand(-32.5,3,10)
  s.fine(()=>{
    s.poly([[-86,9],[-78,2],[-46,2],[-44,10],[-52,13],[-82,13]],0x211c33,0x211c33,110)
    for(const [x,half,h] of STEPS){
      const a=round(2*(x-half))+1,b=round(2*(x+half))-1,top=6-2*h
      s.rect(a-1,top-1,b-a+3,2*h+3,ink)
      s.rect(a,top,b-a+1,6,0xe8d3ac);s.line(a,top,b,top,0xfff0cf)
      s.rect(a,top+6,b-a+1,2*h-5,0xc7a47a)
      for(let y=top+6,k=0;y<7;y+=5,k++){
        s.line(a,y,b,y,0x9b7a5c)
        for(let i=a+(k%2?4:9);i<b;i+=10)s.line(i,y,i,Math.min(6,y+4),0x9b7a5c)
      }
      s.line(a,top+7,a,6,0xe2c79c)
    }
  })
}

const POURS=[[12,30],[84,100],[132,148],[180,196]],TOP=[-28,-10]
const pouring=f=>Math.max(...POURS.map(([a,b])=>keys(f,[a,0],[a+6,1,'slow'],[b-5,1],[b,0])))
const poured=f=>POURS.reduce((sum,[a,b])=>sum+smooth((f-a-4)/(b-a-7)),0)/POURS.length
function donkeyMiller(s,n,f){
  const [x,y]=f<120?keys(f,[2,[-41,3],'even'],[7,[-37,-3],'even'],[12,TOP,'even'])
    :keys(f,[220,TOP,'even'],[227,[-37,-3],'even'],[233,[-41,3],'even'])
  const tip=pouring(f),shake=tip>.9?sin(f*tau/4):0,low=keys(f,[206,0],[218,1])
  // Between two pours a wave of the free hand keeps the donkey going.
  const call=f>GO+10&&f<200?keys(wrap(f-GO,ROUND),[23,0],[28,1],[31,.4],[35,1],[41,0]):0
  // The empty measure is knocked twice on the rim of the bowl.
  const tap=keys(f,[196,0],[199,1],[201,0,'fast'],[204,1],[206,0,'fast'])
  const held=[x+mix(mix(10,12.5,tip),8,low),y+mix(mix(-16,-27.5-.7*shake,tip),-16,low)-2*tap]
  const far=[mix(held[0]+2-tip,x+12,call),mix(held[1]+tip,y-25-3*sin(f*1.2),call)]
  marked(s,5,miller(f),()=>person(s,n,5,f,[x,y],{near:[held[0]-3-.5*tip,held[1]-1+.5*tip],far,step:walking(f,[2,12],[220,233]),
    lean:2+2.5*tip-low,dip:0,nod:1-tip,grips:call>.05?1:2,aloft:y<2.5},()=>
    vessel(s,held,.95*tip,{mouth:11,foot:11,high:14,bands:[.12,.86],what:wheat,fill:clamp(1-poured(f))*.95})))
  if(tip>.55&&f<198)fall(s,f,{count:44,period:8,from:[2*held[0]+15,2*held[1]-7],to:-73,spread:5,push:.9,start:.1,gravity:.22,tone:wheat})
}

const VISITS=[62,110,158,206],BAG=[33,4]
// The sack is set down and its rim opened, then the pan comes up from the ground.
const LYING=[37,5]
function settle(s,n,f){
  const down=keys(f,[4,0],[13,1]),reach=keys(f,[30,0],[36,1]),up=keys(f,[36,0],[45,1])
  const bag=[mix(37,BAG[0],down),mix(-7,BAG[1],down)],open=f>14&&f<30?sin((f-14)/8*tau):0
  const rim=[bag[0],bag[1]-9.5],pan=[mix(LYING[0],36,up),mix(LYING[1],-13,up)]
  const bend=keys(f,[4,0],[13,1],[28,1],[36,1.6],[45,0])
  const at=(a,b)=>[mix(rim[0]+a+open,pan[0]+b,reach),mix(rim[1]+Math.abs(open),pan[1]+(b<0?1:0),reach)]
  if(reach<1)pan_(s,LYING,0,0)
  sack(s,bag,0)
  marked(s,12,mate(f),()=>person(s,n,12,f,[45,3],{near:at(3,3),far:at(-2,-2),left:true,lean:1+3*bend,dip:3.5*bend,nod:1+bend,grips:2},()=>{if(reach===1)pan_(s,pan,0,0)}))
}
function donkeyHelper(s,n,f){
  if(f<46)return settle(s,n,f)
  const v=VISITS.findLast(k=>f>=k)??-99,u=f-v
  const near=keys(u,[0,0],[7,1],[20,1],[27,0]),x=mix(45,23,near)
  const sweep=u>=7&&u<20?sin((u-7)/13*tau*1.5):0
  const pour=keys(u,[27,0],[31,1],[38,1],[42,0]),knock=u>32&&u<38?Math.abs(sin((u-32)/6*tau)):0
  const load=keys(u,[8,0],[20,1],[30,1],[36,0])
  const full=VISITS.reduce((sum,k)=>sum+smooth((f-k-30)/8),0)/VISITS.length
  const last=f-VISITS.at(-1)-30
  if(last>2)return parting(s,n,f,last-2,[45,3],BAG)
  const pan=[mix(mix(x-9,x-12+3*sweep,near),BAG[0]+4,pour),mix(mix(-13,-16.5+Math.abs(sweep),near),-13-knock,pour)]
  s.stand(...BAG,5);sack(s,BAG,full)
  marked(s,12,mate(f),()=>person(s,n,12,f,[x,3],{near:[pan[0]+3,pan[1]],far:[pan[0]-2,pan[1]+1],left:true,step:walking(u,[0,7],[20,27]),
    lean:1+4*near+2*pour,dip:1+near+pour,nod:1+near,grips:2},()=>pan_(s,pan,pour,load)))
  if(pour>.7&&load>.05)flow(s,f,pan,BAG,full)
}
// A flat wooden pan. It tips to the left.
function pan_(s,[x,y],tip,load){
  turned(s,[x-2,y-1],-.8*tip,[-11,-5,10,4],(u,v)=>{
    if(v>4-Math.max(0,Math.abs(u)-6)*.9)return null
    const heap=3.4*load*(1-(u/8)**2)
    if(v<-1.5)return heap>-v-1.5&&Math.abs(u)<8?meal[noise(round(u),round(v))<.25?1:0]:null
    return v<0?woody[4]:shade(woody.slice(0,4),u/10)
  })
}
function flow(s,f,pan,to,full){
  const top=2*to[1]-round(19+5*full)
  fall(s,f,{count:34,period:7,from:[2*pan[0]-12,2*pan[1]+3],to:top,spread:5,start:.6,gravity:.8,tone:meal})
  steam(s,f,[2*to[0],top],{count:4,period:14,high:11,wide:7,size:3,power:.4,tone:meal[0],wind:2})
}

// The neck is gathered, a cord goes round it twice and the sack goes up
// into both arms, with the back straight and the knees bent.
function parting(s,n,f,u,from,bag){
  const knot=keys(u,[3,0],[7,1]),round2=u>7&&u<13?sin((u-7)/6*tau*2):0
  const lift=keys(u,[14,0],[21,1,'slow']),x=keys(u,[0,from[0]],[3,bag[0]+10],[21,bag[0]+10],[27,45])
  const foot=[mix(bag[0],x-8,lift),mix(bag[1],-9,lift)-(u>21?Math.abs(sin(u*tau/8)):0)]
  const stoop=keys(u,[0,.2],[3,.8],[14,1],[21,0])
  const neck=[foot[0],foot[1]-9]
  marked(s,12,mate(f),()=>person(s,n,12,f,[x,3],{near:[mix(neck[0]+2+2*round2,foot[0]-1,lift),mix(neck[1]-1,foot[1]-2,lift)],
    far:[mix(neck[0]-1-2*round2,foot[0]-4,lift),mix(neck[1],foot[1]-7,lift)],left:true,step:walking(u,[0,3],[21,27])&&(u<3||x>bag[0]+10.2),
    lean:1+2.5*stoop-lift,dip:5*stoop,nod:1+stoop,grips:2},()=>sack(s,foot,1,knot,-.12*lift)))
}

function donkeyMill(s,n,f){
  const behind=sin(heading(f))<.05
  // What is swept away grows back while the stone turns.
  const much=clamp((run(f)/ROUND-.35)*1.1)*(1-smooth((f-216)/16)*.8)
  const thin=VISITS.reduce((k,v)=>Math.max(k,keys(f,[v+8,0],[v+20,1],[v+52,0,'even'])),0)
  const grain=clamp(4*poured(f)*.62-run(f)/ROUND*.62)
  const draw=()=>{ass(s,f);pole(s,f,17)}
  if(behind)draw()
  hourglass(s,heading(f),much,thin,grain)
  if(!behind){pole(s,f,17);ass(s,f)}
  stairs(s)
  if(!f){s.stand(...BAG,5);sack(s,BAG,0);pan_(s,LYING,0,0);return}
  donkeyMiller(s,n,f)
  donkeyHelper(s,n,f)
}

// The hand mill: a heavy round stone on a second one, in a wooden tray on a
// table. The miller behind the table turns it by an upright peg, three turns
// in 32 pictures, and drops a handful of grain into the eye in every such
// round. The helper sweeps the flour over a spout into the sack.
const QUERN=[-4,-12],BEAT=32,TURNS=3,CRANK=7
const spin=f=>run(f)*TURNS/BEAT*tau+2.4
const peg=f=>[QUERN[0]+CRANK*cos(spin(f)),QUERN[1]-9+2.4*sin(spin(f))]
const stone=[0x37323b,0x57525c,0x7d7881,0xa39e9f,0xc9c4bb]
function quern(s,f,much,thin,grain){
  at(s,...QUERN,()=>s.fine(()=>{
    // The tray with its spout over the right end of the table.
    s.ellipse(0,1,31,9,ink);s.ellipse(0,0,30,8,woody[2]);s.ellipse(0,-1,28,7,woody[0])
    s.poly([[25,-4],[45,0],[43,6],[24,4]],woody[2],ink);s.line(27,-3,43,0,woody[4]);s.line(26,3,41,5,woody[1])
    wreath(s,0,-1,28,7,much,thin)
    const drum=(rx,ry,top,high,turn)=>{
      for(let u=-rx;u<=rx;u++){
        const d=round(ry*Math.sqrt(1-(u/(rx+.5))**2)),q=u/rx
        for(let j=0;j<=high;j++){
          const cell=Math.floor((Math.asin(q)-turn)*5+900),mark=noise(cell%31,j>>1)
          s.dot(u,top+d+j,j===high||Math.abs(u)===rx?ink:tint(shade(stone.slice(0,4),q),mark<.2?-18:mark>.85?10:0))
        }
      }
    }
    drum(22,6,-9,7,0)
    drum(21,6,-17,7,spin(f))
    s.ellipse(0,-17,21,6,ink);s.ellipse(0,-17,20,5,stone[3]);s.ellipse(-3,-18,15,3,stone[4])
    // Chisel marks on the runner travel round with it.
    for(let i=0;i<26;i++){
      const a=spin(f)+noise(i,1)*tau,r=8+noise(i,2)*11
      const x=cos(a)*r,y=-17+sin(a)*r*.25
      s.line(x,y,x+cos(a)*2,y+sin(a)*.6,noise(i,3)<.6?stone[2]:stone[1])
    }
    s.ellipse(0,-17,6,2,ink);if(grain>.08)s.ellipse(0,-17,round(5*Math.min(1,grain+.3)),1,wheat[2])
  }))
}
function handle(s,f){
  const [x,y]=peg(f)
  s.fine(()=>{
    const u=round(2*x),v=round(2*y)
    s.ellipse(u,v,3,1,ink);s.rect(u-2,v-13,5,14,ink);s.rect(u-1,v-12,3,12,woody[2]);s.line(u-1,v-12,u-1,v-1,woody[4])
  })
}
const basket=(s,at,fill,angle=0)=>vessel(s,at,angle,{mouth:11,foot:8,high:11,wood:straw,bands:[],woven:true,what:wheat,fill})

const PLACE=[-17,-7],BOWL=[-22,-10]
function handMiller(s,n,f,scene){
  const [x,y]=f<120?keys(f,[2,[-41,3],'even'],[8,[-33,-5],'even'],[15,PLACE,'even'])
    :keys(f,[240,PLACE,'even'],[247,[-33,-5],'even'],[254,[-41,3],'even'])
  const moving=walking(f,[2,15],[240,254]),c=wrap(run(f),BEAT),on=f>GO&&f<HALT
  const carried=1-keys(f,[15,0],[21,1])+keys(f,[234,0],[240,1])
  const bowl=[mix(BOWL[0],x+(f<120?9:-8),carried),mix(BOWL[1],y-15,carried)]
  const p=peg(f),grip=keys(f,[21,0],[27,1])-keys(f,[230,0],[235,1])
  // The near hand leaves the peg for a handful of grain and comes back.
  const list=[[p[0],p[1]-4],[BOWL[0]+2,BOWL[1]-7],[BOWL[0]+2,BOWL[1]-5],[QUERN[0]-1,QUERN[1]-14],[QUERN[0]-1,QUERN[1]-13]]
  const work=on?keys(c,[8,list[0]],[13,list[1]],[16,list[2]],[21,list[3],'slow'],[24,list[4]],[29,list[0]]):list[0]
  const by=[bowl[0]-3,bowl[1]-3]
  const near=[mix(by[0],work[0],grip),mix(by[1],work[1],grip)],far=[mix(bowl[0]+4,p[0],grip),mix(bowl[1]-4,p[1]-5,grip)]
  const push=on?cos(spin(f)):0
  marked(s,5,miller(f),()=>person(s,n,5,f,[x,y],{near,far,left:f>240,step:moving,lean:2+grip*(2+2*push),dip:grip*(.6+.8*sin(spin(f))),nod:1+grip,
    grips:2,aloft:!moving},()=>{
    scene()
    if(f<120||f>232)basket(s,bowl,clamp(f<120?1:.05))
    else basket(s,BOWL,clamp(1-run(f)/WORK*.95))
  }))
  if(on&&c>=23&&c<30)fall(s,c,{count:26,period:9,from:[2*QUERN[0]-1,2*QUERN[1]-24],to:2*QUERN[1]-16,spread:4,start:.3,gravity:.35,tone:wheat,when:b=>b>=22&&b<26})
}

const PUT=[20,4]
function handHelper(s,n,f){
  const x=keys(f,[4,45,'even'],[15,29,'even'])
  const down=keys(f,[14,0],[20,1]),full=clamp((run(f)-14)/(WORK-20))
  const last=f-HALT-2
  if(last>0){sweepEnd(s,n,f,last);return}
  const c=wrap(run(f),BEAT/4),on=f>GO+4&&f<HALT
  // Three strokes towards the spout, then the sack is shaken down.
  const third=wrap(run(f),BEAT)>=BEAT*.75,push=on&&!third?keys(c,[0,0],[3,.15],[6,1,'fast'],[8,0]):0
  const jig=on&&third?Math.abs(sin(c/8*tau)):0
  const bag=[mix(x-9,PUT[0],down),mix(-6,PUT[1],down)-jig]
  const brush=on?[mix(12,18,push),-15+.8*push-2*keys(c,[6,0],[7,1],[8,0])]:[mix(x-6,17,down),mix(-10,-15,down)]
  const rim=[bag[0]+4,bag[1]-round(19+5*full)/2]
  if(bag[1]>0)s.stand(...bag,5)
  sack(s,bag,full)
  marked(s,12,mate(f),()=>person(s,n,12,f,[x,3],{near:rim,far:brush,left:true,step:walking(f,[4,15]),lean:1+3.5*down-push,dip:1+1.5*down+jig*.6,nod:1+down,grips:2},()=>broom(s,brush)))
  if(on)fall(s,run(f),{count:26,period:8,from:[2*QUERN[0]+45,2*QUERN[1]+3],to:2*PUT[1]-round(19+5*full),spread:5,start:.4,gravity:.7,tone:meal,when:b=>{const k=wrap(b,8);return wrap(b,32)<24&&k>=4&&k<7}})
}
function sweepEnd(s,n,f,u){parting(s,n,f,u,[29,3],PUT)}
// A bundle of stiff bristles tied to a short stick.
function broom(s,[x,y]){
  turned(s,[x,y],.5,[-3,-7,3,9],(u,v)=>v<1?Math.abs(u)<1.4?woody[v<-3?3:2]:null:Math.abs(u)>1.2+v*.25?null:v<3?0x7b3a26:straw[round(u+v*.4)%2?2:3])
}

function handMill(s,n,f){
  const turned_=run(f)
  const much=clamp((turned_-6)/30)*(1-smooth((f-HALT+6)/10)*.85),thin=.35
  const scene=()=>{
    bench(s,-4,-11,22,12)
    quern(s,f,much,thin,clamp(turned_/20)*(f<HALT?1:0))
    handle(s,f)
    if(f>GO+3&&f<HALT)fall(s,turned_,{count:22,period:8,from:(t,r)=>{const a=.15+r(1)*2.8;return [2*QUERN[0]+cos(a)*22,2*QUERN[1]-7+sin(a)*6]},to:(u,r)=>2*QUERN[1]-1+Math.sqrt(Math.max(0,1-((u-2*QUERN[0])/26)**2))*5,spread:2,start:.2,gravity:.25,tone:meal})
  }
  if(!f){scene();basket(s,BOWL,.1);s.stand(...PUT,5);sack(s,PUT,0);return}
  handMiller(s,n,f,scene)
  handHelper(s,n,f)
}

// The steps, the filled bowl and the ears of the donkey need more height.
sheet('grinding',COUNT,(s,n,f)=>n===0?donkeyMill(s,n,f):handMill(s,n,f),null,false,16)
