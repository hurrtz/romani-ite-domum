import {actor,at,sheet,beam,rivet,shaft,ink,wood,oak,sun,light,iron,silver,shine,tau,round,sin,cos,ease,point} from './yard.mjs'

const fleece=0xffefcf,sky=0x65d9df,blue=0x2d99b2,deep=0x285578
const trim=[0xa13e2d,0x44368c,0x277159,0xd63121]

// Turn two raw fleeces into yarn on the spindle. The spinning wheel,
// belt and treadle run from the same clock as the spinner's hands.
function tuft(s,x,y,size){
  if(size<=0)return
  at(s,x,y,()=>s.fine(()=>{
    for(const [x,y] of [[-5,0],[1,-3],[6,0],[-2,4],[4,4],[0,0]]){
      const r=round(6*size)
      s.ellipse(x*size,y*size,r+1,r,0x725463)
      s.ellipse(x*size,y*size-1,r,r-1,0xd0b7a5)
      s.ellipse(x*size-1,y*size-2,r-1,r-2,fleece)
    }
  }))
}

function spinning(s,n,f,t){
  const turn=f?Math.min(.9,t)*9*tau:0
  at(s,14,-9,()=>{
    s.ellipse(6,14,20,3,0x291e34,111)
    s.fine(()=>{
      // Wheel and the slack return of the belt.
      s.line(-11,-15,14,-30,wood);s.line(16,7,23,-25,ink)
      for(let j=0;j<2;j++){
        const d=j?1:-1
        shaft(s,[0,-3],[d*11,25])
      }
      shaft(s,[-10,22],[34,22+3*cos(turn)],wood,oak)
      for(let i=0;i<172;i++){
        const a=i/172*tau
        const upper=sin(a)<0
        for(let r=16;r<21;r++){
          let c=r===16||r===20?ink:r===17?wood:upper?sun:oak
          if(r===19&&upper)c=light
          s.dot(r*cos(a),r*sin(a),c)
        }
      }
      for(let k=0;k<8;k++){
        const a=k*tau/8+turn
        const p=(u,v)=>[u*cos(a)-v*sin(a),u*sin(a)+v*cos(a)]
        s.line(...p(3,0),...p(16,0),sun)
        s.line(...p(7,-1),...p(15,-1),light)
        s.dot(...p(18,0),shine)
      }
      shaft(s,[18,20],[18,-29])
      s.rect(14,-31,10,12,ink)
      s.rect(15,-29,8,7,fleece)
      s.line(16,-26,21,-24,silver)
      s.line(14,-31,23,-31,sun)
      s.line(-9,-16,16,-32,light)
      s.line(17,6,24,-25,light)
      s.line(18,-26,-18,-34,fleece)
      s.line(18,-25,-18,-33,0x9b7662)
      const pin=[6*sin(turn),6*cos(turn)]
      shaft(s,[0,0],pin,wood,light)
      shaft(s,pin,[20,22+2*cos(turn)],iron,silver)
      rivet(s,0,0)
      rivet(s,...pin)
    })
  })
  if(!f)return
  const swap=ease(.4,.45,t)-ease(.465,.515,t)
  const rest=ease(.865,.94,t)
  const reach=sin(t*12*tau)
  const far=point([25+1.5*reach,-22+reach+rest*9],[29,-8],swap)
  const near=point([27+reach,-13+reach*2],[32,-5],swap)
  const first=ease(.06,.426,t)
  const second=ease(.517,.865,t)
  if(t<.449)tuft(s,32,1,1)
  actor(s,n,16,f,[37,5],{near,far,lean:3+swap,dip:1+swap*6,nod:1+2*swap,left:true,grips:2},()=>{
    if(t<.902){
      s.line(25,-22,...far,light)
      s.line(...far,...near,fleece)
      tuft(s,near[0]-1,near[1]+1,t<.449?1-first:1-second)
    }
  })
}

