import {readFileSync} from 'node:fs'
import {linen,bleached,tow,sand,fawn,umberWool,earth,peat,ash,slate,storm,soot,coal,madder,brick,wine,rust,rose,weld,ochre,saffron,
  olive,moss,leaf,pine,sage,woad,indigo,navy,teal,jade,purple,plum,mauve,vermilion,leather,hide,boot,strap,straw,gold,bronze,iron,steel,darkIron,
  furs,fleece,turquoise,coral,skins,hairs,blend,clavi,stripes,hoops,plaid,checked} from './dyes.mjs'

// Who wears what. The renderer (costume.mjs) knows the garments and dyes.mjs
// the cloth; this file dresses the 24 residents of each people and every trade
// that is seen out of doors. A person keeps face, hair, build and beard in
// each dress.
const women=[1,3,4,7,9,12,14,16,18,20,21,23]
export const guards=[11,18,19,20]
const old=[1,5,16,22]
const bearded=[0,5,6,8,15,19,22]
const pick=(list,id)=>list[id%list.length]

// The bodies are those of the study of three walkers: broad, slight and lean.
const girth=[1.18,.92,.91,.94,1.04,1.05,1.04,.94,1.17,.96,1.08,1.08,.95,1.09,.98,1.12,1.03,.98,.96,1.13,1,.94,1.1,1.02]
// Match the shorter step of the three study builds to their new wearers.
export const build=id=>women.includes(id)?1:girth[id]>1?0:2

// A third dye for the crossing of two.
const between=(a,b,t=.5)=>a.map((c,i)=>blend(c,b[i],t))

const common=id=>({id,girth:Math.min(1.12,girth[id]),female:women.includes(id),beard:bearded.includes(id),
  leather,straw,beads:turquoise,fur:furs,mail:darkIron,bed:madder,trim:linen})

// Every people has its own cut, for a day off as for work: what somebody of
// that people wears in the cloth of a trade.
const cuts=[
  // Aurelia: a sewn tunic in two halves, girdled, bare knees, laced boots.
  // Women wear it to the ankle.
  (d,cloth,trim,work)=>d.female&&!work
    ?{cloth,trim,hem:30,sleeve:'short',belt:'cord',girdle:hide,feet:'sandals',shoe:leather,neck:'bare'}
    :{cloth:trim?clavi(cloth,trim):cloth,trim:trim??cloth,hem:d.female?19:13,sleeve:'short',belt:'leather',feet:'caligae',shoe:boot,neck:'bare'},
  // The Saffron League: a wrapped kilt or a loose cotton shirt with a sash;
  // women in long wrapped dresses, with beads, armlets and gold.
  (d,cloth,trim,work)=>d.female
    ?{cloth,trim,hem:work?20:30,sleeve:'none',armlet:true,bangle:true,earring:true,belt:'sash',sash:trim,neck:'collar',feet:work?'bare':'sandals',shoe:hide}
    :{cloth,trim,hem:14,sleeve:'short',belt:'sash',sash:trim,neck:'beads',feet:'sandals',shoe:hide},
  // The Fjord Clans: a wool kirtle edged with braid, trousers, bound calves;
  // women a linen shift under an apron dress with two brooches.
  (d,cloth,trim,work)=>d.female
    ?{cloth:linen,trim:fawn,sleeves:linen,cuff:tow,sleeve:'long',hem:work?20:29,pinafore:cloth,band:trim,belt:'cord',girdle:hide,neck:'hem',beads:coral,feet:'shoes',shoe:boot,
      ...(work?{legs:peat,wraps:linen}:{})}
    :{cloth,trim,braided:strap,border:2.1,hem:13.5,sleeve:'long',belt:'leather',neck:'slit',legs:peat,wraps:tow,feet:'shoes',shoe:boot},
  // The Jade Rivers: a crossed front with a broad border, a sash, trousers;
  // women and the learned in long robes with wide sleeves.
  (d,cloth,trim,work)=>d.female&&!work
    ?{cloth,trim,cross:true,border:1.8,hem:31,sleeve:'wide',belt:'sash',sash:trim,neck:'bare',feet:'shoes',shoe:coal}
    :{cloth,trim,cross:true,hem:11,flare:9.6,sleeve:'long',belt:'sash',sash:between(cloth,coal,.6),neck:'bare',legs:storm,feet:'shoes',shoe:coal,tie:madder},
  // The Torc Kindred: checked wool, striped trousers, a torc.
  (d,cloth,trim,work)=>d.female
    ?{cloth:plaid(cloth,between(cloth,trim,.42),trim),skirt:plaid(cloth,between(cloth,trim,.42),trim,2.7,4.4),trim:cloth,sleeves:between(cloth,trim,.6),sleeve:'long',cuff:trim,hem:work?19:29,
      belt:'broad',girdle:hide,neck:'torc',feet:'shoes',shoe:boot,...(work?{legs:peat}:{})}
    :{cloth:checked(cloth,between(cloth,trim,.55),trim),trim,hem:13.5,sleeve:'short',edged:true,belt:'leather',neck:'torc',
      legs:stripes(peat,fawn,3.6,1.3),feet:'shoes',shoe:boot}
]

