extends RefCounted

# Both the clock and the drawing need the same ground coordinates.
# Read numeric measurements here. No texture, scene or camera is used.
const Way=preload("approach.gd")
const G=Way.G
const Trades=preload("trades.gd")
const Relief=preload("relief.gd")
const Layout=preload("../art/scaffold_layout.gd")
const Berths=preload("berths.gd")
const Garrison=preload("garrison.gd")
const Batches=preload("batches.gd")
const ARCHERY=preload("../art/archery_atlas.gd")
const ROSTERS=Trades.ROSTERS
const TRAINEE:=18
const INSIDE:=.3
const WALK:=G.EDGE*10./G.EDGE_TICKS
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
	"coalpit":preload("../art/coalmine_atlas.gd"),
	"goldpit":preload("../art/goldmine_atlas.gd"),
	"granitepit":preload("../art/granitemine_atlas.gd"),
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
	"butcher":preload("../art/butchery_atlas.gd"),
	"saddler":preload("../art/saddles_atlas.gd"),
	"glassworks":preload("../art/molten_atlas.gd"),
	"fitter":preload("../art/fittings_atlas.gd"),
	"joiner":preload("../art/chairs_atlas.gd"),
	"saw":preload("../art/sawing_atlas.gd"),
	"brew":preload("../art/brewing_atlas.gd"),
	"tanner":preload("../art/tanning_atlas.gd")
}
const ROLE := {
	"shieldmaker":8,"swordsmith":6,"armourer":10,"cordwainer":16,"bowyer":15,"toolwright":8,
	"reedbed":7,
	"papermill":5,
	"inkworks":9,
	"printer":1,
	"bindery":8,
	"dyeplot":7,
	"dyer":4,
	"tailor":16,
	"loft":4,
	"copperpit":10,
	"smeltery":22,
	"compassmaker":8,
	"chartroom":1,
	"pastryshop":21,
	"pavilion":3,
	"stall":3,"quartermaster":10,"factor":1,
	"sandpit":6,"olive":7,"oil":9,
	"butcher":21,"saddler":8,"catapult":10,
	"glassworks":22,"fitter":22,
	"joiner":8,
	"saw":8, "brew":9, "tanner":8, "well":3, "ranch":7, "stable":10, "kiln":6, "mine":10, "coalpit":10, "goldpit":10, "granitepit":10,
	"foundry":22, "smith":22, "pan":7, "mint":10, "apiary":23, "pantry":21, "market":1, "inn":3,
	"loom":4, "mill":5, "oven":21, "wharf":1, "yard":10, "barracks":11
}
const ROLES := {
	"papermill":[10],
	"printer":[15],
	"dyer":[12],
	"smeltery":[9],
	"chartroom":[16],
	"pavilion":[15],
	"stall":[13],"quartermaster":[14],"factor":[15],
	"sandpit":[10],"olive":[4],"oil":[15],
	"glassworks":[9],"fitter":[6],
	"joiner":[10],
	"saw":[10],"brew":[6],"tanner":[12],"foundry":[6],"smith":[10],
	"mill":[12],"loom":[16],"market":[15],"inn":[9],"wharf":[14],
	"yard":[8,14],"kitchen":[9],"barracks":[18]
}
const HARVEST := ["claypit","potter","saltern","dairy","cheese","orchard","press","kitchen"]
const GROWERS := [6,9,7,4,5,7,8,21]
# The farm trades walk from their door to the place of work.
const STANCES := [
	Vector2(-5,17),Vector2(-7,21),Vector2(-9,17),Vector2(-11,20),
	Vector2(-14,21),Vector2(7,18),Vector2(-13,19),Vector2(-13,21)
]
const DOORS := [
	Vector2(-19,4),Vector2(-5,4),Vector2(-18,6),Vector2(0,6),
	Vector2(-1,5),Vector2(-12,5),Vector2(-9,4),Vector2(0,5)
]
const OUTDOORS := {"farm":7,"fold":4,"lodge":6,"forester":7,"lookout":15,"hunter":15,"quarry":10,"pier":1}

static func scaffold(kind: String, height: int) -> int:
	return 2 if height > 91 or kind=="fort" else (1 if height > 66 else 0)

static func size_of(kind: String, culture: int) -> int:
	return scaffold(kind,Way.Measurements.HEIGHTS[culture][Way.frame(kind)])

static func post(row: int, role: int) -> Vector2:
	var w: int = Layout.WIDTHS[row]
	match role:
		0: return Relief.MEETING
		1: return Vector2(26,21+row*2)
		2: return Vector2(-w-2,Layout.HEEL)
		3: return Vector2(w+2,Layout.HEEL)
		4: return Vector2(w+19,5)
		_: return Vector2(-w-19,6)

static func seat(people: int, i: int) -> int:
	return ROSTERS[people][i]

static func source(kind: String, culture: int, phase: float) -> int:
	var sheet = YARDS[kind]
	var count: int = sheet.PER_BANK
	var index := 0 if phase<=0 else 1+roundi(clampf(phase,0,1)*(count-2))
	return index+count*culture

# Freestanding benches stay in the forecourt. A prop fitted into a
# building moves with that elevation, right down to the worker's feet.
static func pivot(kind:String, nation:int) -> Vector2:
	if kind in Way.Measurements.BENCHES:return Way.Measurements.BENCHES[kind].at
	if kind=="barracks":return YARDS.barracks.LINE
	if kind=="saw":return [Vector2(-6,26),Vector2(-9,27),Vector2(-6,27),Vector2(-8,26),Vector2(-6,26)][nation]
	if kind in ["loom","mill"]:return Vector2(-1,23)
	if kind=="well":return Vector2(0,12)
	if kind=="oven":return Way.Measurements.BAKING[nation]
	return Vector2(1,20)