// Picks end at .12, .232 and every .112 thereafter. The weaving sound
// lands as the reed beats each thread against the advancing cloth.
function loom(s,n,f,t){
  const clock=f?(t-.008)/.112:0
  const strokes=Math.min(7,Math.max(0,clock))
  const row=Math.min(6,Math.floor(strokes))
  const u=strokes-row
  const beat=ease(.62,.95,u)-ease(0,.27,u)+1-ease(.796,.84,t)
  const above=row%2===0
  const weave=above?ease(.07,.62,u):1-ease(.07,.62,u)
  const roll=ease(.823,.972,t)
  const swell=sin(strokes*tau)
  const height=f?round(4*(row+ease(.53,.98,u))):0
  const edge=round(-6-roll)
  s.ellipse(-10,5,21,4,0x291e34,106)
  for(const x of [-24,1])beam(s,x-2,4,5,35)
  s.fine(()=>{
    for(const y of [-59,-12]){
      s.rect(-52,y,60,8,ink);s.rect(-51,y+1,58,5,oak)
      s.line(-50,y+1,5,y+1,light)
      s.line(-40,y+4,-28,y+4,wood)
      for(const x of [-48,1])rivet(s,x,y+3)
    }
    for(let i=0;i<20;i++){
      const x=-41+2*i
      const lead=(i%2===0)==above
      s.line(x,-52,x+(lead?1:-1),-13,lead?fleece:0xad8370)
    }
    if(f){
      // A contrasting selvage with a repeating diamond for this shore.
      const show=round(height*(1-roll))
      for(let k=0;k<show;k++){
        const y=-13-k,j=k+height-show
        for(let i=0;i<41;i++){
          const side=Math.min(i,40-i)
          let c=(i+j)%3===1?blue:0x3288a3
          if(side<2)c=deep
          else if(side===3||j%12===2)c=fleece
          else if(side===4||j%12===3)c=trim[n]
          else if(Math.abs(i%12-6)+Math.abs(j%12-7)===4)c=sky
          s.dot(-42+i,y,c)
        }
      }
      if(t<.823){
        // The narrow two-ended boat shuttle travels through the shed.
        const x=round(-37+31*weave),y=-17-height
        s.line(-42,y,x,y,sky)
        s.poly([[x-8,y],[x-4,y-3],[x+5,y-3],[x+8,y],[x+3,y+3],[x-5,y+2]],sun,ink)
        s.line(x-4,y-1,x+4,y-1,light)
        s.rect(x-2,y-2,5,4,deep);s.rect(x-1,y-2,3,3,sky)
      }
    }
  })
  const rise=round(-17+5*(f?beat:0))
  const pull=point([-33,-12+swell*2],[-29,-15],roll)
  const other=[-25,rise-3]
  if(f)actor(s,n,4,f,[-39+2*beat,3],{near:pull,far:other,lean:3+beat,dip:1+swell,nod:1,grips:2},()=>{
    // Hinged beater bar. Both its handle and the ply move with the reed.
    s.fine(()=>{
      const y=2*rise
      s.line(-48,-56,-49,y,iron);s.line(1,-56,2,y,iron)
      s.rect(-54,y,59,5,ink);s.rect(-53,y+1,57,2,oak)
      s.line(-52,y+1,2,y+1,light)
      for(const x of [-50,0])rivet(s,x,y+2)
      shaft(s,[-50,y],other.map(v=>v*2))
      s.line(pull[0]*2,pull[1]*2,-47,-30,shine)
    })
  })
  if(roll>0)at(s,-11,edge,()=>s.fine(()=>{
    const r=round(roll*5)+2
    s.rect(-21,-r,42,r*2+1,ink)
    s.rect(-20,1-r,39,r*2-1,blue)
    s.line(-20,2-r,18,2-r,sky)
    s.line(-19,r-1,19,r-1,deep)
    s.ellipse(-21,0,r,r,deep);s.ellipse(-21,0,r-2,r-2,sky)
    s.ellipse(-21,0,1,1,ink)
    for(const i of [-15,15])s.line(i,1-r,i,r-1,shine)
  }))
}

function weave(s,n,f,t){
  spinning(s,n,f,Math.max(0,t))
  loom(s,n,f,Math.max(0,t))
}
sheet('spinning',208,weave)
