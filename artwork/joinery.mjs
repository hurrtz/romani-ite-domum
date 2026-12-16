import {palette,tint,rnd,pick} from './pixels.mjs'

// A wall is in its own local space. One projected pace is two pixels along
// either isometric axis. The threshold is raised by two pixels above ground.
const iron=palette('292235 4a3641 755551 b59775 ebce8a')
const oak=palette('342334 572e30 773d32 995237 b86c3b dc944a fbd47a')
const indigo=palette('211f37 272341 392c5f 443982 4d4fa5 798cd4 b4bff3')
const china=palette('382039 632033 922536 ac3935 d65732 f88a46 ffba67')
const blue=palette('172334 143646 18505a 236962 357f77 62bfa2 bbebbc')
const stone=palette('47333f 704b45 996858 c69469 dfb67a f8db9c fff3c8')
const panes=palette('332334 703a39 ac4d34 e58142 e79845 ffde73 fff6b5')
const ink=iron[0]

export function joinery({beam,block,glow,bright,id,nation}) {
  const offset=bright?0:-1
  const trim=[stone,indigo,blue,china][nation]
  const doors=[oak,indigo,oak,china][nation]
  const toe=bright?stone:iron
  function arch(i,w) {
    return Math.round(Math.sqrt(Math.max(w*w-i*i,0))*.78)
  }

  function entrance(length,h) {
    const w=Math.min(9,length-5), top=Math.min(34,h-4)
    const curved=nation===0
    const cap=(i)=>top+(curved?arch(i,w)-arch(0,w):0)
    const post=curved?stone:nation===1?oak:trim
    // Recessed planks sit underneath the arch, with a little light falling
    // across one side. Continue the shadow around the hinges and sill.
    block(-w-1,1,2*w+2,cap(w)+1,ink)
    for(let i=1-w;i<w;i++){
      const end=cap(i)
      const n=(i+w)%4
      const value=4+offset-(i>0?1:0)
      const plank=n===0?doors[1]:doors[value+(n===1?1:0)]
      beam(i,2,i,end,ink)
      if(!i || i===1-w)continue
      beam(i,4,i,end-2,plank)
      beam(i,3,i,5,doors[Math.max(1,value-1)])
      beam(i,end-4,i,end-2,doors[Math.max(1,value-1)])
      if(n===1)beam(i,7,i,rnd(9,17),tint(plank,17))
    }
    for(const dir of [-1,1]){
      const x=w*dir
      block(x-1,1,2,cap(w),post[3+offset],post[1])
      beam(x-1,3,x-1,cap(w),post[5+offset])
      beam(x+1,2,x+1,cap(w),post[2])
      block(x-2,0,4,4,post[3+offset],ink)
      beam(x-2,4,x+2,4,post[5+offset])
      if(curved){
        for(let z=6;z<cap(w)-1;z+=6){
          beam(x-1,z,x+1,z,post[2])
          beam(x-1,z-1,x+1,z-1,post[5+offset])
        }
      }
      for(const z of [8,cap(w)-4]){
        const end=(w-2)*dir
        beam(end,z-1,dir*3,z-1,doors[1])
        beam(end,z,dir*2,z,ink)
        beam(end,z+1,dir*3,z+1,iron[2])
        for(let i of [3,w-3])beam(i*dir,z+1,i*dir,z+1,iron[4])
      }
      // Brass knocker and backing plate.
      block(dir*3-1,13,2,3,iron[1],ink)
      beam(dir*3-1,14,dir*3+1,14,0xd78d3a)
      beam(dir*3-1,15,dir*3,15,0xffdb62)
    }
    if(curved){
      for(let i=-w-1;i<=w+1;i++){
        const end=cap(i)
        beam(i,end,i,end+3,post[i%4===0?2:4+offset])
        if(i%4!==0)beam(i,end+2,i,end+3,post[5+offset])
        beam(i,end-1,i,end-1,post[1])
      }
      block(-1,top-1,2,4,post[5],post[2])
      beam(-1,top+3,1,top+3,post[6])
    }else{
      block(-w-3,top-1,w*2+6,3,post[3],ink)
      beam(-w-3,top+2,w+3,top+2,post[6])
      if(nation===3) {
        for(const x of [-4,4])pane(x,19,3,top-22,'lattice',false)
        if(h>top+7) {
          block(-6,top+2,12,4,blue[1],stone[4])
          for(const x of [-4,0,3])beam(x,top+3,x+1,top+5,stone[6])
        }
      } else {
        for(let i=1-w;i<w;i+=4)beam(i,top,i+1,top+1,nation===1?stone[6]:post[4])
      }
    }
    beam(-w,2,w,2,iron[1])
    beam(-w,3,w,3,toe[4])
  }

  function pane(t,z,w,h,kind='shutter',sill=true) {
    if(h<4)return
    const archway=kind==='arch', screen=kind==='lattice'
    const facing=archway?stone:oak
    const crest=z+h
    const top=(i)=>crest+(archway?arch(i,w)-arch(0,w):0)
    for(let i=-w;i<=w;i++){
      const stop=top(i)
      beam(t+i,z,t+i,stop,ink)
      if(i && Math.abs(i)<w){
        const shade=Number(i<0)+Number(Math.abs(i)===w-1)
        beam(t+i,z+1,t+i,stop-1,panes[Math.max(2,4-shade)])
        if(!screen||i%3!==0){
          if(stop>z+4)beam(t+i,z+2,t+i,stop-2,panes[5-shade])
          if(stop>z+6 && i===1)beam(t+i,z+3,t+i,z+5,panes[6])
        }else beam(t+i,z+1,t+i,stop-1,oak[1])
      }
      beam(t+i,stop,t+i,stop+1,facing[i%3===0?2:4+offset])
    }
    glow(t+Math.max(1,w-2),z+Math.max(2,Math.floor(h*.38)))
    beam(t,z,t,crest-1,ink)
    if(screen){
      for(let i=3;i<h-1;i+=4)beam(t-w,z+i,t+w,z+i,oak[1])
    } else {
      const rail=z+Math.floor(h*.52)
      beam(t-w,rail,t+w,rail,ink)
    }
    for(const dir of [-1,1]){
      const x=t+w*dir
      beam(x+dir,z-1,x+dir,top(w),facing[3+offset])
      beam(x+dir,z,x+dir,z+4,facing[5+offset])
      if(kind==='shutter'&&w>=4){
        const dark=dir<0
        block(x+(dark?-4:1),z,3,h,trim[3+offset],ink)
        beam(x+dir*2,z+2,x+dir*2,crest-1,trim[5+offset])
        for(let k=3;k<h;k+=5)beam(x+dir,k+z,x+dir*4,k+z,trim[1])
      }
    }
    if(sill){
      beam(t-w-2,z-3,t+w+2,z-3,ink)
      beam(t-w-2,z-2,t+w+2,z-2,facing[3+offset])
      beam(t-w-2,z-1,t+w+2,z-1,facing[5+offset])
    }
  }

  function store(length,height,side){
    const burnt=[7,21,24,28,30,41,47].includes(id)
    const dark=burnt?0x49232a:0x372632
    const shelf=Math.floor(height*.45)
    block(-length+1,3,length*2-2,height-5,dark)
    for(let z=height-6;z>5;z-=5){
      beam(-length+1,z,length-1,z,burnt?0x622827:0x4c3032)
      const x=rnd(-length+3,length-6)
      beam(x,z-2,Math.min(x+5,length-2),z-2,0x563532)
    }
    for(const z of [5,shelf]){
      for(let x=-length+3;x<length-6;){
        const c=pick([oak,oak,trim,stone])
        if((x+z+id)%3===0 || burnt && side && z===shelf) {
          const y=z+rnd(3,5)
          block(x,z+1,4,y-z,c[2],ink)
          beam(x+1,z+2,x+1,y,c[4])
          beam(x+1,y,x+3,y,c[3])
          beam(x+1,y+1,x+3,y+1,c[4])
          x+=6
        }else{
          const w=Math.min(length-x-2,rnd(6,9))
          block(x,z+1,w,6,c[2],ink)
          beam(x+1,z+2,x+w-1,z+6,c[3])
          beam(x+1,z+6,x+w-1,z+6,c[4])
          x+=w+1
        }
      }
      block(-length+1,z-2,2*length-2,2,oak[2],ink)
      beam(-length+2,z,length-2,z,oak[4+offset])
    }
    for(const f of [-1,1]){
      const end=(length-2)*f
      for(let i=0;i<4;i++)beam(end,height-14+i,end-11*f,height-3+i,[ink,oak[2],oak[4+offset],ink][i])
    }
    if(side && !burnt){
      // A glazed vent lets daylight through the far wall of the bay.
      const x=Math.floor(length*.47)
      pane(x,height-13,4,7,'lattice')
    }
    block(-length+1,height-4,2*length-2,3,oak[2],ink)
    for(let t=-length+3;t<=length-3;t+=6){
      beam(t,height-5,t,height-2,oak[3])
      beam(t+1,height-5,t+1,height-2,oak[4])
    }
  }
  return {entrance,pane,store}
}
