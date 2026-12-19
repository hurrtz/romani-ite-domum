// The stonecutter's yard: a timber stage on posts, the dressed blocks
// that wait on it and the tackle that lifts them. The stage is drawn
// for either side of the hut, so daylight always falls from the upper left.
import {Sheet} from './pixels.mjs'
import {pack} from './atlas.mjs'

const INK=0x362633,VOID=0x1d1a24,SHADOW=0x1b382f
const PLANK=[0xb9824a,0xa97340,0xc48f55],SHINE=0xdcab6c,JOINT=0x5b3a2a,NAIL=0x3a2a2e
const END=[0xd29a5a,0xa3683a],RING=[0xa87240,0x7c4a2e]
const BEAM=[0x8f5a36,0x6e4230],POST=[0x9a6238,0x744730],EDGE=[0xc88f57,0x94603a],FOOT=[0x6e4230,0x553528]
const DUST=0xe9e2cf
// The granite of the outcrops: lit bed, split face and shaded return.
const BED=0xe4ddc7,GLINT=0xf5efdb,WORN=0xd2cbb8,FACE=0xa9a5a2,DRAFT=0xbdb8b0,PUNCH=0x8d8b93
const SIDE=0x74738a,SIDEDRAFT=0x8a889b,SIDEPUNCH=0x5a5c75,STONEINK=0x2a2531
const SNOW=[0x93abba,0xb2c9d0,0xd1e2e4,0xebf7ef,0xffffe9]
// Snow lies in broad soft drifts, as it does on the roofs.
function drifted(x,y,lift=0){
  const soft=Math.sin(x*.093-y*.151+1.3)+Math.cos(x*.061+y*.127)+.4*Math.sin(x*.23+y*.31)
  return SNOW[Math.min(4,Math.max(1,Math.floor(3.05+soft*.42+lift+hash(x,y,41)*.55)))]
}

const hash=(a,b,c=0)=>{
  let n=Math.imul(a*374761393+b*668265263+c*2147483647|0,1274126177)
  n^=n>>>15
  return ((Math.imul(n,2246822519)>>>0)%10007)/10007
}

// Paint into a plate first. The contour needs the finished silhouette.
class Plate{
  constructor(){this.cells=new Map()}
  set(x,y,color,alpha=255,solid=true,snow=false){
    this.cells.set(x+','+y,{x,y,color,alpha,solid,snow})
  }
  at(x,y){return this.cells.get(x+','+y)}
  solid(x,y){return !!this.at(x,y)?.solid}
  contour(ink){
    const rim=[]
    for(const cell of this.cells.values()){
      if(!cell.solid)continue
      const {x,y}=cell
      if(!this.solid(x-1,y)||!this.solid(x+1,y)||!this.solid(x,y-1)||!this.solid(x,y+1))rim.push(cell)
    }
    for(const cell of rim){cell.color=ink;cell.snow=false}
  }
  print(s){
    for(const {x,y,color,alpha} of this.cells.values())s.dot(x,y,color,alpha)
  }
}

const LENGTH=17,WIDTH=11,PLANKS=12,HEIGHT=8,DECK=1.5,BEARER=4
const within=(n,[a,b])=>n>=a&&n<=b

// One upright face under the deck: plank ends or a plank side on
// top, then the bearer, then posts with knee braces over the dark.
function face(plate,X,Y,along,h,lit,posts,ends,seed,winter){
  const tone=lit?0:1
  if(winter&&h<=.5)return plate.set(X,Y,SNOW[lit?4:3])
  if(h<=DECK){
    if(ends){
      const place=(along+LENGTH)/(2*LENGTH)*PLANKS,plank=Math.floor(place),part=place-plank
      const color=part<.17?JOINT:hash(X,Y,seed)<.16?RING[tone]:END[tone]
      return plate.set(X,Y,color)
    }
    return plate.set(X,Y,h<.5?EDGE[tone]:hash(Math.floor(along*1.5),Math.floor(h*2),seed)<.2?BEAM[tone]:POST[tone])
  }
  if(h<=BEARER){
    const bolt=posts.some(([a,b])=>Math.abs(along-(a+b)/2)<.3)&&Math.abs(h-2.9)<.3
    const grain=hash(Math.floor(along*.7),Math.floor(h*2),seed+1)<.22
    return plate.set(X,Y,bolt?NAIL:h<DECK+.6?FOOT[tone]:grain?FOOT[tone]:BEAM[tone])
  }
  for(const post of posts)if(within(along,post)){
    const first=along-post[0]<.5
    return plate.set(X,Y,h>HEIGHT-.6?FOOT[tone]:first?EDGE[tone]:hash(X,Math.floor(h),seed+2)<.14?FOOT[tone]:POST[tone])
  }
  for(const [a,b] of posts)for(const [edge,way] of [[b,1],[a,-1]]){
    const out=(along-edge)*way
    if(out>0&&out<3.4&&Math.abs(out-(7.1-h)*1.05)<.5)return plate.set(X,Y,EDGE[tone])
  }
  plate.set(X,Y,VOID,168,false)
}

