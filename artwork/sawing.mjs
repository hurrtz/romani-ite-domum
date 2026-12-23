import {actor,sheet,cues,ease,mix,clamp} from './yard.mjs'
import {trestles,steps,heap,dust,log,kerf,halves,saw} from './sawbench.mjs'

// Two sawyers and a frame saw at a high trestle, as on the wall paintings of
// Pompeii and Herculaneum (owner, 2026-12-23: no machine that nobody drives).
// One stands on the log and guides the saw, the other pulls from below. The
// teeth bite on the way down. Ten pictures a second, twelve to a stroke.
const {round,sin,cos,PI}=Math
const COUNT=288,LAST=COUNT-2
export const BEAT=12,STROKES=16,START=68
const END=START+BEAT*STROKES
// The log rests on the trestles; the saw enters at the right and stops short
// of the left end, which is split.
const REST=-24,FIRST=25,FINAL=-17,BITE=(FIRST-FINAL)/STROKES
const TRAVEL=10,FRAME=36
const slope=x=>-.06*x
const top=x=>REST-4.5+slope(x)

// 0 at the top of a stroke, 1 at its foot: down in five pictures, up in seven.
function stroke(f){
  const u=((f-START)%BEAT+BEAT)%BEAT
  return u<5?.5-.5*cos(PI*u/5):.5+.5*cos(PI*(u-5)/7)
}
function cut(f){
  if(f<=START)return FIRST
  if(f>=END)return FINAL
  const n=Math.floor((f-START)/BEAT),u=(f-START)%BEAT
  return FIRST-BITE*(n+ease(0,5,u))
}

// Feet stay where they stand during the bite and take one step on the way up.
function stance(f,side){
  const n=Math.floor((f-START)/BEAT),u=(f-START)%BEAT
  const at=k=>FIRST-BITE*k
  const near=mix(at(n),at(n+1),ease(5,8,u)),far=mix(at(n),at(n+1),ease(8,11,u))
  const now=cut(f)
  const lift=(a,b)=>u>a&&u<b?2.2*sin(PI*(u-a)/(b-a)):0
  const foot=(x,shift,a,b)=>[(x-now)*side+shift,-lift(a,b),lift(a,b)?.5:0]
  return [foot(near,-3.5,5,8),foot(far,4.5,8,11)]
}

function master(s,n,f,held){
  if(f<START-2){
    // Lift with the assistant, walk round to the steps and climb the log.
    const bend=ease(0,5,f)-ease(8,22,f)
    if(f<34){
      const y=lift(f),back=ease(28,34,f)
      actor(s,n,8,f,[-39-3*back,6],{near:[mix(-31,-34,back),y+3+4*back],far:[mix(-29,-33,back),y+2+3*back],
        lean:1+3*bend,dip:4*bend,nod:1,step:back>0&&back<1})
      return
    }
    const path=[[34,-42,6],[38,-46,5],[43,-43,-3],[48,-38,-12],[54,-31,top(-31)],[66,FIRST-9,top(FIRST-9)]]
    let i=path.findIndex(p=>p[0]>f);if(i<0)i=path.length-1;if(!i)i=1
    const [a,b]=[path[i-1],path[i]],u=clamp((f-a[0])/(b[0]-a[0]))
    const x=mix(a[1],b[1],u),y=f<54?mix(a[2],b[2],ease(0,1,u)):top(x)
    const turn=f<38,walk=f<66
    const arm=f>=54?3*sin(f*PI/4):0
    actor(s,n,8,f,[x,y],{near:[x+(turn?-1:1)*(4+arm),y-13],far:[x+(turn?-1:1)*(5-arm),y-14],left:turn,step:walk,lean:f<54?2:0,grips:0,aloft:f>=38})
    return
  }
  if(f<END){
    const k=cut(f),d=stroke(f),y=bar(f)
    const x=round(k)-10
    actor(s,n,8,f,[x,round(top(x))],{near:[round(k)+2,y+1],far:[round(k)-3,y-2],lean:1+3*d,dip:2.4*d,nod:d,
      boots:f<START?[[-3.5,0,0],[4.5,0,0]]:stance(f,1),grips:2,aloft:true},held)
    return
  }
  held()
  const g=f-END
  if(g<16){
    const u=g/16,x=mix(FINAL-10,-46,u),y=u<.12?top(x):mix(top(x),6,ease(.12,1,u))
    actor(s,n,8,f,[x,y],{near:[x-4,y-13],far:[x-5,y-15],left:true,step:true,grips:0,aloft:u<.85})
    return
  }
  // The last hand's breadth is split: the halves fall apart.
  const a=ease(16,19,g),b=ease(19,24,g)
  const x=mix(-46,-40,a)
  actor(s,n,8,f,[x,6],{near:[mix(-42,-30,a),mix(-7,REST+4,a)+2*b],far:[mix(-41,-29,a),mix(-8,REST+1,a)],lean:1+2*a,nod:1,step:a>0&&a<1,grips:a>.8?1:0})
}

