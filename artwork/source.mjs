import {readFileSync} from 'node:fs'
import {inflateSync} from 'node:zlib'

// The selected art is kept in the repo as native RGBA. Decode only
// non-interlaced, 8-bit sources. No generation service is used at build time.
export function rgba(path,width,height) {
  const img=readFileSync(new URL(path,import.meta.url))
  const chunks=[]
  if(img.toString('ascii',1,4)!=='PNG'||img.readUInt32BE(16)!==width||
    img.readUInt32BE(20)!==height||img[24]!==8||img[25]!==6||img[28])
    throw new Error('Expected '+width+' by '+height+' RGBA in '+path)
  for(let i=8;i+12<=img.length;){
    const len=img.readUInt32BE(i)
    if(img.toString('ascii',i+4,i+8)==='IDAT')chunks.push(img.subarray(i+8,i+8+len))
    i+=12+len
  }
  const bytes=inflateSync(Buffer.concat(chunks))
  const stride=width*4
  if(bytes.length!==height*(stride+1))throw new Error('Bad scanlines in '+path)
  const data=Buffer.alloc(height*stride)
  function paeth(a,b,c){
    const p=a+b-c
    const l=Math.abs(p-a),u=Math.abs(p-b),d=Math.abs(p-c)
    return l<=u&&l<=d?a:u<=d?b:c
  }
  for(let y=0;y<height;y++){
    const row=(stride+1)*y,filter=bytes[row]
    if(filter>4)throw new Error('Unexpected filter in '+path)
    for(let i=0;i<stride;i++){
      const n=stride*y+i
      const left=i>=4?data[n-4]:0,up=y?data[n-stride]:0,corner=y&&i>=4?data[n-stride-4]:0
      const prediction=[0,left,up,(left+up)>>1,paeth(left,up,corner)][filter]
      data[n]=bytes[row+i+1]+prediction
    }
  }
  return data
}
