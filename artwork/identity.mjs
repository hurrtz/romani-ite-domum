import {palette} from './pixels.mjs'

// Five communities. Index 4, the Torc Kindred (Celts), has its own
// building pictures but wears Aurelia's look everywhere else until it is
// drawn: people, porters, ships, sails, flags and work scenes. Change
// LOOKS (and give each table indexed by look a fifth row) to replace it.
export const LOOKS=[0,1,2,3,0]
export const look=n=>LOOKS[n]
export const cultures=LOOKS.length
export const drawn=Math.max(...LOOKS)+1
// Suffixes of building pictures (<kind>-<shore>.png), of sheet banks and
// of the people atlases, by community.
export const shores=['aur','saffron','fjord','jade','celt']
export const banks=['','_saffron','_fjord','_jade','_celt']
export const peoples=['aurelia','saffron','fjord','jade','celt']

export const dyes=[
  '552737 933132 c23d2c ef5930 ffaa54', // cinnabar
  '163441 205260 197779 31a49a 87d4ab',
  '592934 91402c d07626 f2af31 ffe16b',
  '412542 753459 a94263 e26b71 ffa28f',
  '293137 475338 688137 93ac40 e3d268',
  '252541 363972 4559a2 7187cd b1c7e9',
  '563338 9e6552 c69565 e5c087 fff0bd',
  '2f273d 554461 806190 b787b9 f2bdd6',
  '332739 683538 985042 cb7650 eea763',
  '31303b 50495a 786b6c aba196 e0d9ba',
  '1e3440 235461 386974 5da3a3 9fcbba',
  '40213b 752342 991d3a c5333d f06349'
].map(palette)
const faces=[
  '702d30 b2583e e38358 ffad70 ffd594',
  '542734 853634 b65235 db7544 f9a663',
  '472439 6a2c2d 8f4133 b95d3a e68a52',
  '3e2232 54232b 733433 984533 c96a41',
  '692e30 a64d31 d17141 ee9755 ffc478'
].map(palette)
export const locks=[
  '301f2f 502b2b 703532 9c5030',
  '46242b 7e3829 b45e2a e38f3d',
  '281c2d 3e2331 572e35 6e3a32',
  '412635 884324 b97530 f7ba49',
  '281e2d 302133 452a39 5e3740',
  '412938 765056 ab8571 e7c699'
].map(palette)
export const lineages=[
  {file:'aurelia',colors:[0,1,6,3,4,5,8,2,1,6,4,11],trim:2,skin:[1,4,0,1,2,4,1,0,2,4,1,4],hair:[0,2,1,4,2,5,0,1,4,2,0,2]},
  {file:'saffron',colors:[5,2,1,3,0,6,9,2,5,1,8,5],trim:2,skin:[3,2,3,1,2,3,2,3,3,2,2,3],hair:[4,4,2,4,4,5,4,2,4,4,2,4]},
  {file:'fjord',colors:[1,11,4,6,5,2,9,1,8,6,10,1],trim:6,skin:[0,4,1,0,0,4,0,4,0,1,4,0],hair:[1,3,2,1,3,5,1,3,0,1,0,3]},
  {file:'jade',colors:[11,1,6,3,5,4,8,2,10,6,5,11],trim:1,skin:[4,0,4,1,0,4,4,1,4,4,1,4],hair:[4,2,4,4,2,5,4,2,4,2,2,4]}
]
// Second bank. Use another cut of cloth, hair and silhouette, while
// preserving each community's palette and the same articulated pose rig.
export const uniforms=[
  [7,10,5,4,0,2,11,0,11,6,9,2],
  [1,8,7,5,11,6,5,5,10,6,9,2],
  [2,3,7,10,5,8,1,1,10,6,9,2],
  [0,5,7,4,11,3,11,1,11,6,9,2]
]
export const second=[2,10,4,3,0,5,1,8,7,1,6,9]
export const poses={walk:0,laden:1,idle:2,strike:3,stir:4,tow:5,greet:6}

export function complexion(nation,id){
  const actor=id<12?id:second[id-12]
  return faces[lineages[nation].skin[actor]]
}

// Keep faces and dressing consistent from a miniature to a map close-up.
export function resident(nation,id){
  const style=lineages[nation]
  const actor=id<12?id:second[id-12]
  const female=[1,3,4,7,9,12,14,16,18,20,21,23].includes(id)
  return {
    id,nation,female,
    worker:id>=6&&id<11||id>=21,
    guard:id===11||id>=18&&id<=20,
    beard:[0,5,6,8,15,19,22].includes(id),
    curl:nation===1||nation===0&&[0,2,3,5,10,13,16,18].includes(id),
    hood:nation===2&&[0,4,6,9,11,13,16,18,19,20].includes(id),
    skin:complexion(nation,id),hair:locks[id===16?5:style.hair[actor]],
    c:dyes[id<12?style.colors[id]:uniforms[nation][id-12]],trim:dyes[style.trim]
  }
}
