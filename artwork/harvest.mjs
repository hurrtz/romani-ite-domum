import {rnd, pick, palette} from './pixels.mjs'

const ink=0x392937,wood=0x714039,sun=0xebae63,light=0xffdc86
const cream=palette('693337 9e4229 c86723 e89020 ffb632 ffd96a fff7bb')
const clay=palette('482632 7f3231 9d4331 bb5531 d96c3e f59a57 ffc47b')
const leaves=palette('263430 235036 316337 448433 75a437 a8bd3a dadd64')

// The same proportions for the wares at the kiln, on the potter's
// wheel and under the cider press. Raise the neck as the wheel turns.
export function vessel(s,x,y,stage=7,glazed=false,spin=0){
  const h=5+stage*1.6
  if(glazed){
    for(const d of [1,-1]){
      s.ellipse(x+d*5,y-10,3,4,ink)
      s.ellipse(x+d*5,y-10,2,3,d<0?clay[6]:clay[3])
      s.ellipse(x+d*5,y-10,1,2,ink)
    }
  }
  for(let j=0;j<h;j++){
    const t=j/h, width=Math.round(3+3.1*Math.sin(t*Math.PI)-2.4*Math.max(0,(t-.6)/.4)*stage/7)
    for(let i=-width;i<=width;i++){
      const n=i/width, v=y-j+Math.round(.28*Math.sqrt(width**2-i**2))
      const band=n<-.78?3:n<-.55?6:n<-.1?5:n<.4?4:n<.64?3:2
      let col=clay[Math.max(1,band-Number(j%3===0&&!glazed))]
      if(glazed && j>4 && j<8)col=j===6?0x337574:0xffd984
      if(!glazed && Math.abs(i+width*.52+Math.sin(spin)*1.3)<.75 && t>.35)col=clay[6]
      s.dot(x+i,v,j===0||Math.abs(i)===width?ink:col)
    }
  }
  const r=stage<4?5:4
  s.ellipse(x,y-h,r,2,ink)
  s.line(x-r+1,y-h,x+r-1,y-h,clay[4])
  s.line(x-r+1,y-h+1,x,y-h+1,clay[6])
  s.line(x-2,y-h,x+1,y-h,clay[1])
}

export function round(s,x,y,r=8){
  for(let j=0;j<7;j++){
    s.ellipse(x,y-j,r+1,4,ink)
    s.ellipse(x,y-j,r,3,cream[2])
    s.ellipse(x-2,y-j,r-2,3,cream[4])
    s.dot(x-r+2,y-j+2,cream[6])
  }
  s.ellipse(x,y-6,r,3,cream[5])
  s.line(x-r+1,y-7,x,y-9,cream[6])
  s.ellipse(x+3,y-7,1,1,cream[3]);s.dot(x-3,y-5,cream[3])
  s.dot(x,y,cream[1]);s.dot(x+1,y,cream[3])
}

export function apple(s,x,y,gold=false){
  s.ellipse(x,y,3,3,0x4e272a)
  s.ellipse(x,y,2,2,gold?0xe58123:0xc42423)
  s.ellipse(x-1,y-1,1,1,gold?0xffc333:0xff5230);s.dot(x-1,y-2,0xffdb8b)
  s.line(x,y-2,x+1,y-4,ink);s.line(x+1,y-3,x+3,y-5,0xa0c837)
}
