import {Sheet} from './pixels.mjs'
import {pack} from './atlas.mjs'
import {local} from './street.mjs'

// Cut the front lip from the actual masonry, after the winter pass. The
// palisade, stone or adobe at the guard's feet should exactly match the
// wall below in either season. A reversed door leaves these walls intact.
export class Ramparts{
  constructor(){
    this.canvas=new Sheet(56,44,5,8,[28,28])
    this.walls={}
    this.count=0
  }
  collect(s,n,stride,castles){
    for(const [kind,id] of [['fort',36],['citadel',37]]){
      const home=castles[kind][n]
      const row=[]
      for(const [x,y,lip] of home.watch){
        const at=local(home,[x,y])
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
