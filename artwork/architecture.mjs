import {lookout,spire} from './lookouts.mjs'
import { palette } from './pixels.mjs'

import {facing,pilaster,honeysuckle} from './facing.mjs'
import {ground,eaves} from './eaves.mjs'
import {courses,verge,terrace,sailcloth} from './roofing.mjs'
import {joinery} from './joinery.mjs'

// Shared projection, separate roof profiles, surface treatments and joinery.
// +i slopes down to the right, +j down to the left, +z upwards.
const IVORY = palette('4d3541 765448 997359 c19672 dbb887 f4dba3 fff2ca')
const CLAY = palette('4b2933 733633 914236 b75e39 d68044 ec9d55 ffb96b')
const PEARL = palette('392943 644757 916764 b08071 f2bf88 fce7b7 fff7ce')
const INDIGO = palette('26223e 302e57 413788 5256ae 7470ce 969dec dabefa')
const PATINA = palette('122c39 163941 16535a 207170 408d84 68b8a2 a2deba')
const CINNABAR = palette('442235 612337 862938 ae3733 c94d36 f67240 ff9d51')
const SLATE = palette('232438 26354c 314c63 47697e 5d879a 8eb6bf c8e7d0')
const GOLD = palette('4f2935 7b352a 9f542a cd7628 e9a53c ffcd5a fff297')
const BRICK = palette('5b2833 79302d 9b4239 c75435 e66535 f4873e ffba63')
const RUSSET = palette('472239 6f2c39 893639 a5433f bf5d47 e17c56 fba767')
const JADE = palette('143134 154442 116359 128068 2c9c74 63c280 a9ee9a')

