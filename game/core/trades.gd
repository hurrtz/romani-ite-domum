extends RefCounted

const Plans = preload("blueprints.gd")
const WATER := "Water carrier"
const LOADER := "Loader"
const KEEPER := "Bath keeper"
const SCHOLAR := "Scholar"
# Settlers II sends plain helpers to a well and a catapult. They bring no
# tool, and neither do the keeper of a bathhouse and a scholar.
const HELPERS := [WATER,LOADER,KEEPER,SCHOLAR]
const WATCH := "Guard"
const BOW := "Bowman"
const TRAINEE := "Guard trainee"
const CARRIER := "Carrier"
const BUILD := ["Surveyor","Carpenter","Roofer","Roofer","Rigger","Mason"]
const ROSTERS := {3:[0,1,2],4:[0,1,3,4],5:[0,1,3,4,5],6:[0,1,3,4,5,2]}
const SINGLE := {
	"shieldmaker":"Shield maker", "swordsmith":"Swordsmith", "armourer":"Armourer",
	"cordwainer":"Bootmaker", "bowyer":"Bowyer", "toolwright":"Tool joiner",
	"lookout":"Scout", "catapult":LOADER, "bath":KEEPER, "academy":SCHOLAR,
	"saddler":"Saddler","butcher":"Butcher","forester":"Forester",
	"hunter":"Hunter","lodge":"Woodcutter","quarry":"Stonecutter","farm":"Farmer","oven":"Baker",
	"pier":"Fisher","fold":"Shepherd","well":"Water carrier","ranch":"Cattle keeper","stable":"Donkey keeper",
	"kiln":"Charcoal burner","mine":"Miner","coalpit":"Miner","goldpit":"Miner","granitepit":"Miner","pan":"Gold washer","mint":"Coiner","apiary":"Beekeeper",
	"pantry":"Meat smoker","claypit":"Clay digger","potter":"Potter","saltern":"Salt raker",
	"dairy":"Dairy farmer","cheese":"Cheesemaker","orchard":"Apple grower","press":"Cider maker"
}
const JOBS := {
	"stall":["Shopkeeper","Packer"],
	"quartermaster":["Quartermaster","Packer"],
	"factor":["Merchant","Clerk"],
	"sandpit":["Sand digger","Sifter"],
	"olive":["Olive grower","Picker"],
	"oil":["Presser","Jar keeper"],
	"glassworks":["Glassblower","Glazier"],
	"fitter":["Ironmonger","Bellows operator"],
	"joiner":["Joiner","Cabinetmaker"],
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

const Equipment=preload("equipment.gd")
const LABELS=Equipment.LABELS
const WOODEN=Equipment.WOODEN

const KIT := {
	"Shield maker":"shield", "Swordsmith":"tongs", "Armourer":"sledge",
	"Bootmaker":"awl", "Bowyer":"knife", "Tool joiner":"plane",
	"Geologist":"chisel","Scout":"bow",
	"Surveyor":"spade","Carpenter":"hammer","Roofer":"mallet","Rigger":"block","Mason":"chisel",
	"Woodcutter":"axe","Sawyer":"saw","Carriage hand":"hook","Forester":"hoe","Hunter":"bow",
	"Fisher":"rod","Stonecutter":"pick","Farmer":"sickle","Shepherd":"shears","Baker":"peel",
	"Miller":"sieve","Sack carrier":"hook","Weaver":"shuttle","Spinner":"spindle",
	"Shopkeeper":"book","Quartermaster":"quill","Packer":"basket",
	"Merchant":"book","Clerk":"quill","Trader":"book","Stall keeper":"basket",
	"Dockhand":"paddle","Stevedore":"hook","Shipwright":"plane",
	"Butcher":"cleaver","Meat smoker":"rake","Charcoal burner":"rake","Cattle keeper":"crook",
	"Donkey keeper":"crook","Beekeeper":"basket","Apple grower":"sickle","Cider maker":"pail",
	"Dairy farmer":"pail","Cheesemaker":"ladle","Brewer":"ladle","Fire tender":"rake",
	"Innkeeper":"book","Server":"pail","Cook":"pan","Kitchen hand":"knife",
	"Olive grower":"hoe","Picker":"basket","Presser":"pestle","Jar keeper":"pail",
	"Clay digger":"slice","Potter":"awl","Salt raker":"rake","Gold washer":"sieve",
	"Miner":"pick","Sand digger":"shovel","Sifter":"sieve","Glassblower":"pipes","Glazier":"file",
	"Coiner":"die","Smelter":"tongs","Bellows operator":"bellows","Ironmonger":"file",
	"Smith":"tongs","Striker":"sledge","Saddler":"awl","Tanner":"knife","Hide dresser":"awl",
	"Joiner":"saw","Cabinetmaker":"plane",
	"Instructor":"bugle",WATCH:"shield", BOW:"bow"
}

static func tools() -> Dictionary:
	# The founding chest can open each distinct trade once, including
	# two roofers on a citadel. More guards or duplicate workshops use
	# extra equipment. Workshops make each replacement to order.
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
