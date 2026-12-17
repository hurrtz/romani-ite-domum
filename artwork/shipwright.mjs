// The moulds and the planking share their transverse sections. Leave
// each frame open in the middle until the crossbeams support a deck.
const night=0x291e32,tar=0x4c2632,yew=0x74332a,oak=0xb75c31,sun=0xf4ae55,wax=0xffe496
const grain=[night,yew,oak,0xda843b,sun,wax]
export const span=(f,a,b)=>Math.max(0,Math.min(1,(f-a)/(b-a)))
const pix=([x,y])=>[Math.round(x*2),Math.round(y*2)]
const shift=([x,y],dy)=>[x,y+dy]
const lerp=(a,b,t)=>a.map((x,i)=>x+(b[i]-x)*t)

// Draw a timber with its bright edge towards the light. The highlight is
// independent of which end of the piece was used as the pivot.
function spar(s,a,b,r=2){
  const [x,y]=pix(a),[u,v]=pix(b)
  const l=Math.max(1,Math.hypot(u-x,v-y))
  const sign=(u-x)*.8-(v-y)*.6>=0?1:-1
  const dx=(v-y)/l*sign,dy=(x-u)/l*sign
  const p=(x,y,j)=>[Math.round(x+dx*j),Math.round(y+dy*j)]
  const ring=[p(x,y,-r),p(u,v,-r),p(u,v,r),p(x,y,r)]
  s.poly(ring,oak,night)
  for(const [j,c] of [[-r,night],[-r+1,yew],[r-1,sun],[r,night]]){
    s.line(...p(x,y,j),...p(u,v,j),c)
  }
  s.dot(...p(x,y,0),tar)
  s.dot(...p(u,v,0),wax)
}

export function backbone(s,at,plank,edge,size,f){
  const stop=Math.round(size*(span(f,0,.085)*2-1))
  const spine=u=>at(u*.84,0,1.5+size*.06*(u/size)**4)
  // Scarf joints along the keel, fore and aft posts.
  s.fine(()=>{
    for(let i=-size;i<stop;i+=18){
      const a=spine(i), b=spine(Math.min(i+18,stop))
      spar(s,a,b,4)
      s.line(...pix(shift(a,-1)),...pix(shift(b,-1)),sun)
      s.line(...pix(shift(a,-1)),...pix(shift(a,1)),tar)
    }
    for(const d of [-1,1]){
      const e=span(f,.085,.132)
      if(!e)break
      const root=spine(d*size)
      const top=lerp(root,shift(edge(d*size,d,6),-3),e)
      spar(s,root,top,4)
      s.line(...pix(shift(top,-.5)),...pix(shift(top,1)),sun)
    }
  })
  // Fit the planks along the inner face before covering the near ribs.
  const inside=span(f,.34,.69)*24
  for(let j=0;j<inside;j++){
    const r=j/24,v=(j+1)/24
    const end=Math.round(size*(2*Math.min(inside-j,1)-1))
    for(let i=-size;i<end;i++){
      const colour=j%4===0?tar:grain[1+Math.floor((i+size+j*7)/18)%2]
      s.poly([plank(i,r,-1),plank(i+1,r,-1),plank(i+1,v,-1),plank(i,v,-1)],colour)
    }
  }
  s.fine(()=>{
    for(let i=-size+6,n=0;i<size-4;i+=10,n++){
      const position=n/13
      const rise=span(f,.1+position*.26,.147+position*.26)
      if(!rise)break
      const root=spine(i)
      for(const d of [-1,1]){
        const first=plank(i,.045,d)
        spar(s,root,lerp(root,first,Math.min(rise*4,1)),3)
        const turn=span(rise,.25,1)
        if(!turn)continue
        const part=plank(i,Math.min(.4,turn),d)
        spar(s,first,part,3)
        if(turn>.4)spar(s,part,plank(i,turn,d),3)
        if(turn>=1){
          const tip=edge(i,d,9)
          spar(s,plank(i,1,d),tip,2)
          s.dot(...pix(shift(tip,-.5)),wax)
        }
      }
      const tie=span(f,.51+position*.225,.55+position*.225)
      if(tie){
        const p=edge(i,-1)
        spar(s,p,lerp(p,edge(i,1),tie),2)
      }
    }
  })
}

// Step each spar about its heel, hauling against a short raised post.
// The temporary tackle comes off once the permanent stays can be set.
export function stepMast(s,at,u,base,head,f){
  const pitch=.42+f*(Math.PI*.5-.42),reach=head-base
  const foot=at(u,0,base)
  const top=at(u-Math.cos(pitch)*reach,0,base+Math.sin(pitch)*reach)
  const point=at(u+12,0,base+35)
  s.fine(()=>{
    spar(s,foot,point,2)
    s.line(...pix(top),...pix(point),tar)
    s.line(...pix(shift(top,-.5)),...pix(shift(point,-.5)),sun)
    s.line(...pix(point),...pix(at(u+23,4,base+2)),tar)
    spar(s,foot,top,4)
    for(let j=8;j<reach;j+=19){
      const [x,y]=pix(lerp(top,foot,j/reach))
      const dx=Math.round(4*Math.sin(pitch)),dy=Math.round(4*Math.cos(pitch))
      s.line(x-dx,y+dy,x+dx,y-dy,night)
      s.line(x-dx,y+dy+1,x+dx,y-dy+1,sun)
    }
    s.ellipse(...pix(top),4,4,night)
    s.ellipse(...pix(top),2,2,sun)
    s.dot(...pix(shift(top,-.5)),wax)
  })
  return top
}
