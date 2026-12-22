import {worker,grip,complexion,poses} from './stage.mjs'
import {apple} from './harvest.mjs'
import {cultures,staged} from './identity.mjs'
import {kinds} from './carriers/wardrobe.mjs'

// Local joint tracks for work at a fixed station. The near hand is the
// pivot of the handle. Each second grip lies along the same shaft.
const ink=0x362134, sun=0xffc471, wood=0xb8753b
const round=Math.round
const roles=[6,9,7,4,5,7,8,21]
const places=['claypit','potter','saltern','dairy','cheese','orchard','press','kitchen']

function shaft(s,[x,y],[u,v],tone=wood,rim=ink,glint=sun){
  for(const [a,b] of [[-1,0],[1,0],[0,-1],[0,1]])s.line(x+a,y+b,u+a,v+b,rim)
  s.line(x,y,u,v,tone)
  s.line(x-1,y,u-1,v,glint)
}

function work(s,id,n,f){
  const beat=f*Math.PI/4,h=round(Math.cos(beat)*3),k=round(Math.sin(beat)*3)
  const pose={lean:1,dip:0,nod:0,sit:false,raised:false}
  let draw=()=>{}
  const arms=(near,far,lean,dip,nod=0,sit=false,raised=false)=>{
    Object.assign(pose,{near,far,lean,dip,nod,sit,raised})
  }
  switch(id){
    case 0:{
      // Approach the earth, lean onto the spade, then tip the wet clay.
      const lean=[0,2,4,4,3,2,1,-1][f],depth=[0,0,2,3,2,1,0,0][f]
      const x=[3,5,7,7,6,6,5,3][f],y=[-18,-16,-13,-10,-11,-13,-16,-19][f]
      const tip=[x+[15,13,9,7,11,15,17,15][f],[-10,-4,0,2,0,-6,-12,-15][f]]
      const b=[round(x*.55+tip[0]*.45),round(y*.55+tip[1]*.45)]
      arms([x,y],b,lean,depth,depth>0?1:0,false,true)
      const [u,v]=tip
      draw=()=>{
        shaft(s,[x,y],tip)
        s.poly([[u-5,v-2],[u-1,v-5],[u+2,v-2],[u+2,v],[u,v+2],[u-2,v+2]],0x687686,ink)
        s.line(u-4,v-2,u-1,v-4,0xdbe3e1)
        if(f>=4&&f<7){
          s.ellipse(u-1,v-3,4,2,0x79322c)
          s.ellipse(u-2,v-4,3,2,0xc3562a)
          s.line(u-4,v-5,u-2,v-6,0xffac64)
        }
      }
      break
    }
    case 1:
      // Sitting forward over the wheel. The clay fills the gap between palms.
      arms([10+round(k/3),-10+h],[16,-11+h],2+round(k/3),3,1,true)
      break
    case 2:{
      // A low sweeping stroke draws salt onto a crystal bank.
      const x=5+h, y=-12+round(k*.5), end=[x+14+h,round(k*.5)-1]
      arms([x,y],[x+6,y+5],1+round(h*.75),1+round(k*.5),1)
      draw=()=>{
        shaft(s,[x,y],end)
        const [u,v]=end
        shaft(s,[u-6,v+1],[u+6,v-3])
        for(let i=0;i<5;i++){
          s.line(u-6+i*3,v+1-i,u-5+i*3,v+3-i,ink)
          s.dot(u-6+i*3,v+2-i,0xdee3bc)
        }
      }
      break
    }
    case 3:{
      // A stool, low hands alternating at the pail.
      arms([10,-9+round(k*.65)],[13,-9-round(k*.65)],2+round(h*.34),3,1,true)
      break
    }
    case 4:{
      // Rotate a long curd knife through the vat.
      const tip=[19+h,-11+round(k/3)]
      arms([7,-18+round(k/2)],[12+round(h/3),-15+round(k/2)],1+round(k*.5),0,1,false,true)
      draw=()=>{
        shaft(s,pose.near,tip)
        s.line(tip[0]-1,tip[1],tip[0]+2,tip[1],0xffedb5)
      }
      break
    }
    case 5:{
      // Reach, pluck, bring the fruit to the basket.
      const a=[10,10,11,12,11,10,9,9][f],b=[-16,-20,-25,-27,-25,-22,-18,-15][f]
      arms([a,b],[8,-13],round(1-k*.35),round(-k*.35),0,false,true)
      if(f>=3 && f<=6)draw=()=>apple(s,a+2,b-2)
      break
    }
    case 6:{
      // The press turns around a vertical post. The bar projects
      // wider at its two extremes and passes behind the screw.
      const x=9+h*2, y=-18+round(k*.7)
      arms([x-2,y+2],[x+2,y],round(h*.7),round(k*.44),1,false,true)
      draw=()=>shaft(s,[x-4,y+2],[24,-21])
      break
    }
    case 7:{
      // Spoon dips and comes up over the fire.
      const a=[7,-17+round(k*.7)],tip=[20+h*1.5,-17+k]
      arms(a,[11,-14],1+round(h*.67),0,1,false,true)
      draw=()=>{
        shaft(s,a,tip,0xbe6421,ink,0xfbc972)
        s.ellipse(...tip,4,2,ink);s.ellipse(tip[0],tip[1]-.5,3,1,0xff9137)
        s.ellipse(tip[0]-1,tip[1]-1,1,1,0xfde49e)
      }
      break
    }
  }
  worker(s,n,roles[id],0,poses.stir,f,false,pose)
  draw()
  if([0,2,4,6,7].includes(id)){
    grip(s,pose.near,complexion(n,roles[id]))
  }
}

export function harvestWorkers(s){
  for(let slot=0;slot<cultures;slot++)for(let id=0;id<8;id++)for(let f=0;f<8;f++){
    s.frame(64+slot*64+id*8+f)
    s.trade=kinds[places[id]][0]
    work(s,id,staged(slot),f)
  }
}
