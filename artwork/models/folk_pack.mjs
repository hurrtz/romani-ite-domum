// Turns the pictures of folk_build.py into the library the game's art build reads (artwork/folk.mjs there):
// each picture shrunk four times to the game's size (a pixel is in or out), 64 to a sheet, and for each person
// the list of what is where.
//   node folk_pack.mjs <raw dir> pack <library dir> [<nation>-<id> ...]
//   node folk_pack.mjs <raw dir> sheet <out.png> <nation>-<id> <first> <count> <columns> [zoom]
import {readFileSync, writeFileSync, mkdirSync, readdirSync, existsSync, unlinkSync} from 'node:fs'
import {execFileSync} from 'node:child_process'
import {createHash} from 'node:crypto'
import {inflateSync} from 'node:zlib'
import {join} from 'node:path'

const [raw, mode, ...rest] = process.argv.slice(2)
const CELL = 128, Z = 4, COLUMNS = 8, PER_SHEET = 64
const FILES = ['aurelia', 'saffron', 'fjord', 'jade']
const short = text => createHash('sha1').update(text).digest('base64url').slice(0, 11)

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

function cell(file) {
  const data = new Uint8Array(CELL * CELL * 4), big = rgba(file, CELL * Z, CELL * Z), BW = CELL * Z
  let edge = false
  for (let j = 0; j < CELL; j++) for (let i = 0; i < CELL; i++) {
    let r = 0, g = 0, b = 0, a = 0
    for (let y = 0; y < Z; y++) for (let x = 0; x < Z; x++) {
      const at = ((j * Z + y) * BW + i * Z + x) * 4, al = big[at + 3] / 255
      r += big[at] * al; g += big[at + 1] * al; b += big[at + 2] * al; a += al
    }
    if (a / (Z * Z) < 0.5) continue                                      // a sprite has hard edges: a pixel is in or out
    const at = (j * CELL + i) * 4
    data[at] = Math.round(r / a); data[at + 1] = Math.round(g / a); data[at + 2] = Math.round(b / a); data[at + 3] = 255
    if (i === 0 || j === 0 || i === CELL - 1 || j === CELL - 1) edge = true
  }
  return [data, edge]
}
const png = (data, w, h, more) => execFileSync('magick', ['-size', w + 'x' + h, '-depth', '8', 'rgba:-', ...more], {input: Buffer.from(data.buffer, data.byteOffset, data.byteLength), maxBuffer: 1 << 28})
function put(sheet, SW, data, cx, cy) {
  for (let j = 0; j < CELL; j++) sheet.set(data.subarray(j * CELL * 4, (j + 1) * CELL * 4), ((cy * CELL + j) * SW + cx * CELL) * 4)
}

if (mode === 'pack') {
  const [lib, ...only] = rest
  const dirs = (only.length ? only : readdirSync(raw).filter(d => existsSync(join(raw, d, 'index.json')))).sort()
  for (const dir of dirs) {
    const [nation, id] = dir.split('-'), told = JSON.parse(readFileSync(join(raw, dir, 'index.json'), 'utf8')), index = told.pictures
    const out = join(lib, FILES[+nation], id), book = {}, notes = []
    mkdirSync(out, {recursive: true})
    for (let first = 0; first < index.length; first += PER_SHEET) {
      const sheet = new Uint8Array(CELL * COLUMNS * CELL * PER_SHEET / COLUMNS * 4)
      for (let n = first; n < Math.min(index.length, first + PER_SHEET); n++) {
        const [data, edge] = cell(join(raw, dir, String(n).padStart(5, '0') + '.png'))
        if (edge) notes.push(index[n][0])
        put(sheet, CELL * COLUMNS, data, (n - first) % COLUMNS, Math.floor((n - first) / COLUMNS))
        book[short(index[n][0])] = [n, ...index[n][1]]
      }
      png(sheet, CELL * COLUMNS, CELL * PER_SHEET / COLUMNS, ['-define', 'png:compression-level=9', 'PNG32:' + join(out, String(first / PER_SHEET).padStart(3, '0') + '.png')])
    }
    for (const file of readdirSync(out)) if (/^\d+\.png$/.test(file) && parseInt(file) >= Math.ceil(index.length / PER_SHEET)) unlinkSync(join(out, file))   // sheets of an earlier, longer list
    writeFileSync(join(lib, FILES[+nation], id + '.json'), JSON.stringify(book))
    console.log(dir, index.length, 'pictures', notes.length ? 'TOUCHING THE EDGE: ' + notes.length + ' e.g. ' + notes[0] : '')
  }
}

// which residents have to be rendered: all of them, or those with a request their part of the library cannot answer
if (mode === 'people') {
  const [lib, wanted, how] = rest, need = new Set(), books = {}
  for (const line of readFileSync(wanted, 'utf8').split('\n')) {
    if (!line) continue
    const r = JSON.parse(line), who = r.n + '-' + String(r.id).padStart(2, '0')
    if (how === '--all') { need.add(who); continue }
    const file = join(lib, FILES[r.n], String(r.id).padStart(2, '0') + '.json')
    books[who] ??= existsSync(file) ? JSON.parse(readFileSync(file, 'utf8')) : {}
    if (!books[who][short(line)]) need.add(who)
  }
  console.log([...need].sort().join(' '))
}

if (mode === 'sheet') {
  const [out, dir, first, count, columns, zoom = '2'] = rest
  const cols = +columns, rows = Math.ceil(+count / cols), SW = cols * CELL, sheet = new Uint8Array(SW * rows * CELL * 4)
  for (let n = 0; n < +count; n++) {
    const file = join(raw, dir, String(+first + n).padStart(5, '0') + '.png')
    if (existsSync(file)) put(sheet, SW, cell(file)[0], n % cols, Math.floor(n / cols))
  }
  png(sheet, SW, rows * CELL, ['-background', '#6b9a4b', '-flatten', '-filter', 'point', '-resize', (+zoom * 100) + '%', out])
  console.log(out)
}
