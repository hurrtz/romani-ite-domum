// Short mono production sounds. The game places each source in the scene.
// Add resonant partials for the body, shaped noise for the point of contact.
import {mkdirSync, writeFileSync} from 'node:fs'
import {reseed,random} from './pixels.mjs'
const rate=32000,tau=2*Math.PI
const noise=()=>2*random()-1
const sine=Math.sin
const folder='game/audio/work/'
mkdirSync(folder,{recursive:true})
let data, name
function begin(id,seconds){
  name=id
  reseed([...name].reduce((n,c)=>n*31+c.charCodeAt(0),437))
  data=new Float64Array(Math.round(rate*seconds))
}
function layer(start,length,gain,sample){
  const first=Math.round(start*rate)
  const n=Math.min(data.length-first,Math.round(length*rate))
  for(let i=0;i<n;i++) data[first+i]+=sample(i/rate,i/n)*gain
}
function finish(){
  let peak=0
  for(const a of data) peak=Math.max(peak,Math.abs(a))
  const wav=Buffer.alloc(44+data.length*2)
  wav.write('RIFF',0);wav.writeUInt32LE(wav.length-8,4);wav.write('WAVEfmt ',8)
  wav.writeUInt32LE(16,16);wav.writeUInt16LE(1,20);wav.writeUInt16LE(1,22)
  wav.writeUInt32LE(rate,24);wav.writeUInt32LE(rate*2,28);wav.writeUInt16LE(2,32);wav.writeUInt16LE(16,34)
  wav.write('data',36);wav.writeUInt32LE(data.length*2,40)
  let dc=0
  for(const [i,x] of data.entries()){
    dc=dc*.996+x*.004
    const env=Math.min(1,(data.length-1-i)/240)
    wav.writeInt16LE(Math.round(26400*env*Math.tanh((x-dc)*1.68/peak)),44+i*2)
  }
  writeFileSync(folder+name+'.wav',wav)
  console.log(name,data.length/rate)
}
function hit(time,pitch,rings,gain,length,grit=.25){
  for(const [i,ratio] of rings.entries()){
    const frequency=pitch*ratio*(1+.012*noise())
    const duration=length/(1+.43*i)
    layer(time,duration,gain/(1+.66*i),(t,f)=>sine(tau*frequency*t)*Math.exp(-f*6.2)*Math.min(1,t*900))
  }
  layer(time,.087,gain*grit,(t,f)=>noise()*Math.exp(-f*8.6))
}
function rustle(time,length,gain,depth=.34,grain=0){
  let slow=0,quick=0
  layer(time,length,gain,(t,f)=>{
    const white=noise()
    slow=slow*.974+white*.026
    quick=quick*(1-depth)+white*depth
    const texture=.69+.18*sine(42*t)+.13*sine(111*t)
    return (quick-slow)*sine(f*Math.PI)**.83*texture*(grain?.62+.38*sine(tau*grain*t):1)
  })
}
function plop(at,freq,gain){
  layer(at,.119,gain,(t,f)=>sine(tau*freq*t*(1+.44*f))*sine(Math.PI*f**.52)*Math.exp(-f*4.4))
}

begin('chop',.42)
rustle(0,.091,.37,.31)
hit(.071,205,[1,1.51,2.1,3.8,5.51],.82,.29,1.01)
hit(.086,660,[1,2.17,4.7],.29,.214,.6)
finish()

begin('fall',1.31)
for(let i=0;i<36;i++){
  const p=random()
  hit(.02+.7*p,170+random()*580,[1,2.3],.09+.18*random(),.125,.61)
}
rustle(.13,1.08,1.22,.19)
rustle(.33,.86,.54,.39)
hit(.72,67,[1,1.19,1.54,2.78,4.7],1.22,.57,.67)
for(let i=0;i<12;i++)hit(.74+.32*random(),120+random()*270,[1,1.46,2.44],.15,.22,.33)
finish()

begin('drag',1.12)
rustle(0,.68,1.2,.09,21);rustle(.55,.53,.8,.18,29)
for(let i=0;i<8;i++)hit(.12+random()*.81,98+random()*90,[1,1.7],.068,.17,.42)
finish()

begin('planks',.49)
for(const [offset,n] of [[0,294],[.075,351],[.145,382]])
  hit(offset,n,[1,1.72,2.69,3.82],.63,.32,.65)
finish()

