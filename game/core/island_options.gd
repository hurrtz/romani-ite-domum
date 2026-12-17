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
	{"goods":{"board":3,"stone":2,"bread":1},"shells":0},
	{"goods":{"board":15,"stone":9,"log":4,"bread":5},"shells":8},
	{"goods":{"board":30,"stone":18,"log":10,"bread":12,"cloth":4},"shells":36}
]
const SHORE := [
	{"goods":{},"shells":0},
	{"goods":{"log":3,"bread":2},"shells":0},
	{"goods":{"log":6,"board":8,"stone":5,"bread":5},"shells":12}
]

static func chart(s:Dictionary) -> int:
	return ORIGINAL if s.get("original_coast",false) else s.options["size"]

static func extent(size:int,headlands:bool) -> float:
	if size!=2:return 1.
	return WIDE_COAST if headlands else WIDE_MEADOW

static func scale_of(s:Dictionary) -> float:
	return extent(chart(s),s.options.has("landscape"))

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

static func fund(state: Dictionary, hall: int, ashore: bool) -> void:
	var opening: Dictionary = (SHORE if ashore else VILLAGE)[state.options.supplies]
	state.sites[hall].stock = opening.goods.duplicate()
	state.shells = opening.shells
