import {Sheet,tint} from './pixels.mjs'
import {pack} from './atlas.mjs'
import {local} from './street.mjs'
import {cultures} from './identity.mjs'

// Cut the front lip from the actual masonry, after the winter pass. The
// palisade, stone or adobe at the guard's feet should exactly match the
// wall below in either season. A reversed door leaves these walls intact.
export class Ramparts{
  constructor(){
    this.canvas=new Sheet(56,44,5,2*cultures,[28,28])
    this.walls={}
    this.count=0
  }
  collect(s,n,stride,castles){
    for(const [kind,id] of [['fort',36],['citadel',37]]){
      const home=castles[kind][n]
      const row=[]
      for(const [x,y,lip] of home.watch){
        const at=local(home,[x,y])
        if(!at.every(Number.isInteger))throw Error('Sentry and stone out of register')
        row.push('Vector3('+at.join(', ')+', '+this.count+')')
        for(let winter=0;winter<2;winter++){
          s.frame(id+stride*winter)
          const out=this.canvas.frame(2*this.count+winter)
          for(let u=-22;u<=22;u++){
            const d=Math.abs(u)
            const gap=d>=8&&d<13?7:0
            const top=Math.round(-lip+gap-Math.max(0,d-3)*.46)
            for(let v=top;v<=7;v++){
              const i=(s.y+s.pivot[1]+at[1]*2+v)*s.stride+(s.x+s.pivot[0]+at[0]*2+u)*4+1
              out.dot(u,v,s.data.readUIntBE(i,3),s.data[i+3])
            }
          }
        }
        this.count++
      }
      ;(this.walls[kind]??=[]).push('['+row.join(', ')+']')
    }
  }
  save(){
    const atlas=this.canvas
    if(2*this.count!==atlas.rows*atlas.cols)throw Error('Missing sentry position')
    pack(atlas,'ramparts',2)
    const groups=Object.entries(this.walls).map(([kind,rows])=>'\t"'+kind+'":[\n\t\t'+rows.join(',\n\t\t')+'\n\t],')
    return 'const WALLS := {\n'+groups.join('\n')+'\n}\n'
  }
}

// After rotating the building away, a fortified wall fills the gate
// and a battered footing projects over the old steps. The slits light
// up with the windows of the keep.
export function arrowslits(s,door,w,h,n,window,slope){
  const at=(u,z,d=0)=>door(u+d,z-d*(.5+slope))
  const bar=(u,z,v,y,c,d=0)=>s.stroke(...at(u,z,d),...at(v,y,d),c)
  const ink=0x332332
  const [stone,joint,cap,trim]=[
    [0xba9275,0x855b49,0xdaa979,0x723e31],
    [0xb45639,0x883626,0xeb8650,0xffd789],
    [0x763729,0x3f2027,0xa45633,0x53242b],
    [0xb9b57d,0x7b6d59,0xdfd895,0x85202e]
  ][n]
  const end=Math.ceil(w*2)/2+1
  const head=Math.ceil(h)+.5
  const block=(u,z,v,y,c,depth=0)=>{
    for(let i=u;i<=v;i+=.5)bar(i,z,i,y,c,depth)
  }
  block(-end,0,end,head,stone)
  if(n===0||n===2){
    for(let z=1;z<head;z+=3.5){
      bar(-end,z,end,z,joint)
      bar(-end+.5,z-.5,end-.5,z-.5,cap)
      if(n===0){
        for(let x=-end+(z%7)+1;x<end;x+=8)
          bar(x,z,x,Math.min(head,z+3.5),joint)
      }else{
        const knot=z%7-4
        bar(knot,z+1,knot-1.5,z+1,tint(stone,-15))
      }
    }
  }
  for(const sign of [-1,1]){
    const edge=sign*end
    bar(edge,0,edge,head,n===1?joint:ink)
    bar(edge-sign*.5,0,edge-sign*.5,head,n===3?trim:cap)
    if(n===3||n===2)bar(edge-sign,0,edge-sign,head,trim)
    if(n===1){
      for(const z of [6,head-3]){
        const x=sign*(end-2)
        block(x-1,z-1,x+.5,z+.5,ink)
        block(x,z-.5,x+1,z+.5,0x723222)
        bar(x,z+.5,x+1,z+.5,cap)
      }
    }
  }
  bar(-end,head,end,head,ink)
  bar(-end,head-.5,end,head-.5,trim)
  bar(-end,head-1,end,head-1,n===1?trim:joint)
  const height=Math.round(.61*h)
  for(const x of (w>=6.5?[-3.5,3.5]:[0])){
    block(x-1.5,height-3.5,x+1.5,height+3.5,joint)
    block(x-1,height-3.5,x+1,height+3.5,ink)
    bar(x-1.5,height-4,x+2,height-4,cap)
    bar(x+1.5,height-3.5,x+1.5,height+3.5,cap)
    s.illuminated(()=>{
      bar(x-.5,height-3,x-.5,height+2,0xf09a41)
      bar(x,height-3,x,height+1,0xffdc62)
    })
    window(...at(x,height))
  }
  // The bevel on the plinth is wider than the tall wall behind it.
  for(let i=0;i<5;i+=.5){
    const t=5-i*.45
    bar(-end,-1,-end,t,i===0?ink:tint(cap,i%3?0:-35),i)
    bar(-end,t,end,t,i===0?joint:cap,i)
  }
  block(-end,-1,end,3,joint,5)
  for(const z of [-1,1,3])bar(-end,z,end,z,z===3?cap:ink,5)
  for(let i=-end;i<end;i+=5)bar(i,-1,i,1,ink,5)
  for(let i=-end+2;i<end;i+=5)bar(i,1,i,2.5,ink,5)
}
