extends RefCounted

const Plans = preload("blueprints.gd")
const WATER := "Water carrier"
const WATCH := "Guard"
const BOW := "Bowman"
const TRAINEE := "Guard trainee"
const CARRIER := "Carrier"
const BUILD := ["Surveyor","Carpenter","Roofer","Roofer","Rigger","Mason"]
const ROSTERS := {3:[0,1,2],4:[0,1,3,4],5:[0,1,3,4,5],6:[0,1,3,4,5,2]}
const SINGLE := {
	"shieldmaker":"Shield maker", "swordsmith":"Swordsmith", "armourer":"Armourer",
	"cordwainer":"Bootmaker", "bowyer":"Bowyer", "toolwright":"Tool joiner",
	"lookout":"Scout",
	"reedbed":"Reed cutter", "inkworks":"Inkmaker", "bindery":"Bookbinder",
	"dyeplot":"Madder grower", "tailor":"Tailor", "loft":"Flag maker",
	"copperpit":"Copper miner", "compassmaker":"Instrument maker", "pastryshop":"Confectioner",
	"store":"Storekeeper","saddler":"Saddler","curer":"Salt curer","forester":"Forester",
	"hunter":"Hunter","lodge":"Woodcutter","quarry":"Stonecutter","farm":"Farmer","oven":"Baker",
	"pier":"Fisher","fold":"Shepherd","well":"Water carrier","ranch":"Cattle keeper","stable":"Mule keeper",
	"kiln":"Charcoal burner","mine":"Iron miner","pan":"Gold washer","mint":"Coiner","apiary":"Beekeeper",
	"pantry":"Fish smoker","claypit":"Clay digger","potter":"Potter","saltern":"Salt raker",
	"dairy":"Dairy farmer","cheese":"Cheesemaker","orchard":"Apple grower","press":"Cider maker"
}
const JOBS := {
	"papermill":["Papermaker","Pulp beater"],
	"printer":["Printer","Typesetter"],
	"dyer":["Dyer","Rinser"],
	"smeltery":["Coppersmith","Caster"],
	"chartroom":["Cartographer","Illuminator"],
	"pavilion":["Steward","Musician"],
	"stall":["Shopkeeper","Packer"],
	"quartermaster":["Quartermaster","Packer"],
	"factor":["Merchant","Clerk"],
	"sandpit":["Sand digger","Sifter"],
	"olive":["Olive grower","Picker"],
	"oil":["Presser","Jar keeper"],
	"glassworks":["Glassblower","Glazier"],
	"fitter":["Ironmonger","Bellows operator"],
	"joiner":["Joiner","Cabinetmaker"],
	"cooper":["Cooper","Hoop fitter"],
	"saw":["Sawyer","Carriage hand"],
	"brew":["Brewer","Fire tender"],
	"tanner":["Tanner","Hide dresser"],
	"foundry":["Smelter","Bellows operator"],
	"smith":["Smith","Striker"],
	"mill":["Miller","Sack carrier"],
	"loom":["Weaver","Spinner"],
	"market":["Trader","Stall keeper"],
	"inn":["Innkeeper","Server"],
	"wharf":["Dockhand","Stevedore"],
	"yard":["Shipwright","Carpenter","Rigger"],
	"kitchen":["Cook","Kitchen hand"],
	"barracks":["Instructor"]
}

const LABELS := {
	"spade":"Spade","hammer":"Hammer","mallet":"Mallet","block":"Pulley",
	"chisel":"Chisel","axe":"Axe","saw":"Saw","pick":"Pickaxe",
	"sickle":"Sickle","shears":"Shears","hoe":"Hoe","bow":"Bow",
	"rod":"Fishing rod","pan":"Pan","ladle":"Ladle","knife":"Knife",
	"peel":"Bread peel","crook":"Crook","shuttle":"Shuttle","pail":"Pail",
	"book":"Ledger","quill":"Quill","basket":"Basket","hook":"Cargo hook",
	"rake":"Rake","sieve":"Sieve","tongs":"Tongs","bellows":"Bellows",
	"file":"File","plane":"Hand plane","awl":"Awl","spindle":"Spindle",
	"paddle":"Paddle","shield":"Shield","bugle":"Horn","pipes":"Blowpipe",
	"shovel":"Sand shovel","slice":"Clay knife","sledge":"Sledgehammer",
	"die":"Coin die","driver":"Hoop driver","pestle":"Pestle",
	"billhook":"Billhook", "mould":"Paper mould", "beater":"Pulp beater",
	"muller":"Glass muller", "pad":"Ink ball", "type":"Type case",
	"folder":"Bone folder", "fork":"Garden fork", "dyestick":"Dye paddle",
	"grip":"Cloth tongs", "scissors":"Scissors", "needle":"Sail needle",
	"mattock":"Mattock", "crucible":"Crucible", "magnet":"Magnet",
	"dividers":"Dividers", "brush":"Paintbrush", "whisk":"Whisk",
	"keyring":"Hall keys", "lute":"Lute", "ingot":"Ingot mould"
}