begin('saw',.79)
for(let i=0;i<4;i++){
  let previous=0
  const p=i%2?184:236
  layer(i*.184,.209,.88,(t,f)=>{
    const value=noise()
    const high=value-previous
    previous=.63*previous+.37*value
    return (.45*high+.44*sine(tau*t*p*(1-.09*f))+.07*sine(tau*1264*t))*sine(f*Math.PI)**.68*(.66+.34*sine(tau*p*t*1.27))
  })
}
finish()

begin('scrape',.69)
rustle(0,.36,1.08,.38,84); rustle(.36,.3,.78,.28,60)
hit(.027,336,[1,1.86],.32,.19,.53);hit(.38,298,[1,2.32],.24,.15,.86)
finish()

// A wooden cavity responds to each impact, reflecting sound off a
// nearby wall. The two carpenters use a metal head and a wooden maul.
function knock(at,weight,level,hard){
  const n=weight,edge=hard?.71:.36
  hit(at,128*n,[1,1.66,2.38,4.27,6.32,8.7],level*.73,.165,edge)
  hit(at+.006,411*n,[1,2.9,4.51,6.1],level*.39,.10,edge*.72)
  hit(at+.002,937*n,[1,1.67,2.54,4.46],level*(hard?.29:.1),hard?.19:.071,.48)
  rustle(at,.038,level*1.23,edge*.57)
  rustle(at+.012,.076,level*1.26,.14)
  let prev=0
  for(let i=0;i<rate*.21;i++){
    const j=i+Math.round(at*rate)
    prev=prev*.75+data[j]*.25
    data[j+roundTime(.043)]+=prev*.22
    data[j+roundTime(.083)]+=prev*.087
  }
}
function roundTime(t){return Math.round(t*rate)}
begin('hammer',.36)
knock(.004,1.23,.74,true)
hit(.021,1652,[1,1.54,2.31],.074,.34,.24)
finish()

begin('mallet',.39)
knock(.026,.91,.94,false)
hit(.077,278,[1,1.74,2.49],.16,.11,.44)
finish()

begin('sill',.67)
knock(.014,.78,.85,false)
knock(.081,.85,.58,false)
hit(.126,112,[1,2.62,3.575,5.1],.22,.33,.55)
rustle(.018,.27,.68,.15)
for(let i=0;i<13;i++)hit(.109+.277*random(),201+random()*260,[1,1.38,2.52],random()*.138,.046,.53)
finish()

begin('strain',.81)
rustle(.027,.69,.78,.17,12)
for(let i=0;i<24;i++){
  const u=i/24
  const p=.041+.66*u+.007*noise()
  const tone=282+127*u+noise()*28+26*sine(14*u)
  const gain=(.15+.19*random())*sine(Math.PI*u)**.5
  hit(p,tone,[1,2.77,3.2,5.92],gain,.109,.42)
  hit(p+.006,tone*.63,[1,2.37,4.53],gain*.48,.146,.3)
  if(i>=5&&i<17)hit(p+.009,tone*1.87,[1,2.56],.09,.098,.15)
}
rustle(.15,.43,.18,.42,65)
finish()

begin('granite',.36)
hit(0,333,[1,1.12,2.35,5.17,7.77],.84,.184,1.32)
for(let j=0;j<7;j++) hit(.05+.16*random(),410+random()*580,[1,2.35],.12,.142,1.12)
finish()

begin('anvil',1.37)
hit(0,248,[1,1.13,1.9],.75,.28,1.3)
hit(.007,782,[1,1.002,1.63,2.75,3.34,4.8,7.52],.46,1.34,.66)
finish()

begin('brew',1.27)
rustle(.02,1.24,.47,.23)
for(let i=0;i<48;i++)plop(.05+random()*1.08,165+random()*340,.24+.63*random())
hit(.58,425,[1,1.85,2.65],.095,.24,.13)
finish()

begin('water',.87)
rustle(0,.53,1.09,.44);rustle(.06,.68,.67,.13)
for(let i=0;i<96;i++){
  const f=random()
  plop(f**1.5*.77,250+random()*1160,.15+.42*(1-f)*random())
}
finish()

begin('cloth',.67)
rustle(0,.39,1,.41,37);rustle(.31,.36,1,.22,26)
hit(.036,317,[1,2.1],.42,.16,.51)
hit(.348,249,[1,1.72],.53,.21,.51)
finish()

