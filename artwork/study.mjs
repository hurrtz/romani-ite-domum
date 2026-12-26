import {readFileSync} from 'node:fs'
import {sheet,mix,sin} from './yard.mjs'
import {rgba} from './source.mjs'
import {shores,wearer,walls} from './identity.mjs'
import {within} from './bathfire.mjs'
import {wrap,smooth,keys,person,rod} from './gestures.mjs'

// The scholar of an academy at the desk that is painted on the building
// (`desk` in measures.json): four lines on the sheet, one after the other, the pen
// into the ink before each, then a pause with the hand at the chin, two more
// lines and the page smoothed down. A second loop only thinks. In between the
// hand goes up from the desk (RISE); played backwards it goes to work again.
const measures=JSON.parse(readFileSync(new URL('./measures.json',import.meta.url),'utf8'))
const homes=shores.map(shore=>measures['guilds/academy-'+shore+'.png'])
const at=(home,[x,y])=>'Vector2('+(x-home.pivot[0])/2+', '+(y-home.pivot[1])/2+')'
export const desks='['+homes.map(home=>at(home,home.desk.foot)).join(', ')+']'

// People and their work stand at five eighths of the size they are drawn.
const SIZE=.625
const DIP=9,LINE=21,ROW=DIP+LINE,FIRST=4*ROW,CHIN=FIRST+38,SECOND=CHIN+2*ROW,WORK=SECOND+34,RISE=8,PONDER=59
export const FRAMES=1+WORK+RISE+PONDER
const reeds=[[0x4a3218,0x8a6428,0xb98d40,0xd9b765,0xf0dca0],[0x4a3218,0x8a6428,0xb98d40,0xd9b765,0xf0dca0],[0x5a4c40,0x9a8a74,0xc4b69c,0xe2d8c2,0xfaf4e4],[0x5a1e16,0x8e3020,0xb84a2c,0xd06a40,0xe89468],[0x3c3a42,0x6c6a72,0x96949a,0xbcbabe,0xe6e4e4]]
const spot=(desk,[x,y])=>[(x-desk.foot[0])/SIZE/2,(y-desk.foot[1])/SIZE/2]

