extends RefCounted

# A single coordinate system for the workers, changing product and apparatus.
# The idle frame shows only the tools. Each row has sixteen measured poses.
const Pen=preload("brush.gd")
const YARDS := {
	"shieldmaker":preload("../art/bucklers_atlas.gd"),
	"swordsmith":preload("../art/blades_atlas.gd"),
	"armourer":preload("../art/ringmail_atlas.gd"),
	"cordwainer":preload("../art/lasts_atlas.gd"),
	"bowyer":preload("../art/staves_atlas.gd"),
	"toolwright":preload("../art/handles_atlas.gd"),
	"mint":preload("../art/minting_atlas.gd"),
	"pan":preload("../art/washing_atlas.gd"),
	"smith":preload("../art/toolkits_atlas.gd"),
	"foundry":preload("../art/ironbars_atlas.gd"),
	"mine":preload("../art/ironmine_atlas.gd"),
	"kiln":preload("../art/charcoal_atlas.gd"),
	"inn":preload("../art/serving_atlas.gd"),
	"market":preload("../art/checking_atlas.gd"),
	"pantry":preload("../art/kippering_atlas.gd"),
	"apiary":preload("../art/nectar_atlas.gd"),
	"stable":preload("../art/training_atlas.gd"),
	"ranch":preload("../art/husbandry_atlas.gd"),
	"barracks":preload("../art/drilling_atlas.gd"),
	"loom":preload("../art/spinning_atlas.gd"),
	"mill":preload("../art/grinding_atlas.gd"),
	"well":preload("../art/drawing_atlas.gd"),
	"oven":preload("../art/baking_atlas.gd"),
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
const ANIMALS := {
	"apiary":preload("../art/hives_atlas.gd"),
	"stable":preload("../art/paddock_atlas.gd"),
	"ranch":preload("../art/cows_atlas.gd")
}
const HELD := {
	"shieldmaker":preload("../art/held_bucklers_atlas.gd"),
	"swordsmith":preload("../art/held_blades_atlas.gd"),
	"armourer":preload("../art/held_ringmail_atlas.gd"),
	"cordwainer":preload("../art/held_lasts_atlas.gd"),
	"bowyer":preload("../art/held_staves_atlas.gd"),
	"toolwright":preload("../art/held_handles_atlas.gd"),
	"glassworks":preload("../art/held_molten_atlas.gd"),
	"mint":preload("../art/held_minting_atlas.gd"),
	"pan":preload("../art/held_washing_atlas.gd"),
	"smith":preload("../art/held_toolkits_atlas.gd"),
	"foundry":preload("../art/held_ironbars_atlas.gd"),
	"mine":preload("../art/held_ironmine_atlas.gd"),
	"kiln":preload("../art/held_charcoal_atlas.gd"),
	"saddler":preload("../art/held_saddles_atlas.gd"),
	"curer":preload("../art/held_salting_atlas.gd"),
	"cooper":preload("../art/held_casks_atlas.gd"),
	"joiner":preload("../art/held_chairs_atlas.gd"),
	"fitter":preload("../art/held_fittings_atlas.gd"),
	"inn":preload("../art/held_serving_atlas.gd"),
	"market":preload("../art/held_checking_atlas.gd"),
	"pantry":preload("../art/held_kippering_atlas.gd"),
	"apiary":preload("../art/held_nectar_atlas.gd"),
	"stable":preload("../art/held_training_atlas.gd"),
	"brew":preload("../art/held_brewing_atlas.gd"),
	"tanner":preload("../art/held_tanning_atlas.gd")
}
const ARCHERY=preload("../art/archery_atlas.gd")
const BANQUET=preload("../art/banquets_atlas.gd")
const SERVED=preload("../art/held_banquets_atlas.gd")
const Frames = preload("frames.gd")

# Guests finish the actual meal on the table. Switching the menu only
# changes the next service, even during the last deliveries of this one.
static func dining(s:Dictionary,b:Dictionary) -> bool:
	return b.kind=="inn" and b.output>0 and s.tick<s.feast_until and not b.closing

static func banquet(s:Dictionary,b:Dictionary) -> bool:
	if b.kind!="inn":return false
	return s.get("banquet_served",false) if dining(s,b) else b.get("banquet",false)

static func source(kind: String, culture: int, phase: float) -> int:
	var sheet = YARDS[kind]
	var count: int = sheet.PER_BANK
	var index := 0 if phase<=0 else 1+roundi(clampf(phase,0,1)*(count-2))
	return index+count*culture

# Freestanding benches stay in the forecourt. A prop fitted into a
# building moves with that elevation, right down to the worker's feet.
static func pivot(kind:String, nation:int) -> Vector2:
	if kind in Pen.Measurements.BENCHES:return Pen.Measurements.BENCHES[kind].at
	if kind=="barracks":return YARDS.barracks.LINE
	if kind in ["loom","mill"]:return Vector2(-1,23)
	if kind=="well":return Vector2(0,12)
	if kind=="oven":return Pen.Measurements.BAKING[nation]
	return Vector2(1,20)

# A yard is drawn as small as its people. It holds still where its work
# meets the building: the trough of a well, the mouth of an oven. A bench
# in the forecourt holds still at its own place.
static func hold(kind:String, nation:int) -> Vector2:
	if kind=="well":
		var trough:Vector2=Pen.Measurements.TROUGHS[nation]
		return Vector2(absf(trough.x),trough.y)
	if kind=="oven":return Pen.Measurements.OVENS[nation]
	return pivot(kind,nation)

static func axis(kind:String,nation:int,side:int) -> Vector2:
	if kind=="well":
		var toward:Vector2=Pen.Measurements.TROUGHS[nation]
		return Pen.direction(nation,kind,side)*Vector2(signf(toward.x),1)
	if kind in ["oven","mill","loom","barracks","quartermaster"] or kind in Pen.Measurements.BENCHES:
		return Pen.direction(nation,kind,side)
	return Vector2.ONE

static func training(site:Dictionary):
	return ARCHERY if site.get("weapon","sword")=="longbow" else YARDS.barracks

static func station(kind:String,nation:int,side:int,role:int,frame:=1,site:Dictionary={}) -> Vector2:
	var sheet=training(site) if kind=="barracks" else YARDS[kind]
	var foot:Vector2=pivot(kind,nation)+sheet.CAST[role][frame]
	var still:=hold(kind,nation)
	return (still+(foot-still)*Frames.SMALL)*axis(kind,nation,side)

static func graze(kind:String,nation:int,cell:int,seconds:float) -> int:
	var herd=ANIMALS[kind]
	var count:int=herd.PER_BANK
	return (nation%herd.TEXTURES.size())*count+posmod(floori(6.*seconds)+cell*7,count)

static func draw(on: Node2D, kind: String, base: Vector2, phase: float, side:int, held:=0., banquet_menu:=false) -> void:
	var nation:int=on.model.s.culture
	var index:=source(kind,nation,phase)
	var sheet=BANQUET if banquet_menu else YARDS[kind]
	var site:Dictionary=on.model.s.sites[on.staff.cell] if kind=="barracks" else {}
	if kind=="barracks":sheet=training(site)
	var flip:=axis(kind,nation,side).x<0
	if phase>0:
		for role in sheet.CAST:
			if sheet.CAST[role][index%sheet.PER_BANK]==null:continue
			on.staff.place(role,base+station(kind,nation,side,role,index%sheet.PER_BANK,site))
	elif held>0. and kind in HELD:
		sheet=SERVED if banquet_menu else HELD[kind]
		index=source(kind,nation%sheet.TEXTURES.size(),held)
	elif kind in ANIMALS:
		sheet=ANIMALS[kind]
		index=graze(kind,nation,on.staff.cell,on.elapsed)
	if flip:Pen.reflect(on,base)
	Frames.draw(on,sheet,index,base+pivot(kind,nation))
	if flip:Frames.transform(on,Vector2.ZERO)