begin('mill',1.29)
rustle(0,1.27,1,.072,22)
for(let i=0;i<4;i++){
  const p=137+noise()*4
  hit(.1+i*.27,p,[1,1.51,2.76],.23,.29,.56)
  layer(.18+i*.27,.18,.18,(t,f)=>sine(tau*t*294*(1+.097*sine(18*t)))*sine(f*Math.PI))
}
finish()

begin('fire',1.04)
rustle(0,1,1,.18,11)
for(let n=0;n<21;n++)hit(.05+random()*.84,104+random()*250,[1,1.4],.17*random(),.113,.97)
finish()

begin('hooves',.92)
for(let i=0;i<4;i++){
  const at=[.018,.14,.461,.59][i]
  hit(at,i%2?264:195,[1,1.21,2.57],.67,.24,.48)
  hit(at+.017,85,[1,1.65],.42,.29,.46)
  rustle(at,.18,.31,.16)
}
finish()

begin('fleece',.94)
let voice=0
layer(0,.91,.72,(t,f)=>{
  voice+=tau*(207+39*sine(Math.PI*f)-36*f+13*sine(t*63)+2*noise())/rate
  return (sine(voice)+.69*sine(2*voice)+.49*sine(4*voice)+.24*sine(7*voice))*
    (.76+.24*sine(t*63))*sine(f*Math.PI)**.56
})
finish()

begin('cow',1.67)
voice=0
layer(0,1.64,.72,(t,f)=>{
  voice+=tau*(73+29*sine(Math.PI*f)+3*sine(t*22)+3*noise())/rate
  return (sine(voice)+.86*sine(2*voice)+.38*sine(3*voice)+.21*sine(4*voice)+.04*noise())*
    (.93+.07*sine(t*72))*sine(f*Math.PI)**.85
})
finish()

begin('coins',.89)
for(let i=0;i<5;i++) hit(.05+.2*random(),1220+random()*440,[1,1.94,3.41],.41,.63,.36)
finish()

begin('flag',.51)
rustle(0,.29,.51,.41,28)
hit(.11,273,[1,1.72,2.9],.54,.29,.49);hit(.173,138,[1,1.85,2.19],.83,.32,.52)
finish()

begin('sail',1.68)
rustle(0,1.22,.87,.084,7)
rustle(.31,1.32,.77,.24,19)
hit(.06,172,[1,1.67,2.8],.31,.45,.54)
hit(.67,258,[1,1.79,3.7],.2,.31,.54)
finish()

// The last fraction of the draw releases the string. Its pitch drops
// quickly while the arrow hisses past, then the straw catches it.
begin('bow',.47)
hit(.001,396,[1,1.52,2.4,4.7,8.2],.54,.052,.28)
for(const [part,gain] of [[1,.31],[2.015,.15],[3.16,.11],[4.12,.14],[7.83,.047]]){
  layer(.006,.33,gain,(t,f)=>{
    const stretch=.009*(1-Math.exp(-t*47))
    const fall=Math.exp(-f*(4+part*.58))
    return sine(tau*part*271*(t+stretch))*fall*Math.min(t*530,1)
  })
}
rustle(.009,.11,.44,.47)
let wind=0,lip=0
layer(.008,.404,.009,(t,f)=>{
  const slide=1660-1140*f
  const next=2*.972*Math.cos(tau*slide/rate)*wind-.972**2*lip+noise()
  lip=wind
  wind=next
  return next*Math.pow(sine(f*Math.PI),1.4)
})
finish()

begin('straw',.42)
hit(.002,108,[1,1.79,2.64,4.85],1,.254,.24)
hit(.006,360,[1,1.94,3.72],.13,.14,.38)
rustle(.004,.13,.85,.29,72)
rustle(.044,.27,.39,.29,23)
for(let i=0;i<8;i++)hit(.01+random()*.17,360+random()*580,[1,2.13],.036,.068,.47)
finish()

begin('shield',.89)
hit(.005,93,[1,1.6,2.26,3.2],.91,.54,.84)
hit(.019,477,[1,1.51,2.71,4.34],.38,.85,.58)
rustle(.07,.55,.47,.14)
finish()

begin('discovery',2.52)
for(const [i,n] of [74,81,83,86,90].entries()){
  const freq=440*2**((n-69)/12)
  hit(.17*i,freq,[1,2.002,4.001],.51,1.73,.024)
}
finish()

