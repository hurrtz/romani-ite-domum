import {readFileSync} from 'node:fs'
import {flatPalette as palette} from './ink.mjs'

// Who wears what. The renderer (costume.mjs) knows the garments; this file
// dresses the 24 residents of each people and every trade that is seen out
// of doors. A person keeps face, hair, build and beard in each dress.
// Use the three middle values (2–4) on surfaces. The seam, deep shade
// and pinpoint light are reserved for drawn accents.
const red=palette('421c32 652139 90273b b4363f dc5143 ff8661')
const wine=palette('321c32 4e2034 751e38 9b2940 c44251 ef675b')
const blue=palette('1d2332 172f40 16485a 116772 299791 57c5ad')
const pine=palette('1b2034 192b41 233f51 2a5765 39717a 659598')
const ochre=palette('68302b 8a3c24 b85726 d77b2a f0a339 ffd167')
const gold=palette('693224 8e4924 b36a23 e9a23c ffd768 fff2ae')
const flax=palette('693537 986051 b98966 e5b67c ffdda2 fff0cd')
const hide=palette('35202b 4b2531 68332b 91472b bc6933 e8984a')
const boot=palette('251b27 39202c 4d292b 6d372d 8f4b30 c2713c')
const chestnut=palette('321d29 481f29 6b2c25 8f3720 b15728 e98b42')
const silver=palette('332439 483b50 62576b 8b8492 bcbac1 f5eade')
const black=palette('211927 271e2b 332939 423343 564251 795d60')
const sun=palette('632731 8e3932 b95837 e5814f ffaa68 ffd294')
const warm=palette('713033 924237 c16449 e58a60 ffb67d ffdeb0')
const olive=palette('592532 74302e 9d4731 bd603b e18a55 f9b971')

const moss=palette('1e272c 273c35 3d5941 608844 86ab54 b7cf77')
const plum=palette('311d35 542541 72304f 984567 c76584 e8939a')
const lapis=palette('1b1d38 292956 384579 415da0 6088ce 85b4e8')
const bronze=palette('413031 624137 8c5c37 b58544 e5ad54 ffd68a')

// Cloth, skins and hair of the other four peoples.
const indigo=palette('1a1a3c 262a5e 34408a 4659b4 6a84d6 9cb4ee')
const saffron=palette('6a2c1c 96441c c8701e eea02c ffc850 ffe894')
const madder=palette('3c1626 661c2c 962832 c43c38 e65e48 ff9070')
const teal=palette('10282e 164048 1c6068 28888a 4cb4aa 8ce0cc')
const cream=palette('5c4638 94785c c8aa82 ead2a8 fcecca fffaec')
const bone=palette('4c4650 847c80 bcb4b0 e2dcd2 f8f4ea ffffff')
const soot=palette('16141c 201e28 2e2a34 403a44 565060 746c78')
const earth=palette('2a1a1a 46281e 6a4028 8e5a36 b47a4c d8a274')
const leaf=palette('18261a 243e22 38602c 548438 78aa4a a8d272')
const rust=palette('341814 5a2618 8a3c1e b6562a d87a40 f4a86c')
const slate=palette('1c222e 2c3648 425066 5c6e86 8094a8 acc0ce')
const mauve=palette('2a1c36 46305a 684a80 8c68a4 b08cc4 d4b6e0')
const rose=palette('48202c 743444 a4505c cc7478 e89c98 fcc8bc')
const jade=palette('0e2c28 164840 206c5c 34947a 5cbc9c 98e2c4')
const vermilion=palette('4c1014 7e1c18 b42e1c e04c28 f8784a ffae80')
const night=palette('14142a 1e2044 2c3262 404a84 5e6ca8 8c9acc')
const umberCloth=palette('361c18 5c3020 8a4c2c b06a3c d08c54 ecb47c')
const straw=palette('5e3c1c 8c6026 bc8e38 e2b954 f6da80 fff2b4')
const steel=palette('262a38 3c4456 5c6678 88929e b4bcc2 e4eaea')
const mail=palette('242834 383e4c 525a68 747e8a 98a2aa c4ccd0')
const furs=palette('3a2a26 5c463c 846a58 ac9078 cfb69a ece0c8')

