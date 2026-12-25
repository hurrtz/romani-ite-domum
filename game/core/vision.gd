extends RefCounted

const G=preload("grid.gd")
const Gate=preload("gate.gd")
const Artifacts=preload("artifacts.gd")
const HERE:=-1
const RETURN_TICKS:=120
# RttR gameData/MilitaryConsts.h:83-87, in steps like the claims.
const TOWER_REACH:=20
const BEYOND:=3
const SCOUT_REACH:=3
const GEOLOGIST_REACH:=2
# How far out to sea a chart of the island goes.
const OFFING:=6

# The island owns its own survey. Neither the camera nor a playtest
# override can make a discovery, grant territory or alter a saved map.
static func circle(lit:Dictionary,cell:int,reach:int) -> void:
	for n in G.within(cell,reach):lit[n]=true

static func rebuild(town) -> void:
	var s:Dictionary=town.s
	var lit:={}
	var exploring:={}
	for cell in s.sites:
		var b:Dictionary=s.sites[cell]
		if b.kind=="hall":
			circle(lit,cell,town.HALL_RADIUS+BEYOND)
		elif b.kind=="harbour" and not b.closing and (b.ready or b.has("sea")):
			circle(lit,cell,town.Harbours.REACH+BEYOND)
		elif b.has("beds"):
			var guards:int=town.on_watch(cell)
			if guards:circle(lit,cell,town.Garrison.holds(s,cell,guards)+town.Research.BEYOND[int(town.Research.has(s,"signals"))])
		elif b.kind=="lookout" and b.ready and not b.closing and not b.paused and town.connected(cell) and town.Assignments.ready(b):
			circle(exploring,cell,TOWER_REACH)
	for cell in town.Allies.villages(s):circle(lit,cell,town.Allies.REACH+BEYOND)
	if Gate.found(s):circle(lit,Gate.at(s),Gate.GLOW)
	var scouts:=Artifacts.SCOUTS if Artifacts.has(s,Artifacts.SUNSTONE) else SCOUT_REACH
	for trip in s.get("patrols",{}).values():
		if trip.has("at") and trip.job!="pave":circle(exploring,trip.at,scouts if trip.job=="scout" else GEOLOGIST_REACH)
	for ship in s.get("ships",[]):circle(exploring,ship.at,town.Ships.reach(ship))
	lit.merge(exploring)
	if not s.has("sight"):
		s.sight={}
		# Chart the locations of contacts retained by an older save.
		for place in s.landmarks:
			if s.landmarks[place].found>=0:s.sight[place]=s.tick
		# The land may be known from the start, with its bays and straits.
		# What the other towns do there is not, and they have no use for it.
		if town.Options.pick(s.get("options",{}),"map")==1 and s.get("mode")!="army":
			var wave:Array=s.land.keys()
			for ring in OFFING+1:
				var next:=[]
				for cell in wave:
					if s.sight.has(cell):continue
					s.sight[cell]=s.tick
					if ring<OFFING:
						for d in G.STEPS:next.append(cell+d)
				wave=next
	for cell in s.sight:
		if s.sight[cell]==HERE and not lit.has(cell):s.sight[cell]=s.tick
	for cell in lit:s.sight[cell]=HERE
	town.exploring=exploring
	town.sight_revision+=1

static func light(s:Dictionary,cell:int,partial:=0.) -> float:
	if not s.sight.has(cell):return 0.
	var seen:int=s.sight[cell]
	if seen==HERE:return 1.
	return 1.-.62*smoothstep(0.,RETURN_TICKS,s.tick+partial-seen)

static func valid(s:Dictionary) -> bool:
	if not s.has("sight"):return true
	if not s.sight is Dictionary or s.sight.size()>G.COUNT:return false
	for cell in s.sight:
		if not cell is int or cell<0 or cell>=G.COUNT:return false
		var seen=s.sight[cell]
		if not seen is int or seen<HERE or seen>s.tick:return false
	return true