# A yard is drawn as small as its people. It holds still where its work
# meets the building: the trough of a well, the mouth of an oven. A bench
# in the forecourt holds still at its own place.
static func hold(kind:String, nation:int) -> Vector2:
	if kind=="well":
		var trough:Vector2=Way.Measurements.TROUGHS[nation]
		return Vector2(absf(trough.x),trough.y)
	if kind=="oven":return Way.Measurements.OVENS[nation]
	return pivot(kind,nation)

static func axis(kind:String,nation:int,side:int) -> Vector2:
	if kind=="well":
		var toward:Vector2=Way.Measurements.TROUGHS[nation]
		return Way.direction(nation,kind,side)*Vector2(signf(toward.x),1)
	if kind in ["oven","mill","loom","barracks","quartermaster","saw"] or kind in Way.Measurements.BENCHES:
		return Way.direction(nation,kind,side)
	return Vector2.ONE

static func training(site:Dictionary):
	return ARCHERY if site.get("weapon","sword")=="longbow" else YARDS.barracks

static func station(kind:String,nation:int,side:int,role:int,frame:=1,site:Dictionary={}) -> Vector2:
	var sheet=training(site) if kind=="barracks" else YARDS[kind]
	var foot:Vector2=pivot(kind,nation)+sheet.CAST[role][frame]
	var still:=hold(kind,nation)
	return (still+(foot-still)*Way.FOLK_SIZE)*axis(kind,nation,side)

static func job(kind:String,i:int) -> int:
	if i:return ROLES[kind][i-1]
	if kind in HARVEST:return GROWERS[HARVEST.find(kind)]
	return ROLE.get(kind,OUTDOORS.get(kind,-1))

# Settlers II has one miner for every kind of mine, and so one yard.
const SHAFTS:=["mine","coalpit","goldpit","granitepit"]
# The Roman and the Celtic mine are worked below ground: nobody stands
# in their yard, and the miner comes and goes through the door.
static func hidden(kind:String,nation:int) -> bool:
	return kind in SHAFTS and nation in [0,4]

# `phase` is the share of the batch done so far.
static func waiting(kind:String,role:int,place:int,s:Dictionary,cell:int,phase:=0.,turn:=0) -> Vector2:
	return stand(kind,role,place,s,cell,Batches.sheet(kind,phase),turn)

# The same for a point of the drawing itself.
static func stand(kind:String,role:int,place:int,s:Dictionary,cell:int,phase:=0.,turn:=0) -> Vector2:
	if kind in Berths.JOBS and s.sites.has(cell):
		return Berths.survey(s,turn).docks[cell].places[place]-G.pos(cell,turn)
	if hidden(kind,s.culture) and s.sites.has(cell):return Way.entry(s,cell,turn)
	if kind in YARDS:
		var side:=G.side(s.sites.get(cell,{}).get("facing",0),turn)
		var index:=maxi(1,source(kind,0,phase))
		if kind=="barracks" and role==TRAINEE and index>=YARDS.barracks.LEAVING:
			index=YARDS.barracks.LEAVING-1
			if side:
				var mark:=station(kind,s.culture,side,role,index,s.sites[cell])
				var route:=Way.through(G.pos(cell,turn),side,Way.entry(s,cell,turn),mark)
				var left:=((1.-phase)*Garrison.RECRUIT_SECONDS-INSIDE)*WALK
				return Way.along(route,left/Way.span(route))-G.pos(cell,turn)
		return station(kind,s.culture,side,role,index,s.sites.get(cell,{}))
	if kind in HARVEST and not place:
		var id:=HARVEST.find(kind)
		return DOORS[id].lerp(STANCES[id],smoothstep(0.,.12,phase))
	if kind=="fold":return Vector2(-9,8).lerp(Vector2(-3,21),smoothstep(0.,.27,phase))*Way.FOLK_SIZE
	return Vector2(34,17) if place else Vector2(-40,11)

# Start a new batch at the opposite end of the bench only after
# walking there. The last and first working poses define both marks.
static func reset_path(s:Dictionary,p:Dictionary,turn:=0) -> PackedVector2Array:
	var role:=job(p.kind,p.seat)
	var next:=Batches.opening(p.kind,s.sites.get(p.site,{}).get("turned",0))
	return PackedVector2Array([waiting(p.kind,role,p.seat,s,p.site,1.,turn),stand(p.kind,role,p.seat,s,p.site,next,turn)])

static func reset_ticks(s:Dictionary,p:Dictionary) -> int:
	var path:=reset_path(s,p)
	return ceili(path[0].distance_to(path[1])/Way.DISTANCE_PER_TICK)

static func place(s:Dictionary,p:Dictionary,alpha:=0.,turn:=0) -> Vector2:
	if p.has("return_step"):
		var path:=reset_path(s,p,turn)
		return path[0].move_toward(path[1],(p.return_step+alpha)*Way.DISTANCE_PER_TICK)
	if p.duty=="build":
		if p.has("level_at"):return Relief.surveyor(p.level_at,s.sites.get(p.site,{}).get("facing",1),turn).foot
		var index:=seat(Trades.Plans.crew(p.kind),p.seat)
		return post(size_of(p.kind,s.culture),index)
	if p.kind in Trades.JOBS or p.kind in YARDS:
		return waiting(p.kind,job(p.kind,p.seat),p.seat,s,p.site,p.get("work_at",0.),turn)
	if p.kind=="fold":return waiting(p.kind,4,p.seat,s,p.site,p.get("work_at",0.),turn)
	return Way.entry(s,p.site,turn)
