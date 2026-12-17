import {Sheet,palette} from './pixels.mjs'
import {pack} from './atlas.mjs'

const metal=palette('281c29 4d2732 773423 aa5826 e09131 ffd34f fff297 fffdda')
const {abs,sin,cos,round}=Math

// Swing the bell about the headstock. Sample backwards in the arc to
// keep the lip continuous. The tongue moves with a smaller amplitude.
export function bells(){
  const s=new Sheet(48,40,11,3,[24,10])
  for(let f=0;f<=32;f++){
    s.frame(f)
    const a=(f-16)*.031
    const x0=round(4*sin(a)),y0=round(19*cos(a*.4))
    s.line(0,0,x0,y0,metal[0])
    s.ellipse(x0,y0,2,2,metal[0])
    s.ellipse(x0,y0,1,1,metal[3])
    s.dot(x0-1,y0-1,metal[7])
    for(let i=-21;i<=21;i++)for(let j=-4;j<=23;j++){
      const u=i*cos(a)-j*sin(a),h=i*sin(a)+j*cos(a)
      if(h<0||h>18)continue
      const w=h<2?2:h<4?3+1.5*(h-2):6+5*(h/16)**4
      if(abs(u)>w)continue
      const rel=u/w
      const l=rel<-.79?3:rel<-.68?5:rel<-.3?6:rel<-.14?5:rel<.19?4:rel<.3?5:rel<.6?3:2
      let level=l
      if(h<3||h>15.5)level=2
      if(h>12.5&&h<13.7||h>5&&h<6.2)level-=2
      if(h>=13.7&&h<=14.7||h>=6.2&&h<7.2)level++
      if(abs(u)>w-1.1||h<1||h>=17)level=0
      if(abs(rel+.6)<.12&&h<10)level=7
      s.dot(i,j,metal[level])
    }
    s.line(-3,0,3,0,metal[2])
    s.line(-2,-1,2,-1,metal[5])
  }
  pack(s,'belfry',2)
}

export function chamber(s,x,y,tone){
  s.bell=[x,y]
  s.rect(x-9,y-4,18,14,0x211c29)
  for(const d of [-1,1]){
    s.rect(x+d*9-1,y-4,2,14,tone[1])
    s.stroke(x+d*9-1,y-4,x+d*9-1,y+9.5,tone[5])
    s.line(x+d*8,y+1,x+d*4,y-3,tone[2])
    s.stroke(x+d*8,y+1.5,x+d*4,y-2.5,tone[4])
  }
  s.stroke(x-8,y-1,x+8,y-1,metal[1])
  s.stroke(x-8,y-1.5,x+8,y-1.5,metal[4])
}
