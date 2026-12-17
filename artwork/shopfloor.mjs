import {actor,at,tau,beam,shaft,ink,wood,oak,sun,light,iron,steel,silver,shine,round,sin,cos,ease,mix} from './yard.mjs'

export function table(s,x,y,half=17,height=13){
  s.ellipse(x,y+height+1,half+3,4,0x211c33,103)
  for(const d of [-1,1]){
    const a=x+d*(half-4)
    shaft(s,[a,y+4],[x+d*5,y+height-2],wood,oak)
    beam(s,a-2,y+height+1,5,height)
  }
  s.rect(x-half,y,half*2+1,5,ink);s.rect(x-half+1,y+1,half*2-1,3,wood)
  s.line(x-half+1,y+1,x+half-1,y+1,sun)
  s.line(x-half+1,y+2,x+half-1,y+2,oak)
  for(const a of [-half+4,0,half-4])s.dot(x+a,y+2,silver)
  s.poly([[x-half-2,y-3],[x+half-3,y-3],[x+half,y],[x-half,y]],sun,ink)
  s.line(x-half,y-2,x+half-3,y-2,light)
}

export function plank(s,x,y,width=24){
  s.rect(x,y-4,width,5,ink)
  s.rect(x+1,y-3,width-2,3,sun)
  s.line(x+1,y-3,x+width-2,y-3,shine)
  s.line(x+1,y-1,x+width-2,y-1,oak)
  s.dot(x+width-4,y-2,wood)
  s.line(x+3,y-2,x+9,y-2,light)
}

export function toolstroke(target,time,side=1){
  const u=time%1
  const down=ease(.45,.7,u)-ease(.77,1.43,u)-ease(-.23,.43,u)+1
  const wrist=[target[0]-side*round(8-1*down),round(target[1]-7+down*5)]
  const angle=mix(-1.22,-.07,down)
  const head=[wrist[0]+side*round(cos(angle)*7),wrist[1]+round(sin(angle)*7)]
  return {wrist,head,down}
}

export function tap(s,m,metal=false){
  const [x,y]=m.head
  shaft(s,m.wrist,m.head)
  s.rect(x-4,y-3,8,7,ink)
  s.rect(x-3,y-2,6,5,metal?iron:oak)
  s.line(x-3,y-2,x+2,y-2,metal?silver:light)
  s.line(x-3,y-1,x-3,y+1,metal?steel:sun)
  s.dot(x,y,metal?steel:light)
  s.dot(x-3,y-2,shine)
}

export function flecks(s,n,origin,u,w,h,palette){
  for(let i=0;i<n;i++){
    const v=(u+i*.274)%1
    const a=(i*.3975%1-.5)*w*2
    const x=round(origin[0]+a*v)
    const y=round(origin[1]+v*4-h*4*v*(1-v)*(1-i%3*.22))
    const col=palette[i%palette.length]
    s.line(x,y,x+(i%2),y-(i%3===0?1:0),col,round(250*(1-v*.7)))
  }
}

// A pair of hands at each end. The working edge and the object are
// positioned before calculating the arm poses on each side.
export function carry(s,n,f,t,role,helper,u,v,draw,width=18){
  const shift=ease(u,v,t)
  const rise=ease(u,u+.03,t)-ease(v-.055,v,t)
  const x=round(shift*28),y=round(-11+shift*12-rise*2)
  const a=x-width,b=x+width
  const p=round(2+shift*3+sin(shift*tau)*2)
  actor(s,n,helper,f,[b,p-3],{near:[x+8,y-5],far:[x+5,y-7],step:true,lean:2,left:true,dip:5*shift,nod:1})
  actor(s,n,role,f,[a,p],{near:[x-7,y-5],far:[x-4,y-8],step:true,lean:3,dip:5*shift,nod:1},()=>{
    at(s,x,y,()=>draw(s))
  })
}
