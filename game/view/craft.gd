extends RefCounted

# A single coordinate system for the workers, changing product and apparatus.
# The idle frame shows only the tools. Each row has sixteen measured poses.
const YARDS := {
	"pastryshop":preload("../art/tarts_atlas.gd"),
	"pavilion":preload("../art/recital_atlas.gd"),
	"copperpit":preload("../art/verdigris_atlas.gd"),
	"smeltery":preload("../art/casting_atlas.gd"),
	"compassmaker":preload("../art/compasses_atlas.gd"),
	"chartroom":preload("../art/charting_atlas.gd"),
	"dyeplot":preload("../art/madder_atlas.gd"),
	"dyer":preload("../art/dyepots_atlas.gd"),
	"tailor":preload("../art/tailoring_atlas.gd"),
	"loft":preload("../art/pennants_atlas.gd"),
	"reedbed":preload("../art/reedcutting_atlas.gd"),
	"papermill":preload("../art/pulping_atlas.gd"),
	"inkworks":preload("../art/pigments_atlas.gd"),
	"printer":preload("../art/typesetting_atlas.gd"),
	"bindery":preload("../art/bookbinding_atlas.gd"),
	"stall":preload("../art/bazaar_atlas.gd"),
	"quartermaster":preload("../art/expeditions_atlas.gd"),
	"factor":preload("../art/weighing_atlas.gd"),
	"sandpit":preload("../art/sifting_atlas.gd"),
	"olive":preload("../art/gathering_atlas.gd"),
	"oil":preload("../art/oilpress_atlas.gd"),
	"curer":preload("../art/salting_atlas.gd"),
	"saddler":preload("../art/saddles_atlas.gd"),
	"glassworks":preload("../art/molten_atlas.gd"),
	"fitter":preload("../art/fittings_atlas.gd"),
	"joiner":preload("../art/chairs_atlas.gd"),
	"cooper":preload("../art/casks_atlas.gd"),
	"saw":preload("../art/sawing_atlas.gd"),
	"brew":preload("../art/brewing_atlas.gd"),
	"tanner":preload("../art/tanning_atlas.gd")
}
const Frames = preload("frames.gd")

static func source(kind: String, culture: int, phase: float) -> int:
	var sheet = YARDS[kind]
	var count: int = sheet.PER_BANK
	var index := 0 if phase<=0 else 1+roundi(clampf(phase,0,1)*(count-2))
	return index+count*culture

static func draw(on: Node2D, kind: String, base: Vector2, phase: float) -> void:
	var index := source(kind,on.model.s.culture,phase)
	var sheet = YARDS[kind]
	var p := base+Vector2(1,20)
	if phase>0:
		for role in sheet.CAST:
			on.staff.place(role,p+sheet.CAST[role][index%sheet.PER_BANK])
	Frames.draw(on,sheet,index,p)
