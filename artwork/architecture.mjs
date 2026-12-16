import { rnd, random, pick, palette, tint } from './pixels.mjs'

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

export function architecture({s,heritage,timberHouse,timberTower,chimney,window,ink,wood,sun,light}) {
  const frame = () => s.x/s.w+s.y/s.h*s.cols
  const sahel = heritage===1, fjord = heritage===2, jade = heritage===3
  const trim = [BRICK,INDIGO,PATINA,CINNABAR][heritage]

  function lantern(x,y,small=false){
    const r = small?2:3
    s.line(x,y-8,x,y+7,ink)
    s.ellipse(x,y,r+1,r+2,ink)
    s.ellipse(x,y,r,r+1,CINNABAR[3])
    s.ellipse(x-1,y,1,r,CINNABAR[5])
    s.dot(x-1,y-1,0xffde73)
    for (const dir of [-1,1]) {
      s.rect(x-r+1,y+dir*(r+1),2*r-1,1,GOLD[5])
    }
    s.dot(x,y+7,0xf46435)
    window(x,y)
  }

  function house(options){
    const {x=0,y=0,a=17,b=20,h=24,pitch=22,mirror=false,open=false,smoke=false,loft=false,door=true,stone=false}=options
    if(fjord){
      timberHouse(options)
      return
    }
    s.flip = mirror?-1:1
    const u=x*s.flip, id=frame()
    const at=(i,j,z)=>[u+i-j,y+(i+j)/2-z]
    const line=(p,q,c)=>s.line(...at(...p),...at(...q),c)
    const poly=(ps,c,e=ink)=>s.poly(ps.map(p=>at(...p)),c,e)
    const walls=sahel?CLAY:(jade?PEARL:IVORY)
    const roof = jade
      ? ([0,11,30,37].includes(id)?JADE:([3,8,12,16,24,28,32,36].includes(id)?SLATE:PATINA))
      : ([0,8,11,12,13,16,30].includes(id)?PATINA:([7,10,21,24,36].includes(id)?RUSSET:BRICK))
    const rise=sahel?0:Math.max(Math.round(a*.8),Math.round(pitch*(jade?1.07:.82)))
    const height=h+(sahel?Math.round(pitch*.38):0)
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
      if(!open){
        for(let i=0;i<len*height*.08;i++){
          const t=rnd(-len+1,len-2), z=rnd(2,height-3)
          beam(t,z,t+1,z,tint(skin,pick([-21,-10,11,17])))
        }
      } else {
        for(let z=6;z<height-4;z+=5) beam(-len+1,z,len-2,z,0x684039)
      }
      const course=sahel?CLAY:IVORY
      for(let z=0;z<(stone&&!sahel&&!jade?height-3:5);z+=5){
        for(let t=-len;t<len-1;){
          const w=Math.min(len-t,rnd(5,9))
          block(t,z,w,4,tint(course[bright?4:2],rnd(-11,11)),course[bright?2:1])
          beam(t+1,z+4,t+w-1,z+4,course[bright?6:3])
          t+=w
        }
      }
      function column(t,top){
        block(t-2,2,4,top-2,IVORY[bright?4:3],IVORY[2])
        for(let j=0;j<4;j++)beam(t-2+j,4,t-2+j,top,[IVORY[3],IVORY[6],IVORY[5],IVORY[4]][j])
        for(const z of [1,top-3]){
          block(t-3,z,6,3,IVORY[4],IVORY[1])
          beam(t-3,z+2,t+3,z+2,IVORY[6])
        }
      }
      function arch(t,z,w,ht,entry=false){
        const top=z+ht
        const rise=(d)=>Math.round(Math.sqrt(Math.max(w*w-d*d,0))*.72)
        for(let i=-w;i<=w;i++){
          const c=entry?(i%3===0?0x633134:0x904537):0x312936
          beam(t+i,z,t+i,top+rise(i),Math.abs(i)==w?ink:c)
          beam(t+i,top+rise(i),t+i,top+rise(i)+2,i%3?cap:IVORY[3])
          if(!entry && Math.abs(i)<w-1)beam(t+i,z+1,t+i,top+rise(i)-2,i<0?0xe58142:0xffde73)
        }
        if(!entry){
          window(...at(...pt(t,z+3)))
          beam(t,z,t,top+rise(0)-1,wood)
          beam(t-w,z+3,t+w,z+3,ink)
        } else {
          for(const d of [4,10])beam(t-w+1,z+d,t+w-1,z+d,ink)
          beam(t,z,t,top+2,ink)
          beam(t+2,8,t+3,8,GOLD[5])
          beam(t-3,8,t-2,8,GOLD[5])
        }
        for(const d of [-w,w]){
          block(t+d-1,z,2,ht,IVORY[bright?5:3],IVORY[2])
          beam(t+d-1,z,t+d-1,top,cap)
        }
        beam(t-w-2,z-1,t+w+2,z-1,IVORY[1])
        beam(t-w-2,z,t+w+2,z,cap)
        block(t-1,top+rise(0),2,3,GOLD[4],IVORY[2])
      }
      function screen(t,z,w,h){
        block(t-w-1,z-1,2*w+2,h+2,wood,ink)
        block(t-w,z,2*w,h,0x432236,ink)
        for(let i=-w+1;i<w;i++){
          beam(t+i,z+1,t+i,z+h-1,i%3===0?ink:(i<0?0xe79845:0xffde73))
        }
        for(let i=3;i<h-1;i+=4)beam(t-w,z+i,t+w,z+i,wood)
        beam(t-w-2,z-2,t+w+2,z-2,ink)
        beam(t-w-2,z-1,t+w+2,z-1,trim[5])
        window(...at(...pt(t-2,z+2)))
      }
      if(sahel){
        for(let z of [height-8,...(height>32?[height-21]:[])]){
          block(-len+1,z,2*len-2,3,trimTone,CLAY[1])
          for(let t=-len+2;t<len-4;t+=5) {
            beam(t,z+2,t+2,z,light)
            beam(t+2,z,t+4,z+2,light)
          }
        }
        if(!open) {
          if(side){
            for(const t of [-Math.round(len*.48),Math.round(len*.48)]) screen(t,7,3,Math.min(11,height-15))
          }else if(door){
            block(-6,1,12,15,INDIGO[1],ink)
            for(let t=-5;t<6;t++)beam(t,1,t,15,INDIGO[t%3?3:2])
            for(let z of [4,12])beam(-5,z,5,z,light)
            block(-8,16,16,2,CLAY[5],ink)
            beam(-8,18,8,18,light)
            beam(-3,8,-2,8,sun)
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
          if(side)for(const t of [-Math.round(len*.49),Math.round(len*.49)]){
            if(len>12)screen(t,7,Math.min(6,Math.floor(len/3)),Math.min(10,h-10))
            if(loft && h>31)screen(t,h-14,4,7)
          }
          else if(door){
            block(-7,1,14,15,CINNABAR[2],ink)
            for(let i of [-4,4]) {
              screen(i,8,2,6)
              beam(i-1,5,i+1,5,light)
            }
            beam(0,1,0,15,ink)
            if(h>=23){
              block(-6,17,12,4,PATINA[1],GOLD[3])
              for(let i of [-4,0,3])beam(i,18,i+1,20,GOLD[5])
            }
          }
        }
        for(const t of [-len+1,len-1,...(side?[0]:[-8,8])]){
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
            if(len>12)for(const t of [-Math.round(len*.45),Math.round(len*.45)]){
              arch(t,7,4,Math.min(7,h-10))
              if(loft&&h>30)arch(t,h-14,3,6)
            }
          }else if(door){
            arch(0,1,6,Math.min(12,h-5),true)
            if(loft&&h>33)arch(0,h-14,4,7)
          }
        }
        for(const t of [-len+2,len-2,...(side&&len>=15?[0]:[])])column(t,height-1)
        block(-len-1,height-3,2*len+2,3,trimTone,IVORY[1])
        beam(-len-2,height-1,len+2,height-1,cap)
      }
      if(!side && !open && door){
        for(let z=0;z<3;z++){
          line([-7,b+5-2*z,z],[7,b+5-2*z,z],IVORY[1])
          line([-7,b+5-2*z,z+1],[7,b+5-2*z,z+1],IVORY[5])
        }
      }
    }
    if(sahel){
      // A sunlit terrace with a thick rim, raised corner caps and shade cloth.
      s.exposed=true
      const H=height+1
      poly([[-a,-b,H],[a,-b,H],[a,b,H],[-a,b,H]],CLAY[4],CLAY[1])
      for(let j=-b+1;j<b-1;j++){
        line([-a+1,j,H],[a-1,j,H],CLAY[j%4?5:4])
      }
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
        for(const i of [-w,w])for(const j of [-l,l]){
          line([i,j,H],[i,j,z+1],wood)
          line([i-1,j,H],[i-1,j,z+1],ink)
        }
        s.exposed=true
        for(let i=-w;i<=w;i++){
          const dip=Math.round(3*(1-(i/w)**2))
          const band=(i+w)%7
          const c=band<2?IVORY[6]:shade[3+Number(band===3)]
          line([i,-l,z-dip],[i,l,z-dip],c)
          line([i,l,z-dip],[i,l,z-dip-3],band<2?sun:shade[1])
          line([i,l,z-dip-4],[i,l,z-dip-4],ink)
        }
        for(let k=0;k<4;k++)line([w,-l,z-k],[w,l,z-k],shade[4-k])
        line([-w,-l,z],[-w,l,z],light)
        s.exposed=false
      }
      for(let i of [-a+1,a-1])for(let j of [-b+1,b-1]){
        const [px,py]=at(i,j,H)
        s.poly([[px-3,py],[px-1,py-8],[px+1,py-8],[px+2,py]],CLAY[3],CLAY[1])
        s.line(px-1,py-7,px-2,py-1,CLAY[6])
        s.rect(px-1,py-9,3,3,IVORY[6])
      }
      if(smoke) chimney(u+b-4,y-b/2-height+1,Math.round(pitch*.8)+6)
    }else{
      const A=a+(jade?7:4), B=b+(jade?7:4)
      const roofline=(i,j)=>{
        const t=Math.abs(i/A), v=Math.abs(j/B)
        return h+rise*(jade?(1-t)**1.57:1-t)+(jade?Math.round(v**4*(4+t*t*6)):0)
      }
      if(smoke)chimney(u+b-5,y-b/2-h+1,rise+7)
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
      // Draw a continuous surface between curved courses so there are no gaps.
      s.exposed=true
      for(let i=0;i<A;i++){
        for(let j=-B;j<B;j++){
          const q=(k,t)=>[k,t,roofline(k,t)]
          const band=(j+B)%4
          const weathering = (Math.floor(i/4)*34+Math.floor(j/4)*61+id*13)%6
          const tone=Math.max(1,Math.min(6,[2,3,4,3][band]+(mirror?1:0)+(i%4===0?-1:0)+(weathering===1?1:0)))
          const fill=roof[tone]
          poly([q(i,j),q(i,j+1),q(i+1,j+1),q(i+1,j)],fill,fill)
        }
      }
      for(let j=-B;j<B;j++){
        const z=roofline(A,j)
        for(let k=0;k<5;k++)line([A,j,z-k],[A,j+1,roofline(A,j+1)-k],[roof[5],roof[2],jade?GOLD[4]:IVORY[5],wood,ink][k])
        for(let k=0;k<4;k++)line([0,j,roofline(0,j)+k],[0,j+1,roofline(0,j+1)+k],[ink,roof[3],roof[5],jade?GOLD[6]:roof[6]][k])
        if((j+B)%4===2){
          const [dx,dy]=at(A,j,z)
          s.dot(dx,dy+1,light)
        }
      }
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
    }
    s.flip=1
  }

  function pagoda(x,y,w,h,tone){
    s.exposed=true
    for(let i=-w;i<=w;i++){
      const n=Math.abs(i)/w
      const high=y-h*(1-n)**1.6-n**5*6
      const low=y+5-10*n**3
      for(let j=Math.round(high);j<=Math.round(low);j++){
        let band=(i<0?4:2)+(Math.abs(i)%4===1?1:0)-(j%5===0?1:0)
        if(j===Math.round(high))band=5
        s.dot(x+i,j,tone[band])
      }
      s.dot(x+i,low,ink);s.dot(x+i,low-1,GOLD[5])
      s.dot(x+i,low-2,tone[2])
    }
    for(const dir of [-1,1]){
      s.line(x+dir*w,y-5,x+dir*(w+3),y-10,ink)
      s.dot(x+dir*(w+2),y-10,light)
    }
    s.exposed=false
    s.ellipse(x,y-h,2,3,GOLD[4]);s.dot(x-1,y-h-1,GOLD[6])
  }

  function tower(x,y,r,h,roof,beacon=false){
    if(fjord){
      timberTower(x,y,r,h,roof===undefined?SLATE:roof,beacon)
      return
    }
    const stone=sahel?CLAY:(jade?PEARL:IVORY)
    const v=y-h
    let ledge=0
    for(let z=0;z<h;z++){
      const w=Math.round(r*(1-z/(h*(sahel?3:5))))
      ledge=w
      const brick=(beacon && !sahel && !jade && Math.floor((z+2)/16)%2===1)?BRICK:stone
      for(let i=-w;i<=w;i++){
        const edge=Math.abs(i), lightSide=i<0
        const py=y-z+Math.round((w-edge)*.48)
        let band=lightSide?5:3
        if(z%5===0 || random()<.06)band--
        if(edge===w)band=0
        if(i===-1)band=6
        if(i===0)band=2
        if(!sahel && (i+Math.floor(z/5)*4)%9===0 && z%5>0)band--
        s.dot(x+i,py,brick[Math.max(0,band)])
      }
    }
    for(let z=4;z<h-3;z+=sahel?14:21){
      const w=Math.round(r*(1-z/(h*(sahel?3:5))))
      for(let d of [-1,1]){
        const py=y-z+Math.round(w*.48)
        for(let k=0;k<5;k++)s.line(x,py-k,x+d*w,y-z-k,[ink,trim[1],trim[3],sun,light][k])
        if(z+12>=h) continue
        const px=x+d*Math.round(w*.56), top=py-13-Math.round(w*.25)
        s.rect(px-2,top,5,10,ink)
        s.rect(px-1,top+1,2,7,0xe58142)
        s.line(px-1,top+2,px-1,top+6,0xffde73)
        window(px-1,top+4)
      }
      if(jade && z>7 && z<h-9)pagoda(x,y-z-3,w+5,9,PATINA)
    }
    const w=ledge+4
    if(sahel){
      for(const side of [-1,0,1]){
        const u=x+side*(ledge-1), base=y+(side?1:Math.round(r*.45))
        s.poly([[u-3,base],[u-1,v-13],[u+2,v-13],[u+4,base]],CLAY[side>0?2:4],CLAY[1])
        s.line(u-2,base-1,u,v-13,CLAY[6])
        for(let z=6;z<h;z+=10){
          s.rect(u-3,base-z,6,3,ink);s.rect(u-3,base-z,3,1,sun)
        }
      }
    }
    s.rect(x-w+1,v-15,w*2-1,19,ink)
    for(let i=-w+2;i<w-3;i+=5){
      s.rect(x+i,v-13,3,14,beacon?0xffab3d:0x405159)
      s.rect(x+i,v-11,2,9,beacon?0xfffa99:0x76aaa3)
      s.line(x+i+3,v-14,x+i+3,v+1,sahel?sun:IVORY[4])
      if((i+w)%10===2)window(x+i,v-6)
    }
    for(let d of [-1,1]){
      for(let k=0;k<4;k++)s.line(x,v+6-k,x+d*(w+2),v-k,[ink,trim[2],trim[4],light][k])
    }
    if(jade){
      pagoda(x,v-15,w+7,17,PATINA)
      lantern(x-w+1,v-7,true)
      lantern(x+w-1,v-7,true)
    }else if(sahel){
      s.rect(x-w-2,v-21,w*2+5,8,ink)
      s.rect(x-w-1,v-21,w*2+3,6,CLAY[4])
      for(let i=-w+1;i<w;i+=5){
        s.rect(x+i,v-23,4,9,CLAY[3]);s.rect(x+i,v-25,3,3,light)
        s.dot(x+i+1,v-18,INDIGO[3]);s.dot(x+i+2,v-17,IVORY[6])
      }
      s.line(x-w-2,v-15,x+w+2,v-15,sun)
    }else{
      s.exposed=true
      const top=beacon?BRICK:PATINA
      const y0=v-15
      for(let i=-w-3;i<=w+3;i++){
        const t=Math.abs(i/(w+3)), py=Math.round(y0-16*(1-t))
        for(let j=py;j<=y0;j++)s.dot(x+i,j,top[(i<0?4:2)+(i%3===0?1:0)-(j%4===0?1:0)])
        s.dot(x+i,py-1,ink);s.dot(x+i,py,top[6])
      }
      s.line(x-w-3,y0,x+w+3,y0,light)
      s.line(x-w-3,y0+1,x+w+3,y0+1,ink)
      s.exposed=false
      s.ellipse(x,y0-16,2,2,GOLD[5])
    }
  }
  return {house,tower,pagoda,trim}
}
