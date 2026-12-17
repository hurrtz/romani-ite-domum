import {Sheet,palette} from './pixels.mjs'
import {pack} from './atlas.mjs'

// A four-second draught rolls into the wind. Sample the whole density
// field before assigning tone and alpha, so overlapping curls share edges.
const sprites=new Sheet(144,144,8,32,[38,130])
const ash=[
  '8a8077 bfb4a5 d6c9b2 e0d5c1 e9e2d6 f6ead2 fff7e7',
  '787687 a6978a c3b7aa d4cbbc e7d9bb f6e5c4 fff3d8',
  '4c424c 615661 796e6e 877b79 a69486 c2ae9b d2b6a2',
  '677892 8ea1ac b5c6c6 c6d9cd e0ede4 eef0d3 fbfbe7'
].map(palette)
const cycle=Math.PI*2
const w=sprites.w,h=sprites.h
const power=new Float32Array(w*h)
const clamp=(x,a,b)=>Math.max(a,Math.min(x,b))

function puff(u,v,r,ry,weight){
  const x=sprites.pivot[0]+u,y=sprites.pivot[1]+v
  for(let j=Math.ceil(y-ry);j<=y+ry;j++){
    for(let i=Math.ceil(x-r);i<=x+r;i++){
      const d=(i-x)**2/(r*r)+(j-y)**2/(ry*ry)
      if(d>=1)continue
      if(j<1||j>=h-1||i<1||i>=w-1)throw new Error('Draught beyond cell')
      power[j*w+i]+=(1-d)**1.35*weight
    }
  }
}

function paint(row,f){
  const t=f/64
  const breeze=Math.sin(cycle*t)*.26+Math.sin(cycle*t*3)*.14
  const top=[72,82,91,67][row]
  const amplitude=[.78,.93,1.02,1.19][row]
  const steam=row===3
  const bank=ash[row]
  power.fill(0)
  puff(.2,2,2.4,4,.85);puff(.3,-1,2.3,4,.5)
  for(let n=0;n<40;n++){
    const a=2*((t+n/40)%1)
    if(a>=1)continue
    const gust=Math.sin(cycle*(3*t-n*.025))*.73+Math.sin(n*.86+a*6)*.41
    const direction=(1-Math.cos(a*1.56))*39+a*(6+breeze*12)
    const x=direction+gust*(2+a*7)
    const y=2-Math.pow(a,.9)*top+3*a*gust
    const r=(2.65+13*a+Math.sin(a*7+n*.51)*1.25*a)*amplitude
    const level=(1-a**1.25)*(.81+.19*Math.sin(n*.74))*(.8+.2*Math.cos(a*9))*Math.min(1,a*18)
    puff(x,y,r,r*.89+1,level)
    const angle=Math.sin(n*.3927)+a*4
    for(const d of [-1,1]){
      puff(x+d*r*.67*Math.sin(angle+d*.66),y+r*.6*Math.cos(angle+d),r*.6,r*.57,level*.77)
    }
  }
  for(let j=1;j<h-1;j++)for(let i=1;i<w-1;i++){
    const k=j*w+i
    const value=power[k]
    if(value<.043)continue
    const rim=(power[k+w+1]-power[k-w-1])
    const level=2.4+rim*3.1+Math.min(1.7,value*1.3)+.21*Math.sin((i+j)*.31)
    const color=bank[clamp(Math.round(level),0,6)]
    const alpha=clamp(Math.round((1-Math.exp(-value*1.15))*(steam?13:14)),1,14)*12
    sprites.dot(i-sprites.pivot[0],j-sprites.pivot[1],color,alpha)
  }
}

for(let n=0;n<4;n++)for(let f=0;f<64;f++){
  sprites.frame(n*64+f)
  paint(n,f)
}
pack(sprites,'plumes',2)
