import {palette,rnd,pick} from './pixels.mjs'

const [edge,dark,bark,oak,fir,honey,light,rope,gold] = palette('2c2330 4d2930 753d30 9c502e c37237 e4984a ffcf7b ffebaa eb9634')
const grain = [bark,oak,fir,honey]
const stone = palette('403642 62525a 847278 a18e81 c7ac89 dcc19c f6dea7')
export function fittings(s){
  // Write an edge across the grain, mark the lit side, then pick out
  // short knots. The long ridges are straight on a diagonal timber too.
  function beam([x,y],[u,v],w=4){
    const dx=u-x,dy=v-y
    const vertical=Math.abs(dx)<Math.abs(dy),a=vertical?1:0,b=1-a
    const n=Math.max(Math.abs(dx),Math.abs(dy))
    const offset=Math.floor(w)/2
    const was=s.exposed
    for(let i=0;i<2*w;i++){
      const d=i*.5-offset
      const color=i===0||i===w*2-1?edge:i===1?light:i===2?honey:i===3?fir:i>2*w-4?dark:oak
      s.exposed=i<3&&!vertical
      s.stroke(x+a*d,y+b*d,u+a*d,v+b*d,color)
    }
    s.exposed=was
    for(let i=0;i<n*.33;i++){
      const j=rnd(1,Math.floor(n)-1),t=j/n
      const stop=Math.min(n,j+rnd(1,5))/n
      const d=rnd(2,2*w-3)*.5-offset
      s.stroke(x+dx*t+a*d,y+dy*t+b*d,x+dx*stop+a*d,y+dy*stop+b*d,pick(grain))
    }
    if(vertical){
      s.line(u-offset,v,u+offset-.5,v,edge)
      s.stroke(u-offset+.5,v,u+offset-1,v,honey)
      s.stroke(u-offset+.5,v+.5,u,v+.5,rope)
    }
  }
  function lash(x,y,size=3){
    s.rect(x-size,y-2,size*2+1,5,dark)
    for(const z of [-1,0,1]){
      s.stroke(x-size,y+z+1.5,x+size,y+z-.5,bark)
      s.stroke(x-size,y+z+1,x+size,y+z-1,light)
      s.stroke(x-size,y+z+1,x-1,y+z+.5,rope)
    }
    s.stroke(x-2,y-2,x+2,y+2,edge)
    s.stroke(x-1,y-2,x+3,y+2,gold)
    s.stroke(x-1,y-2,x+1,y,rope)
    s.speck(x+2,y+2,rope)
  }
  function cable(x,y,u,v){
    s.line(x,y,u,v,dark)
    const m=Math.ceil(Math.hypot(u-x,v-y))
    for(let j=0;j<=m*2;j++){
      const i=j/(m*2)
      s.speck(x+(u-x)*i,y+(v-y)*i,j%4?rope:fir)
    }
  }
  function pulley(x,y){
    for(const [i,tone] of [edge,oak,dark,honey,light,bark,edge].entries())
      s.ellipse(x,y,5-i*.5,5-i*.5,tone)
    for(let i=0;i<3;i++){
      const a=i*Math.PI/3
      const dx=Math.cos(a)*3,dy=Math.sin(a)*3
      s.stroke(x-dx,y-dy,x+dx,y+dy,fir)
    }
    s.ellipse(x,y,1,1,dark)
    s.speck(x,y,gold)
    s.speck(x-.5,y-.5,rope)
    s.stroke(x-3.5,y-2.5,x-1.5,y-4,rope)
  }
  function brick(x,y){
    s.poly([[x-5,y-2],[x,y-4.5],[x+5,y-2],[x+5,y+2],[x,y+4.5],[x-5,y+2]],stone[rnd(2,3)],stone[0])
    s.poly([[x+.5,y+.5],[x+4.5,y-1.5],[x+4.5,y+1.5],[x+.5,y+3.5]],stone[1])
    s.poly([[x-4.5,y-2],[x,y-4],[x+4.5,y-2],[x,y]],stone[rnd(4,5)])
    s.stroke(x-4.5,y-2,x,y,stone[6])
    s.stroke(x-4.5,y-1.5,x-4.5,y+1.5,stone[4])
    s.stroke(x-1,y,x-1,y+3,stone[4])
    s.stroke(x+1,y+1,x+4,y-.5,stone[2])
    for(let j=0;j<7;j++){
      const a=rnd(-6,6)/2
      s.speck(x+a,y+Math.abs(a)*-.4+rnd(-2,3)*.5,stone[a>0?rnd(1,2):rnd(2,4)])
    }
  }
  return {beam,lash,cable,pulley,brick}
}
