extends RefCounted

const G=preload("grid.gd")
const Trails=preload("trails.gd")
const Book=preload("catalog.gd")
const Waytimes=preload("waytimes.gd")

enum Phase { LEAVE, WORK, HOME }
const LABELS:=["Walking to the rock","Splitting the rock","Carrying stone"]
# The work at the rock is 129 GF (gameData/JobConsts.cpp:24), in four
# strokes. The pick lands at IMPACT of each.
const WORK:=129/60.
const STROKES:=4
const IMPACT:=.625

static func capacity(s:Dictionary,face:int) -> int:
	return 32+posmod(hash(Vector2i(s.seed,G.seed_key(face))),9)

static func left(s:Dictionary,face:int) -> int:
	if s.land.get(face)!="rock":return 0
	if s.has("rock_left") and s.rock_left.has(face):return s.rock_left[face]
	return capacity(s,face)

static func stage(s:Dictionary,face:int) -> int:
	if not s.has("rock_left") or not s.rock_left.has(face):return 0
	var total:=capacity(s,face)
	return floori(7.*(total-left(s,face))/total)

static func taken(s:Dictionary) -> Dictionary:
	var used:={}
	for b in s.sites.values():
		if b.has("cutting"):used[b.cutting.trail.back()]=true
	return used

# RttR's stonemason takes a random granite point in the nearest ring
# that has one, within eight edges and a walk of twenty
# (nofFarmhand.cpp:95-165). One worker per point.
static func available(town,cell:int) -> Array:
	return Trails.choose(town.s,cell,"quarry",Trails.resource(town.s,"quarry"),taken(town.s))

# The trail being worked, else the nearest reachable granite, for views.
static func path(town,cell:int) -> Array:
	var site:Dictionary=town.s.sites[cell]
	if site.has("cutting"):return site.cutting.trail
	var ways:Array=town.gathering_routes(cell,"quarry")
	return ways.front() if ways else []

static func begin(town,cell:int) -> bool:
	var b:Dictionary=town.s.sites[cell]
	if b.has("cutting"):return true
	if not Trails.rested(town.s,b):return false
	var trail:=available(town,cell)
	if trail.is_empty():
		Trails.rest(town.s,b)
		return false
	b.cutting={"trail":trail,"grades":Waytimes.profile(town.s,trail)}
	return true

static func release(town,b:Dictionary,delivered:bool) -> void:
	if not b.has("cutting"):return
	var s:Dictionary=town.s
	var face:int=b.cutting.trail.back()
	b.erase("cutting")
	Trails.rest(s,b)
	if not delivered:return
	var units:=left(s,face)-1
	if not s.has("rock_left"):s.rock_left={}
	if units>0:
		s.rock_left[face]=units
	else:
		s.rock_left.erase(face)
		var served:Array=s.sites.keys().filter(func(cell):
			var q:Dictionary=s.sites[cell]
			return q.kind=="quarry" and q.ready and G.hops(cell,face)<=Trails.REACH.quarry and town.gathering_routes(cell,"quarry"))
		s.land[face]=""
		town.refresh_land()
		town.notice("Land",face,"Granite worked out  ·  The plot is clear")
		# nobUsual::onOutOfResources, once for every quarry it leaves idle.
		for cell in served:
			if not town.gathering_routes(cell,"quarry"):
				town.notice("Land",cell,"No more granite in range  ·  Build stonecutters near another outcrop")

static func times(job:Dictionary) -> Array:
	var out:=Waytimes.seconds(job,job.trail)
	return [out,out+WORK,out+WORK+Waytimes.homeward(job,job.trail)]

static func phase(job:Dictionary,elapsed:float) -> int:
	var ends:=times(job)
	for i in ends.size():
		if elapsed+.0001<ends[i]:return i
	return Phase.HOME

# The pick strikes 17 pixels to one side. Step to the left of the seam
# on a head-on approach so the pick can swing horizontally.
static func stance(trail:Array,turn:=0) -> Vector2:
	return Vector2(17 if G.pos(trail[-2],turn).x>G.pos(trail[-1],turn).x else -17,12)

static func valid(s:Dictionary) -> bool:
	if not s.get("rock_left",{}) is Dictionary:return false
	for face in s.get("rock_left",{}):
		if s.land.get(face)!="rock" or not s.rock_left[face] is int:return false
		if s.rock_left[face]<1 or s.rock_left[face]>=capacity(s,face):return false
	var claims:={}
	for cell in s.sites:
		var b:Dictionary=s.sites[cell]
		if not b.has("cutting"):
			if b.kind=="quarry" and b.ready and not b.closing and b.progress>0.:return false
			continue
		if b.kind!="quarry" or not b.ready or b.closing or not b.cutting is Dictionary:return false
		var job:Dictionary=b.cutting
		if not job.get("trail") is Array or job.trail.size()<3 or job.trail.front()!=cell:return false
		if job.trail.size()-1>Trails.OUT or G.hops(cell,job.trail.back())>Trails.REACH.quarry:return false
		var seen:={cell:true}
		for i in range(1,job.trail.size()):
			var n=job.trail[i]
			if not n is int or seen.has(n) or not s.land.has(n) or s.sites.has(n):return false
			if n-job.trail[i-1] not in G.STEPS:return false
			seen[n]=true
		if job.trail[1]!=cell+b.facing or not Waytimes.valid(s,job,job.trail) or b.progress>=times(job).back():return false
		var face:int=job.trail.back()
		# Two older workers can be at the same face when an island
		# first migrates. Never permit more claims than actual blocks.
		if claims.has(face) and (claims[face].new_shift or job.has("grades")):return false
		if not claims.has(face):claims[face]={"new_shift":job.has("grades"),"count":0}
		claims[face].count+=1
		if claims[face].count>left(s,face):return false
	return true
