// Original game artwork drawn on an integer grid. Only Node's built-ins are needed.
import { deflateSync } from 'node:zlib'
import { writeFileSync, mkdirSync } from 'node:fs'

let seed = 0
export function reseed(value) { seed = value >>> 0 }
export function random() {
  seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0
  return seed / 4294967296
}
export const rnd = (lo, hi) => lo + Math.floor(random() * (hi - lo + 1))
export const pick = colors => colors[rnd(0, colors.length - 1)]
export const palette = text => text.trim().split(/\s+/).map(s => parseInt(s, 16))
export function tint(color, by) {
  // Round before packing. A fraction of a red channel would spill into green and blue.
  by = Math.round(by)
  const part = n => Math.max(0, Math.min(255, ((color >> n) & 255) + by))
  return part(16) * 65536 + part(8) * 256 + part(0)
}

function chunk(name, data) {
  const bytes = Buffer.concat([Buffer.from(name), data])
  let crc = -1
  for (const byte of bytes) {
    crc ^= byte
    for (let j = 0; j < 8; j++) crc = (crc >>> 1) ^ ((crc & 1) ? 0xedb88320 : 0)
  }
  const header = Buffer.alloc(4), footer = Buffer.alloc(4)
  header.writeUInt32BE(data.length)
  footer.writeUInt32BE((~crc) >>> 0)
  return Buffer.concat([header, bytes, footer])
}

export class Sheet {
  constructor(w, h, cols, rows, pivot = [0, 0]) {
    this.w = w
    this.h = h
    this.cols = cols
    this.rows = rows
    this.pivot = pivot
    this.width = w * cols
    this.height = h * rows
    this.stride = 1 + this.width * 4
    this.data = Buffer.alloc(this.stride * this.height)
    this.frame(0)
  }
  frame(n) {
    this.x = (n % this.cols) * this.w
    this.y = Math.floor(n / this.cols) * this.h
    this.flip = 1
    return this
  }
  dot(x, y, color, a = 255) {
    x = Math.round(x) * this.flip + this.pivot[0]
    y = Math.round(y) + this.pivot[1]
    if (x < 0 || y < 0 || x >= this.w || y >= this.h) return
    const off = (this.y + y) * this.stride + 1 + (this.x + x) * 4
    this.data[off] = color >>> 16
    this.data[off + 1] = color >>> 8
    this.data[off + 2] = color
    this.data[off + 3] = a
  }
  line(x, y, x1, y1, color, a = 255) {
    x = Math.round(x); y = Math.round(y)
    x1 = Math.round(x1); y1 = Math.round(y1)
    const n = Math.max(Math.abs(x1 - x), Math.abs(y1 - y), 1)
    for (let i = 0; i <= n; i++) this.dot(x + (x1 - x) * i / n, y + (y1 - y) * i / n, color, a)
  }
  rect(x, y, w, h, color, a = 255) {
    for (let j = 0; j < h; j++) this.line(x, y + j, x + w - 1, y + j, color, a)
  }
  ellipse(x, y, rx, ry, color, a = 255) {
    for (let j = -ry; j <= ry; j++) {
      const dx = Math.round(rx * Math.sqrt(1 - (j * j) / (ry * ry || 1)))
      this.line(x - dx, y + j, x + dx, y + j, color, a)
    }
  }
  poly(points, color, edge = color, a = 255) {
    const ys = points.map(p => p[1])
    for (let y = Math.floor(Math.min(...ys)); y <= Math.ceil(Math.max(...ys)); y++) {
      const hits = []
      for (let j = 0; j < points.length; j++) {
        const [x0, y0] = points[j], [x1, y1] = points[(j + 1) % points.length]
        if ((y0 <= y && y1 > y) || (y0 > y && y1 <= y))
          hits.push(x0 + (y - y0) * (x1 - x0) / (y1 - y0))
      }
      hits.sort((a, b) => a - b)
      for (let j = 0; j + 1 < hits.length; j += 2)
        this.line(hits[j], y, hits[j + 1], y, color, a)
    }
    for (let j = 0; j < points.length; j++)
      this.line(...points[j], ...points[(j + 1) % points.length], edge, a)
  }
  // Light catches the top and left of an actor in front of a dark
  // facade. Use opaque neighbours only, so the pen never feeds itself.
  rim(color, opacity) {
    for(let y=1;y<this.h-1;y++) for(let x=1;x<this.w-1;x++){
      const n=(this.y+y)*this.stride+4*(this.x+x)+1
      if(this.data[n+3])continue
      const upper=this.data[n+this.stride+3]===255, left=this.data[n+7]===255
      if(upper||left){
        this.data.writeUIntBE(color,n,3)
        this.data[n+3]=upper?opacity:Math.round(opacity*.74)
      }
    }
  }
  checkFrames(name, retired = []) {
    const edges = new Set()
    for (let row=0; row<this.rows; row++) for(let col=0; col<this.cols; col++){
      const index=row*this.cols+col
      let visible=0
      for(let y=0;y<this.h;y++) for(let x=0;x<this.w;x++){
        const alpha=this.data[(row*this.h+y)*this.stride+4*(col*this.w+x)+4]
        if(!alpha) continue
        visible++
        if(x===0||x===this.w-1||y===0||y===this.h-1)edges.add(index)
      }
      if(retired.includes(index)) {
        if(visible) throw new Error(name+' has pixels in retired frame '+index)
        continue
      }
      if(!visible) throw new Error(name+' has an empty frame '+index)
    }
    if(edges.size)throw new Error(name+' reaches a frame edge at '+[...edges].slice(0,20))
  }
  save(name, {retired, tile} = {}) {
    // A texture that repeats runs to its edges on purpose.
    if(process.env.ALDER_CHECK_FRAMES && !tile) this.checkFrames(name, retired)
    const header = Buffer.alloc(13)
    header.writeUInt32BE(this.width); header.writeUInt32BE(this.height, 4)
    header[8] = 8; header[9] = 6
    mkdirSync('game/art', { recursive: true })
    writeFileSync('game/art/' + name + '.png', Buffer.concat([
      Buffer.from('89504e470d0a1a0a', 'hex'), chunk('IHDR', header),
      chunk('IDAT', deflateSync(this.data, { level: 9 })), chunk('IEND', Buffer.alloc(0))
    ]))
  }
}