# A tools crate is a trade good. A fitted tool belongs to a particular
# resident after collection, even when two professions use the same type.
const WOODEN := ["mallet","block","rod","ladle","peel","crook","shuttle","rake","spindle","paddle","driver","pestle","beater","dyestick","brush"]

const KIT := {
	"Shield maker":"shield", "Swordsmith":"tongs", "Armourer":"sledge",
	"Bootmaker":"awl", "Bowyer":"knife", "Tool joiner":"plane",
	"Geologist":"chisel","Scout":"bow",
	"Surveyor":"spade","Carpenter":"hammer","Roofer":"mallet","Rigger":"block","Mason":"chisel",
	"Woodcutter":"axe","Sawyer":"saw","Carriage hand":"hook","Forester":"hoe","Hunter":"bow",
	"Fisher":"rod","Stonecutter":"pick","Farmer":"sickle","Shepherd":"shears","Baker":"peel",
	"Miller":"sieve","Sack carrier":"hook","Weaver":"shuttle","Spinner":"spindle",
	"Storekeeper":"book","Shopkeeper":"book","Quartermaster":"quill","Packer":"basket",
	"Merchant":"book","Clerk":"quill","Trader":"book","Stall keeper":"basket",
	"Dockhand":"paddle","Stevedore":"hook","Shipwright":"plane",
	"Salt curer":"knife","Fish smoker":"rake","Charcoal burner":"rake","Cattle keeper":"crook",
	"Mule keeper":"crook","Beekeeper":"basket","Apple grower":"sickle","Cider maker":"pail",
	"Dairy farmer":"pail","Cheesemaker":"ladle","Brewer":"ladle","Fire tender":"rake",
	"Innkeeper":"book","Server":"pail","Cook":"pan","Kitchen hand":"knife",
	"Olive grower":"hoe","Picker":"basket","Presser":"pestle","Jar keeper":"pail",
	"Clay digger":"slice","Potter":"awl","Salt raker":"rake","Gold washer":"sieve",
	"Iron miner":"pick","Sand digger":"shovel","Sifter":"sieve","Glassblower":"pipes","Glazier":"file",
	"Coiner":"die","Smelter":"tongs","Bellows operator":"bellows","Ironmonger":"file",
	"Smith":"tongs","Striker":"sledge","Saddler":"awl","Tanner":"knife","Hide dresser":"awl",
	"Joiner":"saw","Cabinetmaker":"plane","Cooper":"plane","Hoop fitter":"driver",
	"Instructor":"bugle",WATCH:"shield", BOW:"bow",
	"Reed cutter":"billhook", "Papermaker":"mould", "Pulp beater":"beater",
	"Inkmaker":"muller", "Printer":"pad", "Typesetter":"type",
	"Bookbinder":"folder", "Madder grower":"fork", "Dyer":"dyestick",
	"Rinser":"grip", "Tailor":"scissors", "Flag maker":"needle",
	"Copper miner":"mattock", "Coppersmith":"crucible", "Caster":"ingot",
	"Instrument maker":"magnet", "Cartographer":"dividers", "Illuminator":"brush",
	"Confectioner":"whisk", "Steward":"keyring", "Musician":"lute"
}

static func tools() -> Dictionary:
	# The founding chest can open each distinct trade once, including
	# two roofers on a citadel. More guards or duplicate workshops use
	# extra equipment. The smith supplies further crates.
	var result := {}
	for kit in KIT.values():
		result[kit]=result.get(kit,0)+1
	# Two construction teams can start together. Never spend the
	# toolsmith's striking hammer or an extractor's shovel on a build.
	result.spade+=2
	result.hammer+=1
	result.block+=1
	result.mallet+=1
	result.shield+=4
	return result

static func builders(kind: String) -> Array:
	var crew := []
	for seat in ROSTERS[Plans.crew(kind)]:
		crew.append(BUILD[seat])
	return crew

static func workshop(kind: String) -> Array:
	if SINGLE.has(kind):
		return [SINGLE[kind]]
	return JOBS.get(kind,[])
