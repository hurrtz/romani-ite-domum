// Four little dances for the pavilion. A phrase is four bars. Each line
// holds the bass degrees, then the melody in eighths. 8 is the upper
// tonic, 0 the note below the lower tonic, '-' holds, '.' leaves space.
// The counter-phrase in the longer arrangements belongs to a reed player.
import {mkdirSync} from 'node:fs'
import {rate,tau,sin,pitch,noise,track,sound,exportTrack} from './instruments.mjs'
import {random,reseed} from './pixels.mjs'

const major=[0,2,4,5,7,9,11], dorian=[0,2,3,5,7,9,10], minor=[0,2,3,5,7,8,10]
const dances=[
  {file:'guild',home:62,mode:major,swing:.022,body:117,bars:[
    '1465 3-535-23 4-6-4-32 1-356-53 2--.235-',
    '1564 8-758-32 2-532-5- 6-865-31 4-6-5-4-',
    '4625 4-648-64 3-561-3- 4-684-32 5---.765',
    '1451 3-535-23 4-6-8-64 5-324-20 1---1-..'
  ]},
  {file:'dyers',home:60,mode:dorian,swing:.067,body:128,bars:[
    '1471 5-.356-. 4-645-3- 2-45.420 1-3-.25-',
    '3147 3---578- 8-753-1- 4-.67864 2---.024',
    '4175 6-4-8-64 5-313--. 7-.452-0 2--.5--.',
    '1471 5-.356-. 4-648-64 7-5-4-20 1--.1-..'
  ]},
  {file:'pilots',home:57,mode:minor,swing:.012,body:105,bars:[
    '1637 5--.538- 6-5-3-1- 3-578-75 4---2-0-',
    '4171 4-.1465- 3-5-8-5- 7---4-02 1--.3-5-',
    '6347 6-568-9- a-975--. 8-645-42 0-2-4-7-',
    '1671 5--.538- 6-5-3-1- 2-457-20 1-----..'
  ]},
  {file:'lanterns',home:60,mode:major,swing:.036,body:143,bars:[
    '1625 2-3-5-68 6--.53-1 2-632--. 5---.532',
    '6315 6-356-89 8---5-3- 5-3-2-1- 2--.5--.',
    '4265 6-8-986- 6-325-62 3--.6-89 5---2--.',
    '1651 2-3-5-68 6--.53-1 2-5-3-2- 1---1-..'
  ]}
]
let limit,body