function aurelian(id){
  const d={...common(id),skin:pick([skins.sun,skins.warm,skins.olive,skins.sun],id),
    hair:old.includes(id)?hairs.grey:pick([hairs.brown,hairs.raven,hairs.soot,hairs.chestnut],id)}
  if(guards.includes(id))return {...d,cloth:brick,trim:brick,hem:13.5,sleeve:'short',belt:'broad',girdle:strap,neck:'scarf',scarf:wine,feet:'caligae',shoe:boot,
    crop:'short',hat:'legion',helm:id===11?bronze:iron,brass:id===11?gold:bronze,crest:id===11?madder:undefined,armour:'segments',kit:['knife'],bracer:id===11?leather:undefined}
  if(d.female){
    const cloth=pick([linen,sage,rose,woad,bleached,weld,mauve],id),mantle=pick([fawn,madder,indigo,plum,moss,rust],id)
    return {...d,...cuts[0](d,cloth,mantle),crop:pick(['bun','crown','plait','bun'],id),
      palla:id%3===2?undefined:mantle,hat:id%3===0?'shawl':undefined,scarf:mantle,girdle:gold,earring:true}
  }
  const cloth=pick([linen,brick,weld,bleached,sand,woad,olive],id)
  return {...d,...cuts[0](d,cloth,cloth===brick?linen:pick([madder,purple,wine,indigo],id)),crop:pick(['short','crown','short'],id),
    cloak:[5,8,13].includes(id)?pick([umberWool,madder,storm],id):undefined,closed:id===8,fall:18,brooch:bronze,
    kit:id%3===0?[undefined,'purse']:undefined}
}

function saffronLeague(id){
  const d={...common(id),skin:pick([skins.umber,skins.ebony,skins.sienna,skins.ebony,skins.umber],id),hair:old.includes(id)?hairs.grey:hairs.raven,
    beads:pick([turquoise,coral,indigo],id),beads2:pick([bleached,gold],id)}
  if(guards.includes(id))return {...d,cloth:bleached,trim:gold,hem:13,pleated:true,sleeve:'short',belt:'broad',girdle:leather,neck:'collar',feet:'sandals',shoe:leather,
    crop:'short',beard:id===19?'full':false,hat:'plume',helm:bronze,scarf:indigo,plume:id===11?madder:bleached,armour:'scale',bracer:leather}
  if(d.female){
    const cloth=pick([indigo,coral,saffron,bleached,teal,madder],id),trim=pick([saffron,bleached,indigo,madder,gold],id)
    return {...d,...cuts[1](d,cloth,trim),cloth:id%4===3?stripes(cloth,trim,4,1.3):cloth,pleated:true,
      crop:id%4===3?'long':'short',hat:id%4===3?'band':'wrap',scarf:id%2?cloth:trim,stole:id%5===4?bleached:undefined}
  }
  const cloth=pick([bleached,saffron,linen,indigo,bleached,rust,teal],id),trim=pick([madder,indigo,turquoise,saffron],id)
  const long=[0,5,13,17].includes(id)
  return {...d,...cuts[1](d,cloth,trim),hem:long?29:14,sleeve:long?'wide':'short',neck:long?'collar':'beads',
    chest:!long&&id%4===2?'bare':undefined,stole:!long&&id%4===2?bleached:undefined,
    crop:'short',hat:pick(['turban','cap','turban','band'],id),scarf:pick([bleached,madder,saffron,indigo,linen],id),beard:d.beard?(id%2?'goatee':'full'):'stubble'}
}

