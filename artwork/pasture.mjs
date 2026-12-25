import {clip,contact,dye,footing,gait,stamp} from './herd.mjs'
import {Sheet, palette, pick, rnd, reseed, random} from './pixels.mjs'

// A cycle begins with furrows, followed by germination, ears and a moving
// harvest front. Hold the location of every stem across all 64 frames.
const soil=palette('522e31 713f2c 925337 a56735 bb7638 cd8c47 e3a557')
const greens=palette('39442b 4a5b25 567229 609127 82a32f b1c236 dae153')
const wheat=palette('76452b 9e5c25 b96e20 d58322 e39d2a f2ba36 f8d65d fff396')
const water=palette('24424a 2f5860 3d6f74 568b88 86b3a8 c4dccb')
const mud=palette('3d2f22 57432d 735a3a 917548')
const ink=0x332332
const clamp=x=>Math.max(0,Math.min(1,x))
const round=Math.round
const lerp=(a,b,t)=>round(a+(b-a)*t)
const mix=(a,b,t)=>[16,8,0].reduce((c,k)=>c+lerp((a>>k)&255,(b>>k)&255,t)*(1<<k),0)
const field=new Sheet(128,96,8,8,[64,63])

// A paddy: a low bank of mud all around, still water inside with the sky in
// it, and the same stalks, each with its dark foot in the water.
const inside=(x,y,k)=>Math.abs(x)/2+Math.abs(y-.5)<=k
function paddy(s,frame){
  for(let y=-26;y<=28;y++)for(let x=-52;x<=52;x++){
    if(!inside(x,y,25.5)){
      if(inside(x-3,y-3,25.5)&&y>0)s.dot(x,y,0x293926,107)
      continue
    }
    if(!inside(x,y,22.5)){
      const lit=y<0||inside(x,y,24)
      s.dot(x,y,mud[(lit?2:0)+((x*7+y*13)%5===0?1:0)])
      continue
    }
    // The far bank stands dark in the water, further out lies the sky.
    const far=!inside(x,y+4,22.5)
    s.dot(x,y,water[far?0:y+(x&1?3:-3)+(y&1?1:-1)>6?2:1])
  }
  for(let n=0;n<13;n++){
    const y=-15+((n*17)%33),w=22-Math.abs(y)
    if(w<5)continue
    const x=round(-w+((n*29)%(2*w)))+round(Math.sin(frame*.1+n)*1.5)
    const l=3+n%5
    for(let i=0;i<l;i++)if(inside(x+i,y,21))s.dot(x+i,y,water[n%3?3:4])
    if(n%3===0&&inside(x+l+1,y,21))s.dot(x+l+1,y,water[5])
  }
}

function furrows(s,frame,wet=false){
  reseed(664)
  if(wet)paddy(s,frame)
  const phase=frame/63
  const stalks=[]
  for(let n=0;n<12;n++){
    const u=-46+n*4,v=-1+n*2
    for(let i=0;i<48;i++){
      const x=u+i,y=v-i*.5
      const earth=[rnd(1,2),rnd(3,5),rnd(4,6),random()<.29]
      if(!wet){
        s.line(x+3,y+3,x+5,y+4,0x293926,107)
        s.line(x,y,x+4,y+2,soil[earth[0]])
        s.line(x,y,x+2,y,soil[earth[1]])
        s.dot(x,y-1,soil[earth[2]])
        if(earth[3])s.line(x,y,x+1,y+1,soil[2])
      }
      if(i%2!==n%2)continue
      stalks.push({x,y,h:rnd(10,17),offset:random(),lush:rnd(0,2),angle:rnd(-1,1)})
    }
  }
  for(const {x,y,h,offset,lush,angle} of stalks){
    if(wet&&!inside(x,y,21))continue
    const l=clamp((x+44)/88)
    const sown=.135+l*.16
    const age=clamp((phase-sown-.024*offset)/(.48-sown))
    const ripe=clamp((phase-.391-offset*.036+l*.032)*8.5)
    const cut=phase>.565+.222*l
    const z=cut?3:round(age*h)
    if(!z)continue
    const bend=round(Math.sin(frame*.54+y*.23+x*.08)*1.25*age)+angle
    const X=x+bend,Y=y-z
    const stem=mix(greens[1],wheat[1],ripe)
    const leaf=mix(greens[3+lush],wheat[3+lush],ripe)
    const edge=mix(greens[6],wheat[7],ripe)
    if(wet)s.line(x,y+1,x+1,y+1,water[0])
    s.line(x,y,X,Y,stem)
    s.line(x+1,y-1,X+1,Y+1,leaf)
    if(z<4)continue
    s.line(x,y-3,X-2,Y+4,leaf)
    s.line(x+1,y-5,X+3,Y+6,stem)
    if(age>=.69){
      s.line(X-1,Y+3,X,Y-1,stem)
      s.line(X,Y+3,X+1,Y-1,leaf)
      s.dot(X,Y,edge)
      s.dot(X+1,Y+2,edge)
      s.line(X+1,Y-2,X+1+bend,Y-4,leaf)
    }
  }
  for(let n=0;n<25;n++){
    const x=rnd(-46,46)
    const y=round((48-Math.abs(x))*.5)+rnd(-2,1)
    if(n%2===0)s.dot(x,y+1,greens[1])
    s.line(x,y,x+rnd(-2,2),y-rnd(1,4),pick(greens.slice(1,5)))
  }
  for(let i=0;i<3;i++){
    if(phase<.616+i*.067||phase>.835)continue
    const x=-25+23*i, y=7+(i===1?8:0)
    s.ellipse(x,y+1,9,3,ink,117)
    for(let j=0;j<20;j++){
      const top=x+rnd(-6,6),h=rnd(7,12)
      const n=pick(wheat.slice(3,7))
      s.line(x+rnd(-5,5),y,x,y-5,n)
      s.line(x,y-5,top,y-h,n)
      s.dot(top,y-h,wheat[7])
    }
    s.line(x-3,y-4,x+3,y-5,ink);s.line(x-2,y-5,x+2,y-6,soil[4])
  }
}
for(let i=0;i<64;i++)furrows(field.frame(i),i)
field.save('furrows')
const pool=new Sheet(128,96,8,8,[64,63])
for(let i=0;i<64;i++)furrows(pool.frame(i),i,true)
pool.save('paddies')

