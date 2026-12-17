// The captain speaks over a local recording. Generate these clips
// separately so they are never shipped in the game or used during play.
import {mkdirSync,writeFileSync} from "node:fs"
import {execFileSync} from "node:child_process"
import {cast} from "./cast.mjs"
import {KokoroTTS} from "../.tools/voice/node_modules/kokoro-js/dist/kokoro.js"
const cues=[
  [0.36,"The barracks train guards, even here at the border."],
  [5.1,"Three people go in. Two trainers and one recruit."],
  [9.85,"The trainers head home. The new guard walks to the Hall."],
  [14.15,"We now have four guards in reserve. The border hasn't moved."],
  [18.5,"Choose Expand Borders, then build a watch post."],
  [23.18,"Green dots mark the land one guard can claim."],
  [27.6,"A finished post still needs a guard to claim land."],
  [32.04,"Watch the boundary stones when the guard steps inside."],
  [36.23,"Forty-four new plots. Let's request a second guard."],
  [41.35,"With both guards on duty, we gain another eight plots."]
]

function timecode(t) {
  return new Date(Math.round(t*1000)).toISOString().slice(11,23).replace(".",",")
}

function subtitles(cues) {
  return cues.map(([start,line],i)=>{
    const end=Math.min((cues[i+1]?.[0]??45.8)-.25,start+4.12)
    return [i+1,timecode(start)+" --> "+timecode(end),line.replace(/([.,]) /,"$1\n"),""].join("\n")
  }).join("\n")
}

const out=process.argv[2]
mkdirSync(out,{recursive:true})
const model=await KokoroTTS.from_pretrained("onnx-community/Kokoro-82M-v1.0-ONNX",{device:"cpu",dtype:"fp32"})
const [,voice,speed]=cast.captain
const rate=24000
const samples=Buffer.alloc(46*rate*2)
for (const [i,[at,line]] of cues.entries()){
  const chunk=await model.generate(line,{voice,speed})
  const file=out+"/talk"+i+".wav"
  await chunk.save(file)
  const length=chunk.audio.length/chunk.sampling_rate
  const gap=(cues[i+1]?.[0]??45.8)-at
  const stretch=Math.max(1,length/(gap-.29))
  console.log(at.toFixed(2),length.toFixed(2),stretch.toFixed(2),line)
  if(stretch>1.17)throw Error("Long line "+i)
  const fx=["highpass=f=78","lowpass=f=10300","atempo="+stretch.toFixed(4),"loudnorm=I=-17:TP=-2.2:LRA=8","aresample=24000"]
  const pcm=execFileSync("ffmpeg",["-nostdin","-v","error","-i",file,"-af",fx.join(","),"-ac","1","-ar",String(rate),"-f","s16le","-"])
  if(pcm.length/2/rate>gap-.16)throw Error("Overlap at "+at)
  pcm.copy(samples,Math.round(at*rate)*2)
}
writeFileSync(out+"/captain.pcm",samples)
writeFileSync(out+"/guide.srt",subtitles(cues))