function lift(f){
  return round(mix(4,REST,ease(6,24,f))-(f>18&&f<30?2*sin(PI*(f-18)/12):0))
}
const bar=f=>round(-52+TRAVEL*stroke(f))

function assistant(s,n,f,held){
  if(f<34){
    const bend=ease(0,5,f)-ease(8,22,f),back=ease(28,34,f),y=lift(f)
    actor(s,n,10,f,[40+3*back,5],{near:[mix(32,36,back),y+2+5*back],far:[mix(30,35,back),y+1+4*back],left:true,
      lean:1+3*bend,dip:4*bend,nod:1,step:back>0&&back<1})
    held();return
  }
  if(f<START){
    // Take the saw from the trestle and set it on the end of the log.
    const a=ease(34,42,f),b=ease(46,60,f),[k,y]=resting(f)
    const x=mix(43,k+11,Math.max(a*.6,b))
    held()
    actor(s,n,10,f,[x,7],{near:[k+3,y+FRAME+2-6*(1-b)],far:[k-1,y+FRAME-7*(1-b)],left:true,lean:2,dip:1.5*(1-b),step:f<60&&(a<1||b>0)&&b<1,grips:a<1?0:2})
    return
  }
  if(f<END){
    const k=round(cut(f)),d=stroke(f),y=bar(f)+FRAME
    actor(s,n,10,f,[k+11,7],{near:[k+4,y+2],far:[k-1,y],left:true,lean:1+2*d,dip:3.2*d,nod:-1+2*d,boots:stance(f,-1),grips:2},held)
    return
  }
  const [k,y]=resting(f),g=f-END,a=away(g),b=ease(16,24,g)
  held()
  actor(s,n,10,f,[mix(FINAL+11,43,a),7],{near:[mix(k+3,33,b),mix(y+FRAME-4,REST+4,b)],far:[mix(k-1,31,b),mix(y+FRAME-6,REST+2,b)],left:true,
    lean:2,step:a>0&&a<1,grips:b>0&&b<.7?0:2})
}

// Where the saw is while nobody cuts: it stands behind the right trestle.
const RACK=[46,-37]
// The walk with the saw back to that place, at an even pace.
const away=g=>clamp((g-1)/15)
function resting(f){
  const a=f<START?ease(40,60,f):1-away(f-END)
  const goal=f<START?[FIRST,-52]:[FINAL,bar(END)]
  return [round(mix(RACK[0],goal[0],a)),round(mix(RACK[1],goal[1],a)-6*sin(PI*a))]
}

function scene(s,n,f,people){
  const working=f>=START&&f<END
  const raised=f?lift(Math.min(f,34)):0
  const k=cut(f),y=bar(f)
  const open=ease(END+15,END+24,f)
  const [a,b]=working?[round(k),y]:f?resting(f):RACK
  const mounted=working||f>=56&&f<START||f>=END&&f<END+5
  // The bed of chips is always there. What this log adds lies under the cut.
  heap(s,f<START?1-ease(0,30,f):ease(START,END,f),f<START?FINAL:k,FIRST)
  trestles(s,n,'back')
  steps(s,n)
  if(!f){trestles(s,n,'front');saw(s,n,...RACK,'all');return}
  // Standing by, the saw is behind everybody.
  const aside=f<34||f>=END+16
  if(aside)saw(s,n,a,b,'all')
  const lying=f<26
  if(lying)trestles(s,n,'front')
  if(mounted)saw(s,n,a,b,'back')
  if(open<=0){
    log(s,-30,raised,60)
    if(f>START)kerf(s,round(k),REST,30)
  }else halves(s,-30,REST,60,open)
  if(!lying)trestles(s,n,'front')
  if(working&&people)dust(s,f,round(k),stroke(f))
  const front=()=>{if(!aside)saw(s,n,a,b,mounted?'front':'all')}
  const foot=()=>{if(mounted)saw(s,n,a,b,'foot')}
  if(!people){front();foot();return}
  if(working||mounted&&f<START){master(s,n,f,front);assistant(s,n,f,foot)}
  else{master(s,n,f,()=>{});assistant(s,n,f,()=>{front();foot()})}
}

sheet('sawing',COUNT,(s,n,f)=>scene(s,n,f,true),(s,f,t,n)=>scene(s,n,f,false),true,16)
// The log knocks on the trestles, every bite of the saw is heard, and at the
// end the halves fall apart.
cues('sawing',COUNT,[['planks',26/LAST],...Array.from({length:STROKES},(_,i)=>['saw',(START+BEAT*i)/LAST]),['planks',(END+19)/LAST]])