function fjordClans(id){
  const d={...common(id),skin:pick([skins.rosy,skins.pale,skins.pale,skins.rosy],id),
    hair:old.includes(id)?hairs.grey:pick([hairs.blond,hairs.ginger,hairs.brown,hairs.blond,hairs.chestnut,hairs.ginger],id)}
  if(guards.includes(id))return {...d,cloth:id===11?madder:storm,trim:weld,braided:strap,border:2.1,hem:13,sleeve:'long',sleeves:umberWool,cuff:strap,belt:'broad',girdle:strap,neck:'hem',
    legs:peat,wraps:tow,feet:'boots',shoe:boot,crop:d.female?'plaits':'long',beard:d.female?false:'long',hat:'nasal',helm:steel,brass:id===11?bronze:darkIron,armour:'mail',
    cloak:id===11?wine:undefined,fall:20,bracer:leather,kit:['knife']}
  if(d.female)return {...d,...cuts[2](d,pick([madder,indigo,moss,rust,teal,umberWool,mauve],id),pick([weld,linen,brick,tow],id)),
    crop:pick(['plaits','plait','long'],id),hat:id%5===4?'cloth':undefined,scarf:linen,beads:pick([coral,turquoise,gold],id),kit:id%2?['keys']:undefined}
  const cloth=pick([fawn,teal,umberWool,storm,rust,olive,madder,slate],id)
  return {...d,...cuts[2](d,cloth,pick([weld,linen,brick],id)),legs:pick([storm,peat,umberWool],id),wraps:pick([tow,linen,fawn],id),
    crop:id%2?'short':'long',hat:pick(['wool','felt',undefined,'felt','hood',undefined],id),scarf:pick([umberWool,slate,moss,brick],id),beard:d.beard?'long':id%4===2?'full':'stubble',
    neck:id%4===0?'fur':'slit',cloak:[0,13].includes(id)?peat:undefined,kit:id%3?['knife']:[undefined,'purse']}
}

function jadeRivers(id){
  const d={...common(id),skin:pick([skins.honey,skins.amber,skins.honey],id),hair:old.includes(id)?(id===5?hairs.white:hairs.grey):hairs.raven}
  if(guards.includes(id))return {...d,cloth:brick,trim:brick,hem:13,sleeve:'long',sleeves:wine,cuff:strap,belt:'none',neck:'scarf',scarf:brick,legs:peat,wraps:tow,feet:'shoes',shoe:coal,
    crop:'short',beard:id===11?'goatee':false,hat:'lacquer',helm:id===11?bronze:darkIron,brass:bronze,plume:vermilion,armour:'plates',plate:id===11?wine:slate,lace:id===11?gold[4]:madder[3],bracer:leather}
  if(d.female)return {...d,...cuts[3](d,pick([wine,sage,indigo,jade,rose,teal,plum],id),pick([linen,tow,weld,bleached],id)),
    crop:id%3===1?'bun':'loops',under:bleached,pleated:true}
  const long=[5,13,22].includes(id),cloth=pick([navy,tow,jade,umberWool,indigo,sage,brick],id),trim=pick([linen,storm,weld,bleached],id)
  return {...d,...cuts[3](d,cloth,trim),...(long?{hem:30,flare:undefined,sleeve:'wide',border:1.8,sash:trim,legs:undefined}:{}),legs:long?undefined:pick([storm,peat,tow],id),
    crop:'knot',beard:id===5||id===22?'goatee':d.beard?'goatee':id===13?'moustache':'stubble',hat:pick(['cone',undefined,'cone','gauze',undefined],id),scarf:coal}
}