const ebony=palette('28141a 402018 5a2e20 74402a 8e5436 b0744e')
const umber=palette('341a1a 52281c 703a24 8e5030 aa683e c88c5c')
const sienna=palette('3e2020 623020 88482a a86036 c47c48 e0a470')
const pale=palette('7a3c38 a45c4c cc8468 f0ac88 ffc8a4 ffe4cc')
const rosy=palette('7c3636 a85048 d0745e f29c7c ffbc9a ffdcc4')
const amber=palette('6e3a26 98582e c48042 e8a660 fcc480 ffe2b0')
const honey=palette('74402a 9e6236 c88e50 ecb472 ffd094 ffe8c0')

const raven=palette('14121c 1c1a26 262432 343244 484660 686684')
const ash=palette('343440 50505e 74747e 9c9ca2 c4c4c4 ececea')
const blond=palette('5c3a1c 8a5e26 ba8a34 e4b84c f8da7a fff4b8')
const ginger=palette('461a12 722a14 a2441a d06426 ee8c40 ffbc74')
const brown=palette('22161a 382220 543428 724a34 926448 b88a64')

export const palettes={red,wine,blue,pine,ochre,gold,flax,hide,boot,chestnut,silver,black,sun,warm,olive,moss,plum,lapis,bronze,bone,straw,steel}

// The four oldest looks are the Romans of the carrier study.
const romans=[
  {id:0,cloth:red,trim:flax,scarf:wine,hair:chestnut,skin:sun,girth:1.18,hem:12,beard:true},
  {id:1,cloth:blue,trim:gold,scarf:flax,hair:silver,skin:warm,girth:.92,hem:23,bun:true},
  {id:2,cloth:ochre,trim:flax,scarf:plum,hair:black,skin:olive,girth:.91,hem:14,cap:true},
  {id:3,cloth:plum,trim:flax,scarf:wine,hair:black,skin:sun,girth:.94,hem:21,bun:true,braid:true},
  {id:4,cloth:moss,trim:gold,scarf:flax,hair:chestnut,skin:olive,girth:1.04,hem:19,bun:true,veil:true},
  {id:5,cloth:lapis,trim:flax,scarf:blue,hair:silver,skin:sun,girth:1.05,hem:14,beard:true,curl:true},
  {id:6,cloth:flax,trim:pine,scarf:blue,hair:black,skin:sun,girth:1.04,hem:12,beard:true,apron:hide},
  {id:7,cloth:ochre,trim:flax,scarf:wine,hair:chestnut,skin:warm,girth:.94,hem:19,bun:true,apron:boot},
  {id:8,cloth:blue,trim:gold,scarf:flax,hair:chestnut,skin:olive,girth:1.17,hem:13,beard:true,cap:true,apron:hide},
  {id:9,cloth:flax,trim:plum,scarf:plum,hair:black,skin:warm,girth:.96,hem:20,bun:true,veil:true,apron:pine},
  {id:10,cloth:moss,trim:flax,scarf:ochre,hair:chestnut,skin:sun,girth:1.08,hem:11,curl:true,apron:boot},
  {id:11,cloth:red,trim:gold,scarf:wine,hair:black,skin:sun,girth:1.08,hem:12,helm:bronze,crest:true},
  {id:12,cloth:lapis,trim:gold,scarf:plum,hair:black,skin:warm,girth:.95,hem:22,bun:true,veil:true},
  {id:13,cloth:blue,trim:gold,scarf:red,hair:chestnut,skin:olive,girth:1.09,hem:12,curl:true},
  {id:14,cloth:flax,trim:pine,scarf:blue,hair:black,skin:sun,girth:.98,hem:18,bun:true},
  {id:15,cloth:moss,trim:flax,scarf:ochre,hair:black,skin:sun,girth:1.12,hem:12,beard:true,cap:true},
  {id:16,cloth:red,trim:gold,scarf:flax,hair:silver,skin:olive,girth:1.03,hem:21,bun:true,braid:true},
  {id:17,cloth:ochre,trim:pine,scarf:wine,hair:chestnut,skin:warm,girth:.98,hem:14},
  {id:18,cloth:wine,trim:flax,scarf:red,hair:chestnut,skin:warm,girth:.96,hem:15,helm:silver},
  {id:19,cloth:red,trim:bronze,scarf:wine,hair:black,skin:olive,girth:1.13,hem:11,beard:true,helm:silver},
  {id:20,cloth:wine,trim:gold,scarf:red,hair:black,skin:sun,girth:1,hem:14,helm:bronze},
  {id:21,cloth:plum,trim:gold,scarf:blue,hair:black,skin:warm,girth:.94,hem:19,bun:true,braid:true,apron:flax},
  {id:22,cloth:pine,trim:ochre,scarf:red,hair:silver,skin:sun,girth:1.1,hem:12,beard:true,curl:true,apron:hide},
  {id:23,cloth:ochre,trim:flax,scarf:moss,hair:chestnut,skin:olive,girth:1.02,hem:20,bun:true,veil:true,apron:hide},
]
// Match the shorter step of the three study builds to their new wearers.
export const build=id=>romans[id].bun||id===18||id===20?1:romans[id].girth>1?0:2