export function architecture({s,heritage,timberHouse,chimney,window,ink,wood,sun,light}) {
  const frame = () => s.x/s.w+s.y/s.h*s.cols
  const sahel = heritage===1, fjord = heritage===2, jade = heritage===3
  const trim = [BRICK,INDIGO,PATINA,CINNABAR][heritage]

  function lantern(x,y,small=false){
    const r = small?2:3
    s.line(x,y-8,x,y+7,ink)
    s.ellipse(x,y,r+1,r+2,ink)
    s.illuminated(()=>{
      s.ellipse(x,y,r,r+1,CINNABAR[3])
      s.ellipse(x-1,y,1,r,CINNABAR[5])
      s.dot(x-1,y-1,0xffde73)
    })
    for (const dir of [-1,1]) {
      s.rect(x-r+1,y+dir*(r+1),2*r-1,1,GOLD[5])
    }
    s.dot(x,y+7,0xf46435)
    window(x,y)
  }

  function house(options){
    const {x=0,y=0,a:face=17,b:depth=20,h:original=24,pitch=22,mirror=false,open=false,smoke=false,loft=false,door=true,stone=false}=options
    // Keep compound sites inside one plot. The bay behind a tradesperson
    // needs 30px clearance, the door to a dwelling 32px plus its lintel.
    const a=face+Math.max(3,Math.round(face*.16))
    const b=depth+Math.max(2,Math.round(depth*.15))
    const h=open?Math.max(30,original+12)+(loft?6:0):
      loft?Math.max(49,original+16):Math.max(36,original+15)
    if(fjord){
      timberHouse({...options,a,b,h})
      return
    }
    s.flip = mirror?-1:1
    const u=x*s.flip, id=frame()
    const at=(i,j,z)=>[u+i-j,y+(i+j)/2-z]
    const line=(p,q,c)=>s.line(...at(...p),...at(...q),c)
    const poly=(ps,c,e=ink)=>s.poly(ps.map(p=>at(...p)),c,e)
    const walls=sahel?CLAY:(jade?PEARL:IVORY)
    const roof = jade
      ? ([0,11,30,37,48,52,57,61].includes(id)?JADE:([3,8,12,16,24,28,32,36,49,51,54,55,59,63].includes(id)?SLATE:PATINA))
      : ([0,8,11,12,13,16,30,48,49,55,59,61,62].includes(id)?PATINA:([7,10,21,24,36,50,53,54,58,60,63].includes(id)?RUSSET:BRICK))
    const rise=sahel?0:Math.max(Math.round(a*.8),Math.round(pitch*(jade?1.07:.82)))
    const height=h+(sahel?Math.round(pitch*.38):0)
    ground(s,at,a,b,height)
    if(!sahel){
      poly([[-a,b,height-1],[a,b,height-1],[0,b,height+rise+1]],walls[mirror?3:5])
    }
    for (const side of [1,0]) {
      const len=side?b:a, bright=mirror?side:!side
      const pt=(t,z,out=0)=>side?[a+out,t,z]:[t,b+out,z]
      const beam=(t,z,v,w,col)=>line(pt(t,z),pt(v,w),col)
      const block=(t,z,w,d,col,edge=col)=>poly([pt(t,z),pt(t+w,z),pt(t+w,z+d),pt(t,z+d)],col,edge)
      const skin=walls[bright?5:3]
      const cap=walls[bright?6:4]
      const trimTone=trim[bright?4:2]
      block(-len,0,2*len,height,open?0x412737:skin,ink)
      const surface=(...p)=>at(...pt(...p))
      const {entrance,pane,store,back}=joinery({s,at:(...p)=>at(...pt(...p)),beam,block,id,bright,nation:heritage,glow:(t,z)=>window(...at(...pt(t,z)))})
      if(open)store(len,height,side)
      facing(s,{at:surface,len,height,bright,heritage,id,skin,course:sahel?CLAY:IVORY,
        stone:stone&&!sahel&&!jade,open})
      const width=Math.min(6,Math.floor((len-4)/2))
      const half=Math.round(len/2)
      if(sahel){
        for(let z of [height-8,...(loft&&!open&&height>52?[height-21]:[])]){
          block(-len+1,z,2*len-2,3,trimTone,CLAY[1])
          for(let t=-len+2;t<len-4;t+=5) {
            beam(t,z+2,t+2,z,light)
            beam(t+2,z,t+4,z+2,light)
          }
        }
        if(!open) {
          if(side){
            for(const t of [-half,half]){
              pane(t,10,width,15,'lattice')
              if(loft)pane(t,height-18,width-1,8,'lattice')
            }
          }else if(door){
            entrance(len,height)
            if(loft)pane(0,height-18,5,8,'lattice')
          }
        }
        for(let t of [-len+2,len-2,...(side?[0]:[])]){
          const tip=height+(Math.abs(t)===len-2?6:2)
          poly([pt(t-3,1),pt(t+3,1),pt(t+1,tip),pt(t-1,tip)],CLAY[bright?4:2],CLAY[1])
          beam(t-2,3,t-1,tip,cap)
          beam(t-1,tip,t+1,tip,light)
          for(let z=height-6;z>1;z-=9){
            const [px,py]=at(...pt(t,z))
            s.line(px,py,px+(side?4:-4),py+2,ink)
            s.line(px,py-1,px+(side?4:-4),py+1,wood)
            s.dot(px+(side?4:-4),py+1,sun)
          }
        }
      }else if(jade){
        for(let z of [4,height-5,height-2,...(loft && h>30?[height-16]:[])]) {
          block(-len,z,2*len,2,CINNABAR[bright?4:2],CINNABAR[0])
          beam(-len,z+1,len,z+1,CINNABAR[5])
        }
        if(!open){
          if(side)for(const t of [-half,half]){
            pane(t,10,width,15,'lattice')
            if(loft)pane(t,h-18,5,10,'lattice')
          }
          else if(door)entrance(len,h-1)
        }
        for(const t of [-len+1,len-1,...(side?[0]:[])]){
          block(t-1,2,2,h-2,CINNABAR[3],CINNABAR[0])
          beam(t-1,2,t-1,h-1,CINNABAR[5])
          block(t-2,1,4,3,IVORY[4],ink)
          for(let z=0;z<=2;z++){
            beam(t-2-z,h-5+z*2,t+2+z,h-5+z*2,[PATINA[4],GOLD[5],CINNABAR[2]][z])
          }
        }
      }else{
        block(-len+1,5,2*len-2,1,trimTone)
        if(!open){
          if(side){
            for(const t of [-half,half]){
              pane(t,10,width,15,'arch')
              if(loft)pane(t,h-16,width-1,10,'arch')
            }
          }else if(door){
            entrance(len,h)
            if(loft)pane(0,h-13,5,8,'arch')
          }
        }
        for(const t of [-len+2,len-2,...(side&&len>=15?[0]:[])])pilaster(s,surface,t,height-1,len,IVORY,bright)
        block(-len-1,height-3,2*len+2,3,trimTone,IVORY[1])
        beam(-len-2,height-1,len+2,height-1,cap)
      }
      eaves({s,at:(i,z)=>at(...pt(i,z)),beam,len,height,bright,side,heritage})
      if(!side && !open && door){
        honeysuckle(s,surface,len,h,id,heritage)
        if(!back)for(let z=0;z<3;z++){
          line([-10,b+5-2*z,z],[10,b+5-2*z,z],IVORY[1])
          line([-10,b+5-2*z,z+1],[10,b+5-2*z,z+1],IVORY[5])
        }
      }
    }
    if(sahel){
      // A sunlit terrace with a thick rim, raised corner caps and shade cloth.
      s.exposed=true
      const H=height+1
      poly([[-a,-b,H],[a,-b,H],[a,b,H],[-a,b,H]],CLAY[4],CLAY[1])
      terrace(s,{at,a,b,H,clay:CLAY,n:id})
      s.exposed=false
      for(const front of [false,true]){
        const end=front?a:b
        const atWall=(v,z)=>front?[v,b,z]:[a,v,z]
        poly([atWall(-end,H-3),atWall(end,H-3),atWall(end,H+2),atWall(-end,H+2)],CLAY[front?4:2],CLAY[1])
        for(let z=1;z<=3;z++)line(atWall(-end,H+z),atWall(end,H+z),[0,CLAY[4],CLAY[6],light][z])
        for(let i=-end+3;i<=end-2;i+=6){
          const [sx,sy]=at(...atWall(i,H-1))
          s.rect(sx-1,sy,3,3,ink)
          s.rect(sx-1,sy,2,1,sun)
        }
      }
      if(!open || id===11){
        const shade=roof===PATINA?INDIGO:([1,4,5,21,31].includes(id)?GOLD:INDIGO)
        const w=Math.min(a-3,13), l=Math.min(b-4,14)
        const z=H+Math.round(.59*pitch)+4
        sailcloth(s,{at,w,l,z,H,shade,ivory:IVORY,ink,light,id})
      }
      for(let i of [-a+1,a-1])for(let j of [-b+1,b-1]){
        const [px,py]=at(i,j,H)
        s.poly([[px-3,py],[px-1,py-8],[px+1,py-8],[px+2,py]],CLAY[3],CLAY[1])
        s.line(px-1,py-7,px-2,py-1,CLAY[6])
        s.rect(px-1,py-9,3,3,IVORY[6])
      }
      if(smoke){
        if(!id)chimney(u-18,y-height+6,30)
        else chimney(u+b-4,y-b/2-height+1,Math.round(pitch*.8)+9)
      }
    }else{
      const A=a+(jade?7:4), B=b+(jade?7:4)
      const roofline=(i,j)=>{
        const t=Math.abs(i/A), v=Math.abs(j/B)
        return h+rise*(jade?(1-t)**1.57:1-t)+(jade?Math.round(v**4*(4+t*t*6)):0)
      }
      // Painted bargeboards and a lit roundel in the shallow pediment.
      for(let z=0;z<3;z++)line([-a,b,h+z],[a,b,h+z],[IVORY[1],trim[3],light][z])
      const [px,py]=at(0,b,h+rise*.43)
      if(jade){
        for(let i=-a;i<a;i+=4){
          line([i,b,h],[i,b,h+Math.round((1-Math.abs(i/a))*rise)],CINNABAR[2])
        }
      }else if(rise>9){
        s.ellipse(px,py,4,4,IVORY[2])
        s.ellipse(px,py,3,3,BRICK[3])
        s.ellipse(px,py,2,2,GOLD[5])
        s.dot(px-1,py-1,0xfff0a2)
      }
      const style=jade?'glaze':roof===PATINA?'copper':'clay'
      courses(s,{at,A,B,mirror,roof,id,profile:roofline,style})
      for(let j=-B;j<B;j++){
        const z=roofline(A,j)
        for(let k=0;k<5;k++)line([A,j,z-k],[A,j+1,roofline(A,j+1)-k],[roof[5],roof[2],jade?GOLD[4]:IVORY[5],wood,ink][k])
        for(let k=0;k<4;k++)line([0,j,roofline(0,j)+k],[0,j+1,roofline(0,j+1)+k],[ink,roof[3],roof[5],jade?GOLD[6]:roof[6]][k])
      }
      verge(s,{at,A,B,roof,profile:roofline,jade,bright:mirror})
      s.exposed=false
      for(const sign of [-1,1]){
        for(let i=0;i<A;i++){
          const z=roofline(i,B), next=roofline(i+1,B)
          for(let k=-2;k<3;k++){
            const c=jade?[ink,CINNABAR[3],GOLD[5],roof[3],roof[6]][k+2]:[ink,IVORY[2],IVORY[5],roof[4],roof[6]][k+2]
            line([sign*i,B,z+k],[sign*(i+1),B,next+k],c)
          }
        }
        if(jade){
          for(let j of (sign===1?[-B,B]:[B])){
            const [dx,dy]=at(sign*A,j,roofline(A,j))
            s.line(dx,dy,dx+sign*3,dy-5,ink)
            s.line(dx,dy-1,dx+sign*2,dy-5,GOLD[5])
            s.dot(dx+sign*2,dy-6,light)
          }
          const [dx,dy]=at(0,sign*B,roofline(0,B))
          s.line(dx,dy-1,dx-sign*4,dy-8,ink)
          s.line(dx-1,dy-2,dx-sign*4-1,dy-8,GOLD[5])
          s.ellipse(dx-sign*4,dy-8,1,1,light)
        }
      }
      if(jade){
        for(const i of [-a+1,a-1]){
          const [px,py]=at(i,b+2,h-7)
          lantern(px,py,a<14)
        }
      }
      if(smoke){
        if(!id)chimney(u-9,y-h-rise+20,29)
        else chimney(u+b-5,y-b/2-h-rise+15,29)
      }
    }
    s.flip=1
  }

  function pagoda(x,y,w,h,tone){
    spire(s,x,y,w,h,tone,8,'sweep')
  }

  function tower(x,y,r,h,roof,beacon=false){
    lookout({s,x,y,r,h,heritage,tone:sahel?CLAY:(jade?PEARL:IVORY),
      trim,roof,beacon,hall:frame()===0,red:BRICK,jade:PATINA,lantern,window})
  }
  return {house,tower,pagoda,trim}
}
