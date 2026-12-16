// Four small instrumental pieces for the island. Each has six eight-bar
// phrases. Notes are written as scale steps. A dash sustains the previous
// note, a dot is a rest, and the rhythm can be different between pieces.
import {rate,tau,sin,pitch,noise,track,sound,exportTrack,string,reed,echoes} from './instruments.mjs'
import {random,reseed} from './pixels.mjs'

const major=[0,2,4,5,7,9,11]
function note(home,scale,step) {
  const offset=step-1
  const octave=Math.floor(offset/scale.length)
  return home+scale[offset-octave*scale.length]+octave*12
}

function bow(at,n,v,length,pan,brass=false){
  const w=tau*pitch(n)
  const seed=random()*tau
  let grain=0
  sound(at,length,pan,v,(t,f)=>{
    const a=sin(Math.PI*Math.min(1,t/.16,(length-t)/.32)*.5)
    const phase=t*w+.126*sin(t*31+seed)*Math.min(1,t*3)-.14*Math.exp(-t*14)
    grain=.82*grain+noise()*.18
    const tree=sin(phase)+sin(2*phase)*.31+sin(3*phase)*.19+sin(4*phase)*.081+sin(6*phase)*.032
    const horn=sin(phase)*.76+sin(2*phase)*.56+sin(3*phase)*.37+sin(5*phase)*.077
    const pair=sin(phase*1.003+seed)*.24+sin(phase*.998+seed)*.16
    return (a*.85+a*.15*sin(7*f+seed))*(pair+grain*.07+(brass?horn:tree))
  })
}
function bamboo(at,n,v,length,pan,ornament=0){
  const w=tau*pitch(n)
  const sweep=w*(2**(ornament/12)-1)
  let air=0
  sound(at,length+.125,pan,v,(t,f)=>{
    const env=Math.min(1,t/.075,(1-f)*(length+.125)/.18)
    const wobble=.105*sin(t*35)*Math.min(1,t*4)
    const p=t*w+wobble-sweep*.035*Math.exp(-t/.035)
    air=air*.72+.28*noise()
    return env*(sin(p)+.145*sin(2*p)+.046*sin(3*p)+.044*air)*(.92+.08*sin(4*f))
  })
}
function bar(at,n,v,pan,metal=false){
  const w=tau*pitch(n)
  const d=metal?2.54:1.04
  sound(at,d,pan,v,(t,f)=>{
    const fade=Math.min(1,t/.005)*Math.exp(-f*6.4)
    const top=metal?.17*sin(w*3.04*t)+.132*sin(w*5.13*t):.36*sin(w*3.977*t)+.084*sin(w*8.46*t)
    return fade*(sin(w*t)+.25*sin(w*2.013*t)+Math.exp(-f*5)*top+noise()*.03*Math.exp(-112*t))
  })
}
function pulse(at,warm,v,pan){
  const w=tau*(warm?76:152)
  sound(at,.41,pan,v,(t,f)=>Math.exp(-8*f)*(sin(t*w+.87*(1-Math.exp(-91*t)))+
    .34*sin(1.37*t*w)+Math.exp(-106*t)*.46*noise()))
}
function shaker(at,gain){
  let low=0
  sound(at,.082,.51,gain,(t,f)=>{
    const a=noise()
    low=low*.46+a*.54
    return (a-low)*sin(f*Math.PI)**1.39
  })
}
function line(trackDef,part){
  const [chords,lyrics]=part.split(' / ')
  const cells=lyrics.split(' ')
  if(cells.length!==8||chords.length!==8)throw Error(part)
  for(const s of cells) if(s.length!==trackDef.beats)throw Error(s+' meter in '+trackDef.name)
  return {chords,cells}
}
const music=[
  {
    name:'arcades',home:62,scale:major,beats:6,pulse:.327,order:'ABCBAD',
    parts:{
      A:'14562351 / 3--2-1 6---54 5--7-- 8----- .244-6 545-3- 2---7- 8-----',
      B:'64152451 / 6-8--- 9--8-6 5--3-1 2--5-- 4-6-4- 3-2-1- 2--7-- 8-----',
      C:'31564325 / 7--65- 3---1- 2-575- 6----- .46-8- 7--53- 4--26- 5-----',
      D:'61452151 / 6----5 3--2-1 4--6-- 5----- .24642 3---1- 2--7-- 8-----'
    }
  },
  {
    name:'indigo',home:60,scale:major,beats:8,pulse:.244,order:'ABACBD',
    parts:{
      A:'16145151 / ...3-5-3 6-8--6-- 5--3-2-3 1---.16- 5-2--5-- 3--2-1-- 2-----3- 1-------',
      B:'64151651 / 6--5-6-8 9--8--6- 5-----3- 2--3-5-- 3-5-8--9 8--6---5 2-5--2-- 3-------',
      C:'24516451 / 2--6-5-- 6-8-6--- 5--2-.5- 3--2-1-- 6---5-3- 1--6--1- 2--5-2-- 1---....',
      D:'14654151 / .35--3-- 6--8-6-- 8-----9- 5--2--5- 6--5-6-8 3--2-1-- 2--5--2- 1-------'
    }
  },
  {
    name:'longsnow',home:62,scale:[0,2,3,5,7,8,10],beats:8,pulse:.303,order:'ABCBAD',
    parts:{
      A:'17146371 / 1-----2- 4---2--- 3--2-1-- 4------- 6---8--- 7---5--3 4--2---- 1-------',
      B:'36471741 / 5---7--- 8-----6- 4--6-5-4 2------- 1--3--5- 4---2--- 4-----3- 1-------',
      C:'16173571 / .135---- 6---5--- 3---1--- 2-----4- 7--5-3-- 2----5-- 4-2----- 1-------',
      D:'17436171 / 1---3--2 4---2--- 4-----6- 5------- 6--8---- 5---3--- 2------- 1-------'
    }
  },
  {
    name:'silkriver',home:65,scale:major,beats:8,pulse:.269,order:'ABACBD',
    parts:{
      A:'16512451 / .3--5-32 1------- 2--5-6-- 5--3---- 2--3-5-6 8-----6- 5--2---- 3-------',
      B:'46153651 / 6------5 6-8-9--- 8---5--3 2------- 3-5--3-- 1-3--6-- 5--3-2-- 1-------',
      C:'26514651 / 2-3--5-- 6--5-3-- 5---2--- 1---.... .16-8--- 9--8-6-- 5-2---3- 1-------',
      D:'14615251 / 3---5-3- 6-8----- 9--8--6- 5------- 2----5-- 6---3--2 2--5--2- 1-------'
    }
  }
]

