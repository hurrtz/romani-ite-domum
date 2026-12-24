// The eight treasures of each island and the seal of the four shores.
// Atlas order matches Landmarks.RELICS. A find from home is never offered.
import {readFileSync} from 'node:fs'
import {Sheet} from './pixels.mjs'
import {rgba} from './source.mjs'
import {cabinet} from './shrink.mjs'

const source=JSON.parse(readFileSync(new URL('./relics/sources.json',import.meta.url)))
if(source.requests.length!==9)throw Error('Expected eight relics and the seal')
const size=96
// The showcase, a list and a small badge each have a drawing of their own
// size, three to a row, one block below the other. The game never scales
// them far, and nearest sampling would drop whole lines of the larger one.
const sheet=new Sheet(300,3*(100+50+32),1,1)
sheet.frame(0)
cabinet(sheet,source.requests.map(({piece})=>rgba('relics/'+piece+'.png',size,size)),size,3)
sheet.save('relics')
