extends RefCounted

# Recipes and descriptions are shared by production, inspections and placement.
const GOODS := {
	"furniture":"Furniture", "barrel":"Barrels", "harness":"Harnesses",
	"sand":"Sand", "olives":"Olives", "oil":"Olive oil", "glass":"Glass",
	"fittings":"Fittings", "cured":"Salted meat", "boat":"Boats",
	"log": "Logs", "board": "Planks", "stone": "Stone", "grain": "Grain",
	"flour": "Flour", "bread": "Bread", "fish": "Fish", "wool": "Wool", "cloth": "Cloth",
	"water":"Water", "ale":"Ale", "cattle":"Cattle", "hide":"Hides", "leather":"Leather", "mule":"Donkeys",
	"coal":"Charcoal", "ore":"Iron ore", "iron":"Iron", "gold":"Gold",
	"coin":"Coins", "honey":"Honey", "ration":"Provisions",
	"clay":"Clay", "pot":"Pots", "salt":"Salt", "milk":"Milk", "cheese":"Cheese",
	"fruit":"Apples", "cider":"Cider", "meal":"Meals", "meat":"Meat",
	"reeds":"Reeds", "paper":"Paper", "ink":"Ink",
	"prints":"Prints", "books":"Books", "madder":"Madder",
	"dyed":"Dyed cloth", "clothes":"Fine coats", "pennant":"Pennants",
	"malachite":"Copper ore", "copper":"Copper", "compass":"Compasses",
	"charts":"Sea charts", "pastry":"Apple tarts",
	"buckler":"Shields", "sword":"Swords", "mail":"Mail", "helm":"Helmets",
	"boots":"Boots", "longbow":"Bows"
}
const SHELVES := {
	"Village":["log","board","stone","grain","flour","bread","fish","wool","cloth"],
	"Country":["water","ale","cattle","hide","leather","honey","ration","meat","pastry"],
	"Mining":["coal","ore","iron","gold","coin","malachite","copper","compass"],
	"Harvest":["clay","pot","salt","milk","cheese","fruit","cider","meal","madder"],
	"Trades":["furniture","barrel","harness","sand","olives","oil","glass","fittings","cured"],
	"Arts":["reeds","paper","ink","prints","books","dyed","clothes","pennant","charts"],
	"Gear":["buckler","sword","mail","helm","boots","longbow","mule","boat"]
}
# The Settlers II transport order (RttR STD_TRANSPORT_PRIO), most urgent
# first. Our own goods travel with the food. A carrier lifts by class,
# then by age. In Settlers II a donkey is no ware and walks to its road
# unhindered. Ours is led, so it must never wait behind the freight.
const TRANSPORT := [
	["coin","mule"],["sword","buckler","mail","helm","boots","longbow"],["ale"],["iron","copper"],["gold"],
	["ore","malachite"],["coal"],["hide","leather"],["board"],["stone"],["log"],["water"],
	[],["compass","harness"],["boat"]
]
const STAPLES := 12
# Civic designs are native to one shore. Only completed, open buildings
# connected to a Hall can improve the listed workshops.
const CIVIC := {
	"cistern":{"shore":0,"shops":["well","brew","mill","potter"]},
	"forum":{"shore":0,"shops":["shieldmaker","swordsmith","armourer","foundry"]},
	"suncourt":{"shore":1,"shops":["pan","mint","smith","tanner"]},
	"indigo":{"shore":1,"shops":["loom","dyer","tailor","loft"]},
	"tidehall":{"shore":2,"shops":["pier","curer","saltern","pantry"]},
	"keelhouse":{"shore":2,"shops":["saw","cooper","joiner","toolwright"]},
	"archive":{"shore":3,"shops":["papermill","printer","bindery","chartroom"]},
	"granaries":{"shore":3,"shops":["farm","mill","oven","kitchen"]},
	"stonecircle":{"shore":4,"shops":["quarry","ranch","fold","dairy"]},
	"grove":{"shore":4,"shops":["brew","apiary","hunter","forester"]},
}
const NAMES := {
	"cistern":"Grand Cistern",
	"forum":"Bronze Forum",
	"suncourt":"Court of the Sun",
	"indigo":"Indigo Palace",
	"tidehall":"Hall of Tides",
	"keelhouse":"Keel House",
	"archive":"Sky Archive",
	"granaries":"Jade Granaries",
	"stonecircle":"Stone circle",
	"grove":"Sacred grove",
	"shieldmaker":"Shield maker", "swordsmith":"Swordsmith", "armourer":"Armourer",
	"cordwainer":"Bootmaker", "bowyer":"Bowyer", "toolwright":"Tool joinery",
	"stall":"Exchange",
	"factor":"Trading house",
	"store":"Storehouse",
	"quartermaster":"Quartermaster",
	"court":"Courtyard house", "terrace":"Terraced homes",
	"joiner":"Cabinet shop", "cooper":"Cooperage", "saddler":"Saddlery",
	"sandpit":"Sand pit", "olive":"Olive grove", "oil":"Oil press",
	"glassworks":"Glassworks", "fitter":"Ironmonger",
	"curer":"Salting house", "butcher":"Butcher’s shop",
	"forester":"Forester’s hut", "hunter":"Hunter’s hut", "hall": "Harbour hall", "lodge": "Woodcutters", "saw": "Sawmill",
	"quarry": "Stonecutters", "house": "Cottage", "farm": "Wheat farm",
	"mill": "Windmill", "oven": "Bakery", "pier": "Fishing hut", "fold": "Sheepfold",
	"loom": "Weavery", "wharf": "Trading quay", "post": "Watch post", "light": "Lighthouse",
	"yard": "Shipyard", "well":"Well", "brew":"Brewery", "ranch":"Cattle farm",
	"tanner":"Tannery", "stable":"Stables", "kiln":"Charcoal kiln", "mine":"Iron mine",
	"foundry":"Foundry", "smith":"Toolsmith", "pan":"Gold wash", "mint":"Mint",
	"apiary":"Apiary", "pantry":"Smokehouse", "inn":"Inn", "market":"Market",
	"lookout":"Scouting tower", "picket":"Picket", "barracks":"Barracks", "fort":"Fort", "citadel":"Citadel",
	"claypit":"Clay pit", "potter":"Pottery", "saltern":"Salt pans", "dairy":"Dairy farm",
	"cheese":"Creamery", "orchard":"Orchard", "press":"Cider press", "kitchen":"Kitchen",
	"reedbed":"Reed beds", "papermill":"Paper mill", "inkworks":"Ink works",
	"printer":"Print shop", "bindery":"Bindery", "dyeplot":"Dye garden",
	"dyer":"Dye house", "tailor":"Tailor", "loft":"Signal loft",
	"copperpit":"Copper mine", "smeltery":"Copper works", "compassmaker":"Compass shop",
	"chartroom":"Chart room", "pastryshop":"Pastry shop", "pavilion":"Fair pavilion"
}
const GROUPS := {
	"Village": ["well","store","stall","wharf","light","yard"],
	"Craft": ["lodge","forester", "saw", "quarry", "fold", "loom", "claypit", "potter","joiner"],
	"Food": ["farm", "mill", "oven", "pier", "apiary", "pantry", "hunter","butcher","curer","pastryshop"],
	"Guilds": ["brew","inn","ranch","tanner","stable","cooper","saddler","market","factor"],
	"Metal": ["kiln","mine","foundry","smith","pan","mint","glassworks","fitter","copperpit"],
	"Harvest": ["saltern","dairy","cheese","orchard","press","kitchen","sandpit","olive","oil"],
	"Watch": ["picket","post","barracks","fort","citadel","quartermaster","lookout"],
	"Science": ["smeltery","compassmaker","chartroom","reedbed","papermill","inkworks","printer","bindery"],
	"Fair": ["dyeplot","dyer","tailor","loft","pavilion"],
	"Civic":["cistern","forum","suncourt","indigo","tidehall","keelhouse","archive","granaries","stonecircle","grove"],
	"Arms": ["shieldmaker","swordsmith","armourer","cordwainer","bowyer","toolwright"]
}
const DESCRIPTIONS := {
	"cistern":"Wells, breweries, mills and potteries work 25% faster.",
	"forum":"Shield makers, swordsmiths, armourers and foundries work 25% faster.",
	"suncourt":"Gold washers, mints, smithies and tanners work 25% faster.",
	"indigo":"Weavers, dyers, tailors and pennant makers work 25% faster.",
	"tidehall":"Fisheries, salting houses, salt pans and pantries work 25% faster.",
	"keelhouse":"Sawmills, coopers, cabinet shops and tool joineries work 25% faster.",
	"archive":"Paper mills, printers, binders and chartrooms work 25% faster.",
	"granaries":"Farms, mills, bakeries and kitchens work 25% faster.",
	"stonecircle":"Stonecutters, cattle farms, sheepfolds and dairies work 25% faster.",
	"grove":"Breweries, apiaries, hunters and foresters work 25% faster.",
	"shieldmaker":"Straps leather grips onto round plank shields for the barracks.",
	"swordsmith":"Tempers iron blades in a charcoal forge for swordsmen.",
	"armourer":"Links iron rings into mail and hammers a helmet for each suit.",
	"cordwainer":"Cuts and stitches leather boots for recruits.",
	"bowyer":"Shapes staves from planks and twists bowstrings from wool.",
	"toolwright":"Carves wooden tools from planks, filling shortages first.",
	"reedbed":"Tends a wet garden and cuts stalks for paper.",
	"papermill":"Beats wet reeds into pulp and lifts out two sheets.",
	"inkworks":"Grinds charcoal into olive oil for printing ink.",
	"printer":"Sets type and prints pages ready for binding.",
	"bindery":"Stitches printed pages into leather covers.",
	"dyeplot":"Grows madder for the red dye in fine cloth.",
	"dyer":"Sets the colour of madder in cloth with salt.",
	"tailor":"Cuts and stitches wool-lined coats for the fair.",
	"loft":"Sews long pennants and fits the brass rings.",
	"copperpit":"Digs malachite from mountain ground within two points. A geologist's signs show where it lies.",
	"smeltery":"Smelts the ore and pours copper into moulds.",
	"compassmaker":"Mounts iron needles in copper under glass.",
	"chartroom":"Plots the sea route on a fresh roll of paper.",
	"pastryshop":"Bakes apple tarts with flour and honey.",
	"pavilion":"Invite the four shores and earn permanent rewards.",
	"stall":"Sells pairs of goods above a chosen reserve at the Hall.",
	"factor":"Packs special orders for merchants abroad.",
	"store":"Keeps eight units of a chosen good near its users.",
	"quartermaster":"Packs ten provisions for long expeditions.",
	"court":"Medium home for 10 residents. Two families share a yard.",
	"terrace":"Large home for 20 residents in three households.",
	"joiner":"Fits hinges to planks for chairs and cupboards.",
	"cooper":"Binds staves with iron hoops to make barrels.",
	"saddler":"Stitches harnesses for ships' cargo and trade.",
	"sandpit":"Collects fine sand on a sheltered stretch of coast.",
	"olive":"Waters the grove and gathers olives in a net.",
	"oil":"Presses olives and fills the potter’s jars with oil.",
	"glassworks":"Fires sand with charcoal and shapes clear glass.",
	"fitter":"Forms iron into fittings for barrels and furniture.",
	"curer":"Salt a cut of meat for three preserved suppers.",
	"butcher":"Turns cattle into meat and hides.",
	"hall": "Main store. Carriers collect surplus goods here.",
	"lodge": "Fells trees for logs and clears land for buildings.",
	"hunter":"Hunts deer and hares for meat and hides within nineteen points.",
	"forester":"Plants saplings on free meadow within six points.",
	"quarry": "Cuts stone from a nearby granite outcrop.",
	"saw": "Saws each log into two planks.",
	"house": "Small home for 4 residents. Supper speeds up carriers.",
	"farm": "Sows and harvests grain fields within two points for the windmill.",
	"mill": "Grinds grain into sacks of flour.",
	"oven": "Bakes a pair of loaves from one sack of flour.",
	"pier": "Fishes from the shore within seven points. The fish runs out.",
	"fold": "Raises island sheep for their wool.",
	"loom": "Weaves two fleeces into a bolt of cloth.",
	"wharf": "Fills orders from visiting merchants.",
	"picket":"Two guards. The first claims a radius of 8 plots; it can send scouts.",
	"lookout":"A resident scout sees 15 plots away without extending the border.",
	"post": "Three guards. The first claims a radius of 9 plots.",
	"barracks":"One instructor stays here. Each graduate joins the Hall reserve.",
	"fort":"Six guards. The first claims a radius of 10 plots.",
	"citadel":"Nine guards. The first claims a radius of 11 plots.",
	"light": "Lights the way home for the island fleet.",
	"yard": "Builds ferry boats, light rowing boats and the Skylark on a coast within eight points.",
	"well":"Draws water for people, workshops and livestock.",
	"brew":"Cooks grain and water into golden ale.",
	"ranch":"Raises cattle on grain and water for the butcher.",
	"tanner":"Soaks raw hides and stretches them into leather.",
	"stable":"Trains pack donkeys for busy roads. Each carries one more ware beside the carrier.",
	"kiln":"Turns a log into charcoal for the metal trades.",
	"mine":"Digs iron ore from mountain ground within two points. A geologist's signs show where it lies.",
	"foundry":"Smelts iron ore with charcoal into iron bars.",
	"smith":"Forges tools from iron and planks, filling shortages first.",
	"pan":"Washes gold from rock with water. The crew eats fish.",
	"mint":"Strikes gold coins for training and exchange.",
	"apiary":"Keeps bees near the flowering woodland.",
	"pantry":"Preserves fish with honey and packs travel provisions.",
	"inn":"Serves feasts or banquets to speed up every workshop.",
	"market":"Trades local crafts for supplies from inland merchants.",
	"claypit":"Digs up red clay and cuts blocks for the potter.",
	"potter":"Shapes clay into pots and fires them with charcoal.",
	"saltern":"Dries seawater in shallow pools on the coast to make salt.",
	"dairy":"Feeds grain and water to cows and collects fresh milk.",
	"cheese":"Turns milk and sea salt into wheels of cheese.",
	"orchard":"Waters fruit trees and picks ripe apples.",
	"press":"Presses apples and stores the cider in clay pots.",
	"kitchen":"Packs hot meals made of cheese and apples in clay pots."
}
const COST := {
	"cistern":{"board":5,"stone":9,"glass":2},
	"forum":{"board":6,"stone":10,"iron":2},
	"suncourt":{"board":6,"stone":8,"iron":2},
	"indigo":{"board":7,"stone":8,"cloth":4},
	"tidehall":{"board":9,"stone":6,"leather":2},
	"keelhouse":{"board":10,"stone":6,"fittings":2},
	"archive":{"board":8,"stone":7,"furniture":2},
	"granaries":{"board":8,"stone":6,"pot":3},
	"stonecircle":{"board":4,"stone":12,"leather":2},
	"grove":{"board":8,"stone":5,"cloth":3},
	"shieldmaker":{"board":3,"stone":1}, "swordsmith":{"board":3,"stone":3},
	"armourer":{"board":3,"stone":3}, "cordwainer":{"board":2,"stone":1},
	"bowyer":{"board":2,"stone":1}, "toolwright":{"board":3,"stone":1},
	"reedbed":{"log":2,"board":1}, "papermill":{"board":4,"stone":3,"fittings":1},
	"inkworks":{"board":2,"stone":3}, "printer":{"board":4,"stone":2,"iron":1},
	"bindery":{"board":3,"stone":2,"leather":1}, "dyeplot":{"log":2,"board":1},
	"dyer":{"board":4,"stone":3,"pot":1}, "tailor":{"board":3,"stone":2},
	"loft":{"board":4,"stone":2,"cloth":1}, "copperpit":{"board":4,"stone":3},
	"smeltery":{"board":4,"stone":5}, "compassmaker":{"board":3,"stone":3,"fittings":1},
	"chartroom":{"board":5,"stone":4,"glass":2}, "pastryshop":{"board":3,"stone":3},
	"pavilion":{"board":7,"stone":6,"cloth":3,"glass":2},
	"stall":{"board":2,"stone":1},
	"factor":{"board":5,"stone":3,"cloth":2},
	"store":{"board":3,"stone":3},
	"quartermaster":{"board":5,"stone":4,"iron":1},
	"court":{"board":4,"stone":3},
	"terrace":{"board":4,"stone":5,"glass":2,"furniture":2},
	"joiner":{"board":4,"stone":2}, "cooper":{"board":3,"stone":2},
	"saddler":{"board":3,"stone":3},
	"sandpit":{"log":2,"board":1}, "olive":{"log":3,"board":1},
	"oil":{"board":4,"stone":3}, "glassworks":{"board":3,"stone":5},
	"fitter":{"board":3,"stone":4},
	"curer":{"board":3,"stone":2}, "butcher":{"board":2,"stone":2},
	"hall": {}, "lodge": {}, "forester":{}, "hunter":{"log":2,"board":1}, "quarry": {"log": 2}, "saw": {"log": 2, "stone": 1},
	"house": {"board": 2, "stone": 1}, "farm": {"board": 2, "stone": 1},
	"mill": {"board": 3, "stone": 2}, "oven": {"board": 2, "stone": 3},
	"pier": {"board": 3}, "fold": {"board": 3, "stone": 1},
	"loom": {"board": 3, "stone": 2}, "wharf": {"board": 5, "stone": 4},
	"lookout":{"board":4,"stone":2}, "picket":{"log":2,"stone":1}, "post": {"board": 3, "stone": 2}, "light": {"board": 8, "stone": 12, "cloth": 4},
	"yard": {"board": 6, "stone": 4},
	"well":{"log":2,"stone":2}, "brew":{"board":3,"stone":3},
	"ranch":{"board":3,"stone":1}, "tanner":{"board":3,"stone":2},
	"stable":{"board":4,"stone":3,"cloth":1}, "kiln":{"log":3,"stone":2},
	"mine":{"board":4,"stone":3}, "foundry":{"board":4,"stone":4},
	"smith":{"board":3,"stone":3,"iron":1}, "pan":{"board":3,"stone":2},
	"mint":{"board":3,"stone":5,"iron":2}, "apiary":{"log":2,"board":1},
	"pantry":{"board":3,"stone":3}, "inn":{"board":5,"stone":3,"cloth":1},
	"market":{"board":4,"stone":2,"cloth":2}, "barracks":{"board":5,"stone":4},
	"fort":{"board":6,"stone":6,"cloth":2}, "citadel":{"board":8,"stone":12,"iron":3},
	"claypit":{"log":2,"stone":1}, "potter":{"board":3,"stone":3},
	"saltern":{"log":3,"stone":2}, "dairy":{"board":4,"stone":2},
	"cheese":{"board":3,"stone":4}, "orchard":{"log":2,"board":1},
	"press":{"board":3,"stone":2}, "kitchen":{"board":4,"stone":4}
}
const GARRISONS := {
	# The Settlers II barracks, guardhouse, watchtower and fortress: 2, 3,
	# 6 and 9 soldiers (RttR gameData/MilitaryConsts.h:38) and a claim of
	# 8, 9, 10 and 11 edges from the first soldier on (MilitaryConsts.h:50,
	# buildings/nobMilitary.cpp:410).
	"picket":{"capacity":2,"reach":8},
	"post":{"capacity":3,"reach":9},
	"fort":{"capacity":6,"reach":10},
	"citadel":{"capacity":9,"reach":11}
}
const WEAPONS := {"sword":"Swordsman","longbow":"Bowman"}
const RECRUIT := {"bread":1,"ale":1,"buckler":1,"mail":1,"helm":1,"boots":1}

