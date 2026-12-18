// The game's own residents, for the Blender carriers: node looks.mjs <game repository> <out.json>
// Reads artwork/identity.mjs so that a carrier keeps the sex, beard, hair, skin and cloth of the resident it stands for.
import {writeFileSync} from 'node:fs'
import {pathToFileURL} from 'node:url'
import {join} from 'node:path'
const [repo, out] = process.argv.slice(2)
const {resident, lineages} = await import(pathToFileURL(join(repo, 'artwork/identity.mjs')))
const PORTERS = [1, 0, 3, 2, 4, 5, 12, 13, 14, 15, 16, 17]          // game/view/brush.gd
const rgb = n => [n >> 16 & 255, n >> 8 & 255, n & 255]
const one = (nation, id, slot) => {
  const r = resident(nation, id)
  return {slot, id, female: r.female, beard: r.beard, curl: !!r.curl, hood: !!r.hood, worker: !!r.worker, guard: !!r.guard, skin: r.skin.map(rgb), hair: r.hair.map(rgb), cloth: r.c.map(rgb), trim: r.trim.map(rgb)}
}
// porters: the twelve carriers in the order of their places; people: all twenty-four residents by number
const looks = lineages.map((line, nation) => ({file: line.file, porters: PORTERS.map((id, slot) => one(nation, id, slot)),
  people: Array.from({length: 24}, (_, id) => one(nation, id, PORTERS.indexOf(id)))}))
writeFileSync(out, JSON.stringify(looks, null, 1))
console.log(looks[0].porters.map(p => p.slot + ':' + p.id + (p.female ? 'F' : 'M') + (p.beard ? 'b' : '') + (p.curl ? 'c' : '')).join(' '))
