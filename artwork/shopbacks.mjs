import {tint} from './pixels.mjs'

// A shop window with a covered plinth. The broad face follows the sill
// and its narrow side projects out along the other ground axis.
const ink=0x342536,plank=0x8c4e31,apricot=0xe29954,lime=0xfada91
const trims=[0xb54331,0x3e4692,0x327481,0xa82033]
const flowers=[0xffd675,0xf36042,0xfffcab,0xf0869e]
const silk=[0xcd274a,0xe68c43,0x643a93,0x357374]

export function shopBack(s,door,w,n,slope,kind){
  const at=(u,z,d=0)=>door(u+d,z-d*(.5+slope))
  const line=(u,z,v,y,c,d=0)=>s.stroke(...at(u,z,d),...at(v,y,d),c)
  const tone=trims[n]
  const rim=w+1, ledge=7.5, depth=6
  const top=(u,d)=>at(u,ledge,d)
  s.poly([at(-rim,-1,0),at(-rim,ledge,0),at(-rim,ledge,depth),at(-rim,-2,depth)],plank,ink)
  for(let i=1;i<depth;i++)s.stroke(...at(-rim,0,i),...at(-rim,ledge-1,i),i%2?apricot:plank)
  for(let u=-rim;u<=rim;u+=.5){
    const c=u===-rim||u===rim?ink:tint(tone,((u+rim)*9)%23-43)
    line(u,-3,u,ledge,c,depth)
  }
  for(const z of [-3,-2.,-.5,5,6.5]){
    line(-rim,z,rim,z,ink,depth)
    line(-rim+.5,z+.5,rim-.5,z+.5,z===-3?plank:apricot,depth)
  }
  for(let x=-rim+1;x<rim-1;x+=4){
    line(x,0,x,5,ink,depth)
    line(x+.5,1,x+.5,4,plank,depth)
    s.speck(...at(x+2,2.5,depth),lime)
  }
  s.poly([top(-rim,0),top(rim,0),top(rim,depth),top(-rim,depth)],apricot,ink)
  line(-rim+.5,ledge-.5,rim,ledge-.5,lime,depth)
  line(-rim+.5,ledge,rim,ledge,plank,3)
  // Tailors hang lengths of fabric under the glass.
  if(['dyer','tailor','loft','loom'].includes(kind)){
    for(let i=0;i<3;i++){
      const left=-rim+2+4*i
      for(let j=0;j<=3;j+=.5){
        const c=j===0||j===3?ink:tint(silk[(n+i)%4],j===.5?54:0)
        s.stroke(...top(left+j,1),...top(left+j,depth),c)
        line(left+j,ledge,left+j,1-(i%2),c,depth+.5)
        s.speck(...at(left+j,2.5-(i%2),depth+.5),lime)
      }
    }
    return
  }
  if(['house','terrace','forester','reedbed','dyeplot','pastryshop','pavilion','oven','fold'].includes(kind)){
    for(let j=-rim+.5;j<rim;j+=.5){
      const z=ledge+Math.round(Math.abs(Math.cos(j*2.7))*3)
      line(j,ledge,j,z,j%2?0x355925:0x779b35,3.5)
      if(j%2===0)s.dot(...at(j,z+1,3.5),flowers[(n+Math.abs(j))%4])
    }
    return
  }
  if(['inkworks','printer','bindery','chartroom','papermill'].includes(kind)){
    for(let i=0;i<5;i++){
      const x=-rim+2.5*(i+1),end=ledge+4.5+(i%3)
      for(let j=0;j<2.5;j+=.5){
        line(x+j,ledge,x+j,end,j===0||j===2?ink:silk[(i+n)%4],4)
        s.speck(...at(x+j,end-1,4),lime)
        s.speck(...at(x+j,end,4),ink)
      }
    }
    return
  }
  // An iron-bound tool chest in the metal trades.
  for(let i=-5;i<=5;i+=.5){
    const wood=i%3?plank:ink
    line(i,ledge,i,ledge+5,wood,5)
    line(i,ledge+4,i,ledge+5,i%3?apricot:ink,5)
    if(i%3===0)s.speck(...at(i,ledge+3,5),lime)
  }
  line(-5,ledge+5.5,5,ledge+5.5,ink,5)
}