const women=[1,3,4,7,9,12,14,16,18,20,21,23]
export const guards=[11,18,19,20]
const old=[1,5,16,22]
const bearded=[0,5,6,8,15,19,22]
const pick=(list,id)=>list[id%list.length]

// Everybody of a people shares its cut of clothes. Dyes, hair and headgear
// tell the residents apart.
const common=id=>({id,girth:romans[id].girth,beard:bearded.includes(id),
  gold,leather:hide,linen:bone,straw,beads:teal,fur:furs,mail,pin:madder,bed:madder})

// The Saffron League of the desert coast: long bright shirts, sashes, bead
// collars and wound cloth against the sun.
function saffronLeague(id){
  const w=women.includes(id),d={...common(id),cut:'kaftan',neck:'collar',
    skin:pick([umber,ebony,sienna,ebony,umber],id),hair:old.includes(id)?ash:raven,
    cloth:pick([indigo,saffron,cream,madder,teal,cream,rust,mauve,saffron,cream,leaf,madder],id<12?id:id+5),
    trim:pick([saffron,madder,indigo,saffron,cream,teal,cream,saffron],id),
    sash:pick([madder,indigo,saffron,teal,madder,rust],id),
    beads:pick([teal,madder,indigo],id),shoe:boot,sleeve:id%3===1?'wide':undefined}
  if(guards.includes(id))return {...d,hem:12,crop:'short',beard:id===19,cloth:cream,trim:indigo,sash:indigo,
    hat:'plume',helm:bronze,plume:id===11?madder:bone,scarf:indigo,armour:'scale',neck:'collar',beads:indigo,sleeve:undefined,bracer:bronze}
  if(w)return {...d,bun:true,hem:[22,20,23,21][id%4],crop:'short',hat:id%5===3?undefined:'wrap',
    ...(id%5===3?{crop:'crown'}:{}),scarf:pick([saffron,madder,indigo,teal,cream],id),bands:id%2===0}
  const long=[0,5,13,17].includes(id)
  return {...d,bun:long,hem:long?20:13,crop:'short',hat:pick(['turban','cap','turban','band'],id),
    scarf:pick([cream,madder,saffron,indigo,bone],id),beard:d.beard?(id%2?'goatee':true):false}
}

// The Fjord Clans: wool, fur and bound legs, brooches, long beards.
function fjordClans(id){
  const w=women.includes(id),d={...common(id),cut:'wool',neck:id%4===0?'fur':'hem',sleeve:'long',
    skin:pick([rosy,pale,pale,rosy],id),hair:old.includes(id)?ash:pick([blond,ginger,brown,blond,brown,ginger],id),
    cloth:pick([teal,flax,leaf,cream,lapis,rust,slate,cream,madder,flax,earth,teal],id<12?id:id+5),
    trim:pick([ochre,madder,cream,teal,cream,saffron],id),shoe:earth,
    legs:pick([earth,slate,brown,soot],id),wraps:pick([flax,furs,cream],id),beads:pick([madder,teal,saffron],id)}
  if(guards.includes(id))return {...d,hem:12,crop:id===18||id===20?'plaits':'long',beard:id===11||id===19?'long':false,hat:'nasal',helm:steel,
    armour:'mail',cloth:pick([madder,teal],id),trim:ochre,cloak:id===11?madder:undefined,border:furs,fall:20,neck:'hem',gold:bronze,sleeve:'long',sleeves:slate,cuff:hide}
  if(w)return {...d,bun:true,hem:[22,21,23,20][id%4],crop:id%3===0?'plaits':id%3===1?'plait':'long',legs:undefined,wraps:undefined,
    cloth:pick([flax,cream,bone],id),sleeves:pick([flax,cream,bone],id),
    pinafore:pick([madder,lapis,leaf,rust,teal,mauve],id>11?id+3:id),gold:bronze,neck:'hem',
    hat:id%5===4?'cloth':undefined,scarf:pick([cream,madder,flax],id)}
  return {...d,hem:12,crop:id%2?'short':'long',hat:pick(['wool','felt',undefined,'felt','hood',undefined],id),
    scarf:pick([madder,slate,leaf,earth,teal],id),beard:d.beard?'long':id%4===2?true:false,
    cloak:id===0||id===13?slate:undefined,border:furs}
}

