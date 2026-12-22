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
const RADII := [11.4,13.9,16.3,16.3]
const WIDE_MEADOW:=2.5
const WIDE_COAST:=3.15
const GAME_DENSITY := [.64,1.0,1.42]
const VILLAGE := [
	{"goods":{"board":3,"stone":2,"bread":1,"boat":4}},
	{"goods":{"board":15,"stone":9,"log":4,"bread":5,"boat":8}},
	{"goods":{"board":30,"stone":18,"log":10,"bread":12,"cloth":4,"boat":12}}
]
const SHORE := [
	{"goods":{}},
	{"goods":{"log":3,"bread":2,"boat":2}},
	{"goods":{"log":6,"board":8,"stone":5,"bread":5,"boat":4}}
]

static func chart(s:Dictionary) -> int:
	return ORIGINAL if s.get("original_coast",false) else s.options["size"]

static func extent(size:int,headlands:bool) -> float:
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
	if not values is Dictionary or values.size()!=STANDARD.size()+int(values.has("landscape")):
		return false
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

# The founding Hall opens with RttR's headquarters wares
# (buildings/nobHQ.cpp): Lean, Standard and Generous follow its Low,
# Normal and A lot starts. Owner's decision 2026-12-22. Goods only this
# game has keep their own amounts from VILLAGE or SHORE. RttR's cleaver
# has no trade here.
const HEADQUARTERS := [
	{"goods":{"log":12,"board":22,"stone":34,"bread":4,"fish":2,"meat":3,"ore":8,"coal":8,"boat":6},
	 "tools":{"hammer":8,"axe":3,"saw":1,"pick":1,"spade":2,"crucible":2,"rod":3,"sickle":4,"peel":1,"bow":1}},
	{"goods":{"log":24,"board":44,"stone":68,"bread":8,"fish":4,"meat":6,"ore":16,"coal":16,"boat":12,"ale":6,"sword":6,"buckler":6},
	 "tools":{"hammer":16,"axe":6,"saw":2,"pick":2,"spade":4,"crucible":4,"rod":6,"sickle":8,"peel":2,"bow":2}},
	{"goods":{"log":48,"board":88,"stone":136,"bread":16,"fish":8,"meat":12,"ore":32,"coal":32,"boat":24,"ale":12,"sword":12,"buckler":12},
	 "tools":{"hammer":32,"axe":12,"saw":4,"pick":4,"spade":8,"crucible":8,"rod":12,"sickle":16,"peel":4,"bow":4}}
]

static func fund(state: Dictionary, hall: int, ashore: bool) -> void:
	var opening: Dictionary = (SHORE if ashore else VILLAGE)[state.options.supplies]
	var headquarters: Dictionary = HEADQUARTERS[state.options.supplies]
	var stock: Dictionary = headquarters.goods.duplicate()
	for good in opening.goods:
		if good not in stock:stock[good]=opening.goods[good]
	state.sites[hall].stock = stock
	# Never fewer tools than the founding chest's one per trade.
	for kit in headquarters.tools:
		state.equipment[kit]=maxi(state.equipment.get(kit,0),headquarters.tools[kit])