// Digging wet earth, then dropping the load into a mould.
begin('dig',.82)
rustle(.01,.26,.92,.19)
hit(.088,138,[1,1.66,2.7],.52,.23,.69)
for(let i=0;i<7;i++)plop(.12+.18*random(),102+108*random(),.09)
rustle(.43,.34,.7,.12)
hit(.46,84,[1,1.32,2.21],.48,.29,.45)
finish()

begin('wheel',1.17)
rustle(0,1.11,1.5,.1,3)
for(const start of [.063,.36,.67,.95]){
  hit(start,164,[1,1.37,2.6],.11,.16,.12)
  layer(start,.18,.065,(t,f)=>sine(tau*(440+108*sine(f*2))*t)*sine(f*Math.PI)**1.5)
}
finish()

begin('ceramic',.94)
hit(.013,644,[1,1.014,1.932,2.86,3.8],.39,.71,.14)
hit(.186,590,[1,1.03,1.72,2.5],.25,.78,.28)
finish()

begin('rake',.9)
rustle(.03,.44,.89,.53,38);rustle(.43,.32,.49,.21)
for(let i=0;i<38;i++)hit(.08+.52*random(),280+1720*random(),[1,2.05],.016+.07*random(),.08,.99)
hit(.604,351,[1,1.85,2.8],.31,.27,.68)
finish()

begin('pail',.78)
for(const at of [.015,.33]){
  rustle(at,.21,.6,.35)
  hit(at,645,[1,1.29,1.86],.08,.36,.1)
  for(let i=0;i<8;i++)plop(at+.12*random(),390+470*random(),.06)
}
finish()

begin('curds',1.04)
rustle(0,.39,.62,.13)
rustle(.5,.4,.51,.12)
for(const at of [.12,.64]){
  hit(at,153,[1,2,2.6,3.4],.17,.23,.12)
  for(let i=0;i<9;i++)plop(at+.19*random(),119+150*random(),.087)
}
finish()

begin('pick',.78)
rustle(.01,.3,.78,.29,29)
hit(.092,518,[1,1.71,2.86],.25,.18,.6)
hit(.432,121,[1,1.52,2.43],.64,.26,.35)
hit(.563,154,[1,1.6,2.87],.17,.18,.45)
finish()

begin('press',1.35)
rustle(.03,1.08,.66,.07,17)
for(const [at,n] of [[.06,174],[.42,133],[.79,190]]){
  hit(at,n,[1,1.7,2.31],.34,.27,.51)
  let a=0
  layer(at,.37,.11,(t,f)=>{
    a+=tau/rate*(n*1.72+42*sine(f*4)+13*sine(t*76)+3*noise())
    return (sine(a)+.46*sine(a*2)+.18*sine(a*3.1))*sine(Math.PI*f)**.75
  })
}
finish()

begin('sizzle',1.74)
rustle(.01,1.63,.8,.41)
for(let i=0;i<92;i++){
  const at=.05+1.4*random()
  layer(at,.03,.066+.14*random(),(t,f)=>noise()*Math.exp(-f*13))
}
hit(.61,485,[1,1.11,1.8,3.32],.32,.56,.27)
hit(.98,723,[1,1.3,1.8],.24,.39,.27)
finish()

// Shuffling boots and a braided rope taking the load in two pulses.
begin('pull',1.0)
for(const [at,n] of [[.013,132],[.386,156]]){
  hit(at,76,[1,1.31,2.14,3.8],.62,.24,.31)
  rustle(at,.35,.72,.24,27)
  for(let i=0;i<14;i++){
    const length=.13+.067*random()
    const base=n*(1.9+.38*random())
    const t0=at+.073+i*.013
    layer(t0,length,.057,(t,f)=>sine(tau*base*t*(1+.114*f))*sine(Math.PI*f))
  }
}
finish()