const SLOTS=[[-12,-6],[0,-6],[12,-6],[-12,6],[0,6],[12,6]]
function stage(s,axis,winter=false){
  const plate=new Plate()
  for(let Y=-34;Y<=56;Y++)for(let X=-66;X<=66;X++){
    const screen=(X+.5)/2,y=(Y+.5)/2,x=screen*axis
    const u=x/2-y,v=x/2+y
    if(Math.abs(u)<=LENGTH&&Math.abs(v)<=WIDTH){
      const place=(u+LENGTH)/(2*LENGTH)*PLANKS,plank=Math.floor(place),part=place-plank
      let color=PLANK[[0,1,0,2,1,0,1,2,0,1,0,2][Math.min(plank,PLANKS-1)]]
      if(part<.17)color=JOINT
      else if(part<.36&&hash(plank,Math.floor(v*1.3),5)<.72)color=SHINE
      else if(hash(plank*3+Math.floor(part*3),Math.floor(v*.8),9)<.13)color=PLANK[1]-0x101010
      if(part>.42&&part<.7&&Math.abs(Math.abs(v)-9.2)<.3)color=NAIL
      // Stone dust settles where the blocks are set down.
      else if(part>=.17&&hash(X,Y,3)<(SLOTS.some(([a,b])=>Math.abs(u-a)<4&&Math.abs(v-b)<4)?.085:.012))color=DUST
      if(v>WIDTH-.5||u<-LENGTH+.5)color=part<.17?JOINT:SHINE
      if(winter){
        // The boards show through along the two edges people use.
        const thin=Math.min(WIDTH-v,u+LENGTH)
        if(thin>1.7+hash(Math.floor(X/3),Math.floor(Y/2),43)*1.4)color=drifted(X,Y)
        else if(thin<.5)color=SNOW[4]
        else if(hash(X,Y,45)<.45)color=SNOW[2]
      }
      plate.set(X,Y,color)
      continue
    }
    if(x>=-6){
      const along=x-WIDTH,h=y-(WIDTH-x/2)
      if(Math.abs(along)<=LENGTH&&h>0&&h<=HEIGHT){
        face(plate,X,Y,along,h,axis<0,[[-LENGTH,-LENGTH+2.8],[-1.4,1.4],[LENGTH-2.8,LENGTH]],true,11,winter)
        continue
      }
    }else{
      const along=x+LENGTH,h=y-(x/2+LENGTH)
      if(Math.abs(along)<=WIDTH&&h>0&&h<=HEIGHT){
        face(plate,X,Y,along,h,axis>0,[[-WIDTH,-WIDTH+2.8],[WIDTH-2.8,WIDTH]],false,17,winter)
        continue
      }
    }
    // Shade on the ground, thrown down and to the right of the sun.
    const sx=(screen-4)*axis,sy=y-HEIGHT-2
    if(Math.abs(sx/2-sy)<=LENGTH&&Math.abs(sx/2+sy)<=WIDTH)plate.set(X,Y,SHADOW,84,false)
  }
  plate.contour(INK)
  // Chips swept from the stage lie at the foot of both faces.
  for(let i=0;i<26;i++){
    const x=Math.round((hash(i,1,axis)*58-28)*2),far=x*axis/2
    const foot=far>=-6?WIDTH-far/2+HEIGHT:far/2+LENGTH+HEIGHT
    const y=Math.round((foot+.6+hash(i,2,axis)*3.2)*2)
    if(plate.solid(x,y)||plate.solid(x+1,y))continue
    const big=hash(i,3,axis)<.45
    plate.set(x,y,hash(i,4,axis)<.5?BED:WORN,255,false)
    if(big)plate.set(x+1,y,FACE,255,false)
    plate.set(x,y+1,STONEINK,120,false)
    if(big)plate.set(x+1,y+1,STONEINK,120,false)
  }
  // A crowbar leans on the short side and a coil of rope hangs from
  // the corner post.
  for(let k=0;k<17;k++){
    const x=Math.round((-25.5+k*.19)*2*axis),y=Math.round((LENGTH-12.75+HEIGHT+1.5-k*.5)*2)
    plate.set(x,y,k%5===4?0x8a8a9a:0x565666,255,false)
    if(k===16)plate.set(x+axis,y,0x565666,255,false)
    if(k<2)plate.set(x-axis,y+1,INK,110,false)
  }
  const coil=['.rr.','rkkr','rkkr','rkkr','.rr.']
  for(const [j,row] of coil.entries())for(let i=0;i<4;i++){
    if(row[i]==='.')continue
    plate.set(Math.round(-11.5*axis)+i-2,Math.round((LENGTH-5.75+BEARER+.4)*2)+j,row[i]==='r'?(j<2?0xe7c98b:0xc49a5c):INK,255,false)
  }
  plate.print(s)
}

