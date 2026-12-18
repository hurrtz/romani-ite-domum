// Turns the pictures of game_build.py into the two source sheets the game's art build reads (artwork/porters.mjs there):
// Blender's own render of each picture shrunk four times to the game's cell (a pixel is in or out), and for the laden
// pictures the part of the figure that is in front of the load.
//   node game_pack.mjs <raw dir> pack <holds.json> <out dir> [name]     → <name>.png, <name>-near.png, sources.json
//   node game_pack.mjs <raw dir> sheet <out.png> <zoom> <row> ...        a contact sheet; row = slot:clip:dirs:frames[:near]
//   node game_pack.mjs <raw dir> diff                                    how much changes from one frame to the next
import {readFileSync, writeFileSync, existsSync} from 'node:fs'
import {execFileSync} from 'node:child_process'
import {inflateSync} from 'node:zlib'
import {join} from 'node:path'

const [raw, mode, ...rest] = process.argv.slice(2)
const W = 96, H = 96, Z = 4
let NATION = 0
const CLIPS = ['carry', 'lift', 'haul', 'lower'], FRAMES = {walk: 8, idle: 8, carry: 8, lift: 4, haul: 8, lower: 4}
const LADEN = ['carry', 'lift', 'haul', 'lower']
const COLS = CLIPS.reduce((n, c) => n + FRAMES[c], 0), NEAR_COLS = LADEN.reduce((n, c) => n + FRAMES[c], 0)
const col = (clips, clip, f) => clips.slice(0, clips.indexOf(clip)).reduce((n, c) => n + FRAMES[c], 0) + f

// 8-bit RGBA, not interlaced: what Blender writes
function rgba(path, width, height) {
  const img = readFileSync(path), chunks = []
  if (img.readUInt32BE(16) !== width || img.readUInt32BE(20) !== height || img[24] !== 8 || img[25] !== 6 || img[28]) throw new Error('Expected ' + width + ' by ' + height + ' RGBA in ' + path)
  for (let i = 8; i + 12 <= img.length;) {
    const len = img.readUInt32BE(i)
    if (img.toString('ascii', i + 4, i + 8) === 'IDAT') chunks.push(img.subarray(i + 8, i + 8 + len))
    i += 12 + len
  }
  const bytes = inflateSync(Buffer.concat(chunks)), stride = width * 4, data = Buffer.alloc(height * stride)
  const paeth = (a, b, c) => { const p = a + b - c, l = Math.abs(p - a), u = Math.abs(p - b), d = Math.abs(p - c); return l <= u && l <= d ? a : u <= d ? b : c }
  for (let y = 0; y < height; y++) {
    const row = (stride + 1) * y, filter = bytes[row]
    for (let i = 0; i < stride; i++) {
      const n = stride * y + i, left = i >= 4 ? data[n - 4] : 0, up = y ? data[n - stride] : 0, corner = y && i >= 4 ? data[n - stride - 4] : 0
      data[n] = bytes[row + i + 1] + [0, left, up, (left + up) >> 1, paeth(left, up, corner)][filter]
    }
  }
  return data
}
const dir = slot => join(raw, 'porter-' + NATION + '-' + String(slot).padStart(2, '0'))

// → the cell of one picture; near: only what is in front of the load
function cell(slot, clip, d, f, near = false) {
  const data = new Uint8Array(W * H * 4), file = join(dir(slot), clip + '-' + d + '-' + f + '.png')
  const big = rgba(file, W * Z, H * Z), BW = W * Z
  let mask = null
  if (near) {
    const m = join(dir(slot), clip + '-' + d + '-' + f + '.near.png')
    if (existsSync(m)) mask = rgba(m, W * Z, H * Z)                      // without one, the whole figure is in front
  }
  for (let j = 0; j < H; j++) for (let i = 0; i < W; i++) {
    let r = 0, g = 0, b = 0, a = 0
    for (let y = 0; y < Z; y++) for (let x = 0; x < Z; x++) {
      const at = ((j * Z + y) * BW + i * Z + x) * 4
      if (mask && mask[at + 3] < 128) continue
      const al = big[at + 3] / 255
      r += big[at] * al; g += big[at + 1] * al; b += big[at + 2] * al; a += al
    }
    if (a / (Z * Z) < 0.5) continue                                      // a sprite has hard edges: a pixel is in or out
    const at = (j * W + i) * 4
    data[at] = Math.round(r / a); data[at + 1] = Math.round(g / a); data[at + 2] = Math.round(b / a); data[at + 3] = 255
  }
  return data
}
const png = (data, w, h, more) => execFileSync('magick', ['-size', w + 'x' + h, '-depth', '8', 'rgba:-', ...more], {input: Buffer.from(data.buffer, data.byteOffset, data.byteLength), maxBuffer: 1 << 28})
function put(sheet, SW, data, cx, cy) {
  for (let j = 0; j < H; j++) sheet.set(data.subarray(j * W * 4, (j + 1) * W * 4), ((cy * H + j) * SW + cx * W) * 4)
}
const edge = data => { for (let j = 0; j < H; j++) for (let i = 0; i < W; i++) if ((i === 0 || j === 0 || i === W - 1 || j === H - 1) && data[(j * W + i) * 4 + 3]) return true; return false }
const filled = data => { let n = 0; for (let at = 3; at < data.length; at += 4) if (data[at]) n++; return n }

