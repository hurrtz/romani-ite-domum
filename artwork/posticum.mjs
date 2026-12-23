import {tint} from './pixels.mjs'

// The far side of a Roman building has no door. A brick parapet closes the
// lower part of the opening, a wooden lattice the upper part, and a masonry
// bench with a few jars stands before it (2026-12-23). No flower boxes.
const ink=0x2f2028,wood=0x7a4f3c,brick=0xb0573a,mortar=0x8a4531,stone=0xdcc59a,edge=0xf0dfb8,side=0xb5946c

export function lattice(s,at,w,h,n,window){
  const sill=Math.floor(h*.5)
  const bar=(x,y,u,z,c)=>s.stroke(...at(x,y),...at(u,z),c)
  for(let i=-Math.floor(w);i<=w;i+=.5){
    bar(i,1,i,h,ink)
    if(Math.abs(i)>w-1)continue
    for(let z=1.5;z<sill;z+=.5){
      const row=Math.floor(z/1.5),joint=z%1.5===0||(Math.round(i*2)+row*3)%7===0
      s.speck(...at(i,z),joint?mortar:tint(brick,((row*31+Math.floor(i/3.5)*17)%5)*7-14))
    }
    s.illuminated(()=>{
      for(let z=sill+2;z<h-1.5;z+=.5){
        const k=Math.round(i*2),m=Math.round(z*2)
        if((k+m)%6!==0&&(k-m+600)%6!==0)s.speck(...at(i,z),0xecac61)
      }
    })
    for(let z=sill+2;z<h-1.5;z+=.5){
      const k=Math.round(i*2),m=Math.round(z*2)
      if((k+m)%6===0||(k-m+600)%6===0)s.speck(...at(i,z),wood)
    }
  }
  for(const [z,c] of [[sill,ink],[sill+.5,stone],[sill+1,edge],[sill+1.5,ink],[h-1.5,ink],[h-1,wood],[h-.5,wood]])bar(-w-1,z,w+1,z,c)
  window(...at(0,h*.75))
}

// The other four peoples close the far side with what their walls are made
// of, and leave one small opening without glass (2026-12-23): mud brick with
// three wooden bars, upright planks with a sliding board, a paper lattice in
// a red frame, a wattle hurdle with a gap under the eaves.
export function blind(s,at,w,h,n,window){
  const people=s.culture??n
  const bar=(x,y,u,z,c)=>s.stroke(...at(x,y),...at(u,z),c)
  const edges=[,[0x5a3423,0xdca568],[0x241418,0x7d5138],[0x571a22,0xb23c38],[0x35231c,0x8a5a38]][people]
  // The opening: half its width, its lower edge and its height.
  const [half,low,tall]=[,[3,.56,6],[2.5,.6,5],[w-2,.45,h*.55-2],[2.5,.62,4.5]][people]
  const sill=Math.floor(h*low),head=Math.min(h-2,sill+Math.floor(tall))
  for(let i=-Math.floor(w);i<=w;i+=.5){
    bar(i,1,i,h,ink)
    if(Math.abs(i)>w-1)continue
    for(let z=1.5;z<h-1;z+=.5){
      const k=Math.round(i*2),m=Math.round(z*2)
      let c
      if(people===1){
        const row=Math.floor(m/4)
        c=m%4===0||(k+row*5+80)%10===0?0xa8713d:tint(0xc98f55,((row*31+Math.floor((k+row*5+80)/10)*17)%5)*6-12)
      }else if(people===2){
        const plank=Math.floor((k+60)/5)
        c=(k+60)%5===0?0x2c1a1b:tint(0x5e3d2e,((plank*13)%4)*8-12+(m*7+plank*5)%11%3*4)
      }else if(people===3)c=m%7===0?0x4a1a20:tint(0x7f2f2e,(k+60)%4*5-6)
      else{
        // Withies pass before one stake and behind the next.
        const stake=Math.floor((k+62)/6),over=(stake+Math.floor(m/2))%2
        c=(k+62)%6<1&&!over?0x5b3b27:m%2?tint(0x9a6b41,over?14:-22):0x4b3022
      }
      s.speck(...at(i,z),c)
    }
  }
  for(let i=-half;i<=half;i+=.5)for(let z=sill;z<=head;z+=.5){
    const k=Math.round(i*2),m=Math.round((z-sill)*2)
    const rim=Math.abs(i)>=half-.4||z===sill||z===head
    const cross=people===1?k%4===0:people===3?(k+60)%4===0||m%5===0:people===2&&i<-.5
    if(rim)s.speck(...at(i,z),edges[0])
    else if(cross)s.speck(...at(i,z),people===2?tint(edges[1],-18):people===3?0x7a2a2a:0x6b432b)
    else s.illuminated(()=>s.speck(...at(i,z),people===3?0xeed9a4:0xd9964f))
  }
  bar(-half-.5,sill-.5,half+.5,sill-.5,edges[1])
  for(const [z,c] of [[h-1.5,ink],[h-1,edges[1]],[h-.5,edges[1]]])bar(-w-1,z,w+1,z,c)
  window(...at(0,(sill+head)*.5))
}

