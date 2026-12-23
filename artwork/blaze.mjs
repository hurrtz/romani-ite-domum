import {Sheet, palette, random, reseed} from './pixels.mjs'
import {pack} from './atlas.mjs'

// A continuous draught passes through the fuel. Let broad eddies lift
// the whole flame and narrower ones pull tongues off its edges. The
// height of the noise field wraps exactly once around each loop.
const {floor, sin, abs, max, min, round, PI} = Math
const sheet = new Sheet(216,260,8,8,[108,232])
const colours = palette('a52b23 d93819 f55916 ff811c ffa924 ffce3c ffea65 fff5a2 fffbd5')
reseed(182)
const field = Array.from({length:32*32},()=>random()*2-1)
const sample = (x,y,wrap)=>field[(x&31)+(y&wrap)*32]
const smooth = x=>x*x*(3-2*x)
const mix = (a,b,t)=>a+(b-a)*t
function noise(x,y,wrap=31){
  const i=floor(x),j=floor(y),u=smooth(x-i),v=smooth(y-j)
  return mix(mix(sample(i,j,wrap),sample(i+1,j,wrap),u),mix(sample(i,j+1,wrap),sample(i+1,j+1,wrap),u),v)
}

for(let frame=0;frame<64;frame++){
  sheet.frame(frame)
  const time=frame/64,phase=time*2*PI
  for(let j=-27;j<116*2;j++){
    const y=j/2,rise=max(0,y)/100
    const lift=y*.043-16*time
    for(let i=-108;i<108;i++){
      const x=i/2
      // Warm roots stay put as the hotter gas rises. Cool air enters
      // from both sides, bending the edges back towards the centre.
      const bend=noise(x*.038+4,y*.028-8*time,7)
      const u=x-(3+rise*9)*bend-(3*rise+1)*sin(phase*5-y*.14)
      const roll=noise(u*.147+9,lift+5,15)
      const curl=noise((u+bend*3+roll*1.7)*.32,lift*2+2)
      const bed=y+3.4+3.3*noise(x*.16,3)+1.4*curl-.006*x*x
      if(bed<0)continue
      const side=abs(u)/30
      const plume=.91-rise-side*(.81+.35*rise)
      const fuel=.20*noise(u*.065+3,lift+11,15)+.37*roll+.16*curl
      const heat=min(plume+fuel*max(0,1.-rise**3),bed*.16+.17+roll*.17)
      if(heat<=0)continue
      const tone=min(8,floor(heat*9.7))
      sheet.dot(i,-j,colours[tone],round(min(1,.32+heat*3.1)*255))
    }
  }
}
pack(sheet,'blaze',2)