if (mode === 'pack') {
  const [holdsFile, out, name = 'aurelia', nation = '0'] = rest
  NATION = +nation
  const info = JSON.parse(readFileSync(holdsFile, 'utf8')), people = info.people
  const SW = COLS * W, SH = people.length * info.dirs.length * H, body = new Uint8Array(SW * SH * 4)
  const NW = NEAR_COLS * W, near = new Uint8Array(NW * SH * 4)
  const notes = []
  for (const p of people) for (let d = 0; d < info.dirs.length; d++) for (const clip of CLIPS) for (let f = 0; f < FRAMES[clip]; f++) {
    const row = p.slot * info.dirs.length + d, c = cell(p.slot, clip, d, f)
    if (edge(c)) notes.push('touches the edge: ' + [p.slot, clip, d, f])
    put(body, SW, c, col(CLIPS, clip, f), row)
    if (LADEN.includes(clip)) {
      const n = cell(p.slot, clip, d, f, true)
      if (!filled(n)) notes.push('nothing in front: ' + [p.slot, clip, d, f])
      put(near, NW, n, col(LADEN, clip, f), row)
    }
  }
  png(body, SW, SH, ['PNG32:' + join(out, name + '.png')])
  png(near, NW, SH, ['PNG32:' + join(out, name + '-near.png')])
  const before = existsSync(join(out, 'sources.json')) ? JSON.parse(readFileSync(join(out, 'sources.json'), 'utf8')).sheets : {}
  writeFileSync(join(out, 'sources.json'), JSON.stringify({
    about: 'Carriers under a load, rendered in Blender from the characters Jack and Jill of "Body Mechanics Rigs.blend", dressed and posed by artwork/models/game_cast.py, game_build.py and game_pack.mjs. The pictures are inputs: the art build only packs them.',
    cell: [W, H], pivot: [info.cell.ox, info.cell.oy], density: 2, unit: info.unit, directions: info.dirs, clips: CLIPS.map(c => [c, FRAMES[c]]), laden: LADEN,
    sheets: {...before, [name]: {nation: NATION, bodies: name + '.png', near: name + '-near.png', people: people.map(p => ({slot: p.slot, resident: p.id, body: p.body}))}},
    holds: info.holds}, null, 1) + '\n')
  console.log(name, SW + 'x' + SH, 'and', NW + 'x' + SH, notes.length ? notes.join('\n') : 'no notes')
} else if (mode === 'sheet') {
  const [out, zoomArg, ...rows] = rest, zoom = Number(zoomArg) || 3
  const cells = rows.map(row => row.split('+').flatMap(part => {
    const [slot, clip, dirs = '*', frames = '*', nearFlag] = part.split(':')
    const list = (text, m) => text === '*' ? [...Array(m).keys()] : text.split(',').map(Number)
    return list(dirs, 4).flatMap(d => list(frames, FRAMES[clip]).map(f => cell(Number(slot), clip, d, f, !!nearFlag)))
  }))
  const cols = Math.max(...cells.map(c => c.length)), SW = cols * W, SH = cells.length * H, sheet = new Uint8Array(SW * SH * 4)
  const bg = [[107, 154, 75], [196, 154, 96], [44, 48, 54]][(process.env.GROUND | 0) % 3]
  for (let at = 0; at < SW * SH; at++) sheet.set([...bg, 255], at * 4)
  cells.forEach((row, r) => row.forEach((c, k) => {
    for (let j = 0; j < H; j++) for (let i = 0; i < W; i++) { const s = (j * W + i) * 4; if (c[s + 3]) sheet.set(c.subarray(s, s + 4), ((r * H + j) * SW + k * W + i) * 4) }
  }))
  png(sheet, SW, SH, ['-filter', 'point', '-resize', zoom * 100 + '%', out])
  console.log(out, SW * zoom + 'x' + SH * zoom)
} else if (mode === 'diff') {
  // per clip: pixels that change from one picture to the next (mean over the round, and the most), per slot
  const slots = rest.length ? rest.map(Number) : [...Array(12).keys()]
  for (const slot of slots) {
    const line = []
    for (const clip of CLIPS) {
      let sum = 0, most = 0, n = 0
      for (let d = 0; d < 4; d++) {
        const pics = [...Array(FRAMES[clip]).keys()].map(f => cell(slot, clip, d, f))
        const last = clip === 'lift' || clip === 'lower' ? pics.length - 1 : pics.length          // setting down is played once, not round
        for (let f = 0; f < last; f++) {
          const a = pics[f], b = pics[(f + 1) % pics.length]
          let ch = 0
          for (let at = 0; at < a.length; at += 4) if (a[at] !== b[at] || a[at + 1] !== b[at + 1] || a[at + 2] !== b[at + 2] || a[at + 3] !== b[at + 3]) ch++
          sum += ch; most = Math.max(most, ch); n++
        }
      }
      line.push(clip + ' ' + Math.round(sum / n) + '/' + most)
    }
    console.log(String(slot).padStart(2), line.join('  '))
  }
}
