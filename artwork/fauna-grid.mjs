import {Sheet} from './pixels.mjs'

// Articulated parts are positioned in world units. Each half-unit is
// one pixel on the sheet, including the thin edge of a wing or a hoof.
const twice=n=>Math.round(n*2)
export class FaunaGrid {
  constructor(w,h,cols,rows,origin){
    this.sheet=new Sheet(2*w,2*h,cols,rows,origin.map(twice))
  }
  frame(n){this.sheet.frame(n);return this}
  rim(c,a){this.sheet.rim(c,a)}
  dot(x,y,c,a){this.sheet.dot(twice(x),twice(y),c,a)}
  line(x,y,u,v,c,a){this.sheet.line(twice(x),twice(y),twice(u),twice(v),c,a)}
  rect(x,y,w,h,c,a){this.sheet.rect(twice(x),twice(y),twice(w),twice(h),c,a)}
  ellipse(x,y,w,h,c,a){this.sheet.ellipse(twice(x),twice(y),twice(w),twice(h),c,a)}
  poly(points,c,edge,a){this.sheet.poly(points.map(p=>p.map(twice)),c,edge,a)}
  save(name){this.sheet.save(name)}
}

// A split hoof with a darker heel. Follow the animated toe rather
// than drawing a second foot on the ground during the swing.
export function hoof(s,x,y,near){
  s.poly([[x-1.25,y-1.75],[x+.25,y-2],[x+2,y-.5],[x+1.5,y],[x-1,y]],near?0x52362a:0x372522,0x231b1c)
  s.line(x-.5,y-1.5,x+.5,y-1,near?0xb49769:0x72583e)
  s.line(x+.5,y-1,x+1,y,0x251d1c)
}
