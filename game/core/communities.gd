extends RefCounted

# Fictional trading communities with equal access to every craft and ending.
const NAMES := ["Aurelia","Saffron League","Fjord Clans","Jade Rivers","Torc Kindred"]
# Planned names have no save IDs, artwork or eligibility for a random draw.
const PLANNED := ["Greeks","Egyptians","Parthians","Nabataeans","Dacians","Yayoi Japanese"]
const HERITAGE := ["Roman","West African Sahel","Norse • Viking age","Chinese","Celtic • Iron Age"]
const SPECIALTIES := [
	["mine","foundry","smith"],
	["pan","mint","tanner"],
	["pier","lodge","saw"],
	["farm","loom","well"],
	["ranch","brew","quarry"]
]
const DESCRIPTIONS := [
	"Faster iron mining, smelting and toolmaking.",
	"Faster gold washing, minting and tanning.",
	"Faster fishing, logging and sawing.",
	"Faster farming, weaving and water drawing.",
	"Faster cattle farming, brewing and stonecutting."
]
# How soldiers bear the weather where seasons matter (owner, 2026-12-24):
# 1 at home in it, 0 used to it, -1 they suffer (climate.gd).
const COLD := [-1,-1,1,-1,0]
const HEAT := [0,1,-1,0,-1]
# The ground their soldiers fight best and worst on (footing.gd): 0 open,
# 1 forest, 2 coast, 3 mountains, 4 wetland. Wetland alone would leave the
# Jade Rivers without good ground on most islands, so every shore suits them.
const STRONG := [[0],[0],[2],[4,2],[1]]
const WEAK := [[1],[1],[3],[0],[0]]
const GIVEN := [
	["Livia","Gaius","Neria","Titus","Lucia","Marus","Vita","Cato","Olia","Felix","Sila","Remo"],
	["Awa","Moussa","Binta","Idris","Nana","Sékou","Fanta","Malik","Aminata","Yaro","Mari","Issa"],
	["Edda","Arne","Tove","Finn","Alva","Leif","Signe","Ivar","Liv","Nils","Asta","Roar"],
	["Mei","Jun","Lin","Hao","Yun","Tao","Li","Wei","Yan","Shen","Jia","Jin"],
	["Brigid","Cormac","Eithne","Bran","Morwen","Tadhg","Aine","Lugh","Riona","Cael","Nessa","Owain"]
]
const FAMILY := [
	["Valen","Novi","Faro","Riva","Sol","Mara","Aster","Vale","Taro","Gala","Neri","Alba"],
	["Diallo","Keita","Bah","Traoré","Sissoko","Barry","Sy","Bâ","Sow","Koné","Touré","Cissé"],
	["Holm","Reed","Kerr","Lind","Dahl","Brook","West","Mere","Berg","Fenn","Shaw","Pike"],
	["Shu","Han","Zhou","Chen","Sun","Li","Gu","Wen","Luo","Wang","Min","Lan"],
	["Brannagh","Conlan","Dunmore","Ferris","Glenane","Keane","Lennon","Morrow","Quinlan","Rowan","Tierney","Whelan"]
]

# A separate set of family names keeps the first reserve guards distinct
# from carriers with the same badge number.
const HOUSES := [
	["Vesta","Caro","Pavo","Nauta","Lito","Tellus","Rosa","Doria","Alto","Pia","Ala","Luna"],
	["Camara","Diarra","Dembélé","Ka","Diop","Kanté","Ndao","Fall","Coulibaly","Gaye","Sarr","Kane"],
	["Knut","Storm","Havn","Tarn","Eik","Skog","Vale","Lyng","Frost","Flint","Dune","Moss"],
	["Ma","Wu","He","Yang","Guo","Hu","Xu","Zhao","Gao","Cheng","Deng","Tang"],
	["Cairn","Dun","Ard","Moor","Lough","Fern","Heath","Glen","Tor","Brae","Holly","Rath"]
]

static func citizen(culture: int, id: int, watch := false) -> String:
	var name: String = GIVEN[culture][id%12]
	var pool: Array = HOUSES[culture] if watch else FAMILY[culture]
	var family: String = pool[(id*7+floori(id/12.0))%12]
	var suffix := "" if id<144 else " "+str(1+floori(id/144.0))
	return (family+" "+name if culture==3 else name+" "+family)+suffix

static func bonus(culture: int, kind: String) -> float:
	return 1.25 if kind in SPECIALTIES[culture] else 1.0
