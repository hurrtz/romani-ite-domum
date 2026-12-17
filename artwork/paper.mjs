import {at,ink,iron,wood,sun,light,silver,shine} from './yard.mjs'

export const sheetWhite=0xfff8d7,shadow=0xd5a774,indigo=0x342440,sea=0x419aa6

export function page(s,x,y,style='blank',layers=1){
  at(s,x,y,()=>s.fine(()=>{
    for(let i=0;i<layers;i++){
      const v=-3*i
      s.poly([[-19,v-10],[14,v-10],[19,v],[-13,v],[-16,v-4]],shadow,ink)
      s.poly([[-19,v-12],[14,v-12],[19,v-2],[-13,v-2]],sheetWhite,wood)
      s.line(-17,v-11,13,v-11,0xffffff)
    }
    const v=-3*(layers-1)
    if(style==='print'){
      s.rect(-13,v-10,6,6,0xc3362f)
      s.rect(-11,v-9,3,4,light)
      for(let j=0;j<3;j++){
        s.line(-5+j,v-10+2*j,10+j,v-10+2*j,indigo)
        s.dot(2-j,v-10+2*j,sheetWhite);s.dot(6,v-10+2*j,sheetWhite)
      }
    }
    if(style==='coast'){
      s.poly([[-15,v-10],[-5,v-10],[0,v-7],[-4,v-5],[-10,v-6]],sea)
      s.poly([[8,v-10],[13,v-10],[15,v-5],[7,v-4],[4,v-7]],sea)
      s.dot(-10,v-9,light);s.dot(5,v-6,light)
    }
  }))
}

export function inkwell(s,x,y){
  at(s,x,y,()=>{
    s.rect(-4,-6,9,6,ink)
    s.rect(-3,-5,7,4,0x524082)
    s.rect(-2,-4,4,2,0x271f49)
    s.rect(-3,-9,7,4,ink);s.line(-3,-7,3,-7,sun)
    s.line(-2,-7,-1,-7,shine);s.dot(-3,-5,silver);s.dot(-3,-3,light)
    s.line(-2,-9,2,-9,iron)
  })
}

export function reed(s,x,y,bands=0){
  at(s,x,y,()=>s.fine(()=>{
    for(let j=0;j<7;j++){
      const v=j*2-6,u=j%3-2
      s.line(-21+u,v-1,20-u,v,wood);s.line(-21+u,v,21-u,v+1,wood)
      s.line(-20+u,v,20-u,v,j<3?shine:j%2?light:sun)
      s.dot(4-j,v,0x898940);s.dot(-15+u,v,0xaa7539)
    }
    for(let i=0;i<bands;i++){
      const u=i?10:-12
      s.line(u-2,-7,u-4,6,ink)
      s.line(u-1,-7,u-3,6,0x276d61)
      s.line(u,-7,u-2,6,0x8dd976)
      s.line(u+1,-7,u-1,6,ink)
      s.dot(u,-3,sheetWhite)
    }
  }))
}
