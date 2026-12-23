import {actor,at,beam,sheet,shaft,rivet,ink,wood,oak,sun,light,iron,steel,silver,shine,tau,round,sin,cos,ease,mix,point} from './yard.mjs'
import {bench} from './workyard.mjs'
import {cask} from './trade-props.mjs'
import {honey,drip,gold,amber,cream} from './preserves.mjs'
import {mug,cider,meal} from './tableware.mjs'
import {wearer} from './identity.mjs'

const brass=0xed8d39,red=0xe03c27,leaf=0x6da73d

// A wine jar lies in a wooden cradle with its neck over the edge of the
// table. The bung swings aside while the cup is filled.
function amphora(s,open){
  const clay=[0x7c3f2b,0xa9583a,0xc9774a,0xe3a06a,0xf7cfa0]
  s.fine(()=>{
    const wall=u=>u<-22?3:u<-12?3+(u+22)*.35:u<16?6.5+4*Math.sqrt(Math.max(0,1-((u-1)/17)**2)):Math.max(1,9-(u-16)*.8)
    for(const x of [-13,9]){s.rect(x,-31,6,14,ink);s.rect(x+1,-30,4,12,oak);s.line(x+1,-30,x+1,-20,sun)}
    s.rect(-15,-21,34,5,ink);s.rect(-14,-20,32,3,oak);s.line(-14,-20,17,-20,sun)
    for(let u=-28;u<=26;u++){
      const h=round(wall(u)),y=-38-round(u*.18)
      s.line(u-4,y-h-1,u-4,y+h+1,ink)
      for(let v=-h;v<=h;v++){
        const d=v/Math.max(1,h)
        s.dot(u-4,y+v,clay[d<-.72?3:d<-.25?4:d<.2?3:d<.65?2:1])
      }
    }
    // Two handles from the neck to the shoulder.
    for(const [a,b] of [[-49,1],[-28,-1]]){
      s.line(-27,a+2,-20,a,ink);s.line(-20,a,-14,a+5*b+(b<0?2:0),ink)
      s.line(-26,a+3*b,-20,a+b,clay[3])
    }
    s.ellipse(-32,-33,2,5,ink);s.ellipse(-32,-33,1,4,open>.1?wood:clay[4])
    const x=round(-34-3*open),y=round(-33-10*open)
    s.ellipse(x,y,2,3,ink);s.ellipse(x,y,1,2,light)
    // A band of paint tells the year of the wine.
    s.line(3,-50,3,-29,0x8a2f2b);s.line(4,-50,4,-29,0x8a2f2b)
  })
}

// The two menus share a table, drink measure, feet and delivery route.
// Everything the inn serves comes from a different workshop.
function room(s,n,f,t,banquet){
  // Benches are the same for everybody. Only the Roman table is bare, with
  // its wine in a clay jar instead of a cask (2026-12-23).
  s.joinery=0
  const open=f>0?ease(.189,.247,t)-ease(.481,.535,t):0
  bench(s,0,-8,26,10)
  if(n===0&&wearer(n)===0){amphora(s,open);return}
  s.fine(()=>{
    s.poly([[-51,-24],[44,-24],[51,-18],[-47,-18]],0xf8e3b2,wood)
    for(let i=0;i<8;i++){
      const x=-47+12*i
      s.rect(x,-20,12,12,0xc33327)
      s.rect(x,-20,6,6,0xffd686);s.rect(x+6,-14,6,6,0xffd686)
      s.line(x+2,-18,x+2,-16,cream)
      s.line(x,-8,x+11,-8,ink);s.line(x,-9,x+11,-9,light)
    }
  })
  // A low cradle holds the tapped cask clear of the cups.
  for(const x of [-10,-2])beam(s,x,-11,4,10)
  shaft(s,[-11,-19],[3,-19])
  at(s,-4,-20,()=>cask(s))
  s.ellipse(-5,-28,5,5,wood)
  s.ellipse(-5,-28,4,4,banquet?0xf9e499:0x9b4424)
  if(banquet){
    s.ellipse(-6,-28,2,2,red);s.ellipse(-4,-28,2,2,0xce331d)
    s.line(-5,-30,-3,-32,leaf);s.dot(-7,-29,cream)
  }else{
    for(let j=0;j<4;j++)s.line(-7+j,-29,-7+j,-26,j%2?sun:gold)
    s.ellipse(-5,-30,3,1,cream);s.dot(-7,-28,shine)
  }
  shaft(s,[-10,-26],[-16,-24],brass,gold)
  s.rect(-17,-25,4,5,ink);s.rect(-16,-24,2,3,brass)
  shaft(s,[-13,-25],[-15-4*open,-29+3*open],brass,light)
  rivet(s,-13,-25)
}

function stein(s,x,y,t,banquet){
  const level=ease(.237,.507,t)
  if(!banquet){
    at(s,x,y,()=>mug(s,0,0,level),true)
    return
  }
  // Serve cider in a small handled cup beside the green flask.
  at(s,x,y,()=>{
    s.ellipse(-4,-4,2,3,ink);s.ellipse(-4,-4,1,2,light)
    s.poly([[-3,0],[-5,-8],[4,-8],[2,0]],0xa8402c,ink)
    s.line(-3,-7,-2,-2,sun);s.line(-2,-6,-1,-2,light)
    s.line(-3,-3,2,-3,0x459e92)
    s.ellipse(-1,-8,4,1,cream)
    s.line(-3,-8,2,-8,level>.2?0xea6818:wood)
    if(level>.8)s.line(-2,-8,0,-8,shine)
  })
}