// Model each clap as three soft impacts reflecting in a cupped hand.
// Each spectator has a different rhythm and joins in a little later.
begin('applause',1.42)
function clap(at,level,tone){
  for(const tap of [0,.0036,.0072]){
    let low=0,mid=0,soft=0
    layer(at+tap,.122,level,(t,f)=>{
      low+=.33*(noise()-low)
      mid+=tone*(low-mid)
      soft+=.34*(low-mid-soft)
      return soft*Math.exp(-f*6.8)*Math.min(t*2700,1)
    })
  }
  hit(at,710*tone+.62*730,[1,1.23,1.7,2.04],level*.043,.061,.11)
}
for(let i=0;i<7;i++){
  const pace=.195+.126*random(), first=.018+i*.029+.016*random()
  const tone=.1+.18*random()
  for(let j=0;j<4;j++)clap(first+j*pace+.016*noise(),1.7/(1+i*.58),tone)
}
// A few distant claps and a rising whistle.
for(let i=0;i<58;i++)clap(.08+random()*1.08,.14,.13)
let wh=0
layer(.165,.63,.038,(t,f)=>{
  wh+=tau/rate*(1140+288*sine(f*4)+19*sine(t*53)+11*noise())
  return (sine(wh)+.11*sine(2*wh))*sine(Math.PI*f)**.71
})
// Later reflections soften each transient in the open courtyard.
for(const [ms,energy] of [[43,.16],[71,.11],[113,.092],[181,.06]]){
  const shift=Math.round(ms*rate/1000)
  let a=0
  for(let i=shift;i<data.length;i++){
    a+=.43*(data[i-shift]-a)
    data[i]+=a*energy
  }
}
finish()

function leafEcho(){
  let low=0,mid=0
  for(let i=0;i<data.length;i++){
    low+=.35*(data[i]-low)
    mid+=.56*(low-mid)
    data[i]=mid*.9+data[i]*.1
  }
  for(const [ms,energy] of [[43,.19],[106,.14],[168,.09]]){
    const shift=Math.round(ms*rate/1000)
    for(let i=shift;i<data.length;i++)data[i]+=data[i-shift]*energy
  }
}
// Soft footfalls in leaf litter. Light clicks break up the low rustle.
begin('leaves',.96)
for(const beat of [.02,.47]){
  rustle(beat,.34,.58,.13,33)
  hit(beat+.06,81,[1,1.6,2.1],.18,.16,.29)
  for(let i=0;i<38;i++){
    const a=beat+.045+.26*random()**1.5
    layer(a,.036,.027+.11*random(),(t,f)=>noise()*Math.exp(-f*13))
  }
}
leafEcho()
finish()

// A quick movement through a bush, with the wingbeats of three startled birds.
begin('flush',1.62)
rustle(.007,.61,.58,.16,15)
for(let i=0;i<40;i++){
  const a=.12+.34*random()
  layer(a,.04,.05+.08*random(),(t,f)=>noise()*Math.exp(-f*11))
}
for(let j=0;j<3;j++){
  const at=.20+.125*j
  for(let i=0;i<6;i++)rustle(at+.162*i,.128,.75*(1-i*.136),.08)
  let phase=0
  layer(at+.09,.31,.033,(t,f)=>{
    phase+=tau/rate*(1680-130*j+750*sine(f*3.1)+62*sine(t*91)+37*noise())
    return (sine(phase)+.16*sine(2*phase))*sine(Math.PI*f)*(.6+.4*sine(t*59))
  })
}
leafEcho()
finish()

// Air in a long hollow pipe, and the soft trilling resonance of a pane.
begin('breath',1.31)
for(const span of [[.02,1.12],[.86,.39]]){
  const [a,d]=span
  rustle(a,d,.38,.29)
  let air=0
  layer(a,d,.034,(t,f)=>{
    air+=tau/rate*(338-135*f+164*noise())
    return (sine(air)+.15*sine(2*air))*sine(f*Math.PI)**2
  })
}
leafEcho()
finish()

begin('crystal',1.33)
for(const [at,freq,vol] of [[.01,1134,.15],[.095,892,.179]]){
  for(const [i,r] of [1,1.008,2.38,4.14,6.91].entries()){
    const k=freq*r
    layer(at,1.18/(1+.38*i),vol/(1+.39*i),(t,f)=>sine(tau*k*t)*Math.exp(-5.4*f)*Math.min(1,t*1200))
  }
  rustle(at,.04,.16,.66)
}
hit(.11,182,[1,1.97],.241,.31,.68)
rustle(.13,.25,.24,.18)
finish()

begin('hoop',.76)
rustle(.01,.13,.33,.31)
hit(.071,127,[1,1.56,2.32,2.67],.68,.37,.56)
hit(.073,632,[1,1.06,2.42,3.98],.22,.65,.31)
hit(.108,320,[1,1.44],.12,.28,.52)
finish()

begin('sift',1.34)
for(const a of [.01,.31,.72]){
  rustle(a,.48,.21,.78)
  hit(a+.05,187+noise()*12,[1,1.45,3.8],.15,.22,.33)
  for(let i=0;i<100;i++){
    layer(a+.27*random(),.012,.014+.058*random(),(t,f)=>noise()*Math.exp(-f*13))
  }
}
leafEcho()
finish()

