// An original little score in 6/8, sea air and short material sounds.
import {spawnSync} from 'node:child_process'
import {mkdirSync} from 'node:fs'
import {reseed,random} from './pixels.mjs'
const rate=44100, tau=Math.PI*2
const sin=Math.sin
const pitch=n=>440*Math.pow(2,(n-69)/12)
const noise=()=>random()*2-1
let left, right, length

function track(duration) {
  length=Math.round(duration*rate)
  left=new Float32Array(length)
  right=new Float32Array(length)
}
function sound(start,duration,pan,gain,fn) {
  const offset=Math.round(start*rate)
  const l=Math.sqrt(0.5-pan/2)*gain, r=Math.sqrt(0.5+pan/2)*gain
  for(let i=0;i<Math.floor(duration*rate);i++){
    const t=i/rate, k=(offset+i+length)%length
    const sample=fn(t,t/duration)
    left[k]+=l*sample; right[k]+=r*sample
  }
}
function exportTrack(name,amp=0.76,loop=false) {
  const output=Buffer.alloc(length*4)
  let peak=0
  for(let i=0;i<length;i++) peak=Math.max(peak,Math.abs(left[i]),Math.abs(right[i]))
  const scale=32765*amp/peak
  for(let i=0;i<length;i++) {
    output.writeInt16LE(Math.round(left[i]*scale),4*i)
    output.writeInt16LE(Math.round(right[i]*scale),4*i+2)
  }
  mkdirSync('game/audio',{recursive:true})
  const file='game/audio/'+name+(loop?'.mp3':'.wav')
  const args=['-y','-loglevel','error','-f','s16le','-ar',String(rate),'-ac','2','-i','-']
  if (loop) args.push('-c:a','libmp3lame','-q:a','3')
  const result=spawnSync('ffmpeg',[...args,file],{input:output})
  if (result.status!==0) throw new Error(result.stderr.toString())
  console.log(file, (length/rate).toFixed(2)+'s')
}
function string(t,n,v,pan,bright=1) {
  const omega=tau*pitch(n)
  const phase=random()*tau
  const d=n<50?3:2
  sound(t,d,pan,v,(q,f)=>{
    const a=omega*q
    const pluck=(1-Math.exp(-q*330))*Math.exp(-q*4/d)*(1-f*f)
    const core=sin(a)+.21*sin(a*1.003+phase)+.12*sin(a*.997+phase)
    const top=.54*sin(a*2.001)+.25*sin(a*3.002+phase)+.093*sin(a*4.006)
    return pluck*(core+bright*top*Math.exp(-q*5)+noise()*.09*Math.exp(-q*105))
  })
}
function reed(start,n,v,duration) {
  const w=tau*pitch(n), phase=random()*tau
  let breath=0
  sound(start,duration+.15,.18,v,(t,f)=>{
    const envelope=Math.min(1,t/.09,(1-f)*duration/.17)
    const p=w*t+.084*sin(33*t+phase)+.002*noise()-.21*Math.exp(-t*45)
    breath=.8*breath+noise()*.2
    return envelope*(sin(p)+.1*sin(2*p)+.051*sin(3*p)+.1*breath)*(.93+.07*sin(14*t+phase))
  })
}
function echoes() {
  for (const [seconds,vol] of [[.107,.145],[.263,.08],[.411,.05],[.769,.043]]) {
    const delay=Math.floor(seconds*rate)
    for(let i=length-1;i>=0;i--){
      const j=(i+length-delay)%length
      left[i]+=right[j]*vol
      right[i]+=left[j]*vol
    }
  }
}

function music() {
  reseed(401)
  const beat=60/76/3
  const chords={
    D:[38,45,54,57,62,66], G:[43,50,55,59,62,67], A:[45,52,57,61,64,69],
    B:[35,42,54,59,62,66], E:[40,47,55,59,64,67], F:[42,49,54,57,61,66]
  }
  const phrases=[
    'D G D A B G E A','D G F B G A D D',
    'B F G D E B G A','D G D A B G A D',
    'G E D A B F G A','G D E B G A D D',
    'D B G A D G E A','B G F E G A D D'
  ]
  const melody=[
    [69,74,78,76,74,71,69,73], [74,71,69,66,67,69,74,0],
    [78,76,74,69,71,74,76,73], [78,79,78,76,74,71,73,74],
    [71,67,66,64,62,66,67,69], [79,78,76,74,71,73,74,0],
    [74,0,71,69,66,67,64,0], [66,67,69,71,67,64,62,0]
  ]
  track(64*6*beat)
  for(let line=0;line<phrases.length;line++){
    const bars=phrases[line].split(' ')
    for(let m=0;m<bars.length;m++){
      const ch=chords[bars[m]], t=(line*8+m)*6*beat
      for(let j=0;j<6;j++){
        const id=(line%2?[0,2,4,1,3,4]:[0,3,2,1,4,2])[j]
        if (j>0 && ((line===6 && j%2===0) || (line===7 && m>5) || random()<.12)) continue
        string(t+beat*j+random()*.021, ch[id], j===0?.37:(j===3?.24:.138),-.39,.69)
      }
      if(line%3!==0 && m%2===0){
        string(t,ch[4]+12,.087,.6,.35)
        string(t+beat*3,ch[3]+12,.059,.52,.45)
      }
      const note=melody[line][m]
      if(note && line!==0 && line!==6) {
        const short=m===1 || m===4
        reed(t+.018,note,.167,(short?3.5:5.25)*beat)
        if(short)reed(t+beat*4,ch[4]+12,.134,1.4*beat)
      }
    }
  }
  echoes()
  exportTrack('homewaters',.7,true)
}

function ambience(rain) {
  reseed(rain?33:77)
  const seconds=31
  track(seconds)
  for(let ch of [-1,1]){
    let low=0,mid=0
    sound(0,seconds,ch,1,(t,f)=>{
      low=.987*low+.013*noise()
      mid=.79*mid+.21*noise()
      const tide=.57+.28*sin(6*tau*f)+.10*sin(13*tau*f)+.05*sin(5*tau*f)
      return rain?mid*.42+noise()*.09:low*.84+tide*(.15*mid+.022*noise())
    })
  }
  if(rain){
    for(let i=0;i<1700;i++){
      const w=tau*(800+random()*2600)
      sound(random()*seconds,.09,noise(),.065+random()*.046,
        (t,f)=>Math.exp(-f*6)*sin(w*t*(1-f*.27))*Math.min(1,t*1200))
    }
  } else {
    for(let k=0;k<8;k++){
      const time=2+k*3.7+.3*noise(), pan=noise()*.76
      for(let j=0;j<(k%3)+2;j++){
        const pitch=1580+random()*480
        sound(time+j*.157,.106,pan,.067,
          (t,f)=>sin(f*Math.PI)**2*sin(tau*t*(pitch+460*f-320*f*f+55*sin(31*t))))
      }
    }
  }
  exportTrack(rain?'rain':'cove',.53,true)
}

function effects() {
  track(.19)
  sound(0,.15,0,1,(t,f)=>Math.exp(-f*8)*(sin(510*tau*t)+.47*sin(1165*tau*t)+.46*noise()))
  exportTrack('touch',.54)
  track(.6)
  for (let offset of [0,.16])sound(offset,.35,0,1,(t,f)=>Math.exp(-f*8)*(sin((offset?184:223)*tau*t)+noise()*.82))
  exportTrack('place',.63)
  track(2.9)
  for(let i=0;i<3;i++)string(i*.17,[74,81,86][i],.6,0,.2)
  exportTrack('bell',.56)
}
music()
ambience(false)
ambience(true)
effects()