// The animals of the farms and of the air, eight frames to a row, with
// their feet on the pivot:
//  0 sheep walking, 1 the same shorn, 2 sheep grazing, 3 the same shorn
//  4 white hen pecking, 5 brown hen pecking
//  6 gull flying right, 7-9 butterflies
// 10 white hen walking, 11 brown hen walking
// 12 gull flying to the lower right, 13 down, 14 to the upper right, 15 up
// 16 brown sheep grazing
// 17 sheep lowering its head, 18 the same shorn, 19 the brown one
const animals=new Sheet(128,128,8,20,[64,92])
const wool=dye(palette('2f2320 4a342b 634738 7d5c47 98735a'),[60,235],([r,g,b])=>r>105&&g>85&&r-b<105)
// Comb and wattle stay red, the legs yellow.
const white=dye(palette('4f4440 7f7269 aea193 d8cdba f3ecd9 fffdf2'),[30,165],
  ([r,g,b])=>!(r>150&&g<75)&&!(g>r*.72&&r>150)&&r-b>18)
function row(n,steps,feet,shade,change=null){
  steps.forEach(({picture,x=0,y=0},f)=>{
    animals.frame(n*8+f)
    if(shade)contact(animals,...shade)
    stamp(animals,picture,feet,x,y,change)
  })
}
const still=(pictures,frames)=>frames.map(f=>({picture:pictures[f]}))
const nibble=[6,7,8,9,10,11,12,13],lower=[0,1,1,2,3,3,4,5]
for(const [name,round,first] of [['sheep',[4,15],0],['shorn',[2,15],1]]){
  const walk=clip(name+'-walk'),graze=clip(name+'-graze')
  row(first,gait(walk,round,8),footing(walk[0],2),[0,0,21,4])
  row(2+first,still(graze,nibble),footing(graze[0],2),[1,0,22,4])
  row(17+first,still(graze,lower),footing(graze[0],2),[0,0,21,4])
}
const graze=clip('sheep-graze')
row(16,still(graze,nibble.map(f=>f+2)),footing(graze[0],2),[1,0,22,4],wool)
row(19,still(graze,lower),footing(graze[0],2),[0,0,21,4],wool)
const step=clip('hen-walk'),peck=clip('hen-peck')
for(const [n,change] of [[0,white],[1,null]]){
  row(4+n,still(peck,[0,1,2,3,4,6,8,11]),footing(peck[0],1,2),[1,0,9,2],change)
  row(10+n,gait(step,[1,12],8),footing(step[0],1,2),[1,0,9,2],change)
}
for(const [n,view] of [[6,'east'],[12,'south-east'],[13,'south'],[14,'north-east'],[15,'north']])
  row(n,still(clip('gull-'+view),[0,1,2,3,4,5,6,7]),[40,42])

// Butterflies are a few pixels on the map. Their wings are drawn pixel by
// pixel: seen from above and behind, rising to a slit and opening again.
const wings=[
  palette('3a2416 b87a1c f2c53a ffe98a'),
  palette('2c1a17 a8431d ea7d2c ffc067'),
  palette('1e2440 3b69a8 72b4ea d2f0ff')
]
for(let kind=0;kind<3;kind++)for(let f=0;f<8;f++){
  const s=animals.frame((7+kind)*8+f)
  const [edge,deep,body,bright]=wings[kind]
  const open=[1,.82,.5,.2,.08,.3,.62,.9][f]
  for(const side of [-1,1]){
    const u=x=>side*(1+x*open),lift=(1-open)*4
    s.poly([[u(0),-1],[u(3),3],[u(7),4],[u(7),0],[u(1),-3]],deep,edge)
    s.poly([[u(0),-3],[u(5),-9-lift],[u(10),-9-lift],[u(10),-5-lift*.6],[u(6),-1]],body,edge)
    if(open>.4){
      s.line(u(3),-4,u(7),-7-lift,bright);s.line(u(3),1,u(5),2,body)
      s.dot(u(9),-7-lift,bright);s.dot(u(6),2,bright)
    }
  }
  s.line(0,-6,0,3,0x241c1c);s.dot(0,-4,0x57483c)
  s.dot(-1,-8,0x241c1c);s.dot(1,-8,0x241c1c)
}
animals.save('animals')
