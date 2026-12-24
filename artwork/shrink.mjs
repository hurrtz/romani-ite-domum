// A small picture of a large one. Each pixel is the average of the part of
// the picture it covers, and is there when at least half of that part is.
// Returns [x, y, colour] for every pixel.
export function shrink(data,size,to){
  const k=size/to,out=[]
  const span=n=>{
    const list=[]
    for(let i=Math.floor(n*k);i<(n+1)*k-1e-9;i++)list.push([i,Math.min((n+1)*k,i+1)-Math.max(n*k,i)])
    return list
  }
  for(let y=0;y<to;y++)for(let x=0;x<to;x++){
    let r=0,g=0,b=0,cover=0
    for(const [j,h] of span(y))for(const [i,w] of span(x)){
      const p=(j*size+i)*4,a=data[p+3]/255*w*h
      r+=data[p]*a;g+=data[p+1]*a;b+=data[p+2]*a;cover+=a
    }
    if(cover>=k*k/2)out.push([x,y,Math.round(r/cover)<<16|Math.round(g/cover)<<8|Math.round(b/cover)])
  }
  return out
}

// Pictures of `size` in cells of several widths, `columns` to a row, one
// block of cells below the other.
export const CELLS=[100,50,32]
export function cabinet(sheet,pictures,size,columns){
  let top=0
  for(const cell of CELLS){
    const margin=cell===100?2:1
    for(const [i,data] of pictures.entries())
      for(const [x,y,colour] of shrink(data,size,cell-2*margin))
        sheet.dot(i%columns*cell+margin+x,top+Math.floor(i/columns)*cell+margin+y,colour)
    top+=Math.ceil(pictures.length/columns)*cell
  }
}