// Leave the opening clean for a join in progress, and a quiet tail at
// the end. No note or reflection wraps to the first bar.
function note(at,span,pan,level,fn) {
  const duration=Math.min(span,limit-at-.024)
  if(duration<=0)return
  sound(at,duration,pan,level,(t,u)=>fn(t,u)*Math.min(1,(duration-t)*19,t*900))
}
// A pair of independently tuned vibrating strings. One round trip
// loses energy at the bridge. The all-pass accounts for the part of
// the cycle shorter than a sample so the courses stay in tune.
function course(hz,pluck,roughness,decay){
  const period=rate/hz-.5
  const n=Math.floor(period)
  const fraction=period-n
  const ap=(1-fraction)/(1+fraction)
  const wire=new Float32Array(n)
  let sum=0, finger=0
  for(let i=0;i<n;i++){
    const u=i/n
    finger=.58*finger+.42*noise()
    wire[i]=2*(u<pluck?u/pluck:(1-u)/(1-pluck))-1+finger*roughness
    sum+=wire[i]
  }
  for(let i=0;i<n;i++)wire[i]-=sum/n
  const loss=Math.exp(-decay/hz)
  let head=0, last=0, input=0,output=0
  return ()=>{
    const y=wire[head]
    const x=(last+y)*.5
    output=ap*(x-output)+input
    input=x
    last=y
    wire[head]=output*loss
    head=(head+1)%n
    return y
  }
}
function lute(at,midi,v,span,pan,hardness=1) {
  const bass=midi<55
  const hz=pitch(midi)
  const pluck=.115+random()*.165
  const a=course(hz,pluck,.31*hardness,bass?1.72:2.48)
  const b=course(hz*(1.0021+random()*.0018),pluck+.04,.29*hardness,bass?1.56:2.35)
  const gap=(1.03+random()*.126)/hz
  let finger=0, head=0
  const direct=new Float32Array(Math.ceil(span*rate))
  note(at,span,pan,v,(t,u)=>{
    const y=a()+(t>=gap?.53*b():0)
    const pick=1-Math.exp(-440*t)
    const end=Math.min(1,(1-u)*7)
    finger=.65*finger+.35*noise()
    const block=sin(tau*body*t)+.43*sin(tau*body*2.318*t)
    return direct[head++]=pick*end*(y+.19*block*Math.exp(-32*t)+hardness*.44*finger*Math.exp(-112*t))
  })
  for(const [delay,gain,side] of [[.031,.16,.68],[.043,.13,-.46],[.087,.093,.2],[.136,.067,-.82],[.19,.047,.71]]){
    let reflection=0, previous=0
    note(at+delay,span,side,gain*v,()=>previous=.36*direct[reflection++]+.64*previous)
  }
}
function reply(at,midi,v,span) {
  let wind=0
  const w=tau*pitch(midi)
  note(at,span,.37,v,(t,u)=>{
    wind=.76*wind+.24*noise()
    const a=w*t+.065*sin(34*t)-.46*(1-Math.exp(-39*t))
    return (sin(a)+.148*sin(2*a)+.086*sin(3*a)+.175*wind)*Math.min(t*13,1,(1-u)*4)
  })
}
function foot(at,v,light) {
  let last=0
  const w=tau*(light?164:79)
  note(at,.32,light?-.41:.12,v,(t,u)=>{
    last=.81*last+.19*noise()
    const a=w*t+(1-Math.exp(-88*t))*2.7
    return (.78*sin(a)+.23*sin(1.47*a)+.28*sin(2.06*a))*Math.exp(-t*(light?27:16))+
      last*(light?1.7:1.04)*Math.exp(-t*54)
  })
}
function brush(at,v){
  let last=0, grain=0
  note(at,.095,-.45,v,(t,u)=>{
    last=.62*last+.38*noise()
    grain=.91*grain+.09*last
    return (last-grain)*Math.sin(Math.PI*u)**2
  })
}
function chime(at,midi,v){
  const w=tau*pitch(midi)
  note(at,2.4,.46,v,(t,u)=>{
    const p=t*w
    return (sin(p)+.32*sin(p*2.011)+.2*sin(p*3.982))*Math.exp(-3.2*t)*Math.min(t*96,1)
  })
}
function record(dance,speed) {
  const {home,mode,file,swing}=dance
  const phrases=speed>=3?[3]:speed===2?[0,3]:[0,1,2,3]
  const beat=40/(speed*phrases.length*16)
  const scale=i=>home+mode[(i-1+14)%7]+12*Math.floor((i-1)/7)
  body=dance.body
  limit=phrases.length*16*beat
  track(limit)
  for(const [section,index] of phrases.entries()){
    const [chords,...bars]=dance.bars[index].split(' ')
    if(bars.length!==4||chords.length!==4)throw Error(file)
    for(const [j,melody] of bars.entries()){
      if(melody.length!==8)throw Error(melody)
      const at=(section*4+j)*beat*4+.018, final=index===3&&j===3
      const root=Number(chords[j])
      const low=root>4?root-14:root-7
      const pulse=step=>at+beat*(step*.5+(step%2?swing:0))
      const weight=.88+random()*.1
      lute(at,scale(low),.318*weight,1.58,-.06)
      lute(at+.019,scale(low+4),.15,1.34,.14)
      lute(at+.038,scale(root+2>6?root-5:root+2),.12,.84,.27)
      foot(at+.006,index===0?.19:.25,false)
      if(!final){
        const off=file==='dyers'?3:4
        lute(pulse(off),scale(low+4),.24,1.17,-.1)
        lute(pulse(off)+.021,scale(low+7),.135,.91,.26)
        lute(pulse(6)+.012,scale(low+2),.135,.72,.28)
        if(index!==0||j>0)foot(pulse(2),.12,true)
        foot(pulse(4),.17,false)
        foot(pulse(6),.155,true)
        for(const k of (file==='dyers'?[1,3,4,7]:[1,5]))
          brush(pulse(k)-.032,(index===0?.028:.038)*weight)
      }
      if(file==='lanterns'&&(j===0||final))
        chime(at+.032,scale(root)+12,.12)
      for(let k=0;k<melody.length;k++){
        if('-.'.includes(melody[k]))continue
        const midi=scale(parseInt(melody[k],16))
        let hold=1
        while(melody[k+hold]==='-')hold++
        const start=pulse(k)+.016+random()*.012
        const volume=(k%2?.31:k%4?.36:.39)*weight
        const length=beat*.5*hold
        const answer=index===2||index===1&&j%2
        if(answer)reply(start,midi,.46*volume,length+.055)
        if((index===3&&k===0&&j<3)||file==='pilots'&&j===1&&k===0)
          lute(start-.018,midi-12,volume*.34,.78,-.26)
        lute(start,midi,(answer?.58:1)*volume,length+.216,-.17,.82+random()*.32)
      }
    }
  }
  exportTrack('dances/'+file+speed,.75,true)
}
mkdirSync('game/audio/dances',{recursive:true})
for(const [i,dance] of dances.entries()){
  for(const speed of [1,2,3,4,5,6]){
    reseed(3062+i)
    record(dance,speed)
  }
}
