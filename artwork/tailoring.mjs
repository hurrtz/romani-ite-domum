import {dyes} from './identity.mjs'

const ink=0x291e2c,brass=0xe3963f,gold=0xffdb76,cream=0xffedc4
const strap=0x633135,hide=0x99492c
const round=Math.round
function satchel(s,x,y,big){
  const w=big?10:7,h=big?9:6
  s.poly([[x,y],[x+w-1,y],[x+w-1,y+h-1],[x+2,y+h],[x,y+h-2]],strap,ink)
  s.rect(x+1,y+1,w-2,h-3,hide)
  s.line(x+1,y+1,x+w-2,y+1,brass)
  s.line(x+1,y+2,x+3,y+4,strap)
  s.line(x+3,y+4,x+w-2,y+2,strap)
  s.rect(x+3,y+3,2,2,brass);s.dot(x+3,y+3,cream)
  s.line(x+1,y+3,x+1,y+h-2,0xc86a37)
}

function apron(s,id,state){
  const {neck:x,shoulder:y,waist:b,hem:z,shift:u,tail}=state
  const p=[9,21,23].includes(id)?dyes[6]:id===22?dyes[9]:dyes[8]
  s.line(x-2,y,x-1,y+6,p[1]);s.line(x-3,y,x-2,y+6,p[4])
  s.line(x+6,y+2,x+7,y+6,p[3])
  s.poly([[x-2,y+5],[x+7,y+5],[u+7,b],[u+9,z-2],[u,z+1],[u-3+tail,z],[u-2,b]],p[1],p[0])
  s.poly([[x-1,y+6],[x+5,y+6],[u+5,b],[u+6,z-2],[u+tail,z-1],[u-1,b]],p[2])
  s.line(x-1,y+6,x+6,y+6,p[4])
  s.line(x-1,y+7,u+1,b-2,p[3])
  s.line(u+tail,z-1,u+1,b+3,p[3]);s.line(u+2,z-2,u+4,b+4,p[3])
  s.line(u-2+tail,z-1,u+3,z-1,p[4])
  s.dot(x+3,y+9,p[3]);s.dot(u+4,z-4,p[1])
}

function cape(s,c,state,long){
  const {neck:x,shoulder:y,hem:z,tail}=state
  const u=tail-(long?15:18)
  s.poly([[x-7,y],[x-11,y+4],[u,z-1],[u+6,z-2],[u+10,z-5],[x-2,y+1]],c[1],ink)
  s.poly([[x-7,y+1],[x-10,y+5],[u+2,z-3],[u+6,z-4],[x-5,y+2]],c[2])
  s.line(x-9,y+6,u+2,z-2,c[3]);s.line(x-9,y+4,x-10,y+10,c[4])
  s.line(u+1,z-2,u+6,z-3,c[4]);s.dot(u+5,z-5,c[3])
}

function crossing(s,x,y,u,v,p){
  s.line(x-2,y,u-2,v,p[0])
  s.line(x-1,y,u-1,v,p[4])
  s.line(x,y,u,v,p[3])
  s.line(x+1,y,u+1,v,p[2])
  s.line(x+2,y,u+2,v,p[0])
}

