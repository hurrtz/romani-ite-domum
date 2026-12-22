import {Seasonal} from './winter.mjs'
import {pack} from './atlas.mjs'

// A half-pace grid for the elevation. Keep the same world coordinates for
// the apron, smoke, shutters, lamps and rotating blades. A substantial beam
// is a pace wide, a glazing bar or a line of mortar half that.
export class Masonry extends Seasonal {
  constructor(w,h,cols,rows,pivot){
    super(w*2,h*2,cols,rows,pivot.map(n=>n*2))
  }
  // Seasonal records the visible material for each painted pixel.
  // 0 is sheltered, 1 exposed to snow, 2 glass, 3 open fire and 4 bare
  // rock that holds snow on its ledges.
  illuminated(paint,fire=false){
    const was=this.exposed
    this.exposed=fire?3:2
    paint()
    this.exposed=was
  }
  speck(x,y,c,a=255){
    super.dot(x*2,y*2,c,a)
  }
  dot(x,y,c,a=255){
    const u=x*2,v=y*2
    super.dot(u,v,c,a)
    super.dot(u+1,v,c,a)
    super.dot(u,v+1,c,a)
    super.dot(u+1,v+1,c,a)
  }
  stroke(x,y,x1,y1,c,a=255){
    this.trace(x,y,x1,y1,c,a,true)
  }
  line(x,y,x1,y1,c,a=255){
    this.trace(x,y,x1,y1,c,a,false)
  }
  trace(x,y,x1,y1,c,a,fine){
    x=Math.round(x*2);y=Math.round(y*2)
    x1=Math.round(x1*2);y1=Math.round(y1*2)
    const n=Math.max(Math.abs(x1-x),Math.abs(y1-y),1)
    for(let i=0;i<=n;i++){
      const u=x+(x1-x)*i/n,v=y+(y1-y)*i/n
      super.dot(u,v,c,a)
      if(!fine){
        super.dot(u+1,v,c,a);super.dot(u,v+1,c,a)
        super.dot(u+1,v+1,c,a)
      }
    }
  }
  ellipse(x,y,rx,ry,c,a=255){
    for(let j=-ry;j<=ry;j+=.5){
      const dx=Math.round(2*rx*Math.sqrt(1-j*j/(ry*ry||1)))*.5
      this.line(x-dx,y+j,x+dx,y+j,c,a)
    }
  }
  poly(points,c,edge=c,a=255){
    const ys=points.map(p=>p[1])
    const min=Math.floor(Math.min(...ys)*2)/2,max=Math.ceil(Math.max(...ys)*2)/2
    for(let y=min;y<=max;y+=.5){
      const hits=[]
      for(let j=0;j<points.length;j++){
        const [x0,y0]=points[j],[x1,y1]=points[(j+1)%points.length]
        if((y0<=y && y1>y)||(y0>y && y1<=y))
          hits.push(x0+(y-y0)*(x1-x0)/(y1-y0))
      }
      hits.sort((a,b)=>a-b)
      for(let i=0;i+1<hits.length;i+=2)this.line(hits[i],y,hits[i+1],y,c,a)
    }
    for(let j=0;j<points.length;j++)
      this.line(...points[j],...points[(j+1)%points.length],edge,a)
  }
  save(name,{retired}={}){
    pack(this,name,2,[''],retired)
  }
}
