import {actor,at,cues,sheet,rivet,ink,wood,oak,sun,light,iron,steel,shine,sin,cos,ease,mix} from './yard.mjs'
import {table} from './shopfloor.mjs'
import {gold,grain} from './bullion.mjs'
import {tint} from './pixels.mjs'
import {masonry,noise,over,slim,track,wall,way,STANCE} from './emberwork.mjs'

// Gold is washed in a wide wooden pan (2026-12-23; before, the water fell out
// of the sky): gravel in, under water, round and round until the light stones
// go over the rim and the heavy gold stays. The water comes from a spring in
// a wall of its own. Everything that flows repeats after twelve pictures.
const {round,floor,PI,max,min,sqrt}=Math
const COUNT=272,LAST=COUNT-2,TURN=12
const TUB=[-25,-10],SPOUT=[-45,-24],GRAVEL=[22,-3],BOWL=[43,-14]
const DIG=[6,4],WASH=[4,5],GIVE=[22,4]
const REST=[GRAVEL[0]-6,GRAVEL[1]-4.5]
const DIPS=[30,84,138],SWIRL=[[36,84],[90,138],[144,192]],LOOK=192,TIP=222,DOWN=238
const BLUE=[0x173f65,0x2f6a89,0x459fa7,0x79d4d8,0xdafff9]

function spring(s,n){
  s.fine(()=>{
    const {face,joint}=wall(n)
    s.ellipse(-104,3,21,6,0x211810,100)
    masonry(s,n,-121,-56,32,59)
    s.line(-122,-56,-122,2,0x241a22);s.line(-89,-56,-89,2,0x241a22);s.line(-121,3,-90,3,0x241a22)
    for(let i=0;i<6;i++)s.line(-91+floor(i/2),-54+i,-91+floor(i/2),2,tint(joint,-20))
    s.rect(-125,-63,39,8,0x241a22);s.rect(-124,-62,37,3,tint(face[2],24));s.rect(-124,-59,37,3,tint(face[1],-4))
    // Moss where it is always wet.
    for(let i=0;i<26;i++){const u=-99+round(9*noise(i,1)),v=-34+round(34*noise(i,2));s.dot(u,v,i%3?0x5c7a3e:0x7a9a4c)}
    s.ellipse(-94,-48,6,6,0x241a22);s.ellipse(-94,-48,4,4,0x120e14)
    // A hollow log leads the water out.
    s.rect(-96,-51,13,7,0x241a22);s.rect(-95,-50,11,2,light);s.rect(-95,-48,11,3,oak);s.ellipse(-84,-48,2,3,0x241a22);s.ellipse(-84,-48,1,2,BLUE[2])
  })
}
const FALL=30
function stream(s,f){
  s.fine(()=>{
    for(let j=0;j<=FALL;j++){
      const t=j/FALL,x=-83+round(9*sqrt(t)),w=t<.12?2:3
      for(let i=-w;i<=w;i++){
        // Bright threads run down with the water, 24 lines in four pictures.
        const k=((j-6*f)%24+24)%24,c=Math.abs(i)===w?BLUE[1]:noise(i,floor(k/4))<.34?BLUE[4]:noise(i,floor(k/3)+9)<.5?BLUE[3]:BLUE[2]
        s.dot(x+i,-48+j,c)
      }
    }
    const y=-48+FALL
    for(let i=0;i<9;i++){
      const u=((f/4+noise(i,3))%1+1)%1,a=(noise(i,5)-.5)*13
      over(s,-74+a*(.4+u),y-11*u*(1-u)*(1+noise(i,6))+2*u,BLUE[4],235*(1-u*.6))
    }
    s.ellipse(-74,y+1,6,1,BLUE[4],170)
  })
}
function tub(s,f,stir){
  at(s,...TUB,()=>s.fine(()=>{
    s.ellipse(0,20,40,9,0x211c33,122)
    s.poly([[-37,0],[-34,18],[-28,23],[28,23],[36,17],[38,0]],wood,ink)
    for(let i=-34;i<35;i++){
      const lo=round(22-max(0,Math.abs(i)-28)*.9)
      s.line(i,1,i,lo,i%6===0?wood:i>9?oak:sun)
      if(i%6===1)s.line(i,2,i,lo,light)
    }
    for(const x of [-27,22]){
      s.rect(x,0,6,23,ink);s.rect(x+1,1,4,21,iron);s.line(x+2,1,x+2,21,steel);rivet(s,x+2,16)
    }
    s.ellipse(0,0,39,10,ink);s.ellipse(0,-1,37,8,light);s.ellipse(0,0,35,7,wood)
    s.ellipse(0,1,34,6,BLUE[0]);s.ellipse(0,2,33,5,BLUE[1]);s.ellipse(0,3,30,3,BLUE[2])
    // Rings run out from the falling water and from the pan.
    const ring=(x,y,u,r,a)=>{for(let q=0;q<40;q++){const b=q/40*2*PI,i=x+cos(b)*r*u,j=y+sin(b)*r*u*.2;if((i/33)**2+((j-1.5)/5)**2<1)over(s,i,j,BLUE[3],a*(1-u))}}
    if(f)for(let k=0;k<3;k++)ring(-24,1,((f/12+k/3)%1),44,230)
    if(stir)for(let k=0;k<2;k++)ring(24,2,((f/12+k/2)%1),26,210)
    s.line(-10,5,2,5,BLUE[3]);s.line(9,3,17,3,BLUE[3])
  }))
}
function heap(s,left){
  at(s,...GRAVEL,()=>s.fine(()=>{
    s.ellipse(0,2,24,6,0x211810,100)
    const c=[0x5f554d,0x83766a,0xa3978a,0xc3b8a8]
    for(let i=-21;i<=21;i++){
      const q=sqrt(1-(i/21.5)**2),h=round((9+9*left)*q-(i<0?(1-left)*5:0)),l=round(4*q)
      for(let j=-h;j<=l;j++){
        const k=noise(floor((i+(floor(j/3)%2)*2)/3),floor(j/3)),e=j===-h||j===l||Math.abs(i)===21
        s.dot(i,j,e?0x2a2226:k>.93?0xb98a4e:tint(c[floor(k*3.99)],(j<-h*.4?8:-12)-(i>8?10:0)))
      }
    }
  }))
}

