// An original little score in 6/8, sea air and short material sounds.
import {spawnSync} from 'node:child_process'
import {mkdirSync} from 'node:fs'
import {random} from './pixels.mjs'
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

export {rate,tau,sin,pitch,noise,track,sound,exportTrack,string,reed,echoes}