const HALF=4.25,TALL=6.5
function block(s,winter=false){
  const plate=new Plate()
  for(let Y=-30;Y<=14;Y++)for(let X=-20;X<=20;X++){
    const x=(X+.5)/2,y=(Y+.5)/2-1+TALL
    const u=x/2-y,v=x/2+y
    if(Math.abs(u)<=HALF&&Math.abs(v)<=HALF){
      const edge=Math.min(HALF-Math.abs(u),HALF-Math.abs(v))
      let color=BED
      if(u<-HALF+.55||v<-HALF+.55&&u<0)color=GLINT
      else if(v>HALF-.55)color=WORN
      else if(Math.abs(edge-1.3)<.26)color=WORN
      else if(edge>1.6&&hash(X,Y,21)<.12)color=WORN
      if(Math.abs(u)<.5&&Math.abs(v)<.26)color=PUNCH
      if(winter)color=edge<.5&&(u<0||v>0)?SNOW[4]:drifted(X+7,Y+3,.2)
      plate.set(X,Y,color)
      continue
    }
    const left=x<0
    const along=left?x+HALF:x-HALF,h=left?y-(x/2+HALF):y-(HALF-x/2)
    if(Math.abs(along)<=HALF&&h>0&&h<=TALL){
      const margin=h<1.1||h>TALL-1||Math.abs(along)>HALF-1.1
      const rough=hash(X,Y,left?23:29)
      const color=left?(margin?DRAFT:rough<.2?PUNCH:rough>.9?DRAFT:FACE):(margin?SIDEDRAFT:rough<.22?SIDEPUNCH:SIDE)
      plate.set(X,Y,winter&&h<=.5+(hash(X,0,47)<.4?.5:0)?SNOW[left?4:2]:h>TALL-.5?(left?PUNCH:SIDEPUNCH):color)
      continue
    }
    // A thin shade where the block meets the deck.
    const base=left?y-(x/2+HALF)-TALL:y-(HALF-x/2)-TALL
    if(Math.abs(x)<=2*HALF+.3&&base>0&&base<=.6)plate.set(X,Y,VOID,96,false)
  }
  plate.contour(STONEINK)
  plate.print(s)
}

// A wooden sheave block in an iron strap, with the hook at the pivot.
const TACKLE=['..oo..','.oiio.','owwwwo','owsswo','owsswo','owwdwo','.oiio.','..ii..','..io..','..ii.o','...i.i','...iii']
const RIG={o:INK,i:0x565666,w:0xb9824a,s:0x6e4230,d:0x8f5a36}
function tackle(s){
  for(const [j,row] of TACKLE.entries())for(let i=0;i<row.length;i++)
    if(row[i]!=='.')s.dot(i-3,j-TACKLE.length,RIG[row[i]])
  s.dot(-2,-9,0xdcab6c);s.dot(-1,1-TACKLE.length,0x8a8a9a)
}

// Two texels per world unit, as on the buildings. The lower bank is winter.
const s=new Sheet(160,144,4,2,[80,64])
for(const [bank,winter] of [false,true].entries()){
  s.frame(bank*4);stage(s,1,winter)
  s.frame(bank*4+1);stage(s,-1,winter)
  s.frame(bank*4+2);block(s,winter)
  s.frame(bank*4+3);tackle(s)
}
pack(s,'stoneyard',2)