export function scholar(s,n,f){
  // The desk belongs to the house, and the pen to whoever writes there.
  const who=wearer(n),home=walls(),{desk}=homes[home],side=desk.left?1:-1,sat=desk.sit
  const lines=(row,u)=>spot(desk,[0,1].map(i=>desk.start[i]+desk.line[i]*u+desk.row[i]*row))
  const well=desk.ink?spot(desk,desk.ink):null
  // The point of the pen and the hand that holds it, above and behind it.
  const grip=([x,y])=>[x+3.6*side,y-3.4]
  const over=lines(1,.5),high=sat==='ground'?-15.5:sat?-20.5:-23.5,chin=[-4.6*side,high]
  const rest=grip([over[0]+2*side,over[1]-1.5])
  let hand=rest,turn=0,lean=2.4,nod=1,calm=[over[0]+5.5*side,over[1]+.6]
  function writing(t,row){
    const r=wrap(row,desk.rows),b=wrap(t,ROW),from=lines(r,0)
    if(b<DIP){
      const before=t<ROW&&row%desk.rows===0?[over[0]+2*side,over[1]-1.5]:lines(wrap(row-1,desk.rows),1)
      // Nobody dips a stylus: it goes to the start of the next line.
      const mid=well?[well[0],well[1]-1.6]:[mix(before[0],from[0],.5),mix(before[1],from[1],.5)-2.4]
      const p=b<5?[mix(before[0],mid[0],smooth(b/4)),mix(before[1],mid[1],smooth(b/4))-1.6*sin(Math.PI*Math.min(1,b/4))]
        :[mix(mid[0],from[0],smooth((b-5)/4)),mix(mid[1],from[1],smooth((b-5)/4))-1.6*sin(Math.PI*Math.min(1,(b-5)/4))]
      hand=grip(p);nod=1.6;return
    }
    const u=(b-DIP)/(LINE-1),p=lines(r,u)
    hand=grip([p[0],p[1]-.45*Math.abs(sin((b-DIP)*1.9))]);nod=2;lean=2.9
  }
  if(f>0&&f<=WORK){
    const t=f-1
    if(t<FIRST)writing(t,Math.floor(t/ROW))
    else if(t<CHIN){
      const u=t-FIRST,k=keys(u,[0,0],[8,1],[29,1],[37,0]),last=grip(lines(wrap(3,desk.rows),1))
      const back=u<20?last:rest
      hand=[mix(back[0],chin[0],k),mix(back[1],chin[1],k)];lean=mix(2.6,.6,k);nod=mix(1.8,-.6,k);turn=k
    }else if(t<SECOND)writing(t-CHIN,Math.floor((t-CHIN)/ROW))
    else{
      // The free hand strokes the page flat, twice, from one end to the other.
      const u=t-SECOND,k=keys(u,[0,0],[6,1],[27,1],[33,0]),v=.5-.5*Math.cos(Math.max(0,Math.min(1,(u-6)/21))*4*Math.PI)
      const last=grip(lines(wrap(1,desk.rows),1)),p=lines(Math.min(2,desk.rows-1),mix(.42,.98,v))
      hand=[mix(u<15?last[0]:rest[0],rest[0]+1.5*side,k),mix(u<15?last[1]:rest[1],rest[1]-1.5,k)]
      calm=[mix(calm[0],p[0]+1.5*side,k),mix(calm[1],p[1]-.4,k)];lean=2.7;nod=1.8
    }
  }else if(f>WORK){
    // Thinking: the hand at the chin, a look up and a slow nod.
    const u=Math.max(0,f-WORK-RISE-1),k=smooth(Math.min(1,(f-WORK)/(RISE+1)))
    hand=[mix(rest[0],chin[0],k),mix(rest[1],chin[1],k)];turn=k
    if(k<1){lean=mix(2.4,.6,k);nod=mix(1,-.4,k)}else{lean=.6+.25*sin(2*Math.PI*u/PONDER);nod=-.4+.9*sin(2*Math.PI*u/PONDER)}
  }
  const near=hand,far=calm
  person(s,n,5,0,[0,0],{near,far,left:desk.left,lean,nod,grips:1,
    ...(sat==='ground'?{sit:true,dip:6,aloft:true,playing:true}:sat?{sit:true,dip:1.2,aloft:true}:{dip:1})},()=>{
    // Down to the sheet, or held forward while the scholar thinks.
    const way=[mix(-3.6,-4.6,turn)*side,mix(3.4,-1.2,turn)]
    rod(s,[near[0]-.32*way[0],near[1]-.32*way[1]],[near[0]+way[0],near[1]+way[1]],2,reeds[who])
  })
  cover(s,home)
}

// What stands before the scholar in the picture of the building hides them:
// a column, a post, the edge of the roof.
const scenes=homes.map((home,n)=>rgba('guilds/academy-'+shores[n]+'.png',...home.size))
function cover(s,n){
  const home=homes[n],{foot,front}=home.desk,[w,h]=home.size
  for(let v=0;v<s.h;v++)for(let u=0;u<s.w;u++){
    const x=Math.floor(foot[0]+.5+(u-2*s.pivot[0])*SIZE),y=Math.floor(foot[1]+.5+(v-2*s.pivot[1])*SIZE)
    if(x<0||y<0||x>=w||y>=h||!scenes[n][4*(y*w+x)+3])continue
    if(front.some(p=>within(x+.5,y+.5,p)))s.data[(s.y+v)*s.stride+1+(s.x+u)*4+3]=0
  }
}

if(process.argv[1]===new URL(import.meta.url).pathname){
  sheet('studying',FRAMES,scholar,null,false,0,true)
  const {appendFileSync}=await import('node:fs')
  appendFileSync('game/art/studying_atlas.gd','\n# The first pictures write, the others only think.\nconst WORK := '+WORK+'\nconst RISE := '+RISE+'\nconst PONDER := '+PONDER+'\n')
}