// What the bench is made of, its front, its top, its joints and the clay of
// the pots on it: masonry, mud brick, two kinds of planks, split logs.
const benches=[
  {rim:edge,front:side,top:stone,joint:0x94745a,clay:[0xc0663a,0xb35a34,0xcb7a48]},
  {rim:0xe2b174,front:0xb87c46,top:0xd59e60,joint:0x96602f,clay:[0xb8562f,0xa84a2a,0xd08a4f]},
  {rim:0xa06d47,front:0x5d3c2c,top:0x8a5c3e,joint:0x35211d,clay:[0x6f625c,0x80533a,0x5d5450]},
  {rim:0xc0483f,front:0x7a2a2a,top:0x9c5a3c,joint:0x4a1a20,clay:[0x6d4a35,0x4f7a63,0x8a5a3a]},
  {rim:0xc08a55,front:0x7c5134,top:0xa57445,joint:0x4b3022,clay:[0x5f4a40,0x8a5638,0x6b4e3e]}
]
export function bench(s,door,w,slope,people=0){
  const {rim:edge,front:side,top:stone,joint,clay:[tallest,taller,low]}=benches[people]
  const at=(u,z,d=0)=>door(u+d,z-d*(.5+slope))
  const line=(u,z,v,y,c,d=0)=>s.stroke(...at(u,z,d),...at(v,y,d),c)
  const rim=w+1,ledge=4,depth=4
  s.poly([at(-rim,-1,0),at(-rim,ledge,0),at(-rim,ledge,depth),at(-rim,-1,depth)],edge,ink)
  for(let u=-rim;u<=rim;u+=.5)line(u,-1,u,ledge,u===-rim||u===rim?ink:side,depth)
  for(const z of [-1,1.5])line(-rim,z,rim,z,z<0?ink:joint,depth)
  for(let u=-rim+3;u<rim;u+=5)line(u,1.5,u,ledge,joint,depth)
  s.poly([at(-rim,ledge,0),at(rim,ledge,0),at(rim,ledge,depth),at(-rim,ledge,depth)],stone,ink)
  line(-rim+.5,ledge-.5,rim-.5,ledge-.5,edge,depth)
  // Two jars and a lidded pot in fired clay.
  const jar=(u,tall,wide,clay)=>{
    const [a,b]=at(u,ledge,2)
    for(let y=0;y<=tall;y+=.5){
      const t=y/tall,r=Math.round(wide*(t<.62?.45+.55*Math.sin(t/.62*1.57):t<.85?1-(t-.62)*2.7:.5)*2)/2
      for(let x=-r;x<=r;x+=.5)s.speck(a+x,b-y,Math.abs(x)===r||y===0||y===tall?ink:tint(clay,x<-r*.3?26:x>r*.4?-30:0))
    }
  }
  jar(-w*.55,9,2.5,tallest);jar(-w*.55+6,8,2.5,taller);jar(w*.6,5,2.5,low)
}
