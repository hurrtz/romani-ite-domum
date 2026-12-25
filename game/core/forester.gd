extends RefCounted

const Waytimes=preload("waytimes.gd")
const G = preload("grid.gd")
const Trails = preload("trails.gd")
const Wildlife = preload("wildlife.gd")

enum Phase { LEAVE, DIG, PLANT, WATER, HOME }
const LABELS := ["Walking to the plot","Preparing the soil","Planting a sapling","Watering the roots","Returning to the nursery"]
# The forester works 66 GF at the point (gameData/JobConsts.cpp:22).
const DIG := 26/60.
const PLANT := 20/60.
const WATER := 20/60.

# How long a stump rests before it puts out shoots (research.gd).
const REST := 1600

static func sprout(s:Dictionary,plot:int) -> void:
	s.stumps.erase(plot)
	s.regrowth[plot] = s.tick
	s.land[plot] = "tree"
	Wildlife.sprout(s,plot)

# Coppicing: around a working hut the stumps grow into young trees again,
# wherever a forester could plant one. Without the hut the ground stays open.
static func coppice(town) -> void:
	var s:Dictionary=town.s
	if s.tick%50 or not s.stumps:return
	var quality:=quality(town)
	var ripe:=[]
	for hut in s.sites:
		var b:Dictionary=s.sites[hut]
		if b.kind!="lodge" or not b.ready or b.closing or b.paused:continue
		for n in s.stumps:
			if s.tick-s.stumps[n]>=REST and G.hops(hut,n)<=Trails.span(s,"lodge") and town.territory.has(n) and n not in ripe and quality.call(n)>=0:ripe.append(n)
	for n in ripe:sprout(s,n)
	if ripe:town.refresh_land()

# Every point a forester could walk to within reach, with its walk.
static func paths(s: Dictionary, cell: int) -> Dictionary:
	var area:=Trails.reach(s,cell,Trails.OUT)
	var result:={}
	for ring in Trails.rings(cell,Trails.span(s,"forester")):
		for n in ring:
			if area.depth.has(n):result[n]=Trails.route(area,n)
	return result

# A grove may be served by several huts. Count a reachable tree once.
# Select the hut already working here, then the active one covering the
# most trees.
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

static func clearings(town, cell: int) -> Array:
	var result:=[]
	for plot in G.near(cell,Trails.REACH.lodge):
		if town.s.stumps.has(plot):result.append(plot)
	return result

# nofForester.cpp:115-153: a free point (no object, no border stone),
# not on a road, with no building beside it, on meadow on all six sides.
# Every such point is equally good; there is no preference for stumps.
static func quality(town) -> Callable:
	var s:Dictionary=town.s
	var busy:={}
	for b in s.sites.values():
		if b.has("tending"):busy[b.tending.tree]=true
	return func(n:int) -> int:
		if busy.has(n) or s.land.get(n)!="" or G.occupied(s,n) or s.roads.has(n) or town.border.has(n):return -1
		if town.footprints.has(n) or s.landmarks.has(n):return -1
		for d in G.FAN:
			if s.sites.has(n+d) or town.footprints.has(n+d):return -1
		return 0 if Trails.vital(s,town.veins,n) else -1

static func choose(town, cell: int) -> Array:
	return Trails.choose(town.s,cell,"forester",quality(town))

static func times(job: Dictionary) -> Array:
	var walk:=Waytimes.seconds(job,job.trail)
	var home:=Waytimes.homeward(job,job.trail)
	return [walk,walk+DIG,walk+DIG+PLANT,walk+DIG+PLANT+WATER,walk+home+DIG+PLANT+WATER]

static func phase(job: Dictionary, elapsed: float) -> int:
	var ends := times(job)
	for i in ends.size():
		if elapsed+.0001<ends[i]:
			return i
	return Phase.HOME

static func work(town, cell: int, b: Dictionary) -> void:
	var s: Dictionary = town.s
	if not b.has("tending"):
		if not Trails.rested(s,b):
			return
		var path := choose(town,cell)
		if path.is_empty():
			Trails.rest(s,b)
			return
		b.tending = {"tree":path.back(),"trail":path,"grades":Waytimes.profile(s,path),"planted":false}
	var job: Dictionary = b.tending
	var plot: int = job.tree
	b.progress += town.STEP*town.pace(cell)
	var ends := times(job)
	if not job.planted and b.progress+.0001>=ends[Phase.PLANT]:
		job.planted = true
		# The point may have been taken while the forester walked
		# (nofForester.cpp:84-97): then nothing is planted.
		if s.land.get(plot)=="" and not G.occupied(s,plot) and not s.roads.has(plot) and not s.landmarks.has(plot):
			b.output += 1
			s.planted = s.get("planted",0)+1
			sprout(s,plot)
			town.refresh_land()
	if b.progress+.0001>=ends.back():
		b.erase("tending")
		b.progress = 0.0
		Trails.rest(s,b)
		town.Doorstep.arrive(town,cell)

static func valid(s: Dictionary) -> bool:
	if not s.get("stumps") is Dictionary:
		return false
	for plot in s.stumps:
		if s.land.get(plot)!="" or s.regrowth.has(plot) or G.occupied(s,plot) or s.roads.has(plot):
			return false
		if not s.stumps[plot] is int or s.stumps[plot]<0 or s.stumps[plot]>s.tick:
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
		if job.trail.size()<3 or job.trail.front()!=cell or job.trail[1]!=cell+b.facing or job.trail.back()!=job.tree or claims.has(job.tree):
			return false
		if job.trail.size()-1>Trails.OUT or G.hops(cell,job.tree)>Trails.span(s,"forester"):return false
		for i in range(1,job.trail.size()):
			if not s.land.has(job.trail[i]) or job.trail[i]-job.trail[i-1] not in G.STEPS:
				return false
		if not Waytimes.valid(s,job,job.trail):return false
		if job.planted!=(phase(job,b.progress)>=Phase.WATER) or b.progress>=times(job).back():
			return false
		claims[job.tree] = true
	return true