function torcKindred(id){
  const d={...common(id),skin:pick([skins.pale,skins.rosy,skins.warm,skins.pale],id),
    hair:old.includes(id)?hairs.grey:pick([hairs.ginger,hairs.brown,hairs.ginger,hairs.blond,hairs.chestnut],id)}
  const own=pick([pine,rust,indigo,moss,madder,umberWool,woad],id),line=pick([weld,linen,brick,ochre,tow],id)
  // Warriors wear the bronze cap with a knob. No helmet with horns is known
  // from anybody's head; the best of them fight bareheaded with limed hair.
  if(guards.includes(id))return {...d,...cuts[4](d,pick([madder,pine],id),weld),pinafore:undefined,hem:13,sleeve:'short',legs:plaid(peat,umberWool,rust,2.4,3.4),feet:'shoes',
    crop:id===19?'spikes':'long',hat:id===19?undefined:'knob',helm:bronze,brass:gold,beard:d.female?false:'moustache',
    cloak:plaid(pick([pine,indigo,wine],id),umberWool,weld,3,4.6),fall:20,armour:id===19?undefined:'mail',chest:id===19?'bare':undefined,bracer:leather,kit:['knife']}
  if(d.female)return {...d,...cuts[4](d,own,line),crop:pick(['plait','long','plaits'],id),
    cloak:id%4===0?checked(umberWool,fawn,tow):undefined,fall:10,hat:id%5===2?'shawl':undefined,scarf:own,kit:[undefined,id%2?'purse':'spindle']}
  return {...d,...cuts[4](d,own,line),legs:pick([stripes(peat,tow,4,1.5),plaid(umberWool,peat,brick,2.6,3.6),stripes(storm,sand,4,1.5)],id),
    crop:id%5===2?'short':'long',beard:d.beard?(id%2?'moustache':'full'):'moustache',
    cloak:[0,5,13].includes(id)?plaid(own,between(own,line,.4),line,3,4.6):undefined,fall:19,
    hat:id%6===2?'felt':undefined,scarf:umberWool}
}

const peoples=[aurelian,saffronLeague,fjordClans,jadeRivers,torcKindred]
export const wardrobe=peoples.map(dress=>Array.from({length:24},(_,id)=>dress(id)))