begin('stitch',.83)
hit(.048,281,[1,1.49,2.61],.15,.14,.53)
rustle(.027,.29,.43,.45,35)
rustle(.273,.31,.47,.23,18)
let fibre=0
layer(.301,.17,.082,(t,f)=>{
  fibre+=tau/rate*(413+625*f+128*sine(t*119)+105*noise())
  return sine(fibre)*sine(f*Math.PI)**.86*(.54+.34*sine(t*207))
})
hit(.45,261,[1,1.24,2.67],.137,.21,.76)
leafEcho()
finish()

begin('stamp',.52)
rustle(.005,.101,.39,.33,19)
hit(.077,92,[1,1.14,1.83,2.6,3.94,5.6],.68,.39,.68)
hit(.097,211,[1,1.34],.21,.19,.88)
rustle(.189,.18,.16,.55)
finish()

begin('quill',1.22)
for(const [start,length] of [[.013,.16],[.132,.107],[.204,.31],[.598,.19],[.71,.12],[.878,.24]]){
  const pitch=650+120*random()
  rustle(start,length,.27+.23*random(),.52)
  let grain=0
  layer(start,length,.029,(t,f)=>{
    grain+=tau/rate*(pitch+358*f+161*noise())
    return sine(grain)*sine(f*Math.PI)**1.62
  })
}
hit(.018,247,[1,1.43,2.2,3.1],.12,.13,.3)
hit(.61,233,[1,1.34,2.4],.077,.13,.5)
leafEcho()
finish()

// A distant bronze bell. Spread the pairs of partials just enough to
// hear them beat as they die away across the bay.
begin('belfry',3.65)
for(const [freq,energy,decay] of [
  [146.6,.24,1.08],[293.4,.51,1.19],[348.9,.26,1.67],[436.6,.22,1.68],
  [588.6,.41,1.71],[761,.12,3.54],[902,.13,2.4],[1167,.19,2.9],[1488,.11,3.46],[2072,.08,4.7]
]){
  const offset=random()*tau
  const spread=freq*(.0012+.0018*random())
  layer(0,3.65,energy,t=>(.65*sine(t*tau*freq+offset)+.35*sine(t*tau*(freq+spread)+offset))*
    Math.exp(-t*decay)*Math.min(1,t*245))
}
hit(0,232,[1,2.6,4.25],.2,.15,.23)
rustle(.003,.084,.085)
for(let i=data.length-1;i>0;i--){
  for(const [delay,gain] of [[.078,.24],[.107,.11],[.179,.18],[.246,.065],[.31,.1]]){
    const j=i-Math.round(delay*rate)
    if(j>=0)data[i]+=data[j]*gain
  }
}
finish()

// Hemp over a wooden pulley. The pawl skips slowly at first and catches
// a little faster as the load clears the ground. Keep the hub resonant.
begin('winch',.92)
rustle(.018,.73,.83,.155,13)
rustle(.16,.59,.22,.33,9)
for(const [i,t] of [.022,.158,.268,.365,.453,.54,.633,.758].entries()){
  const stress=sine(Math.PI*i/7)
  const amount=.42+.47*stress
  hit(t,230-21*stress,[1,1.93,2.77,3.8,5.02],amount*.64,.098,.53)
  hit(t+.025,438+random()*54,[1,1.64,4.2],.18,.083,.32)
  rustle(t-.019,.091,.26,.18)
}
for(const [start,len,freq,amount] of [[.06,.22,421,.155],[.225,.25,456,.134],[.49,.18,471,.091]]){
  let angle=0
  layer(start,len,amount,(t,u)=>{
    angle+=tau/rate*(freq+u*90+26*sine(t*210)+74*noise())
    return (sine(angle)+.48*sine(angle*2.03)+.23*sine(angle*3.01))*
      sine(u*Math.PI)**1.21*(.43+.28*sine(t*315)+.29*noise())
  })
}
hit(.78,135,[1,1.46,2.5,4.31],.46,.13,.25)
finish()
// Short, damped bubbles in moving liquid. The smallest ones collapse
// before they can ring out. Most of the energy stays in the surface noise.
function drop(at,freq,gain){
  const duration=(.033+random()*.048)*Math.min(1,950/freq)
  let rough=0
  layer(at,duration,gain,(t,f)=>{
    rough+=.44*(noise()-rough)
    const p=tau*t*freq*(1+.051*f+.0012*rough)
    const body=sine(p)+sine(1.65*p)*.24+sine(p*2.7)*.09
    return (body+rough*2.1)*sine(f*Math.PI)**.64*Math.exp(-f*6.6)
  })
}

