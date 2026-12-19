import assert from 'node:assert/strict'
import {beats,face,impact,shaft,swing} from './forge-swing.mjs'
import {sub} from '../artwork/carriers/ink.mjs'

const length=(a,b)=>Math.hypot(...sub(a,b))
const same=(a,b,label)=>assert(Math.abs(a-b)<1e-6,label)

export function checkForge(sheet){
  for(let id=0;id<3;id++){
    const cycle=Array.from({length:beats},(_,f)=>swing(id,f))
    const stance=cycle[0].p,lower=[]
    const pixel=(x,y)=>sheet.data.readUInt32BE(1+(sheet.y+y+sheet.pivot[1])*sheet.stride+4*(sheet.x+x+sheet.pivot[0]))
    sheet.frame(id*beats)
    let hairline=-sheet.pivot[1]
    while(hairline<0&&!Array.from({length:32},(_,i)=>pixel(i-16,hairline)&255).some(Boolean))hairline++
    assert(hairline<-70,'Standing smith')
    let clear=0
    for(const [f,{p,grip,eye,contact,onTool}] of cycle.entries()){
      const label='smith '+id+' frame '+f
      for(const side of ['L','R']){
        for(const [a,b] of [['sh','el'],['el','hand']])
          same(length(p[side][a],p[side][b]),length(stance[side][a],stance[side][b]),label+' arm length')
        for(const joint of ['hip','knee','ankle'])assert.deepEqual(p[side][joint],stance[side][joint],label)
      }
      assert.deepEqual(p.headC,stance.headC,label+' moving head')
      assert.deepEqual(p.L.hand,stance.L.hand,label+' slipped tongs')
      same(length(grip,eye),shaft,label+' handle length')
      same(length(eye,contact),face,label+' striking end')
      same(length(grip,contact),Math.hypot(shaft,face),label+' square head')
      if(Math.max(contact[1],onTool(shaft,-7)[1])+4<hairline)clear++
      // Include both corners of the striking face, including on rebound.
      for(const dx of [-4,0,4]){
        const [x,y]=onTool(shaft+dx,face)
        if(f)assert(y<impact[1]-.5,label+' second impact')
        else{
          same(x,impact[0]+dx,label+' missed billet')
          same(y,impact[1],label+' tilted face')
        }
      }
      sheet.frame(id*beats+f)
      const feet=[]
      for(let y=-26;y<16;y++)for(let x=-25;x<69;x++)feet.push(pixel(x,y))
      if(!f)lower.push(...feet)
      else assert.deepEqual(feet,lower,label+' moving stance or anvil')
      assert.equal(pixel(...impact)>>>8,f?0xfff3aa:0x251c2b,label+' visible hammer contact')
    }
    assert(clear>=4,'Hammer must rise clear of the head')
    assert(cycle[2].contact[1]<impact[1]-2,'Missing recoil')
    const descent=cycle.slice(-5).concat(cycle[0]).map(s=>s.contact[1])
    const speeds=descent.slice(1).map((y,i)=>y-descent[i])
    assert(speeds.every((v,i)=>v>0&&(!i||speeds[i-1]<v)),'Blow must accelerate into the iron')
  }
  console.log('PASS three upright forge cycles, planted feet, fixed arm lengths, overhead clearance, one square impact and recoil')
}