// The dress of a trade. A colour belongs to the trade with every people, so
// that a player learns it once; hats and cut stay those of the people. The
// sign of the trade is what it wears against its work (an apron, a hood, a
// net) and the tool at its belt.
// → what changes on the person, from the people n and their own clothes.
const by=(n,...list)=>list[n]
const shade=n=>by(n,'brim','brim','brim','cone','brim')          // against the sun
const snug=n=>by(n,'felt','cap','felt','cloth','felt')           // a small cap
const tied=n=>by(n,'cloth','turban','cloth','band','cloth')      // against dust and sparks
const covered=n=>by(n,'shawl','wrap','cloth','cone','shawl')
const cook=n=>by(n,'cook','wrap','cloth','cloth','cloth')
const bare=n=>n===1?{chest:'bare',neck:'bare'}:{}
const dresses={
  wood:(n,d,wear)=>({...wear(rust,peat),sleeve:n===2?'long':'rolled',vest:n===1?undefined:hide,hat:by(n,'felt','band','felt','band','felt'),scarf:umberWool,bracer:leather,kit:['axe']}),
  forester:(n,d,wear)=>({...wear(leaf,sand),hat:by(n,'petasos','turban','hood','cone','hood'),scarf:moss,back:'basket',kit:['sickle']}),
  mason:(n,d,wear)=>({...wear(ash,storm),hat:tied(n),scarf:linen,apron:hide,stained:true,sleeve:'rolled',glove:n===1?undefined:leather,kit:['chisel']}),
  fisher:(n,d,wear)=>({...wear(slate,linen),cloth:n===4?hoops(slate,linen,5,1.4):n===1?stripes(linen,slate,3,1.4):slate,pinafore:undefined,cross:n===3,chest:n===0?'shoulder':undefined,
    hat:by(n,'petasos','brim','wool','cone','brim'),scarf:n===0?umberWool:storm,sleeve:n===0||n===1?'short':'rolled',sleeves:undefined,hem:d.female&&n?17:13,legs:n>1?storm:undefined,short:true,wraps:undefined,feet:'bare',back:'net',belt:'cord',girdle:hide}),
  docker:(n,d,wear)=>({...wear(woad,linen,true),cloth:hoops(woad,linen,6,1.7),pinafore:undefined,cross:false,sleeves:undefined,skirt:undefined,hat:tied(n),scarf:madder,sleeve:'rolled',belt:'sash',sash:madder,vest:undefined,neck:'hem',trim:linen}),
  hunter:(n,d,wear)=>({...wear(umberWool,peat),hat:by(n,'petasos','band','wool','band','felt'),scarf:moss,back:'quiver',neck:'fur',fur:furs,bracer:leather,kit:['knife',undefined]}),
  scout:(n,d,wear)=>({...wear(indigo,weld),hat:by(n,'petasos','turban','hood','cone','hood'),scarf:navy,cloak:navy,border:weld,fall:18,kit:[undefined,'flask']}),
  farmer:(n,d,wear)=>({...wear(olive,linen),...(d.female?{}:bare(n)),cloth:n===1?bleached:n===4?checked(olive,sand,linen):olive,stole:n===1&&!d.female?bleached:undefined,hat:shade(n),band:leaf,scarf:leaf,
    apron:d.female?linen:undefined,bib:false,legs:n>1&&!d.female?peat:undefined,short:n===3,sleeve:n===1?'none':'rolled',feet:n===3||n===1?'bare':wear(olive,linen).feet,kit:['sickle']}),
  shepherd:(n,d,wear)=>({...wear(tow,umberWool),cloak:fleece,furry:true,fall:12,palla:undefined,stole:undefined,hat:by(n,'shawl','wrap','hood','cone','shawl'),scarf:fawn,kit:[undefined,'flask']}),
  geologist:(n,d,wear)=>({...wear(moss,tow),hat:by(n,'petasos','turban','felt','cone','brim'),scarf:umberWool,back:'pack',bed:madder,kit:['hammer']}),
  builder:(n,d,wear)=>({...wear(ochre,brick,true),pinafore:undefined,sleeves:undefined,hat:tied(n),scarf:madder,tie:madder,apron:leather,bib:false,stained:true,sleeve:'rolled',kit:['hammer','cloth']}),
  smith:(n,d,wear)=>({...wear(n===0?linen:soot,madder),...bare(n),sleeve:n===2||n===3?'rolled':n===0?'short':'none',apron:leather,stained:true,hat:by(n,undefined,'cloth',undefined,'band',undefined),scarf:umberWool,
    crop:n===2||n===4?'long':n===3?'knot':'short',bracer:strap,kit:['hammer','tongs']}),
  smelter:(n,d,wear)=>({...wear(rust,soot),apron:boot,stained:true,hat:'leather',leather:hide,glove:strap,sleeve:'rolled',kit:[undefined,'tongs']}),
  leather:(n,d,wear)=>({...wear(sand,leather),apron:hide,stained:true,sleeve:'rolled',hat:snug(n),scarf:leather,kit:['knife']}),
  carpenter:(n,d,wear)=>({...wear(woad,linen),apron:tow,sleeve:'rolled',hat:snug(n),scarf:ochre,kit:['saw','hammer']}),
  miller:(n,d,wear)=>({...wear(bleached,ash),apron:linen,hat:by(n,'cap','turban','cloth','cloth','cloth'),scarf:bleached,sleeve:'rolled',kit:[undefined,'brush']}),
  baker:(n,d,wear)=>({...wear(linen,rust),apron:bleached,hat:cook(n),scarf:bleached,sleeve:'rolled',kit:[undefined,'cloth']}),
  butcher:(n,d,wear)=>({...wear(linen,brick),apron:brick,stained:true,hat:snug(n),scarf:brick,sleeve:'rolled',kit:['cleaver','knife']}),
  brewer:(n,d,wear)=>({...wear(umberWool,moss),apron:moss,hat:snug(n),scarf:moss,sleeve:'rolled',kit:[undefined,'flask']}),
  weaver:(n,d,wear)=>({...wear(n===4?pine:mauve,n===4?weld:linen),hat:n===1?'wrap':n===0?'band':undefined,scarf:n===0?linen:mauve,yarn:woad,apron:undefined,kit:['spindle','purse']}),
  merchant:(n,d,wear)=>({...wear(purple,gold),hem:Math.max(d.hem,28),flare:undefined,legs:undefined,wraps:undefined,sleeve:n?'wide':'long',feet:'shoes',shoe:boot,girdle:gold,
    cloth:n===0&&!d.female?clavi(bleached,purple):wear(purple,gold).cloth,stole:n===0?purple:undefined,hat:by(n,undefined,'turban','wool','gauze',undefined),scarf:n===3?coal:n===1?bleached:purple,
    neck:by(n,'bare','collar','fur','bare','torc'),fur:furs,cloak:n===4?plaid(purple,plum,gold,3,4.6):undefined,fall:18,kit:['purse','purse']}),
  host:(n,d,wear)=>({...wear(madder,linen),apron:bleached,hat:by(n,undefined,'wrap','cloth',undefined,undefined),scarf:n===1?madder:bleached,sleeve:'rolled',kit:[undefined,'cloth']}),
  scholar:(n,d,wear)=>({...wear(bleached,indigo),cloth:n===4?bleached:wear(bleached,indigo).cloth,hem:30,flare:undefined,legs:undefined,wraps:undefined,sleeve:by(n,'short','none','wide','wide','wide'),
    feet:n===1?'sandals':'shoes',shoe:n===1?hide:boot,stole:n<2?indigo:undefined,cloak:n===2||n===4?indigo:undefined,border:n===3?indigo:n===4?weld:undefined,fall:n>1?18:undefined,
    hat:by(n,undefined,'cap','hood','gauze','hood'),scarf:by(n,indigo,indigo,indigo,coal,bleached),kit:['purse',undefined]}),
  miner:(n,d,wear)=>({...wear(fawn,peat),cloth:n===4?checked(ash,storm,fawn):ash,hat:'leather',leather:hide,glove:strap,sleeve:'long',cuff:peat,back:'pickaxe',kit:['flask'],stained:true}),
  digger:(n,d,wear)=>({...wear(clayey,linen,true),...(d.female?{}:bare(n)),pinafore:undefined,sleeves:undefined,hat:tied(n),scarf:linen,sleeve:n===1?'none':'rolled',legs:n>1?peat:undefined,short:true,wraps:undefined,feet:'bare',apron:d.id===9?earth:undefined}),
  minter:(n,d,wear)=>({...wear(wine,gold),apron:strap,hat:'cap',scarf:soot,sleeve:'rolled',kit:['hammer','purse']}),
  ostler:(n,d,wear)=>({...wear(sand,leather),hat:snug(n),scarf:brick,neck:n===4?'torc':'scarf',vest:leather,back:'coil',kit:[undefined,'brush']}),
  swineherd:(n,d,wear)=>({...wear(rose,peat),apron:earth,stained:true,bib:false,hat:shade(n),band:rose,sleeve:'rolled',kit:[undefined,'purse']}),
  dairy:(n,d,wear)=>({...wear(teal,linen),apron:bleached,hat:tied(n),scarf:bleached,sleeve:'rolled'}),
  beekeeper:(n,d,wear)=>({...wear(weld,linen),hat:shade(n),net:true,band:ochre,glove:hide,sleeve:'long',palla:undefined,stole:undefined,kit:[undefined,'brush']}),
  water:(n,d,wear)=>({...wear(woad,linen),hat:covered(n),scarf:n===3?woad:linen,sleeve:'rolled',palla:undefined,kit:[undefined,'flask']}),
  burner:(n,d,wear)=>({...wear(soot,rust),cloth:coal,hat:by(n,'hood','turban','hood','band','hood'),scarf:soot,glove:strap,sleeve:'long',cuff:rust,kit:[undefined,'tongs']})
}
const clayey=rust.map((c,i)=>blend(c,umberWool[i],.5))

