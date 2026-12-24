extends RefCounted

const Shores = preload("shores.gd")

# The middle setting in each row reproduces a classic Alder Bay opening.
# Keep the seed, mode and community as their original top-level fields.
const STANDARD := {"size":1,"resources":1,"supplies":1}
const LABELS := {
	"size":["Small","Medium","Large"],
	"resources":["Sparse","Balanced","Abundant"],
	"supplies":["Lean","Standard","Generous"]
}
const ORIGINAL:=3
const RADII := [11.4,13.9,16.3,16.3,16.3,16.3]
const WIDE_MEADOW:=2.5
const WIDE_COAST:=3.15
const GAME_DENSITY := [.64,1.0,1.42]
const VILLAGE := [
	{"goods":{"board":3,"stone":2,"bread":1,"boat":4}},
	{"goods":{"board":15,"stone":9,"log":4,"bread":5,"boat":8}},
	{"goods":{"board":30,"stone":18,"log":10,"bread":12,"cloth":4,"boat":12}}
]
const SHORE := [
	{"goods":{"board":8,"stone":2}},
	{"goods":{"log":3,"board":12,"stone":4,"bread":2,"boat":2}},
	{"goods":{"log":6,"board":18,"stone":7,"bread":5,"boat":4}}
]

# Advanced settings (owner, 2026-12-24): the choices of each and the usual
# one. An island keeps only what differs, so one with the usual settings is
# the same record as before there were any.
const CHOICES := {
	"opening":["Spring","Summer","Autumn","Winter"],
	"span":["7½ minutes","15 minutes","30 minutes"],
	"severity":["Only to look at","Mild","Half speed","Harsh"],
	"map":["Explore it","Land known","All in sight"],
	"mines":["Run out","Never run out"],
	"guards":["20","46","92"],
	"fight":["Each people differs","All fight alike"],
	"truce":["At once","By difficulty","After 1 hour","After 2 hours","Never"],
	"research":["For everybody","For nobody"]
}
const USUAL := {"opening":0,"span":1,"severity":2,"map":0,"mines":0,"guards":1,"fight":0,"truce":1,"research":0}
const OTHERS := ["landscape","opponents","seasons"]

# → the choice made for this island. One without seasons is only looked at.
static func pick(options:Dictionary,key:String) -> int:
	if key=="severity" and not options.has("seasons"):return 0
	return options.get(key,USUAL[key])

static func choose(options:Dictionary,key:String,choice:int) -> void:
	if choice==USUAL[key]:options.erase(key)
	else:options[key]=choice
	if key=="severity":
		if choice:options.seasons=true
		else:options.erase("seasons")

# How many of them differ from the usual.
static func changed(options:Dictionary) -> int:
	return USUAL.keys().filter(func(key):return options.has(key)).size()

static func chart(s:Dictionary) -> int:
	return ORIGINAL if s.get("original_coast",false) else map_size(s.options)

# All shores in a battle have room for five founding claims, even on Small.
static func map_size(options:Dictionary) -> int:
	if options.has("opponents") and options["size"]<2:return 4+options["size"]
	return options["size"]

static func extent(size:int,headlands:bool) -> float:
	if size==4:return 2.15 if headlands else 1.8
	if size==5:return 2.65 if headlands else 2.15
	if size!=2:return 1.
	return WIDE_COAST if headlands else WIDE_MEADOW

static func scale_of(s:Dictionary) -> float:
	return extent(chart(s),s.options.has("landscape"))

# Settlers II terrain by landscape: desert and swamp where a noise field
# passes these levels; snow (or a lava crater) only on the island's highest
# peak triangles, and only where they lie at least this many points inside
# a mountain. Zero leaves the terrain out.
const TERRAIN_MIX:=[
	{"desert":.52,"swamp":.52,"snow":5,"lava":0},
	{"desert":9.,"swamp":.42,"snow":4,"lava":0},
	{"desert":.34,"swamp":9.,"snow":0,"lava":5},
	{"desert":9.,"swamp":.26,"snow":5,"lava":0},
	{"desert":.44,"swamp":.46,"snow":4,"lava":0},
]

static func terrain_mix(s:Dictionary) -> Dictionary:
	return TERRAIN_MIX[s.options.get("landscape",0)]

static func valid(values: Variant) -> bool:
	if not values is Dictionary or values.size()!=STANDARD.size()+(OTHERS+USUAL.keys()).filter(func(key):return values.has(key)).size():return false
	for key in USUAL:
		if values.has(key) and (not values[key] is int or values[key] not in range(CHOICES[key].size()) or values[key]==USUAL[key]):return false
	if values.has("severity") and values.has("seasons")!=(values.severity>0):return false
	if values.has("seasons") and not is_same(values.seasons,true):return false
	if values.has("opponents") and (not values.opponents is int or values.opponents not in range(1,5)):return false
	if values.has("landscape") and (not values.landscape is int or values.landscape<1 or values.landscape>=Shores.NAMES.size()):
		return false
	for field in STANDARD:
		var value = values.get(field)
		if not value is int or value<0 or value>=LABELS[field].size():
			return false
	return true