// The Jade Rivers: crossed collars, broad sashes, wide sleeves, a knot of
// black hair and straw hats against sun and rain.
function jadeRivers(id){
  const w=women.includes(id),d={...common(id),cut:'robe',neck:'bare',sleeve:'long',
    skin:pick([honey,amber,honey,amber],id),hair:old.includes(id)?ash:raven,
    cloth:pick([night,rose,jade,cream,vermilion,slate,indigo,mauve,teal,bone,leaf,plum],id<12?id:id+5),
    trim:pick([cream,bone,saffron,jade,bone,vermilion],id),
    sash:pick([vermilion,jade,saffron,night,cream],id),pin:gold,shoe:soot,legs:pick([slate,cream,night,soot],id)}
  if(guards.includes(id))return {...d,hem:12,crop:'short',hat:'lacquer',helm:steel,plume:vermilion,
    armour:'plates',plate:id===11?vermilion:slate,lace:id===11?gold:vermilion,cloth:vermilion,trim:gold,
    sash:night,beard:id===11?'goatee':false,sleeve:'long',sleeves:night,cuff:gold}
  if(w)return {...d,bun:true,hem:[23,22,21,23][id%4],crop:id%3===1?'bun':'loops',legs:undefined,sleeve:'wide',
    trim:pick([bone,vermilion,saffron,jade],id),scarf:cream}
  const long=[5,13,22].includes(id)
  return {...d,bun:long,hem:long?22:13,crop:'knot',beard:d.beard?'goatee':id===13?'moustache':false,
    hat:pick(['cone',undefined,'cone','gauze',undefined],id),scarf:soot,sleeve:long?'wide':'long'}
}

// The Torc Kindred: checked wool in many colours, striped trousers, a cloak
// pinned at the shoulder, gold at the neck and long moustaches.
function torcKindred(id){
  const w=women.includes(id),d={...common(id),cut:'plaid',neck:'torc',sleeve:id%2?'long':undefined,
    skin:pick([pale,rosy,warm,pale],id),hair:old.includes(id)?ash:pick([ginger,brown,ginger,blond,brown],id),
    cloth:pick([leaf,rust,lapis,madder,teal,ochre,moss,wine,earth,flax,slate,saffron],id<12?id:id+5),
    check:pick([saffron,cream,madder,leaf,ochre,pine],id),trim:pick([madder,saffron,cream,ochre],id),shoe:hide,
    legs:pick([rust,pine,flax,lapis],id),stripe:pick([saffron,cream,madder],id)}
  if(d.trim===d.cloth)d.trim=cream
  if(d.check===d.cloth)d.check=cream
  if(d.legs===d.cloth)d.legs=earth
  if(guards.includes(id))return {...d,hem:11,crop:id===19?'spikes':'long',hat:id===19?undefined:'horns',helm:bronze,
    beard:id===11||id===19?'moustache':false,cloak:pick([leaf,madder,lapis],id),tartan:pick([saffron,pine,cream],id),fall:20,
    armour:id===19?undefined:'mail',cloth:pick([madder,leaf],id),check:saffron,sleeve:'none',bracer:bronze}
  if(w)return {...d,bun:true,hem:[22,21,23,20][id%4],crop:pick(['plaits','long','plait'],id),legs:undefined,rays:id%2?8:undefined,
    cloak:id%4===0?d.check:undefined,tartan:id%4===0?d.cloth:undefined,fall:9,
    hat:id%5===2?'shawl':undefined,scarf:pick([madder,leaf,lapis],id)}
  return {...d,hem:12,crop:id%5===2?'short':'long',beard:d.beard?(id%2?'moustache':true):'moustache',rays:id%3===0?8:undefined,
    cloak:[0,5,13].includes(id)?d.check:undefined,tartan:[0,5,13].includes(id)?d.cloth:undefined,
    hat:id%6===2?'felt':undefined,scarf:d.check}
}