const book=JSON.parse(readFileSync(new URL('trades.json',import.meta.url),'utf8'))
export const kinds=book.kinds,sheets=book.sheets
// Every resident who is seen in the dress of a trade, those with work in the
// open first: [trade, resident]. The game counts them on from the 24 (dress.gd).
const pairs=[]
for(const open of [true,false])for(const [trade,...ids] of Object.values(kinds))
  if(book.outdoor.includes(trade)===open)for(const id of ids)
    if(!pairs.some(([t,i])=>t===trade&&i===id))pairs.push([trade,id])
export const dressed=pairs
export const outdoors=pairs.filter(([trade])=>book.outdoor.includes(trade)).length
export const rowOf=(trade,id)=>24+pairs.findIndex(([t,i])=>t===trade&&i===id)

const made=new Map()
export function dress(n,id,trade){
  if(!trade)return wardrobe[n][id]
  const name=[n,id,trade].join('/')
  if(!made.has(name)){
    const own=wardrobe[n][id],{skin,hair,beard,crop,earring}=own
    const base={...common(id),skin,hair,beard,crop,earring,hem:own.hem}
    // Work in the open shortens a long skirt.
    const active=book.outdoor.includes(trade)&&trade!=='shepherd'
    const wear=(cloth,trim,work=active)=>cuts[n](base,cloth,trim,work)
    made.set(name,{...base,...dresses[trade](n,base,wear)})
  }
  return made.get(name)
}
