import {round,ink,shine} from './yard.mjs'

export const gold=[0x8e421f,0xe0851d,0xffc124,0xffec6b,0xfffaaf]

export function nugget(s,[u,v],r=5){
  const x=round(2*u),y=round(2*v)
  s.fine(()=>{
    s.poly([[x-r,y],[x-r+1,y-r],[x,y-r-2],[x+r,y-r+1],[x+r,y],[x+2,y+2],[x-3,y+1]],gold[0],ink)
    s.line(x-r+2,y-r+1,x,y-r-1,gold[3]);s.line(x,y-r-1,x+r-1,y-r+2,gold[2])
    s.line(x-r+1,y-1,x+r-1,y-2,gold[2])
    s.line(x-2,y-r+1,x+1,y-3,gold[4]);s.dot(x-1,y-r,shine)
  })
}

export function grain(s,[x,y]){
  for(const [a,b] of [[-2,-1],[1,-3],[2,0]])nugget(s,[x+a,y+b],4)
}
