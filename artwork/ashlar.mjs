// Dressed granite: the block that leaves the stonecutter's stage and the
// smaller stone that waits at a building site share one stone and one
// way of cutting it.
export const VOID=0x1d1a24
// The granite of the outcrops: lit bed, split face and shaded return.
export const BED=0xe4ddc7,GLINT=0xf5efdb,WORN=0xd2cbb8,FACE=0xa9a5a2,DRAFT=0xbdb8b0,PUNCH=0x8d8b93
export const SIDE=0x74738a,SIDEDRAFT=0x8a889b,SIDEPUNCH=0x5a5c75,STONEINK=0x2a2531
export const SNOW=[0x93abba,0xb2c9d0,0xd1e2e4,0xebf7ef,0xffffe9]
// Snow lies in broad soft drifts, as it does on the roofs.
export function drifted(x,y,lift=0){
  const soft=Math.sin(x*.093-y*.151+1.3)+Math.cos(x*.061+y*.127)+.4*Math.sin(x*.23+y*.31)
  return SNOW[Math.min(4,Math.max(1,Math.floor(3.05+soft*.42+lift+hash(x,y,41)*.55)))]
}

export const hash=(a,b,c=0)=>{
  let n=Math.imul(a*374761393+b*668265263+c*2147483647|0,1274126177)
  n^=n>>>15
  return ((Math.imul(n,2246822519)>>>0)%10007)/10007
}

// Paint into a plate first. The contour needs the finished silhouette.
export class Plate{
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

// A block seen from the south, `along` and `across` being half its
// length up to the right and down to the right. `sink` puts the middle
// of its footprint below the pivot. A wide block shows a drafted margin
// around its bed and the hole for the lewis.
export function ashlar(s,along,across,tall,{winter=false,sink=1,margin=1.1,lewis=true}={}){
  const A=along,B=across
  const plate=new Plate()
  const reach=Math.ceil((A+B)*2)+3
  for(let Y=Math.floor((sink-tall-(A+B)/2)*2)-3;Y<=Math.ceil((sink+(A+B)/2)*2)+3;Y++)for(let X=-reach;X<=reach;X++){
    const x=(X+.5)/2,y=(Y+.5)/2-sink+tall
    const u=x/2-y,v=x/2+y
    if(Math.abs(u)<=A&&Math.abs(v)<=B){
      const edge=Math.min(A-Math.abs(u),B-Math.abs(v))
      let color=BED
      if(u<-A+.55||v<-B+.55&&u<0)color=GLINT
      else if(v>B-.55)color=WORN
      else if(lewis&&Math.abs(edge-1.3)<.26)color=WORN
      else if(edge>(lewis?1.6:.5)&&hash(X,Y,21)<.12)color=WORN
      if(lewis&&Math.abs(u)<.5&&Math.abs(v)<.26)color=PUNCH
      if(winter)color=edge<.5&&(u<0||v>0)?SNOW[4]:drifted(X+7,Y+3,.2)
      plate.set(X,Y,color)
      continue
    }
    const left=x<B-A
    const place=left?x+A:x-B,h=left?y-(x/2+A):y-(B-x/2),half=left?B:A
    if(Math.abs(place)<=half&&h>0&&h<=tall){
      const drafted=h<margin||h>tall-margin+.1||Math.abs(place)>half-margin
      const rough=hash(X,Y,left?23:29)
      const color=left?(drafted?DRAFT:rough<.2?PUNCH:rough>.9?DRAFT:FACE):(drafted?SIDEDRAFT:rough<.22?SIDEPUNCH:SIDE)
      plate.set(X,Y,winter&&h<=.5+(hash(X,0,47)<.4?.5:0)?SNOW[left?4:2]:h>tall-.5?(left?PUNCH:SIDEPUNCH):color)
      continue
    }
    // A thin shade where the block meets the ground.
    const base=h-tall
    if(Math.abs(x)<=A+B+.3&&base>0&&base<=.6)plate.set(X,Y,VOID,96,false)
  }
  plate.contour(STONEINK)
  plate.print(s)
}
