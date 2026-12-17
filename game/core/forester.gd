extends RefCounted

const Waytimes=preload("waytimes.gd")
const G = preload("grid.gd")
const Trails = preload("trails.gd")
const RADIUS := Trails.WOODS_RADIUS
enum Phase { LEAVE, DIG, PLANT, WATER, HOME }
const LABELS := ["Walking to the plot","Preparing the soil","Planting a sapling","Watering the roots","Returning to the nursery"]

static func paths(s: Dictionary, cell: int) -> Dictionary:
	return Trails.woods(s,cell)

# A grove may be served by several huts. Count a reachable tree once.
# Select the hut already working here, then the active one covering the
# most trees. At a stump prefer anyone walking to that individual plot.
static func coverage(town, trees: Array) -> Dictionary:
	var covered := {}
	var active := {}
	var choice := -1
	var best := [-1,-1,-1,-1]
	for cell in town.s.sites:
		var b: Dictionary = town.s.sites[cell]
		if b.kind!="forester" or b.closing:
			continue
		var working: bool = b.ready and not b.paused and town.connected(cell)
		var trails: Dictionary = town.woodland_walks(cell)
		var count := 0
		var nearest := 10000
		for tree in trees:
			if not trails.has(tree):
				continue
			nearest = mini(nearest,trails[tree].size())
			count += 1
			covered[tree]=true
			if working:
				active[tree]=true
		if not count:
			continue
		var here: bool = trees.has(b.get("tending",{}).get("tree",-1))
		var rank := [int(working),int(here),count,-nearest]
		if rank>best:
			best = rank
			choice = cell
	return {"hut":choice,"active":active.size(),"covered":covered.size(),"total":trees.size()}

static func can_order(town, cell: int, plot: int, trails: Dictionary) -> String:
	var s: Dictionary = town.s
	var b: Dictionary = s.sites.get(cell,{})
	if b.get("kind")!="forester" or not b.ready or b.closing:
		return "Choose a finished forester’s hut"
	if s.plots.has(plot):
		return "This plot is already marked"
	if not town.territory.has(plot):
		return "Choose land inside the border"
	if s.land.get(plot)!="" or s.sites.has(plot) or s.roads.has(plot) or s.landmarks.has(plot) or town.entrances.has(plot):
		return "Choose a clear meadow"
	if town.crossings.has(plot):
		return "Keep the last gathering trail open"
	if not trails.has(plot):
		return "Choose a walk within five plots of the hut"
	return ""

static func order(town, cell: int, plot: int) -> String:
	var reason := can_order(town,cell,plot,paths(town.s,cell))
	if reason:
		return reason
	town.s.plots[plot] = cell
	town.reindex()
	return ""

static func cancel(town, plot: int) -> String:
	var s: Dictionary = town.s
	if not s.plots.has(plot):
		return "Choose a marked plot"
	var b: Dictionary = s.sites[s.plots[plot]]
	if b.get("tending",{}).get("tree")==plot:
		town.Assignments.release(town,b)
		b.erase("tending")
		b.progress = 0.0
	s.plots.erase(plot)
	town.reindex()
	return ""

static func retire(town, cell: int) -> void:
	var s: Dictionary = town.s
	s.sites[cell].erase("tending")
	var changed := false
	for plot in s.plots.keys():
		if s.plots[plot]==cell:
			s.plots.erase(plot)
			changed = true
	if changed:
		town.reindex()

static func choose(s: Dictionary, cell: int) -> Array:
	if s.stumps.is_empty() and not cell in s.plots.values():
		return []
	var used := {}
	for b in s.sites.values():
		if b.has("tending"):
			used[b.tending.tree] = true
	# Take the shortest reachable route for each tier. Preserve queue order
	# on exact ties. A player's orders take precedence over replanting.
	var trails := paths(s,cell)
	for pool in [s.plots,s.stumps]:
		var best := []
		for plot in pool:
			if not trails.has(plot) or used.has(plot) or s.plots.get(plot,cell)!=cell:
				continue
			if best.is_empty() or trails[plot].size()<best.size():
				best = trails[plot]
		if not best.is_empty():
			return best
	return []

static func times(job: Dictionary) -> Array:
	var walk:=Waytimes.length(job,job.trail)*.92+.6
	var home:=Waytimes.length(job,job.trail,true)*.92+.6
	return [walk,walk+1.6,walk+3.0,walk+4.4,walk+home+4.4]

static func phase(job: Dictionary, elapsed: float) -> int:
	var ends := times(job)
	for i in ends.size():
		if elapsed+.0001<ends[i]:
			return i
	return Phase.HOME

static func work(town, cell: int, b: Dictionary) -> void:
	var s: Dictionary = town.s
	if not b.has("tending"):
		if (s.tick+G.seed_key(cell))%5:
			return
		var path := choose(s,cell)
		if path.is_empty():
			return
		b.tending = {"tree":path.back(),"trail":path,"grades":Waytimes.profile(s,path),"planted":false}
	var job: Dictionary = b.tending
	var plot: int = job.tree
	b.progress += town.STEP*town.rate(b.kind)
	var ends := times(job)
	if not job.planted and b.progress+.0001>=ends[Phase.PLANT]:
		var meadow: bool = s.plots.has(plot)
		s.stumps.erase(plot)
		s.plots.erase(plot)
		s.regrowth[plot] = s.tick
		job.planted = true
		b.output += 1
		s.planted = s.get("planted",0)+1
		if meadow:
			s.land[plot] = "tree"
			town.reindex()
	if b.progress+.0001>=ends.back():
		b.erase("tending")
		b.progress = 0.0

static func valid(s: Dictionary) -> bool:
	if not s.get("stumps") is Dictionary or not s.get("plots") is Dictionary:
		return false
	for plot in s.stumps:
		if s.land.get(plot)!="tree" or s.regrowth.has(plot):
			return false
		if not s.stumps[plot] is int or s.stumps[plot]<0 or s.stumps[plot]>s.tick:
			return false
	for plot in s.plots:
		if s.land.get(plot)!="" or s.sites.has(plot) or s.roads.has(plot) or s.landmarks.has(plot):
			return false
		var cell = s.plots[plot]
		var b: Dictionary = s.sites.get(cell,{})
		if b.get("kind")!="forester" or not b.ready or b.closing:
			return false
		if G.offset(cell).distance_squared_to(G.offset(plot))>RADIUS*RADIUS:
			return false
	var claims := {}
	for cell in s.sites:
		var b: Dictionary = s.sites[cell]
		if not b.has("tending"):
			continue
		if b.kind!="forester" or not b.ready or b.closing or not b.tending is Dictionary:
			return false
		var job: Dictionary = b.tending
		if not job.get("tree") is int or not job.get("planted") is bool or not job.get("trail") is Array:
			return false
		if job.trail.size()<2 or job.trail.front()!=cell or job.trail.back()!=job.tree or claims.has(job.tree):
			return false
		for i in range(1,job.trail.size()):
			if not s.land.has(job.trail[i]) or job.trail[i]-job.trail[i-1] not in G.STEPS:
				return false
			if G.offset(cell).distance_squared_to(G.offset(job.trail[i]))>RADIUS*RADIUS:
				return false
		if not Waytimes.valid(s,job,job.trail):return false
		if job.planted!=(phase(job,b.progress)>=Phase.WATER) or b.progress>=times(job).back():
			return false
		if job.planted:
			if s.land[job.tree]!="tree":
				return false
		elif not s.stumps.has(job.tree) and s.plots.get(job.tree)!=cell:
			return false
		claims[job.tree] = true
	return true
