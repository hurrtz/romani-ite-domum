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
	"tanner":preload("../art/tanning_atlas.gd"),
	"claypit":preload("../art/delving_atlas.gd"),
	"potter":preload("../art/throwing_atlas.gd"),
	"saltern":preload("../art/salting_atlas.gd"),
	"dairy":preload("../art/milking_atlas.gd"),
	"cheese":preload("../art/curdling_atlas.gd"),
	"orchard":preload("../art/picking_atlas.gd"),
	"press":preload("../art/juicing_atlas.gd"),
	"kitchen":preload("../art/cooking_atlas.gd"),
	"fold":preload("../art/shearing_atlas.gd")
}
const ROLE := {
	"shieldmaker":8,"swordsmith":6,"armourer":10,"cordwainer":16,"bowyer":15,"toolwright":8,
	"stall":3,"quartermaster":10,"factor":1,
	"sandpit":6,"olive":7,"oil":9,
	"butcher":21,"saddler":8,"catapult":10,"bath":6,"academy":5,
	"glassworks":22,"fitter":22,
	"joiner":8,
	"saw":8, "brew":9, "tanner":8, "well":3, "ranch":7, "stable":10, "kiln":6, "mine":10, "coalpit":10, "goldpit":10, "granitepit":10,
	"foundry":22, "smith":22, "pan":7, "mint":10, "apiary":23, "pantry":21, "market":1, "inn":3,
	"claypit":6, "potter":9, "saltern":7, "dairy":4, "cheese":5, "orchard":7, "press":8, "kitchen":21,
	"loom":4, "mill":5, "oven":21, "wharf":1, "yard":10, "barracks":11, "fold":4
}
const ROLES := {
	"stall":[13],"quartermaster":[14],"factor":[15],
	"sandpit":[10],"olive":[4],"oil":[15],
	"glassworks":[9],"fitter":[6],
	"joiner":[10],
	"saw":[10],"brew":[6],"tanner":[12],"foundry":[6],"smith":[10],
	"mill":[12],"loom":[16],"market":[15],"inn":[9],"wharf":[14],
	"yard":[8,14],"kitchen":[9],"barracks":[18]
}
const OUTDOORS := {"farm":7,"lodge":6,"forester":7,"lookout":15,"hunter":15,"quarry":10,"pier":1}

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

# Yards that stand somewhere else at the house of every people: beside its
# kiln, its press or its hearth, and with the spade in the pit it has.
const PLOTS := {
	"saw":[Vector2(-6,26),Vector2(-9,27),Vector2(-6,27),Vector2(-8,26),Vector2(-6,26)],
	"claypit":[Vector2(0,16),Vector2(1,18),Vector2(0,18),Vector2(2,22),Vector2(-10,22)],
	"potter":[Vector2(0,30),Vector2(0,30),Vector2(0,30),Vector2(0,30),Vector2(8,38)],
	"saltern":[Vector2(14,30),Vector2(6,31),Vector2(6,31),Vector2(6,33),Vector2(8,30)],
	"dairy":[Vector2(8,31),Vector2(8,33),Vector2(6,33),Vector2(6,33),Vector2(10,33)],
	"cheese":[Vector2(4,30),Vector2(4,30),Vector2(4,30),Vector2(4,30),Vector2(6,25)],
	"orchard":[Vector2(4,31),Vector2(4,31),Vector2(4,31),Vector2(4,31),Vector2(4,31)],
	"press":[Vector2(6,29),Vector2(6,31),Vector2(6,31),Vector2(6,31),Vector2(10,31)],
	"kitchen":[Vector2(4,31),Vector2(4,32),Vector2(4,32),Vector2(4,34),Vector2(4,30)]
}

# With the door at the lower left, the flag and its goods stand where the end of
# a yard would be. There the yard moves over in front of the porch. What is
# fitted into the building stays: a mill, a loom, the mouth of a mine.
const ASIDE := {
	"fitter":13,"apiary":12,"glassworks":12,"swordsmith":11,"kiln":9,"pan":9,"tanner":9,"brew":8,
	"saddler":8,"butcher":8,"smith":8,"bowyer":6,"toolwright":6,"pantry":6,"shieldmaker":5,"armourer":4,
	"stall":14,"oil":13,"olive":10,"factor":9,"sandpit":8,"fold":22,"barracks":12,
	"potter":18,"saltern":24,"dairy":20,"cheese":18,"orchard":18,"press":18,"kitchen":18
}

# Freestanding benches stay in the forecourt. A prop fitted into a
# building moves with that elevation, right down to the worker's feet.
static func pivot(kind:String, nation:int, side:=0) -> Vector2:
	if side!=G.SIDE or kind not in ASIDE:return place_of(kind,nation)
	return place_of(kind,nation)+Vector2(ASIDE[kind],0)*axis(kind,nation,side)

static func place_of(kind:String, nation:int) -> Vector2:
	# The hurdles of the Celtic pen come further forward, and so does the
	# fence of their drill ground.
	if kind=="fold" and nation==4:return Vector2(26,41)
	if kind in Way.Measurements.BENCHES:return Way.Measurements.BENCHES[kind].at
	if kind in PLOTS:return PLOTS[kind][nation]
	if kind=="barracks":return YARDS.barracks.LINE+Vector2(0,6 if nation==4 else 0)
	# The Roman donkey walks around its stone clear of the porch.
	if kind=="mill" and nation==0:return Vector2(-17,32)
	if kind in ["loom","mill"]:return Vector2(-1,23)
	if kind=="well":return Vector2(0,12)
	if kind=="oven":return Way.Measurements.BAKING[nation]
	return Vector2(1,20)