function play(def,k){
  reseed(7661+k*17)
  const {name,home,scale,beats,pulse:beat,parts}=def
  const lines=Array.from(def.order,part=>line(def,parts[part]))
  const barTime=beat*beats
  const tone=i=>note(home,scale,i)
  track(barTime*48+3.1)
  for(const [phrase,{chords,cells}] of lines.entries()) for(let barNum=0;barNum<8;barNum++){
    const step=Number(chords[barNum])
    const measure=phrase*8+barNum
    const t=.05+measure*barTime
    const base=step>=5?step-7:step
    const bass=tone(base)-19
    const rest=measure<4||measure>45
    const middle=phrase>0&&phrase<5
    const motion=phrase===2||phrase===4
    const [tonic,third,fifth,high]=[0,2,4,7].map(x=>tone(base+x)-12)
    if(k===0){
      string(t,bass-5,.38,-.3,.52)
      const notes=[tonic,third,fifth,high,fifth,third]
      for(let j=1;j<6;j++)if(!(j===4&&barNum%2)||motion)
        string(t+beat*j+.013*random(),notes[j],j===3?.21:.136,.34,.56)
      if(!rest){
        bow(t,tonic,.12,barTime+.13,-.45)
        if(phrase%2||measure>32)bow(t+.14,third,.072,barTime-.11,-.33)
      }
      if(motion){
        pulse(t,true,.18,.14)
        pulse(t+beat*3,false,.067,.32)
        bar(t+beat*3,high+12,.057,.52,true)
      }
    }else if(k===1){
      string(t,bass-5,.43,-.29,.34)
      const loop=phrase%2?[tonic,third,high,tonic,fifth,high,third,fifth]:[tonic,fifth,third,high,fifth,third,high,third]
      for(let j=1;j<8;j++){
        const when=t+(j+(j%2?.13:0))*beat
        if(middle&&j%3)shaker(when,j%2?.052:.084)
        if(rest&&j%2||(!motion&&j===5))continue
        string(when+.011*random(),loop[j],j===3?.22:.132,j%2?-.31:.25,.67)
      }
      if(!rest){
        pulse(t,true,.29,-.13)
        pulse(t+beat*3.1,false,.119,-.24)
        if(motion)pulse(t+beat*5.1,true,.12,-.16)
        pulse(t+beat*6,false,.146,-.18)
        if(barNum%2===0)bar(t+beat*5.1,fifth,.11,.44)
      }
    }else if(k===2){
      bow(t,bass-5,.21,barTime+.31,-.27)
      bow(t+.068,tonic,.132,barTime+.17,.52)
      const riff=[tonic,fifth,high,fifth,third,fifth,high,third]
      for(let j=0;j<8;j++)if(j%2===0||motion){
        if(measure>45&&j>2)continue
        string(t+j*beat+.02*random(),riff[j],j===0?.24:.12,-.47,.38)
      }
      if(middle){
        bow(t+beat*2,third,.078,beat*5,-.51)
        if(barNum%2===0)pulse(t,true,.27,.15)
        if(motion)pulse(t+beat*4,true,.16,-.19)
        if(barNum%2===1)bar(t+beat*2,high+12,.043,.59,true)
      }
    }else{
      string(t,bass-5,.39,.24,.31)
      const pattern=[tonic,fifth,high,third,fifth,high,third,high+7]
      for(let j=0;j<8;j++){
        if((!motion&&[3,5,7].includes(j))||rest&&j>4)continue
        const n=pattern[j]
        string(t+beat*j+random()*.027,n,j%2?.116:.174,j%2?.19:-.37,.78)
        if(j===4||j===7)string(t+beat*j+.03,n+12,.04,.57,.68)
      }
      if(middle)bow(t,third,.075,barTime+.14,.51)
      if(!rest&&barNum%4===0)bar(t,high+12,.114,.34,true)
    }
    const melody=cells[barNum]
    for(let i=0;i<beats;i++){
      if(!Number(melody[i]))continue
      let length=1
      while(melody[i+length]==='-')length++
      const n=tone(Number(melody[i]))
      const v=.19+random()*.028
      const start=t+i*beat+.018*random()
      const duration=beat*length-.05
      if(k===0){
        if(phrase===1||phrase===4)bow(start,n-12,v*.85,duration+.08,.18,true)
        else reed(start,n,v*.75,duration)
        if(motion&&i===0)string(start+.05,n+12,.072,-.55,.44)
      }else if(k===1){
        bar(start,n,v*1.17,.23)
        if(phrase===1||phrase===4)bamboo(start,n,v*.51,duration,-.21)
        if(length>=5&&motion)bar(start+beat*3,n+12,.077,-.33)
      }else if(k===2){
        if(phrase===0||phrase===3||phrase===5)bamboo(start,n,v*.65,duration,.13)
        else bow(start,n,v*.78,duration+.14,.11)
      }else{
        const grace=length>2&&i===0&&barNum!==7&&phrase>0?-2:0
        if(phrase===2||measure<4)string(start,n,v*.84,-.03,.86)
        else bamboo(start,n,v*.71,duration,-.14,grace)
        if(grace)string(start+.05,n+12,.065,.37,.45)
      }
    }
  }
  echoes()
  exportTrack(name,.73,true)
}
function night(){
  reseed(7362)
  const duration=47
  track(duration)
  for(const d of [-1,1]){
    let slow=0,mid=0
    sound(0,duration,d,.51,(t,f)=>{
      slow=.991*slow+.009*noise()
      mid=.89*mid+.11*noise()
      return (slow+.125*mid)*(.76+.24*sin(tau*f*13))
    })
    for(let group=0;group<17;group++){
      const at=group*2.7+.3*random()
      const f=2800+700*random()
      for(let i=0;i<3+group%4;i++){
        const w=tau*(f+random()*54)
        sound(at+i*.17,.114,d*.76,.023,(t,x)=>sin(t*w)*sin(Math.PI*x)*(.56+.44*sin(271*t)))
      }
    }
  }
  for(const t of [9,33]){
    for(const j of [0,1,2]){
      const w=tau*(j===0?422:356)
      sound(t+j*.51,j===0?.465:.291,t>12?.37:-.61,.062,(t,f)=>sin(t*w*(1-.015*f))*sin(Math.PI*f)**2)
    }
  }
  exportTrack('moonbay',.48,true)
}
for(const [i,def] of music.entries())if(process.argv.length===2||process.argv.includes(def.name))play(def,i)
if(process.argv.length===2||process.argv.includes('moonbay'))night()