// The pan: x,y is the middle of its rim. `tilt` lifts the left side when it is
// positive; `load` is how much gravel is left, `wet` how much water it holds.
function pan(s,[x,y],tilt,{load=0,wet=0,turn=0,shine:lit=0,mud=0}={}){
  s.fine(()=>{
    const a=round(2*x),b=round(2*y),R=21,skew=i=>round(-i*tilt)
    for(let i=-R;i<=R;i++){
      const q=sqrt(1-(i/(R+.4))**2),h=round(7*q),d=round(9*q),v=b+skew(i)*-1
      for(let j=-h;j<=h+d;j++){
        const inner=(i/(R-2.5))**2+((j-.5)/5.6)**2<1,edge=j===-h||j===h+d||Math.abs(i)===R
        const deep=(i/(R-5))**2+((j-1.6)/4)**2<1
        let c=edge?0x2c1a1a:inner?(deep?0x5b3322:0x7a4a2c):j>h?tint(oak,i<-6?16:i>9?-26:-6):j<0?light:sun
        if(wet&&deep)c=mud>.6?0x8a6a48:mud>.25?0x6f8478:0x4c93a0
        s.dot(a+i,v+j,c)
      }
    }
    // The stones go round with the water, one turn in twelve pictures.
    const spin=2*PI*turn,count=round(26*load)
    for(let i=0;i<count;i++){
      const r=.25+.7*sqrt(noise(i,2)),q=spin+i*2.4,u=cos(q)*r*14,w=sin(q)*r*3.4+1.4-(load>.7?2.5*noise(i,8):0)
      const c=[0x83766a,0xa3978a,0x5f554d,0xc3b8a8,0x9a6a44][i%5]
      s.rect(a+u-1,b+w+u*tilt-1,3,2,tint(c,-22));s.line(a+u-1,b+w+u*tilt-1,a+u,b+w+u*tilt-1,c)
    }
    if(wet){for(let k=0;k<7;k++){const q=spin+k*.34;s.dot(a+cos(q)*13,b+1.6+sin(q)*3.4+cos(q)*13*tilt,BLUE[4-(k>3)])}}
    if(lit>0)for(let i=0;i<round(15*lit);i++){
      const u=-10+20*noise(i,3),w=3.6-2.6*noise(i,4)*(1-(u/12)**2)
      s.dot(a+u,b+w+u*tilt,gold[2+i%3]);s.dot(a+u+1,b+w+u*tilt,gold[1+i%2])
    }
    if(lit>=1&&turn*12%6<2){const u=a-5+round(turn*24)%9;s.line(u,b-2,u,b+4,shine);s.line(u-3,b+1,u+3,b+1,shine)}
  })
}

