extends RefCounted

const Waytimes=preload("waytimes.gd")
const G = preload("grid.gd")
const Trails = preload("trails.gd")
const Wildlife = preload("wildlife.gd")
# A sapling grows three times, waiting 835 and growing 15 game frames
# each time (RttR nodeObjs/noTree.h:60-61): 2,550 GF, 425 ticks.
const REGROW := 425
enum Phase { LEAVE, CUT, FALL, TRIM, HAUL, STORE }
const STROKES := 3
const IMPACT := .625
const LABELS := ["Walking to the grove","Cutting a tree","Timber falling","Trimming branches","Carrying timber","Stacking timber"]
# The woodcutter works 148 GF at the tree (gameData/JobConsts.cpp:20):
# cut, let it fall, trim.
const CUT_SECONDS := 74/60.
const FALL_SECONDS := 30/60.
const TRIM_SECONDS := 44/60.

static func taken(s:Dictionary) -> Dictionary:
	var result:={}
	for b in s.sites.values():
		if b.has("harvest"):result[b.harvest.tree]=true
	return result

# A random fully grown tree in the nearest two rings with any, within
# six edges and a walk of twenty (nofFarmhand.cpp:95-165).
static func choose(s: Dictionary, origin: int) -> Array:
	return Trails.choose(s,origin,"lodge",Trails.resource(s,"lodge"),taken(s))

static func turns(side:int, first:int) -> int:
	if side==first:return 0
	return 2 if side==-first else 1

static func begin(s: Dictionary, cell: int) -> bool:
	var b: Dictionary = s.sites[cell]
	if b.has("harvest"):
		return true
	if not Trails.rested(s,b):
		return false
	var trail := choose(s,cell)
	if trail.is_empty():
		Trails.rest(s,b)
		return false
	b.harvest = {"tree":trail.back(),"trail":trail,"grades":Waytimes.profile(s,trail),"turns":turns(b.facing,trail[1]-cell)}
	return true

static func swing(phase_id: int) -> float:
	return (CUT_SECONDS if phase_id==Phase.CUT else TRIM_SECONDS)/STROKES

static func times(job: Dictionary) -> Array:
	# Extra yard edges count both ways. An older shift keeps its timing.
	var corners:int=job.get("turns",0)
	var arrival := Waytimes.seconds(job,job.trail) + corners*.35
	var home := arrival + CUT_SECONDS+FALL_SECONDS+TRIM_SECONDS + Waytimes.seconds(job,job.trail,true) + corners*.35
	return [arrival,arrival+CUT_SECONDS,arrival+CUT_SECONDS+FALL_SECONDS,arrival+CUT_SECONDS+FALL_SECONDS+TRIM_SECONDS,home,home+0.95]

static func phase(job: Dictionary, elapsed: float) -> int:
	var ends := times(job)
	for i in ends.size():
		if elapsed < ends[i]:
			return i
	return Phase.STORE

static func finish(town, b: Dictionary) -> void:
	var s:Dictionary=town.s
	if not b.has("harvest"):
		return
	if phase(b.harvest,b.progress) >= Phase.FALL:
		var cell:int=b.harvest.tree
		s.land[cell]=""
		# A dated clearing is just a trace for the view. It owns
		# nothing on the ground, consumes no space and never sprouts.
		s.stumps[cell]=s.tick
		Wildlife.forget(s,cell)
		town.refresh_land()
	b.erase("harvest")
	Trails.rest(s,b)

static func grow(s: Dictionary) -> void:
	for cell in s.regrowth.keys():
		if s.tick - s.regrowth[cell] >= REGROW:
			s.regrowth.erase(cell)

static func valid(s: Dictionary) -> bool:
	if not s.get("regrowth") is Dictionary:
		return false
	for cell in s.regrowth:
		if s.land.get(cell) != "tree" or not s.regrowth[cell] is int or s.regrowth[cell]<0 or s.regrowth[cell] > s.tick:
			return false
	var used := {}
	for cell in s.sites:
		var b: Dictionary = s.sites[cell]
		if b.has("rest_until") and not b.rest_until is int:return false
		if not b.has("harvest"):
			continue
		if b.kind != "lodge" or not b.ready or b.closing or not b.harvest is Dictionary:
			return false
		var job: Dictionary = b.harvest
		if not job.get("trail") is Array or job.trail.size()<2 or not job.has("tree"):
			return false
		if job.trail.front() != cell or job.trail.back() != job.tree or used.has(job.tree):
			return false
		if s.land.get(job.tree) != "tree" or s.regrowth.has(job.tree) or s.stumps.has(job.tree):
			return false
		if job.trail.size()-1>Trails.OUT:return false
		for i in range(1,job.trail.size()):
			if not s.land.has(job.trail[i]) or job.trail[i]-job.trail[i-1] not in G.STEPS:
				return false
		if job.has("turns") and (not job.turns is int or not b.has("facing") or job.turns!=turns(b.facing,job.trail[1]-cell)):
			return false
		if not Waytimes.valid(s,job,job.trail):return false
		used[job.tree] = true
	return true