# A yard is drawn as small as its people. It holds still where its work
# meets the building: the trough of a well, the mouth of an oven. A bench
# in the forecourt holds still at its own place.
static func hold(kind:String, nation:int, side:=0) -> Vector2:
	if kind=="well":
		var trough:Vector2=Way.Measurements.TROUGHS[nation]
		return Vector2(absf(trough.x),trough.y)
	if kind=="oven":return Way.Measurements.OVENS[nation]
	return pivot(kind,nation,side)

static func axis(kind:String,nation:int,side:int) -> Vector2:
	if kind=="well":
		var toward:Vector2=Way.Measurements.TROUGHS[nation]
		return Way.direction(nation,kind,side)*Vector2(signf(toward.x),1)
	if kind in ["oven","mill","loom","barracks","quartermaster"] or kind in PLOTS or kind in Way.Measurements.BENCHES:
		return Way.direction(nation,kind,side)
	return Vector2.ONE

static func training(site:Dictionary):
	return ARCHERY if site.get("weapon","sword")=="longbow" else YARDS.barracks

static func station(kind:String,nation:int,side:int,role:int,frame:=1,site:Dictionary={}) -> Vector2:
	var sheet=training(site) if kind=="barracks" else YARDS[kind]
	var foot:Vector2=pivot(kind,nation,side)+sheet.CAST[role][frame]
	var still:=hold(kind,nation,side)
	return (still+(foot-still)*Way.FOLK_SIZE)*axis(kind,nation,side)

static func job(kind:String,i:int) -> int:
	if i:return ROLES[kind][i-1]
	return ROLE.get(kind,OUTDOORS.get(kind,-1))

# Settlers II has one miner for every kind of mine, and so one yard.
const SHAFTS:=["mine","coalpit","goldpit","granitepit"]
# The Roman and the Celtic mine are worked below ground: nobody stands
# in their yard, and the miner comes and goes through the door.
static func hidden(kind:String,nation:int) -> bool:
	return kind in SHAFTS and nation in [0,4]

# Everything about a workplace is laid out for the walls beside it, and those
# are the ones of whoever has built them. A house taken from others keeps them.
static func walls(s:Dictionary,cell:int) -> int:
	return s.sites.get(cell,{}).get("origin",s.culture)

# `phase` is the share of the batch done so far.
static func waiting(kind:String,role:int,place:int,s:Dictionary,cell:int,phase:=0.,turn:=0) -> Vector2:
	return stand(kind,role,place,s,cell,Batches.sheet(kind,phase,Batches.long(s.sites.get(cell,{}))),turn)

# The same for a point of the drawing itself.
static func stand(kind:String,role:int,place:int,s:Dictionary,cell:int,phase:=0.,turn:=0) -> Vector2:
	if kind in Berths.JOBS and s.sites.has(cell):
		return Berths.survey(s,turn).docks[cell].places[place]-G.pos(cell,turn)
	var nation:=walls(s,cell)
	if hidden(kind,nation) and s.sites.has(cell):return Way.entry(s,cell,turn)
	if kind in YARDS:
		var side:=G.side(s.sites.get(cell,{}).get("facing",0),turn)
		var index:=maxi(1,source(kind,0,phase))
		if kind=="barracks" and role==TRAINEE and index>=YARDS.barracks.LEAVING:
			index=YARDS.barracks.LEAVING-1
			if side:
				var mark:=station(kind,nation,side,role,index,s.sites[cell])
				var route:=Way.through(G.pos(cell,turn),side,Way.entry(s,cell,turn),mark)
				var left:=((1.-phase)*Garrison.RECRUIT_SECONDS-INSIDE)*WALK
				return Way.along(route,left/Way.span(route))-G.pos(cell,turn)
		return station(kind,nation,side,role,index,s.sites.get(cell,{}))
	return Vector2(34,17) if place else Vector2(-40,11)

# The keeper of a bathhouse stands before its furnace.
static func furnace(s:Dictionary,cell:int,turn:=0) -> Vector2:
	var nation:=walls(s,cell)
	var spot:Dictionary=Way.Measurements.BATHS[nation]
	return spot.way[spot.rest]*Way.direction(nation,"bath",G.side(s.sites[cell].facing,turn))

# A scholar writes at the desk of the house.
static func desk(s:Dictionary,cell:int,turn:=0) -> Vector2:
	var nation:=walls(s,cell)
	return Way.Measurements.DESKS[nation]*Way.direction(nation,"academy",G.side(s.sites[cell].facing,turn))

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
	if p.kind=="bath" and s.sites.has(p.site):return furnace(s,p.site,turn)
	if p.kind=="academy" and s.sites.has(p.site):return desk(s,p.site,turn)
	if p.kind in Trades.JOBS or p.kind in YARDS:
		return waiting(p.kind,job(p.kind,p.seat),p.seat,s,p.site,p.get("work_at",0.),turn)
	return Way.entry(s,p.site,turn)
