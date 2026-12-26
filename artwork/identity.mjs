
import {wardrobe} from './carriers/wardrobe.mjs'

// Five communities. The Torc Kindred (index 4) have buildings and people
// of their own but borrow Aurelia's tools, benches, ships and flags until
// theirs are drawn: every table of such things is read with kin().
const KIN=[0,1,2,3,0]
export const cultures=KIN.length
export const kin=n=>KIN[n]

// A scene is drawn with the things of kin(n) and the people of n. staged()
// opens it for one community and returns the row for its things. In a house
// taken from n, others work: `who`.
let guest=null,house=0
export function staged(n,who=n){
  house=n
  guest=KIN[n]===who?null:who
  return KIN[n]
}
// Whose walls the scene stands at.
export const walls=()=>house
export const wearer=n=>guest??n
// Suffixes of building pictures (<kind>-<shore>.png), of sheet banks and
// of the people atlases, by community.
export const shores=['aur','saffron','fjord','jade','celt']
export const banks=['','_saffron','_fjord','_jade','_celt']
export const peoples=['aurelia','saffron','fjord','jade','celt']

export const poses={walk:0,laden:1,idle:2,strike:3,stir:4,tow:5,greet:6}

// From the seam to the light, for a hand drawn over what it holds.
export const complexion=(nation,id)=>wardrobe[wearer(nation)][id].skin.slice(1)

// Who somebody is in every people: the same resident keeps sex, build and
// calling from a miniature to a map close-up.
export function resident(nation,id){
  return {
    id,nation,
    female:[1,3,4,7,9,12,14,16,18,20,21,23].includes(id),
    guard:id===11||id>=18&&id<=20
  }
}