function room(focus,echo=.13){
  // The roof, benchtop and nearby yard wall return a little of the
  // detail. Roll off the top of each return before the next reflection.
  let low=0,mid=0
  for(let i=0;i<data.length;i++){
    low+=focus*(data[i]-low)
    mid+=focus*(low-mid)
    data[i]=mid*.92+data[i]*.08
  }
  for(const [ms,energy] of [[17,1.3],[39,1],[57,.7],[114,.58]]){
    const shift=Math.round(ms*rate/1000)
    let tap=0
    for(let i=shift;i<data.length;i++){
      tap+=.28*(data[i-shift]-tap)
      data[i]+=tap*energy*echo
    }
  }
}

function bed(at,length,amplitude){
  for(let i=0;i<180;i++){
    const u=random(),shape=sine(Math.PI*u)**.45
    drop(at+u*length,170+2400*random()**1.5,amplitude*shape*(.36+random()**3))
  }
}

// Wet fibres break away from the screen, then the last drops hit the bath.
begin('deckle',1.18)
rustle(.018,.39,.57,.32)
rustle(.10,.52,.49,.18,12)
for(let i=0;i<36;i++){
  const p=random()**1.62
  const t=.14+p*.85
  drop(t,320+random()*890,(.15+.34*random())*(1-p*.31))
  rustle(t,.036,.12,.43)
}
bed(.08,.47,.21)
knock(.52,1.38,.13,false)
drop(.827,831,.37);drop(.964,1147,.25)
room(.37)
finish()

begin('pulp',.53)
rustle(0,.15,.44,.17,7)
hit(.08,138,[1,1.63,2.77],.78,.274,1.15)
hit(.107,240,[1,1.8,2.3],.38,.13,.56)
for(let i=0;i<12;i++){
  const u=random()
  drop(.11+u*.23,235+912*random(),.46*(1-u*.61))
}
rustle(.128,.35,.3,.28)
bed(.071,.23,.47);room(.33)
finish()

begin('muller',.84)
for(let i=0;i<2;i++){
  const at=i*.415
  rustle(at,.39,.71,.12,37)
  rustle(at+.067,.27,.25,.49,87)
  hit(at+.063,410,[1,2.58,4.27],.11,.124,.23)
  for(let j=0;j<21;j++)hit(at+.018+random()*.29,520+650*random(),[1,1.78],.012+random()*.024,.017,.19)
}
room(.34,.08)
finish()

begin('type',.67)
for(const [i,t] of [.012,.156,.23,.46,.53].entries()){
  hit(t,1180+310*random(),[1,1.617,2.31,4.73],i%2?.23:.36,.084,1.5)
  hit(t+.008,247+40*random(),[1,1.12,2.51],.52,.083,.92)
  rustle(t+.003,.053,.73,.61)
}
room(.44)
finish()

// Two very light surfaces sliding past one another, then a soft slap.
begin('page',.76)
rustle(.012,.29,.43,.66)
rustle(.082,.44,.88,.36,9)
rustle(.3,.31,.52,.58,19)
for(let i=0;i<9;i++){
  const u=i*.016+.366
  rustle(u,.088,.43,.42)
  hit(u,218+random()*181,[1,2.3],.092,.045,2.8)
}
rustle(.53,.19,.28,.21)
room(.51,.09)
finish()

begin('snip',.536)
rustle(0,.224,.44,.48,51)
hit(.023,1432,[1,1.72,3.04],.23,.12,.27)
rustle(.19,.168,.96,.63,81)
hit(.307,1280,[1,1.97,3.63,6.51],.45,.168,1.14)
hit(.319,411,[1,1.7,2.11],.48,.13,.41)
hit(.333,2470,[1,1.27,2.12],.29,.168,.56)
room(.67)
finish()

begin('dye',1.33)
rustle(.03,.61,.41,.09,21)
rustle(.34,.69,.32,.14,18)
for(let i=0;i<52;i++){
  const u=random()**1.5
  const f=137+u*533+random()*210
  drop(.07+u*.86,f,.09+random()*.28)
}
drop(.82,359,.33);drop(.983,604,.22);drop(1.11,433,.16)
bed(.015,.39,.39);bed(.42,.54,.23)
room(.31,.1)
finish()

