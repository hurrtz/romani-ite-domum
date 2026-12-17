import {palette,tint} from './pixels.mjs'

const pane=palette('281e31 493039 743839 a55236 e58142 e79845 ffde73 fff6b5')
const sky=palette('262235 383446 4a4052 64525a 94705a d0985a ffce69')
const leaf=palette('2e2835 393738 3d543b 63843d 9baf42 d3d954')
const flowers=palette('fff2ab ffb73e ed4537 f26b75 fc9358 e594c9')
const ink=pane[0]

// Recess, glass and wood lie on the plane of the wall. The ledge projects
// outwards, so that light falls on the opposite edge of a reflected house.
export function glazier({s,at,glow,bright,id,nation,trim,stone,oak}) {
  const offset=bright?0:-1
  const mark=(a,h,b,k,c,d=0)=>s.stroke(...at(a,h,d),...at(b,k,d),c)
  const thick=(a,h,b,k,c,d=0)=>s.line(...at(a,h,d),...at(b,k,d),c)
  const spot=(t,z,c,d=0)=>s.speck(...at(t,z,d),c)
  function box(t,z,w){
    const c=nation===3?trim:oak
    const l=w-.5
    for(let i=-l;i<=l;i+=.5){
      const edge=Math.abs(i)>=l-.5
      const shadow=(i+l)%3
      const band=3+offset+Number(shadow<.5)-Number(shadow>1.5)
      mark(t+i,z-2.5,t+i,z+.5,edge?ink:c[band],2)
    }
    for(const k of [-3,.5])mark(t-l,z+k,t+l,z+k,c[1],2)
    mark(t-l,z-2,t+l,z-2,c[4+offset],2)
    mark(t-l,z,t+l,z,c[5+offset],2)
    for(let i=-l+.5;i<l;i+=.5){
      const y=z+.5+(Math.sin(i*1.6+t)+Math.cos(i+id))*.6
      const top=y+2+Math.cos(i*.8-t)
      thick(t+i,y,t+i-.5,top,leaf[1+Number(i>0)],2.5)
      mark(t+i,y,t+i+1,top-.5,leaf[3+Number(i%2===0)],2.5)
      if(i%1===0)spot(t+i-1,top,leaf[5],2.5)
      if((i+l)%2.5===1.5){
        const [x,p]=at(t+i,top,2.5)
        s.ellipse(x,p,.5,.5,flowers[(Math.floor(i+l)+id)%6])
        s.speck(x,p,0xffffa7)
        s.speck(x+.5,p+1,0x972d32)
      }
    }
  }

  return function window(t,z,w,h,kind='shutter',sill=true) {
    if(h<4)return
    const archway=kind==='arch', screen=kind==='lattice'
    const jamb=archway?stone:oak
    const rail=z+Math.floor(h*.53)
    const cap=i=>z+h-(archway?(w-Math.sqrt(Math.max(w*w-i*i,0)))*.77:0)
    const top=cap(0)
    const lozenge=nation===1 && h>=11
    const side=bright?1:-1
    const cold=sill && h>9 && id%7!==3 && (t<0 || id%3===0)
    for(let i=-w;i<=w;i+=.5){
      const stop=cap(i)
      const u=t+i
      const edge=Math.abs(i)
      const along=i*side
      const end=stop-(edge>w-.8?0:1.5)
      mark(u,z,u,stop+.5,ink)
      if(edge<w-.5){
        // A cool reflection at the head of the pane fades into the
        // warm interior below. Leave a dark return around the frame.
        for(let v=z+1;v<end;v+=.5){
          const above=(v-z)/h
          const reflection=above+.025*along
          const dim=Number(edge>=w-1.6)+Number(along<0)+Number(v>end-2 || v<z+2)
          const b=(above>.55?5:6)-dim
          const high=cold && reflection>.61
          let c=high?sky[b-Number(v>end-1)]:pane[b]
          if(reflection>.32 && reflection<.40 && edge<w-2)c=pane[7-dim]
          if(high && reflection>.79 && reflection<.86)c=tint(c,32)
          s.illuminated(()=>spot(u,v,c))
        }
        mark(u,end,u,stop-.5,pane[1])
        spot(u,z+.5,jamb[1])
      }
      mark(u,stop,u,stop+1.5,jamb[4+offset])
      mark(u,stop+1.5,u,stop+2,jamb[5+offset])
      if((i+w)%3===0)mark(u,stop,u,stop+1.5,jamb[2])
      spot(u,stop,pane[1])
    }
    // A generous mullion, fine crossbars or an inset diamond grille.
    if(lozenge){
      for(let v=z+1;v<top-.5;v+=.5)for(let i=-w+1;i<w;i+=.5){
        if(((v-z)+i)%4===0 || ((v-z)-i)%4===0)spot(t+i,v,oak[1])
      }
    }else if(screen){
      for(let x=t-w+3;x<t+w-1;x+=3)mark(x,z+1,x,top-1,oak[1])
      for(let y=z+3;y<top-1;y+=3){
        mark(t-w,y,t+w,y,ink)
        mark(t-w,y+.5,t+w,y+.5,oak[3])
      }
    }else{
      thick(t-w,rail,t+w,rail,ink)
      mark(t-w,rail+.5,t+w,rail+.5,jamb[2])
      if(h>=12)for(const d of [-1,1]){
        const x=t+d*Math.floor(w*.5)
        mark(x,z+1,x,cap(x-t)-1,jamb[1])
      }
    }
    thick(t,z,t,top-.5,ink)
    mark(t-.5*side,z+1,t-.5*side,top-1,jamb[3+offset])
    for(const dir of [-1,1]){
      const x=t+w*dir
      const end=cap(w)
      thick(x+dir,z-1,x+dir,end,jamb[3+offset])
      mark(x+.5*dir,z,x+.5*dir,end,jamb[1])
      mark(x+1.5*dir,z,x+1.5*dir,end,jamb[5+offset])
      mark(x+dir,end-1,x+dir,end+1,jamb[2])
      if(kind==='shutter'&&w>=4){
        for(let k=1;k<=4;k+=.5){
          const a=x+k*dir
          mark(a,z,a,top,k===4?ink:trim[k%1===0?2:4+offset])
        }
        for(let k=2;k<h;k+=5){
          mark(x+dir,k+z,x+dir*4,k+z,ink)
          spot(x+dir*3,k+z,0xf6ba67)
        }
      }
    }
    const p=t+Math.max(1,w-2)
    const v=z+Math.max(2,Math.floor(h*.38))
    glow(p,v)
    if(sill){
      for(let d=0;d<=1.5;d+=.5)
        thick(t-w-2,z-1,t+w+2,z-1,jamb[5+offset],d)
      for(let j=3;j>=1;j-=.5){
        const c=j===1?jamb[6]:j===3?ink:jamb[j>2?2:4+offset]
        mark(t-w-2,z-j,t+w+2,z-j,c,2)
      }
      if(w>=4 && h>=11 && t!==0 && [0,4,5,7,10,31,33,39,45,46,48,57,60,61].includes(id)){
        if(t>0 || id===4 || id===60)box(t,z,w)
      }
    }
  }
}
