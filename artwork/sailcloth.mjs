import {rgba} from './source.mjs'

const crests=Array.from({length:4},(_,i)=>rgba('pennants/'+i+'.png',32,32))
const ivory=[0x4a2d37,0x714037,0x9c5e46,0xbb7d57,0xd7a673,0xecc88b,0xf6dda7,0xffefbe,0xfff9d6]
const edge=0x392438
const point=xy=>xy.map(n=>Math.round(n*2))

// Follow the changing camber of each sewn panel. The stitch line,
// embroidery and highlights all move with the same material coordinates.
export function canvas(s,tx,w,h,top,heritage,dye,bronze,frame,unfurled){
  const triangle=heritage===1,striped=heritage===2,fan=heritage===3
  const cols=Math.ceil(w*1.6),rows=Math.ceil(h*1.4)
  const crest=crests[heritage]
  const relative=triangle?.66:.5
  const centre=triangle?.51:fan?.46:.49
  const height=Math.min(w*.51,h*.58)
  const panels=striped?7:Math.max(4,Math.round(w/8))
  const step=Math.PI*.25*frame
  const grid=Array.from({length:rows+1},(_,j)=>
    Array.from({length:cols+1},(_,i)=>point(tx(i/cols,j/rows))))
  s.fine(()=>{
    for(let j=0;j<rows;j++){
      const v=j/rows
      for(let i=0;i<cols;i++){
        const u=i/cols
        const stripe=Math.floor(u*panels)
        const channel=u*panels-stripe
        const hem=v<.046||v>.932||u<.058||u>.942
        const lap=triangle&&v>.805&&v<.857&&(Math.floor(u*17)%2===0)
        const pigment=fan?(hem?bronze:dye):
          striped?(stripe%2===0?dye:ivory):
          hem||lap||triangle&&u>.78||top&&u>.86?dye:ivory
        const fold=Math.sin(channel*Math.PI)
        const wind=.47*Math.sin(u*11+step+v*1.7)
        const light=4.4+1.23*Math.sin((u+.05)*5.32)+wind+
          Math.sin(v*Math.PI)*.52+fold*.94-(channel<.092?.78:0)
        const shade=Math.min(pigment.length-1,Math.max(1,Math.round(light)))
        let colour=pigment[shade]
        if(fan&&v*7%1<.14)colour=dye[2]
        if(!top&&unfurled>.42){
          const x=Math.floor(16+((u-centre)*(triangle?.68:1)-(triangle?.40*(v-relative):0))*32*w/height)
          const y=Math.floor(16+(v-relative)*32*h/height)
          if(x>=0&&x<32&&y>=0&&y<32){
            const at=(x+y*32)*4
            if(crest[at+3]>127)colour=crest.readUIntBE(at,3)
          }
        }
        s.poly([grid[j][i],grid[j][i+1],grid[j+1][i+1],grid[j+1][i]],colour)
      }
    }
    const sew=(p,q)=>s.line(...p,...q,edge)
    for(const row of [0,rows])
      for(let i=0;i<cols;i++)sew(grid[row][i],grid[row][i+1])
    for(const col of [0,cols])
      for(let j=0;j<rows;j++)sew(grid[j][col],grid[j+1][col])
  })
}

export function furled(s,x,y,w,shade,small){
  // Folds hang between reef points, tied around the yard.
  s.fine(()=>{
    const count=Math.ceil(w*2)
    for(let i=0;i<count;i++){
      const u=i/count
      const a=Math.round(2*x-w+i)
      const top=Math.round(2*y+(small?13:19)-i*.17)
      const belly=Math.abs(Math.sin(u*5*Math.PI))
      const hem=Math.round(4+belly*5)
      s.line(a,top-4,a,top+hem,edge)
      s.line(a,top-2,a,top+hem-2,shade[4])
      s.line(a,top,a,top+hem-4,shade[6])
      s.dot(a,top+1,shade[7])
      if(u*5%1<.12)s.line(a,top-3,a+2,top+hem,edge)
    }
  })
}