const STATE=[{load:1,mud:1},{load:.55,mud:.4},{load:.2,mud:0}]
function woman(s,n,f){
  const turn=(f%TURN)/TURN
  if(f<DIPS[0]){
    // Both arms push the pan into the heap; then she carries it over.
    const [x,y,w]=way([[14,...DIG],[15,...WASH]],f),push=ease(0,5,f),up=ease(6,13,f),left=f>=14,over_=ease(14,24,f)
    const from=[GRAVEL[0]-9+4*push,GRAVEL[1]-3+1.5*push],p=left?[mix(x-9,WASH[0]-15,over_),mix(y-18,y-20,over_)]:[mix(from[0],x+9,up),mix(from[1],y-18,up)]
    const side=left?-1:1
    actor(s,n,7,f,[x,y],{near:[p[0]-side*4,p[1]+4],far:[p[0]-side*6,p[1]-1],left,step:w,lean:1.4+3*(1-up)*push,dip:.6+4.5*(1-up),nod:1,boots:w?null:STANCE,grips:2},()=>pan(s,p,left?0:-.2*(1-up),{load:.15+.85*ease(1,6,f)}))
    return
  }
  if(f<LOOK){
    // Under water, up, and round and round from the hips.
    const k=f<DIPS[1]?0:f<DIPS[2]?1:2,g=f-DIPS[k],q=2*PI*turn,sunk=ease(-6,0,g)-ease(2,7,g),swirl=ease(3,9,g)*(1-(f>=SWIRL[k][1]-6&&k<2?ease(SWIRL[k][1]-6,SWIRL[k][1],f):0))
    const p=[WASH[0]-15+2.4*cos(q)*swirl-2*sunk,WASH[1]-20+1.1*sin(q)*swirl+5.5*sunk],tilt=-.13*sin(q+.6)*swirl+.06*swirl-.12*sunk
    actor(s,n,7,f,WASH,{near:[p[0]+4,p[1]+4+4*tilt],far:[p[0]+7,p[1]-1.5+6*tilt],left:true,lean:2+1.2*cos(q)*swirl*-1+2*sunk,dip:1+.8*sin(q)*swirl+3*sunk,nod:1,boots:STANCE,grips:2},()=>{
      pan(s,p,tilt,{...STATE[k],wet:g>=0||k>0?1:0,turn,shine:k===2?.7:0})
      if(sunk>.55)s.fine(()=>{for(let i=-19;i<=19;i++)if(noise(i,f>>1)<.75)over(s,2*p[0]+i,2*p[1]+9-round(3*(i/19)**2)+round(noise(i,f)),i%3?BLUE[3]:BLUE[4],230)})
      // Water and light stones go over the far rim once in every turn.
      if(swirl>.5)s.fine(()=>{
        for(let i=0;i<24;i++){
          const age=((turn-.42-.2*noise(i,2))%1+1)%1*TURN;if(age>5)continue
          const u=2*p[0]-19-1.9*age-3*noise(i,3),v=2*p[1]+2+.75*age*age+3*noise(i,4);if(v>2*TUB[1]+5)continue
          const stone=i%4===0&&k<2;s.rect(u,v,stone?2:1,2,stone?0x83766a:k?BLUE[3+i%2]:i%2?0x9ab5a0:0x8a7a5a)
        }
      })
    })
    return
  }
  if(f<TIP+16){
    // She holds it to the light, goes to the table and tips the gold out.
    const see=ease(LOOK,LOOK+7,f),[x,y,w]=way([[LOOK+15,...WASH],[TIP-4,...GIVE]],f),left=f<LOOK+15
    const tip=ease(TIP,TIP+6,f)-ease(TIP+11,TIP+16,f),reach=ease(TIP-5,TIP,f)
    const p=left?[mix(WASH[0]-15,WASH[0]-10.5,see),mix(-15,-18.5,see)+.5*sin(f*.5)]:[mix(x+10,BOWL[0]-10.5,reach),mix(y-19,BOWL[1]-5.5,reach)]
    const side=left?-1:1,tilt=left?.1*see:.3*tip
    actor(s,n,7,f,[x,y],{near:[p[0]-side*4,p[1]+4-side*4*tilt],far:[p[0]-side*7,p[1]-1.5-side*6*tilt],left,step:w,lean:1.4+1.6*reach,dip:.6+reach,nod:1.4,boots:w?null:STANCE,grips:2},()=>{
      pan(s,p,tilt,{load:left?.08*(1-see):0,turn,shine:f<TIP+7?1:0})
      if(f>=TIP+4&&f<TIP+12)s.fine(()=>{for(let i=0;i<12;i++){const t=(f-TIP-4-6*noise(i,1))/3;if(t<0||t>1)continue;const u=mix(2*p[0]+20,2*BOWL[0],t)+3*noise(i,2),v=mix(2*p[1]+8,2*BOWL[1]-3,t*t);s.rect(u,v,2,2,gold[2+i%3])}})
    })
    return
  }
  // The pan leans at the table; the bowl with the gold is the piece of work.
  const put=ease(DOWN,DOWN+8,f),take=ease(DOWN+9,DOWN+15,f),up=ease(DOWN+16,DOWN+26,f),[x,y]=GIVE
  const p=[mix(BOWL[0]-10.5,REST[0],put),mix(BOWL[1]-5.5,REST[1],put)-3*sin(PI*put)],b=[mix(BOWL[0],x+11,up),mix(BOWL[1],y-17,up)]
  const holds=f<DOWN+8,left=put>.45&&f<DOWN+10,side=left?-1:1
  actor(s,n,7,f,GIVE,{near:holds?[p[0]-side*4,p[1]+4]:[mix(x+3,b[0]-4,take),mix(y-12,b[1]+.5,take)],far:holds?[p[0]-side*7,p[1]-1]:[mix(x,b[0]+3,take),mix(y-13,b[1]-1,take)],left,lean:1+2*take*(1-up),dip:.5+2.6*put*(1-take)+take*(1-up),nod:1,boots:STANCE,grips:holds||take>.8?2:0},()=>{
    if(holds)pan(s,p,-.16*put)
    if(f>=DOWN+16)bowl(s,b,1)
  })
}
function bowl(s,[x,y],full){
  at(s,x,y,()=>s.fine(()=>{
    s.poly([[-13,-3],[13,-3],[9,5],[-9,5]],oak,ink);s.line(-11,-1,-8,4,sun);s.line(-10,-1,4,-1,sun)
    s.ellipse(0,-4,13,4,ink);s.ellipse(0,-5,12,3,light);s.ellipse(0,-4,11,3,wood)
    if(full>0)for(let i=0;i<round(26*full);i++){const u=round(18*noise(i,1)-9),v=-4-round(4*noise(i,2)*(1-Math.abs(u)/10));s.rect(u,v,2,2,gold[1+i%4])}
    if(full>=1){s.line(3,-10,3,-6,shine);s.line(1,-8,5,-8,shine)}
  }))
}

function scene(s,n,f,active){
  const run=active&&f
  spring(s,n);stream(s,f)
  tub(s,f||1,run&&f>=DIPS[0]&&f<LOOK)
  heap(s,f>=6||!f?.6:1)
  table(s,BOWL[0]+1,-9,10,10)
  const got=ease(TIP+6,TIP+13,f)
  if(!run||f<DOWN+16)bowl(s,BOWL,f?got:0)
  // Whoever goes away leaves the pan leaning at the heap.
  if(!run||f>=DOWN+8)pan(s,REST,-.16)
  if(run)woman(s,n,f)
}

sheet('washing',COUNT,(s,n,f)=>scene(s,n,f,true),(s,f,t,n)=>scene(s,n,f,false),true)
const cue=h=>(h-1)/LAST
cues('washing',COUNT,[['dig',cue(4)],...DIPS.flatMap((d,k)=>[['water',cue(d)],['sift',cue(SWIRL[k][0]+12)],['sift',cue(SWIRL[k][0]+36)]]),['coins',cue(TIP+7)]])
