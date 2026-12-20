extends RefCounted

const Waytimes=preload("waytimes.gd")
const G = preload("grid.gd")
const Trails = preload("trails.gd")
const RADIUS := Trails.WOODS_RADIUS
const CLEAR_FOR := 450
const NEW_GROVE := 4
enum Policy { AUTOMATIC, RENEW, MARKED }
const MODES:=["Automatic","Replant only","Orders only"]

enum Phase { LEAVE, DIG, PLANT, WATER, HOME }
const LABELS := ["Walking to the plot","Preparing the soil","Planting a sapling","Watering the roots","Returning to the nursery"]

static func cycle(b:Dictionary) -> void:
	b.planting=(b.get("planting",Policy.AUTOMATIC)+1)%MODES.size()

static func paths(s: Dictionary, cell: int) -> Dictionary:
	return Trails.woods(s,cell)

# A grove may be served by several huts. Count a reachable tree once.
# Select the hut already working here, then the active one covering the
# most trees. At a clearing prefer anyone walking to that individual plot.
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
	if town.veins.has(plot):return "Keep mineral ground clear of trees"
	if s.land.get(plot)!="" or G.occupied(s,plot) or s.roads.has(plot) or s.landmarks.has(plot) or town.entrances.has(plot) or town.footprints.has(plot):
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
	town.refresh_land()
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
	b.avoid_plot=plot
	town.refresh_land()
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

static func clearings(town, cell: int) -> Array:
	var result:=[]
	for plot in G.near(cell,Trails.RADIUS):
		if town.s.stumps.has(plot):result.append(plot)
	return result

# Keep mature woodland renewable without consuming every meadow on the
# island. A nursery can start a small new grove even on a barren shore.
# Deliberate orders can add more or reclaim a fresh cut immediately.
static func choose(town, cell: int) -> Array:
	var s:Dictionary=town.s
	var hut:Dictionary=s.sites[cell]
	var trails:Dictionary=town.woodland_walks(cell)
	var best:=[]
	for plot in s.plots:
		if s.plots[plot]==cell and trails.has(plot) and (not best or trails[plot].size()<best.size()):
			best=trails[plot]
	var policy:int=hut.get("planting",Policy.AUTOMATIC)
	if best or policy==Policy.MARKED:return best
	if policy==Policy.RENEW and not s.stumps:return []
	var cultivated:Dictionary=s.get("cultivated",{})
	var plantings:=0
	var vacant:=[]
	var ripe:=[]
	for plot in trails:
		if cultivated.has(plot):plantings+=1
		if town.veins.has(plot):continue
		if not town.open_land.has(plot) or s.roads.has(plot) or town.entrances.has(plot) or s.landmarks.has(plot):continue
		if town.crossings.has(plot) or hut.get("avoid_plot")==plot:continue
		if s.stumps.has(plot):
			if s.stumps[plot]==0 or s.tick-s.stumps[plot]>=CLEAR_FOR:ripe.append(plot)
		elif policy==Policy.AUTOMATIC:
			# New woodland leaves the ring around buildings open for
			# fields and approaches. Marking and renewal take priority.
			if not G.ROADS.any(func(d):return s.sites.has(plot+d)):
				vacant.append(plot)
	if plantings>=NEW_GROVE:vacant.clear()
	if not ripe and not vacant:return []
	var busy:={}
	for path in town.field_trips().values():
		for n in path:busy[n]=true
	for animal in s.wildlife:
		busy[animal.cell]=true
		if animal.arrived>s.tick:busy[animal.from]=true
	for plot in ripe:
		if busy.has(plot):continue
		if not best or trails[plot].size()<best.size():best=trails[plot]
	if best or not vacant:return best
	# Favour a woodland edge in range of a woodcutter over a town street.
	var supply:={}
	for n in s.sites:
		var lodge:Dictionary=s.sites[n]
		if lodge.kind=="lodge" and not lodge.closing and G.offset(n).distance_squared_to(G.offset(cell))<70.:supply[n]=true
	var high:=-10000
	for plot in vacant:
		if busy.has(plot):continue
		var score:int=-trails[plot].size()
		for n in supply:
			if G.offset(plot).distance_squared_to(G.offset(n))<=Trails.RADIUS*Trails.RADIUS:
				score+=32
				break
		for d in G.STEPS:
			if s.land.get(plot+d)=="tree":score+=6
			if s.roads.has(plot+d):score-=12
		if score>high:
			high=score
			best=trails[plot]
	return best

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
		var path := choose(town,cell)
		if path.is_empty():
			return
		if not s.plots.has(path.back()):
			s.plots[path.back()]=cell
			town.refresh_land()
		b.tending = {"tree":path.back(),"trail":path,"grades":Waytimes.profile(s,path),"planted":false}
	var job: Dictionary = b.tending
	var plot: int = job.tree
	b.progress += town.STEP*town.rate(b.kind)
	var ends := times(job)
	if not job.planted and b.progress+.0001>=ends[Phase.PLANT]:
		s.stumps.erase(plot)
		s.plots.erase(plot)
		s.regrowth[plot] = s.tick
		if not s.has("cultivated"):s.cultivated={}
		s.cultivated[plot]=true
		job.planted = true
		b.output += 1
		s.planted = s.get("planted",0)+1
		s.land[plot] = "tree"
		town.refresh_land()
	if b.progress+.0001>=ends.back():
		b.erase("tending")
		b.progress = 0.0

static func valid(s: Dictionary) -> bool:
	if not s.get("stumps") is Dictionary or not s.get("plots") is Dictionary:
		return false
	if not s.get("cultivated",{}) is Dictionary:return false
	for plot in s.get("cultivated",{}):
		if s.cultivated[plot]!=true or s.land.get(plot)!="tree":return false
	for plot in s.stumps:
		if s.land.get(plot)!="" or s.regrowth.has(plot) or G.occupied(s,plot) or s.roads.has(plot):
			return false
		if not s.stumps[plot] is int or s.stumps[plot]<0 or s.stumps[plot]>s.tick:
			return false
	for plot in s.plots:
		if s.land.get(plot)!="" or G.occupied(s,plot) or s.roads.has(plot) or s.landmarks.has(plot):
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
		if b.kind=="forester":
			if not b.get("planting",0) is int or not b.get("avoid_plot",0) is int:return false
			if b.has("planting") and (b.planting<0 or b.planting>=MODES.size()):return false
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
