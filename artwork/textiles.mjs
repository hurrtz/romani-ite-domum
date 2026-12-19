import {Sheet,palette,tint} from './pixels.mjs'
import {pack} from './atlas.mjs'
import {cultures,look} from './identity.mjs'

const indigo=0x4562a3, jade=0x2a8676, cream=0xf6dca3, russet=0xc94a32
const dyes=[russet,indigo,jade,0xe73932]
const pin=palette('3a2431 73402c be7240 f7c36e')
const terrace=[[2,-10,36,-1],[2,-10,36,-1],[4,-9,34,-1],[1,-10,36,-1]]
function line(which,n) {
  if(which===0)return [-43,-25,23,1]
  if(which===1)return [-43,-10,35,1]
  return terrace[n]
}
const {sin,cos,round}=Math
function thread(y,w,d,u) {
  return 2*y+u*.5*d+1.6*(1-((u-w)/w)**2)
}

// Both ends of the line are fixed. The pointed folds lag behind the upper
// part, swinging further with the wind towards each unpinned hem.
function across(s,n,which,count,frame){
  const [x,y,w,d]=line(which,n)
  const number=which===0?2:(which===1?6:4)
  const gap=2*w/number
  for(let j=0;j<count;j++){
    const paper=(which===1? [dyes[n],cream,0xe8a531,indigo,jade,0x964381]:[cream,dyes[n],jade,cream])[j]
    const shoulder=which!==1&&(j===0||j===2)
    const trousers=which===0&&j===1
    const width=round(gap-(which===1?2:4))
    const front=round(gap*(j+.5))
    const h=which===1?18:(j===3?14:22)
    const wave=frame*Math.PI/8-j*.68-n*.11
    const rope=(v)=>thread(y,w,d,v+front)
    function cut(i,z){
      const vx=Math.abs(i)
      if(vx>width*.5)return false
      if(shoulder&&vx>width*.28&&z>8)return false
      if(trousers&&z/h>.42&&vx<1+.9*z/h)return false
      return z>=0&&z<=h
    }
    const edge=(i,z)=>!cut(i+1,z)||!cut(i-1,z)||!cut(i,z+1)||!cut(i,z-1)
    for(let z=0;z<=h;z++){
      const weight=z/h
      const dx=round((.8+1.7*sin(wave-weight))*weight)
      const off=round((.8+1.7*sin(wave-weight*.8))*weight)-dx
      for(let i=-round(width/2);i<=width*.5;i++){
        if(!cut(i,z))continue
        const flare=sin(.86*i-wave+weight*.97)
        const light=cos(i*.87-wave-.3+weight*.97)*16
        const u=x*2+front+i+dx
        const y=round(rope(i)+weight*(flare-1)+off)
        const seam=shoulder&&(Math.abs(i)===1||z===h-2)
        const threadColor=(seam||(which===1&&z%6===4))?(paper===cream?dyes[n]:cream):paper
        let color=tint(threadColor,light+18*(1-weight)-10)
        if(shoulder&&z<4-Math.abs(i))color=0x824035
        if(edge(i,z))color=0x483035
        s.line(u,y+z,u,y+z+1,color)
        if(z===1&&Math.abs(i)>width*.5-2)s.dot(u,y,cream)
      }
    }
    for(const dir of [-1,1]){
      const i=dir*round(width*(shoulder?.27:.38)),v=round(rope(i))
      const x0=2*x+front+i
      s.rect(x0-1,v-3,3,6,pin[0])
      s.line(x0,v-3,x0,v+1,pin[2]);s.dot(x0,v-2,pin[3])
    }
  }
}

export function clothesline(s,type,n){
  const [x,y,w,d]=line(type,n)
  if(type!==2)for(const edge of [0,w]){
    const a=x+edge,b=y+edge*d/2,h=type===1?11:25
    s.rect(a-1,b-2,2,h+3,pin[0])
    s.stroke(a-.5,b-1,a-.5,b+h,pin[2])
    s.stroke(a,b-1,a,b+h,pin[1])
    s.stroke(a-1,b-2,a+.5,b-2,pin[3])
  }
  for(let u=0;u<=w*2;u++){
    const a=x+.5*u,b=.5*round(thread(y,w,d,u))
    s.speck(a,b-.5,pin[3])
    s.speck(a,b,pin[0])
  }
}

export function washing(){
  const s=new Sheet(208,128,16,8*cultures,[104,90])
  for(let slot=0;slot<cultures;slot++)for(let row=0;row<8;row++)for(let f=0;f<16;f++){
    const n=look(slot)
    s.frame((slot*8+row)*16+f)
    if(!row)across(s,n,0,2,f)
    else if(row===7)across(s,n,2,4,f)
    else across(s,n,1,row,f)
  }
  pack(s,'lines',2)
}
