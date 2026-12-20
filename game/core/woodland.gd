extends RefCounted

const Waytimes=preload("waytimes.gd")
const G = preload("grid.gd")
const Trails = preload("trails.gd")
const REGROW := 320
enum Phase { LEAVE, CUT, FALL, TRIM, HAUL, STORE }
const STROKES := 3
const IMPACT := .625
const LABELS := ["Walking to the grove","Cutting a tree","Timber falling","Trimming branches","Carrying timber","Stacking timber"]

static func choose(s: Dictionary, origin: int) -> Array:
	var options := Trails.paths(s,origin,"lodge",true)
	return [] if options.is_empty() else options.front()

static func turns(side:int, first:int) -> int:
	if side==first:return 0
	return 2 if side==-first else 1

static func begin(s: Dictionary, cell: int) -> bool:
	var b: Dictionary = s.sites[cell]
	if b.has("harvest"):
		return true
	var trail := choose(s,cell)
	if trail.is_empty():
		return false
	b.harvest = {"tree":trail.back(),"trail":trail,"grades":Waytimes.profile(s,trail),"turns":turns(b.facing,trail[1]-cell)}
	return true

static func swing(phase_id: int) -> float:
	return (2.4 if phase_id==Phase.CUT else 2.0)/STROKES

static func times(job: Dictionary) -> Array:
	var steps:=Waytimes.length(job,job.trail)
	# Extra yard edges count on the way out and with a heavier load
	# on the way home. An older shift keeps its original timing.
	var corners:int=job.get("turns",0)
	var arrival := steps * 1.15 + corners*.35
	var home := arrival + 5.3 + Waytimes.length(job,job.trail,true) * 1.6 + corners*.5
	return [arrival,arrival+2.4,arrival+3.3,arrival+5.3,home,home+0.95]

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
		# A dated clearing is just a trace for the forester. It owns
		# nothing on the ground, consumes no space and never sprouts.
		s.stumps[cell]=s.tick
		s.get("cultivated",{}).erase(cell)
		town.refresh_land()
	b.erase("harvest")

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
		for i in range(1,job.trail.size()):
			if not s.land.has(job.trail[i]) or job.trail[i]-job.trail[i-1] not in G.STEPS:
				return false
		if job.has("turns") and (not job.turns is int or not b.has("facing") or job.turns!=turns(b.facing,job.trail[1]-cell)):
			return false
		if not Waytimes.valid(s,job,job.trail):return false
		used[job.tree] = true
	return true