begin('pour',1.48)
hit(.038,513,[1,1.8,3.71],.29,.21,.56)
rustle(.061,1.27,1.24,.088,26);rustle(.21,1.12,.54,.51)
for(let i=0;i<117;i++){
  const u=.117+random()*1.14
  rustle(u,.036,.43,.52)
  hit(u,350+1900*random()**3,[1,1.59,1.85],random()*.067,.08,.51)
}
for(const v of [.131,.224,.32,.61,.69,.77,1.061,1.217]){
  drop(v,182+random()*270,.23)
}
hit(.29,163,[1,1.35,2.27],.17,.23,.96)
room(.41,.19)
finish()

begin('needle',.66)
for(const [i,t] of [.02,.09,.181,.292,.452].entries()){
  hit(t,866+i*95,[1,1.58,2.55,3.7],.32/(1+i*.7),.12,.43)
  hit(t+.004,328,[1,.87,2.51],.17/(1+i*.9),.088,.73)
}
room(.43,.11)
finish()

begin('whisk',1.16)
for(let i=0;i<5;i++){
  const t=.01+i*.19
  rustle(t,.17,.56,.14,38)
  rustle(t+.004,.10,.41,.37,72)
  hit(t+.041,702,[1,2.142,3.807,5.98],.19+random()*.082,.229,.44)
  hit(t+.063,382+random()*51,[1,1.63,1.97],.09,.12,.88)
  bed(t+.04,.121,.155)
}
room(.32)
finish()

// The skin gives way, then a short ring from a knife on a cutting board.
begin('slice',.284)
rustle(0,.039,.41,.53,74)
for(let i=0;i<11;i++){
  const t=.003+random()*.042
  rustle(t,.01+random()*.023,.51,.67)
  hit(t,780+random()*1790,[1,1.43],.04,.018,.4)
}
hit(.044,478,[1,1.36,2.25,3.8],.59,.094,.72)
hit(.046,246,[1,2.3],.38,.14,.15)
hit(.047,2276,[1,1.63,2.89],.067,.168,.27)
rustle(.121,.068,.15,.41,18)
room(.28,.11)
finish()

begin('toast',1.22)
for(const [i,t] of [.028,.12,.29].entries()){
  const f=876+210*i
  hit(t,f,[1,2.68,4.81,6.2],.54-i*.09,.86,.12)
  hit(t+.003,f*1.03,[1,1.695,3.809],.2,.89,.16)
  hit(t+.009,384,[1,1.47,2.34],.24,.22,.85)
}
room(.37,.21)
finish()

// Overlapping passes beside the skep. Change the wingbeat smoothly on
// each approach. Short chirps and a breath of air keep the wings soft.
begin('bees',1.64)
for(let i=0;i<8;i++){
  const start=random()*.48,duration=.72+random()*.42
  const p=199+random()*54,lift=7+random()*11,offset=random()*tau
  const run=2.3+random()*2.5
  let phase=random()*tau,drift=0
  layer(start,duration,i<2?.25:.09,(t,a)=>{
    drift=.981*drift+.019*noise()
    const freq=p+lift*sine(offset+t*run)+sine(44*t+i)*2+drift*29-a*14
    phase+=tau*freq/rate
    const flap=.53*sine(phase)+.28*sine(2*phase+.3)+.19*sine(3*phase+.8)+.052*sine(5*phase)
    const close=sine(Math.PI*a)**(2+i%4)*(.78+.18*sine((22+i*1.7)*t)+.18*drift)
    return close*(flap+.19*drift)
  })
  rustle(start,duration,.11,.08)
}
finish()

// Viscous glugs, the rim of a ceramic pot, then one last heavy drop.
begin('honey',1.25)
hit(.012,933,[1,1.56,2.96,3.98],.137,.33,.32)
hit(.014,432,[1,2.3,3.1],.12,.24,.64)
for(let i=0;i<31;i++){
  const t=.088+.019*i+random()*.026
  const p=116+random()*196+i*1.6
  layer(t,.061,.17+random()*.15,(x,f)=>sine(tau*p*x*(1+.11*f))*sine(Math.PI*f**.49)*Math.exp(-f*3.1))
  plop(t+.026,630+random()*986,.037)
  rustle(t,.036+random()*.071,.24,.27)
}
plop(.811,286,.16)
plop(1.047,346,.09)
rustle(.03,.94,.46,.177)
room(.24,.13)
finish()
