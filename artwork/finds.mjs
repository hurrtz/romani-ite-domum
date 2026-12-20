import { Seasonal } from './winter.mjs'
import { rgba } from './source.mjs'

// A reed marsh, a ruined ferry landing and a bell garden, each with the
// same chest. The pictures come from PixelLab at the buildings' density,
// two picture pixels to a world unit (finds/manifest.json). The lid, the
// swing of the bell and the snow are composed here. The chest keeps its
// place in every setting, so the same scout reaches the lock from the
// clearing to the left of the lid. A fourth row holds the chest alone for
// the rubble of a defeated Hall.
const W=256, H=224, PIVOT=[128,170]
const s=new Seasonal(W,H,10,4,PIVOT)
const picture=(name,w,h)=>({w,h,data:rgba('finds/'+name+'.png',w,h)})
const settings=['reeds','ferry','arch'].map(n=>picture(n,W,H))
const lids=['closed','ajar','half','open'].map(n=>picture('chest-'+n,112,112))
const bell=picture('bell',64,72)
const CHEST=[78,90]                      // chest canvas in the frame
const HANG=[127.5,58.5], LOOP=[31.5,7]   // bracket under the lintel, bell loop
// Steps 0-2 closed, 3 lifting, 4 half open, 5-9 open.
const LID=[0,0,0,1,2,3,3,3,3,3]
// The bell rings as the lid lifts and settles before the scout leaves.
const SWING=[0,0,0,.2,-.16,.12,-.08,.05,-.02,0]
// Lid of the closed chest: a blanket of snow settles on it.
const lidTop=(x,y)=>y<61+Math.max(0,Math.min(12,(x-19)*.24))-Math.max(0,(x-70)*.45)

const solid=(img,x,y)=>y>=0&&img.data[(y*img.w+x)*4+3]>0
function put(img,ox,oy,mark){
  for(let y=0;y<img.h;y++)for(let x=0;x<img.w;x++){
    const n=(y*img.w+x)*4, a=img.data[n+3]
    if(!a)continue
    const u=x+ox-PIVOT[0], v=y+oy-PIVOT[1]
    if(u<-PIVOT[0]+1||v<-PIVOT[1]+1||u>=W-PIVOT[0]-1||v>=H-PIVOT[1]-1)continue
    s.exposed=mark(x,y)===1
    s.dot(u,v,img.data.readUIntBE(n,3),a)
    if(mark(x,y)===4)s.layer[(v+PIVOT[1]+s.y)*s.width+u+PIVOT[0]+s.x]=4
  }
  s.exposed=false
}
// Turn the bell about its loop. Sample the source for each target pixel so
// the swung bell keeps single pixels and no holes.
function swing(angle){
  const c=Math.cos(angle), d=Math.sin(angle)
  for(let y=0;y<bell.h+8;y++)for(let x=-8;x<bell.w+8;x++){
    const dx=x-LOOP[0], dy=y-LOOP[1]
    const sx=Math.round(LOOP[0]+dx*c+dy*d), sy=Math.round(LOOP[1]-dx*d+dy*c)
    if(sx<0||sy<0||sx>=bell.w||sy>=bell.h)continue
    const n=(sy*bell.w+sx)*4
    if(!bell.data[n+3])continue
    s.dot(Math.round(x+HANG[0]-LOOP[0])-PIVOT[0],Math.round(y+HANG[1]-LOOP[1])-PIVOT[1],bell.data.readUIntBE(n,3),bell.data[n+3])
  }
}
for(let id=0;id<4;id++)for(let step=0;step<10;step++){
  s.frame(id*10+step)
  // Snow lies on what faces the sky: the top few pixels of each stone,
  // post and tuft. The faces below keep their colour.
  if(id<3)put(settings[id],0,0,(x,y)=>[1,2,3,4,5,6].some(k=>!solid(settings[id],x,y-k))?1:0)
  if(id===2)swing(SWING[step])
  const lid=id<3?LID[step]:0
  put(lids[lid],CHEST[0],CHEST[1],(x,y)=>lid===0&&lidTop(x,y)?1:0)
}
s.winter('scaffold',2)
s.save('finds')