export function coat(s,person,state){
  const {id,nation,guard,hood,worker,female,c,trim,skin}=person
  const {neck:x,shoulder:y,width,shift:u,hem:z,waist:b,tail,rear,skirt,twist,walk,face}=state
  const t=width+2,mid=u+face*3
  const r=(female?6:7)+round((width-6)*.5)
  const span=r+(skirt?5:3)+(walk?1:0)
  const left=u-span+Math.min(tail,0),right=u+span+Math.max(tail,0)
  if(guard||hood)cape(s,c,state,true)
  s.poly([[x-t+3,y-2],[x+t-4,y-2],[x+t+1,y+2],[x+t-1,y+9],[u+r,b],[right,z-3],
    [u+6,z],[u-2,z+1],[left+3,z-1],[left,z-3],[u-r,b],[x-t-2,y+5],[x-t,y]],c[1],ink)
  s.poly([[x-t+2,y],[x+t-3,y],[x+t-3,y+8],[u+r-2,b],[right-3,z-4],
    [u+2,z-1],[left+3,z-3],[u-r+2,b],[x-t,y+5]],c[2])
  // Folds converge at the belt and fan towards the weighted hem.
  s.poly([[x-t+1,y+3],[x+1,y+1],[x+4+twist,y+6],[u-3,b-3],[x-t,y+6]],c[3])
  s.line(x-4,y+2,x+3,y+3,c[4])
  s.line(x-t+3,y+8,u-r+2,b-2,c[1]);s.line(x+3,y+8,u-3,b-3,c[3])
  s.line(x+t-4,y+9,u+2,b-3,c[1])
  for(const i of [-2,-1,0,1,2]){
    const a=u+4*i+round(tail*.7),bottom=z-2-round(Math.abs(i)*.8)
    s.line(u+2*i,b+1,a-1,bottom,c[1])
    s.line(u+2*i+1,b+3,a,bottom,c[i===2?2:3])
    if(i<1)s.line(a,bottom,a,bottom-2,c[4])
  }
  s.line(left+1,z-4,u-1,z-1,c[4]);s.line(u-1,z-1,right-1,z-4,c[3])
  if(nation===0||nation===3){
    crossing(s,x-face*5,y+1,u+face*6,b-1,trim)
    if(nation===3){
      s.line(x+face*6,y+1,x,y+7,trim[1]);s.line(x+face*5,y+1,x,y+6,trim[4])
      s.line(mid,b+1,mid+4*face,z-3,trim[2])
    }
  }else if(nation===1){
    const l=x+3*face+twist
    for(let i=-2;i<=2;i++)s.line(l+i,y+2,mid+i,b-1,trim[[1,4,2,3,1][i+2]])
    for(let j=0;j<3;j++)s.dot(round(l+(mid-l)*j/3),y+5+j*3,cream)
    s.line(left+2,z-6,u-2,z-3,trim[2]);s.line(u-2,z-3,right-2,z-6,trim[1])
    for(const a of [-8,-3,2,7])s.dot(a+u,z-4-round(Math.abs(a)/4),gold)
  }else{
    crossing(s,x+5*face,y+1,u-6*face,b-1,dyes[8])
    s.rect(x+4*face-1,y+3,3,3,brass);s.dot(x+4*face-1,y+3,gold)
  }
  if(worker&&!rear)apron(s,id,state)
  if(id>=12&&id<18){
    const wrap=dyes[[1,8,6,5,2,11][id-12]]
    crossing(s,x+5,y+1,u-6,b,wrap)
    if(id%2===0)cape(s,wrap,state,false)
  }
  // Belt, clasp and pouch.
  s.rect(u-r,b-2,2*r+1,4,ink);s.rect(u-r+1,b-1,2*r-1,2,strap)
  s.line(u-r+1,b-1,u+4,b-1,hide)
  if(!rear){
    s.rect(mid-2,b-2,5,4,brass);s.rect(mid-1,b-1,3,2,strap)
    s.line(mid-2,b-2,mid+1,b-2,gold);s.dot(mid,b-1,gold)
  }
  const big=id>=12&&id<18&&id%2
  satchel(s,u-r-(big?4:3),b-(big?3:1),big)
  // Cloth or shearling collar, framing the visible neck.
  const fleece=hood?dyes[6]:trim
  s.ellipse(x,y-1,t,3,ink)
  s.ellipse(x,y-1,t-1,2,fleece[2])
  s.line(x-t+2,y-2,x-1,y-1,fleece[4]);s.line(x+1,y,x+t-2,y-1,fleece[3])
  s.rect(x-3,y-7,8,7,skin[0]);s.rect(x-1,y-5,6,5,skin[1])
  s.line(x-1,y-2,x+3,y-1,skin[2])
  if(hood){
    for(let i=-6;i<=6;i+=3)s.line(x+i,y,x+i+2,y+2,fleece[i<0?4:3])
  }
  if(guard){s.ellipse(x+6,y+1,2,2,brass);s.dot(x+5,y,gold)}
}