function pour(s,n,f,t,banquet){
  const approach=ease(.016,.192,t),set=ease(.531,.673,t),back=ease(.832,.997,t)
  const x=round(-39+12*approach-4*set-8*back)
  const y=round(-4+9*approach-8*back)
  const cup=[round(-27+12*approach-3*set),round(-17+7*approach-2.5*sin(tau*.5*set))]
  const lift=ease(.116,.213,t)-ease(.514,.62,t)
  const tap=point([x+10,y-13],[-17,-25],lift)
  const hand=point([cup[0]-4,cup[1]-4],[x+7,y-14],ease(.68,.754,t))
  const toast=ease(.69,.777,t)-ease(.84,.912,t)
  hand[1]-=14*toast
  actor(s,n,3,round(30+x*.5+sin(11*t)),[x,y],{
    near:hand,far:tap,lean:2*approach-2*back,dip:1+3*set*(1-back),grips:1,
    step:approach<1||back>0
  },()=>{
    if(t>.224&&t<.511){
      const start=t<.473? -21:round(-21+ease(.474,.511,t)*4)
      const end=round(-21+4*ease(.224,.253,t))
      for(let j=start;j<=end;j++){
        s.line(-16,j,-15,j,banquet?0xff8224:amber)
        s.dot(-15,j,(j+f)%4?gold:cream)
      }
    }
    stein(s,...cup,t,banquet)
  })
}

function spread(s,x,y,t,banquet,hot=true){
  at(s,x,y,()=>{
    s.ellipse(0,0,15,2,ink)
    s.ellipse(0,-1,14,2,0xd38741);s.line(-12,-1,12,-1,light)
    if(banquet){
      meal(s,-7,-2,hot?t:0)
      meal(s,7,-2,hot?t+.19:0,t<.36||t>.71)
    }else{
      const used=ease(.445,.66,t)
      s.fine(()=>{
        s.ellipse(-13,-8,14,6,ink);s.ellipse(-13,-9,13,5,cream)
        s.ellipse(-13,-9,11,4,0x55999a)
        if(used>0){
          s.ellipse(-12,-9,round(9*used),round(4*used),amber)
          s.ellipse(-13,-10,round(7*used),round(2*used),gold);s.line(-14,-10,-11,-10,cream)
        }
      })
      honey(s,6,-3,1-used*.67,t<.32||t>.724)
    }
  })
}

function dishes(s,n,f,t,banquet){
  const walk=ease(.017,.218,t),down=ease(.199,.302,t),back=ease(.81,1,t)
  const px=round(41-12*walk+11*back),py=round(-4+8*walk-8*back)
  const tx=round(24-12*walk),ty=round(-17+8*down)
  const serve=ease(.307,.4,t)-ease(.678,.75,t)
  const lift=ease(.389,.451,t)-ease(.604,.68,t)
  const sweep=ease(.395,.49,t)-ease(.592,.679,t)
  const tip=[round(18-13*sweep+2*sin(20*t)),round(-21-5*lift+2*sin(t*42))]
  const hand=point([px-9,py-14],[px-11-3*sweep,-21-7*lift+sin(t*26)],serve)
  const body=point([tx+2,ty],[px-7,py-12],ease(.29,.375,t))
  const near=point([tx+10,ty+1],hand,ease(.268,.331,t))
  actor(s,n,9,round(20+px/2),[px,py],{
    near,far:body,left:true,dip:1+4*down*(1-back)-3*lift,
    lean:2*walk+2*sweep-2*back,step:walk<1||back>0,grips:1
  },()=>{
    spread(s,tx,ty,t,banquet)
    if(serve>.25){
      const end=banquet?[round(19+3*cos(t*46)),round(-16+2*sin(t*46)-5*lift)]:tip
      s.fine(()=>{
        s.line(2*near[0],2*near[1],2*end[0],2*end[1],ink)
        s.line(2*near[0]+1,2*near[1],2*end[0]+1,2*end[1],light)
        s.ellipse(2*end[0],2*end[1],6,3,ink)
        s.ellipse(2*end[0],2*end[1]-1,5,2,banquet?silver:gold)
        s.dot(2*end[0]-3,2*end[1]-1,cream)
      })
      if(!banquet&&t>.462&&t<.609)drip(s,end,[5,-13],(t-.462)/.147,t*3)
    }
  })
}

function setRoom(s,n,f,t,banquet){
  room(s,n,f,t,banquet)
  if(!f)return
  if(banquet)cider(s,-5,-11,t>.173&&t<.719)
  else{
    s.ellipse(-6,-11,6,2,ink);s.ellipse(-6,-12,5,2,light)
    s.ellipse(-6,-13,4,1,cream)
  }
}

for(const banquet of [false,true]){
  const work=(s,n,f,t)=>{
    setRoom(s,n,f,t,banquet)
    if(!f)return
    pour(s,n,f,t,banquet)
    dishes(s,n,f,t,banquet)
  }
  const held=(s,f,t,n)=>{
    setRoom(s,n,0,t,banquet)
    // Set carried crockery down before the workers leave the inn.
    if(banquet)cider(s,-5,-11)
    stein(s,t<.53?-15:-18,-10,t,banquet)
    spread(s,12,-9,t,banquet,false)
  }
  sheet(banquet?'banquets':'serving',96,work,held,true)
}