static func outfit(b:Dictionary) -> Dictionary:
	var kit:=RECRUIT.duplicate()
	kit[b.get("weapon","sword")]=1
	return kit

const RECIPES := {
	"shieldmaker":{"needs":{"board":1,"leather":1},"out":"buckler","units":3,"seconds":16},
	"swordsmith":{"needs":{"iron":1,"coal":1},"out":"sword","units":3,"seconds":21},
	"armourer":{"needs":{"iron":1,"coal":1},"out":"mail","units":2,"also":{"helm":2},"seconds":24},
	"cordwainer":{"needs":{"leather":1},"out":"boots","units":3,"seconds":14},
	"bowyer":{"needs":{"board":1,"wool":1},"out":"longbow","units":3,"seconds":17},
	"toolwright":{"needs":{"board":1},"tool":"rod","units":1,"seconds":13},
	"reedbed":{"needs":{"water":1},"out":"reeds","units":3,"seconds":16},
	"papermill":{"needs":{"reeds":1,"water":1},"out":"paper","units":2,"seconds":14},
	"inkworks":{"needs":{"coal":1,"oil":1},"out":"ink","units":3,"seconds":15},
	"printer":{"needs":{"paper":2,"ink":1},"out":"prints","units":3,"seconds":16},
	"bindery":{"needs":{"prints":2,"leather":1},"out":"books","units":2,"seconds":18},
	"dyeplot":{"needs":{"water":1},"out":"madder","units":3,"seconds":17},
	"dyer":{"needs":{"cloth":1,"madder":1,"salt":1},"out":"dyed","units":1,"seconds":15},
	"tailor":{"needs":{"dyed":1,"wool":1},"out":"clothes","units":2,"seconds":18},
	"loft":{"needs":{"dyed":1,"fittings":1},"out":"pennant","units":2,"seconds":15},
	"copperpit":{"needs":{"ale":1},"out":"malachite","units":2,"seconds":18},
	"smeltery":{"needs":{"malachite":1,"coal":1},"out":"copper","units":2,"seconds":16},
	"compassmaker":{"needs":{"copper":1,"glass":1,"iron":1},"out":"compass","units":2,"seconds":20},
	"chartroom":{"needs":{"compass":1,"paper":1,"ink":1},"out":"charts","units":3,"seconds":21},
	"pastryshop":{"needs":{"fruit":1,"flour":1,"honey":1},"out":"pastry","units":3,"seconds":14},
	"joiner":{"needs":{"board":2,"fittings":1},"out":"furniture","units":2,"seconds":17},
	"cooper":{"needs":{"board":2,"fittings":1},"out":"barrel","units":2,"seconds":15},
	"saddler":{"needs":{"leather":2,"cloth":1},"out":"harness","units":2,"seconds":17},
	"sandpit":{"needs":{},"out":"sand","units":3,"seconds":16},
	"olive":{"needs":{"water":1},"out":"olives","units":3,"seconds":18},
	"oil":{"needs":{"olives":2,"pot":1},"out":"oil","units":2,"seconds":15},
	"glassworks":{"needs":{"sand":2,"coal":1},"out":"glass","units":3,"seconds":18},
	"fitter":{"needs":{"iron":1,"coal":1},"out":"fittings","units":3,"seconds":15},
	"curer":{"needs":{"meat":1,"salt":1},"out":"cured","units":3,"seconds":13},
	"lodge": {"needs": {}, "out": "log", "units": 1, "seconds": 18},
	"quarry": {"needs": {}, "out": "stone", "units": 1, "seconds": 20},
	"saw": {"needs": {"log": 1}, "out": "board", "units": 2, "seconds": 7},
	"farm": {"needs": {}, "out": "grain", "units": 1, "seconds": 9},
	"mill": {"needs": {"grain": 1}, "out": "flour", "units": 1, "seconds": 6},
	"oven": {"needs": {"flour": 1}, "out": "bread", "units": 2, "seconds": 7},
	"pier": {"needs": {}, "out": "fish", "units": 1, "seconds": 19},
	"fold": {"needs": {}, "out": "wool", "units": 2, "seconds": 17},
	"loom": {"needs": {"wool": 2}, "out": "cloth", "units": 1, "seconds": 10},
	"well":{"needs":{}, "out":"water", "units":3, "seconds":9},
	"brew":{"needs":{"grain":1,"water":1}, "out":"ale", "units":2, "seconds":14},
	"ranch":{"needs":{"water":1,"grain":1}, "out":"cattle", "units":1, "seconds":17},
	"tanner":{"needs":{"hide":1,"water":1}, "out":"leather", "units":2, "seconds":11},
	"stable":{"needs":{"grain":1,"water":1,"leather":1}, "out":"mule", "units":1, "seconds":24},
	"kiln":{"needs":{"log":1}, "out":"coal", "units":3, "seconds":15},
	"mine":{"needs":{"bread":1}, "out":"ore", "units":2, "seconds":17},
	"foundry":{"needs":{"ore":1,"coal":1}, "out":"iron", "units":1, "seconds":13},
	"smith":{"needs":{"iron":1,"board":1}, "tool":"axe", "units":1, "seconds":16},
	"pan":{"needs":{"fish":1,"water":1}, "out":"gold", "units":1, "seconds":18},
	"mint":{"needs":{"gold":1,"coal":1}, "out":"coin", "units":2, "seconds":16},
	"apiary":{"needs":{}, "out":"honey", "units":2, "seconds":18},
	"pantry":{"needs":{"fish":1,"bread":1,"honey":1}, "out":"ration", "units":3, "seconds":14},
	"claypit":{"needs":{}, "out":"clay", "units":2, "seconds":14},
	"potter":{"needs":{"clay":2,"coal":1}, "out":"pot", "units":3, "seconds":14},
	"saltern":{"needs":{}, "out":"salt", "units":2, "seconds":16},
	"dairy":{"needs":{"grain":1,"water":1}, "out":"milk", "units":3, "seconds":15},
	"cheese":{"needs":{"milk":2,"salt":1}, "out":"cheese", "units":2, "seconds":13},
	"orchard":{"needs":{"water":1}, "out":"fruit", "units":3, "seconds":15},
	"press":{"needs":{"fruit":2,"pot":1}, "out":"cider", "units":2, "seconds":14},
	"kitchen":{"needs":{"cheese":1,"fruit":1,"pot":1}, "out":"meal", "units":3, "seconds":18},
	"hunter":{"needs":{}, "out":"meat", "units":1, "also":{"hide":1}, "seconds":14},
	"butcher":{"needs":{"cattle":1}, "out":"meat", "units":2, "also":{"hide":1}, "seconds":13},
	"quartermaster":{"needs":{"cured":2,"bread":2,"oil":1,"barrel":1},"out":"ration","units":10,"seconds":26}
}
const STOREHOUSE := 8
# Settlers II has no homes: people live in the Halls (owner, 2026-12-21).
# The home kinds stay described for old charts and art but cannot be built.
const HOMES := {"house":1,"court":2,"terrace":3}
const RESIDENTS := {"house":4,"court":10,"terrace":20}
const SUPPER := ["cured","meat","fish","bread"]
const STAGES := [
	{"name":"Lay the keel", "needs":{"board":18, "log":6}, "seconds":24},
	{"name":"Rig the sails", "needs":{"cloth":8, "log":4}, "seconds":20},
	{"name":"Load provisions", "needs":{"bread":12, "fish":8}, "seconds":16}
]
const LAUNCH_CARGO := {"harness":2}
# As in Settlers II any building may stand wherever its size fits. Only
# the trading quay must stand on the shore. A shipyard needs a coast
# point within eight points of its flag to work (RttR
# figures/nofShipWright.cpp:27,57), sand pits and salt pans one within
# seven; otherwise they stand idle.
const COASTAL := ["wharf"]
const SHORE_WORK := {"yard":8,"sandpit":7,"saltern":7}
# What a gatherer works; nothing about where the hut may stand.
const RESOURCE := {"lodge":"tree","quarry":"rock"}
# Our own workshops that keep their old ground as a work condition
# instead of a placement rule: bees need trees, the gold wash granite
# within three points.
const NEAR_WORK := {"apiary":"tree","pan":"rock"}
const FEAST := {"honey":1,"ale":1}
const BANQUET := {"meal":2,"cider":1}
const SERVICE := [
	{"name":"Feast","cargo":FEAST,"boost":20,"seconds":45},
	{"name":"Banquet","cargo":BANQUET,"boost":40,"seconds":60}
]
const COMMISSIONS := [
	{"name":"Harbour library","cargo":{"furniture":3,"glass":2},"bring":{"iron":3}},
	{"name":"Mountain route","cargo":{"harness":2,"barrel":1},"bring":{"iron":2}},
	{"name":"Lantern festival","cargo":{"oil":3,"glass":2},"bring":{"coal":5}},
	{"name":"Winter kitchen","cargo":{"cured":4,"barrel":1,"oil":1},"bring":{"cloth":3}},
	{"name":"The guildhall","cargo":{"fittings":2,"furniture":1},"bring":{"gold":1}},
	{"name":"Long voyages","cargo":{"barrel":2,"ration":5},"bring":{"mule":1}}
]
const CONTRACTS := [
	{"name":"Festival stalls","cargo":{"ale":3,"leather":2},"bring":{"coal":4}},
	{"name":"Hill builders","cargo":{"stone":2,"iron":1},"bring":{"board":6}},
	{"name":"Winding trail","cargo":{"mule":1,"ration":3},"bring":{"iron":2}},
	{"name":"Guild delegates","cargo":{"honey":2,"coin":2},"bring":{"iron":2}}
]
const ORDERS := [
	{"name": "The ferry crew", "cargo": {"bread": 4, "fish": 3}, "bring":{"log":3}},
	{"name": "Repairs at Northbank", "cargo": {"board": 6, "stone": 4}, "bring":{"iron":2}},
	{"name": "Sails for the fleet", "cargo": {"cloth": 4, "bread": 3}, "bring":{"iron":2}},
	{"name": "The winter fair", "cargo": {"cloth": 3, "fish": 5, "bread": 6}, "bring":{"stone":5}},
]
# Each entry is a standing offer for a single item at the Hall.
# Never debit a common balance or sell the requested good to itself.
static func offer(good:String) -> Dictionary:
	if good not in GOODS:return {}
	match good:
		"water","reeds","clay","sand","grain","wool","olives":return {"log":2}
		"log","fish","stone","fruit","milk","salt","honey","madder":return {"grain":2}
		"board","bread","flour","meat","hide","cattle","coal","ore","malachite":return {"fish":2}
		"pot","leather","ale","paper","ink","cheese","cider","oil":return {"bread":3}
		"iron","buckler","glass","fittings","cured","meal","ration","cloth","pastry":return {"board":4}
		"mule","compass","charts","books","harness","furniture","coin":return {"cloth":4}
		_:return {"cloth":2}