const peoples=[id=>romans[id],saffronLeague,fjordClans,jadeRivers,torcKindred]
export const wardrobe=peoples.map(dress=>Array.from({length:24},(_,id)=>dress(id)))

// The dress of a trade. A colour belongs to the trade with every people, so
// that a player learns it once; hats and cut stay those of the people.
// → what changes on the person, from the people n, the resident and their own clothes.
const by=(n,...list)=>list[n]
const shade=n=>by(n,'brim','brim','brim','cone','brim')          // against the sun
const snug=n=>by(n,'felt','cap','felt','cloth','felt')           // a small cap
const tied=n=>by(n,'cloth','turban','cloth','cloth','cloth')     // against dust and sparks
const short={bun:false,hem:12}
const trousers=n=>n?{legs:by(n,0,cream,earth,slate,earth),wraps:n===2?flax:undefined,stripe:undefined}:{}
const dresses={
  wood:(n,d)=>({...short,cloth:rust,trim:flax,sleeve:'rolled',vest:hide,hat:by(n,undefined,'band','felt','cloth',undefined),scarf:madder,crop:by(n,'short','short','long','knot','long'),bracer:hide,...trousers(n)}),
  forester:(n,d)=>({...short,cloth:leaf,trim:moss,hat:by(n,'felt','turban','hood','cone','hood'),scarf:leaf,back:'basket',sleeve:n===2?'long':undefined,...trousers(n)}),
  mason:n=>({...short,cloth:bone,trim:slate,hat:tied(n),scarf:bone,apron:hide,sleeve:'rolled',glove:hide,...trousers(n)}),
  fisher:n=>({...short,cloth:slate,check:bone,bands:true,trim:bone,hat:shade(n),scarf:lapis,sleeve:'rolled',barefoot:true,legs:undefined,back:'basket',sash:lapis}),
  docker:(n,d)=>({...(d.bun?{hem:15}:short),cloth:lapis,trim:bone,check:bone,bands:true,hat:tied(n),scarf:madder,sleeve:'rolled',sash:madder,pinafore:undefined,...(d.bun?{}:trousers(n))}),
  hunter:n=>({...short,cloth:earth,trim:furs,hat:by(n,'felt','band','wool','cloth','felt'),scarf:leaf,back:'quiver',neck:'fur',fur:furs,bracer:hide,sleeve:n===2?'long':undefined,...trousers(n)}),
  scout:n=>({...short,cloth:lapis,trim:saffron,hat:by(n,'felt','turban','hood','cone','hood'),scarf:night,cloak:night,border:saffron,fall:18,neck:'hem',...trousers(n)}),
  farmer:(n,d)=>({cloth:cream,trim:leaf,hat:shade(n),scarf:leaf,sash:leaf,apron:d.bun?moss:undefined,bib:false,sleeve:n===2?'long':'rolled',pinafore:undefined}),
  shepherd:(n,d)=>({cloth:flax,trim:furs,cloak:furs,border:bone,fall:12,hat:by(n,'shawl','wrap','cloth','cone','shawl'),scarf:cream,sash:earth,pinafore:undefined}),
  geologist:n=>({...short,cloth:moss,trim:flax,hat:shade(n),scarf:earth,back:'pack',bed:madder,...trousers(n)}),
  builder:(n,d)=>({...(d.bun?{hem:16,bun:false}:short),cloth:saffron,trim:madder,hat:tied(n),scarf:madder,apron:hide,bib:false,sleeve:'rolled',sash:madder,pinafore:undefined,crop:n?d.crop:'short',...trousers(n)}),
  smith:n=>({...short,cloth:soot,trim:madder,sleeve:'none',apron:hide,hat:tied(n),scarf:madder,glove:boot,bracer:hide,...trousers(n)}),
  smelter:(n,d)=>({...(d.bun?{}:short),cloth:rust,trim:soot,apron:boot,hat:'leather',glove:boot,sleeve:'rolled',pinafore:undefined,...(d.bun?{}:trousers(n))}),
  leather:(n,d)=>({cloth:ochre,trim:hide,apron:hide,sleeve:'rolled',hat:snug(n),scarf:hide,pinafore:undefined}),
  carpenter:(n,d)=>({...(d.bun?{}:short),cloth:indigo,trim:flax,apron:flax,hat:snug(n),scarf:ochre,sleeve:'rolled',pinafore:undefined}),
  miller:(n,d)=>({cloth:bone,trim:cream,apron:bone,hat:tied(n),scarf:bone,sleeve:'rolled',pinafore:undefined,sash:cream}),
  baker:(n,d)=>({cloth:cream,trim:rose,apron:bone,hat:'cook',sleeve:'rolled',pinafore:undefined,sash:rose}),
  butcher:(n,d)=>({cloth:bone,trim:madder,apron:madder,hat:snug(n),scarf:madder,sleeve:'rolled',pinafore:undefined}),
  brewer:(n,d)=>({cloth:earth,trim:leaf,apron:leaf,hat:snug(n),scarf:leaf,sleeve:'rolled',pinafore:undefined}),
  weaver:(n,d)=>({cloth:mauve,trim:cream,apron:cream,hat:by(n,'shawl','wrap','cloth',undefined,'shawl'),scarf:mauve,pinafore:undefined,sash:cream}),
  scribe:(n,d)=>({bun:true,hem:Math.max(d.hem,20),cloth:night,trim:gold,hat:by(n,undefined,'turban','felt','gauze','felt'),scarf:n===3?soot:bone,sleeve:n?'wide':undefined,crop:n?d.crop:d.crop??'short',pinafore:undefined,sash:gold,back:'bag'}),
  merchant:(n,d)=>({bun:true,hem:Math.max(d.hem,19),cloth:plum,trim:gold,hat:by(n,'cap','turban','wool','gauze','felt'),scarf:n===3?soot:plum,sleeve:n?'wide':undefined,neck:n===2?'fur':n===4?'torc':n===1?'collar':'hem',back:'bag',pinafore:undefined,sash:gold,crop:d.crop??'short'}),
  host:(n,d)=>({cloth:madder,trim:bone,apron:bone,hat:by(n,undefined,'wrap','cloth',undefined,undefined),scarf:bone,pinafore:undefined,sleeve:'rolled',crop:n?d.crop:d.crop??'bun',sash:bone}),
  miner:n=>({...short,cloth:slate,trim:soot,apron:boot,hat:'leather',leather:earth,glove:hide,sleeve:'long',...trousers(n)}),
  digger:(n,d)=>({...(d.bun?{hem:15}:short),cloth:umberCloth,trim:cream,hat:tied(n),scarf:cream,sleeve:'rolled',barefoot:true,legs:undefined,apron:d.id===9?earth:undefined,pinafore:undefined}),
  minter:n=>({...short,cloth:wine,trim:gold,apron:boot,hat:'cap',scarf:soot,sleeve:'rolled',...trousers(n)}),
  ostler:n=>({...short,cloth:ochre,trim:boot,hat:snug(n),scarf:madder,neck:'scarf',vest:boot,back:'coil',...trousers(n)}),
  swineherd:(n,d)=>({cloth:rose,trim:boot,apron:earth,bib:false,hat:shade(n),scarf:rose,sleeve:'rolled',pinafore:undefined}),
  dairy:(n,d)=>({cloth:teal,trim:bone,apron:bone,hat:tied(n),scarf:bone,sleeve:'rolled',pinafore:undefined,sash:bone}),
  beekeeper:(n,d)=>({cloth:flax,trim:ochre,hat:shade(n),net:true,scarf:ochre,glove:furs,sleeve:'long',pinafore:undefined,sash:ochre}),
  water:(n,d)=>({cloth:blue,trim:bone,hat:by(n,'shawl','wrap','cloth','cone','shawl'),scarf:bone,sleeve:'rolled',pinafore:undefined,sash:bone}),
  burner:n=>({...short,cloth:soot,trim:rust,hat:by(n,'hood','turban','hood','cloth','hood'),scarf:soot,glove:boot,sleeve:'long',cuff:soot,...trousers(n)})
}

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
    const own=wardrobe[n][id]
    // The Romans of the study keep their hair under the cap of a trade.
    const base=own.cut?own:{...common(id),neck:'hem',shoe:boot,...own,cut:'tunic',helm:undefined,crest:undefined,
      cap:false,veil:false,curl:false,braid:false,apron:undefined,crop:own.bun?(own.braid?'plait':'bun'):own.curl?'crown':'short'}
    made.set(name,{...base,cloak:undefined,tartan:undefined,rays:undefined,armour:undefined,check:own.check,...dresses[trade](n,base)})
  }
  return made.get(name)
}
