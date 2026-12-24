import {Sheet,palette} from './pixels.mjs'
import {pack} from './atlas.mjs'
import {rgba} from './source.mjs'
import {readFileSync} from 'node:fs'
import {shores} from './identity.mjs'

// The fire in the furnace of a bathhouse. The pictures were painted with it
// burning. Here it is taken out of the picture and drawn as an animation of
// its own, which the game lays over the cold mouth only while it is heated.
const coals=palette('6b231d 98301f cc4021 e0441e f45c21 ff7121 ff8f22 ffa52b ffd247 ffe688 fff4c9')
export const FRAMES=8

export function within(x,y,p){
  let hit=false
  for(let i=0,j=p.length-2;i<p.length;j=i,i+=2)
    if((p[i+1]>y)!==(p[j+1]>y)&&x<p[i]+(y-p[i+1])*(p[j]-p[i])/(p[j+1]-p[i+1]))hit=!hit
  return hit
}
export const hot=(home,x,y,r,g,b)=>!!home.ember&&r>=112&&r>1.4*g&&home.ember.some(p=>within(x,y,p))
  ||!!home.ember&&r>=200&&r>1.25*b&&home.ember.some(p=>within(x,y,p))
export function soot(r,g,b){
  const l=(.5*r+.4*g+.1*b)/255
  return Math.round(34+34*l)<<16|Math.round(24+20*l)<<8|Math.round(32+16*l)
}

const measures=JSON.parse(readFileSync(new URL('./measures.json',import.meta.url),'utf8'))
// Where the keeper walks, on the ground before the sill, in the units of the
// game: from the furnace past the logs and the pool to the door. `rest` before the
// furnace, `pile` and `pool` count along that way; the other three are what the hands reach for.
export const baths='['+shores.map(shore=>{
  const {pivot,yard,door}=measures['guilds/bath-'+shore+'.png']
  const at=([x,y])=>'Vector2('+(x-pivot[0])/2+', '+(y-pivot[1])/2+')'
  return '\n\t{"way":['+[...yard.way,door].map(at).join(', ')+'], "rest":'+yard.rest+', "pile":'+yard.pile+', "pool":'+yard.pool+
    ', "fire":'+at(yard.fire)+', "logs":'+at(yard.logs)+', "basin":'+at(yard.basin)+'}'
}).join(',')+'\n]'

export function bathfire(){
  const s=new Sheet(272,284,FRAMES,shores.length,[152,228])
  shores.forEach((shore,row)=>{
    const file='guilds/bath-'+shore+'.png',home=measures[file],[w,h]=home.size
    const scene=rgba(file,w,h)
    for(let f=0;f<FRAMES;f++){
      const out=s.frame(row*FRAMES+f)
      for(let y=0;y<h;y++)for(let x=0;x<w;x++){
        const i=4*(y*w+x),[r,g,b]=[scene[i],scene[i+1],scene[i+2]]
        if(!scene[i+3]||!hot(home,x,y,r,g,b))continue
        const heat=(.5*r+.4*g+.1*b)/255
        // Tongues that climb one period in eight pictures, each column on
        // its own beat, so that the loop closes.
        const lick=Math.sin(2*Math.PI*(f/FRAMES+y/7+Math.sin(x*1.9)*.35))+.6*Math.sin(2*Math.PI*(2*f/FRAMES+y/4+x*.23))
        const at=Math.max(0,Math.min(coals.length-1,Math.round((heat+.09*lick)*11.5-1)))
        out.dot(x-home.pivot[0],y-home.pivot[1],coals[at],255)
      }
    }
  })
  pack(s,'bathfire',2)
}
if(process.argv[1]===new URL(import.meta.url).pathname)bathfire()