# A producer can supply more than one good. Keep the primary product first
# for its sign and production counter, then list any other usable outputs.
static func makes(kind: String, good: String) -> bool:
	if not RECIPES.has(kind):
		return false
	var recipe: Dictionary = RECIPES[kind]
	return recipe.get("out")==good or (recipe.has("also") and recipe.also.has(good))

static func products(kind: String) -> Dictionary:
	var recipe: Dictionary = RECIPES[kind]
	if recipe.has("tool"):return {}
	var result := {recipe.out:recipe.units}
	if recipe.has("also"):
		result.merge(recipe.also)
	return result

static func producers(good: String) -> Array:
	var result := []
	for kind in RECIPES:
		if makes(kind,good):
			result.append(kind)
	return result

static func numbered(count: int, noun: String) -> String:
	return "%d %s%s" % [count,noun,"" if count==1 else "s"]

static func name_of(good:String) -> String:
	if good.begins_with("kit/"):return preload("equipment.gd").LABELS[good.trim_prefix("kit/")]
	return GOODS[good]

static func quantity(good: String, units: int) -> String:
	var name:=name_of(good).to_lower()
	if units == 1:
		name = {"log":"log","board":"plank","hide":"hide","cattle":"head of cattle","mule":"donkey",
			"olives":"olive","fittings":"fitting","boat":"boat","harness":"harness","barrel":"barrel","coin":"coin","ration":"provision pack","pot":"pot","fruit":"apple","meal":"meal",
			"reeds":"reed bundle", "paper":"sheet of paper", "ink":"pot of ink",
			"prints":"print", "books":"book", "madder":"madder root",
			"dyed":"dyed bolt", "clothes":"fine coat", "pennant":"pennant",
			"malachite":"copper ore", "copper":"copper ingot", "compass":"compass",
			"buckler":"shield", "sword":"sword", "helm":"helmet", "boots":"pair of boots",
			"mail":"mail shirt", "longbow":"bow",
			"charts":"sea chart", "pastry":"apple tart"}.get(good,name)
	return "%d %s" % [units,name]

static func label(goods: Dictionary) -> String:
	var words := PackedStringArray()
	for good in goods:
		words.append(quantity(good,goods[good]))
	return "  ·  ".join(words) if words.size() > 0 else "No materials"