static func choose_coast(values: Dictionary, region: int) -> void:
	if region>0 and region<Shores.NAMES.size():
		values.landscape=region
	else:
		values.erase("landscape")

# Every Hall opens with RttR's headquarters wares, specialists
# and pack donkeys (buildings/nobHQ.cpp): Lean, Standard and Generous
# follow its Low, Normal and A lot starts. Owner's decision 2026-12-22.
# Goods only this game has keep their own amounts from VILLAGE or SHORE.
const HEADQUARTERS := [
	{"goods":{"log":12,"board":22,"stone":34,"bread":4,"fish":2,"meat":3,"ore":8,"coal":8,"boat":6},
	 "tools":{"hammer":8,"axe":3,"saw":1,"pick":1,"spade":2,"tongs":2,"rod":3,"sickle":4,"peel":1,"bow":1,"cleaver":1},
	 "people":{"Woodcutter":4, "Forester":2, "Sawyer":2, "Stonecutter":2, "Hunter":1, "Miner":5, "Tool joiner":1, "Swordsmith":1, "Shield maker":1, "Carpenter":1, "Roofer":2, "Rigger":1, "Mason":1, "Surveyor":3, "Geologist":3, "Scout":1},
	 "donkeys":4},
	{"goods":{"log":24,"board":44,"stone":68,"bread":8,"fish":4,"meat":6,"ore":16,"coal":16,"boat":12,"ale":6,"sword":6,"buckler":6},
	 "tools":{"hammer":16,"axe":6,"saw":2,"pick":2,"spade":4,"tongs":4,"rod":6,"sickle":8,"peel":2,"bow":2,"cleaver":2},
	 "people":{"Woodcutter":8, "Forester":4, "Sawyer":4, "Stonecutter":4, "Hunter":2, "Miner":10, "Tool joiner":2, "Swordsmith":2, "Shield maker":2, "Carpenter":2, "Roofer":4, "Rigger":2, "Mason":2, "Surveyor":6, "Geologist":6, "Scout":2},
	 "donkeys":8},
	{"goods":{"log":48,"board":88,"stone":136,"bread":16,"fish":8,"meat":12,"ore":32,"coal":32,"boat":24,"ale":12,"sword":12,"buckler":12},
	 "tools":{"hammer":32,"axe":12,"saw":4,"pick":4,"spade":8,"tongs":8,"rod":12,"sickle":16,"peel":4,"bow":4,"cleaver":4},
	 "people":{"Woodcutter":16, "Forester":8, "Sawyer":8, "Stonecutter":8, "Hunter":4, "Miner":20, "Tool joiner":4, "Swordsmith":4, "Shield maker":4, "Carpenter":4, "Roofer":8, "Rigger":4, "Mason":4, "Surveyor":12, "Geologist":12, "Scout":4},
	 "donkeys":16}
]

# A Hall founded later brings the same again (owner, 2026-12-22).
static func fund(state: Dictionary, hall: int, ashore: bool) -> void:
	var opening: Dictionary = (SHORE if ashore else VILLAGE)[state.options.supplies]
	var headquarters: Dictionary = HEADQUARTERS[state.options.supplies]
	var stock: Dictionary = headquarters.goods.duplicate()
	for good in opening.goods:
		if good not in stock:stock[good]=opening.goods[good]
	state.sites[hall].stock = stock
	# Never fewer tools than the founding chest's one per trade. The first
	# Hall already has that chest; a later one adds its own.
	var Residents = preload("residents.gd")
	var later: bool = hall in state.get("landings",[])
	var chest: Dictionary = Residents.Trades.tools()
	for kit in headquarters.tools:chest[kit]=maxi(chest.get(kit,0),headquarters.tools[kit])
	for kit in chest:state.equipment[kit]=chest[kit]+(state.equipment.get(kit,0) if later else 0)
	# RttR's trained specialists live in the Hall with their own tools;
	# its builders fill our construction trades, its armourers our sword
	# and shield makers, its planers our surveyors.
	var hall_site: Dictionary = state.sites[hall]
	if not hall_site.has("family"):hall_site.family=[]
	for trade in headquarters.people:
		for i in headquarters.people[trade]:
			var id:int=Residents.create(state,hall)
			state.people[id].trade=trade
			state.people[id].tool=Residents.Trades.KIT[trade]
			hall_site.family.append(id)
	var Donkeys = preload("pack_trains.gd")
	var team: int = headquarters.donkeys+(state.team if later else 0)
	while state.team<team:
		Donkeys.add(state,hall)
		state.team+=1
