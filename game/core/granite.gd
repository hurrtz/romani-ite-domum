extends RefCounted

const G=preload("grid.gd")
const Trails=preload("trails.gd")
const Book=preload("catalog.gd")
const Waytimes=preload("waytimes.gd")
const Way=preload("approach.gd")

# Fractions of one shift that the view and sounds use for the hammer,
# sling and crane. The walk out (LEAVE to CUT) and home (HAUL to YARD)
# take as long as the trail; the work at the rock is 129 GF
# (gameData/JobConsts.cpp:24); the yard keeps its former duration.
const LEAVE:=.018
const CUT:=.28
const STRIKE:=.064
const HAUL:=CUT+4*STRIKE
const YARD:=.806
const FASTEN:=.842
const RETURN:=.868
const LOWER:=.966
const ENTER:=.983
const BASE:=13.
const WORK:=129/60.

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
		s.land[face]=""
		town.refresh_land()
		town.notice("Land",face,"Granite worked out  ·  The plot is clear")

# Durations of the five parts of a shift: leaving, the walk out, the
# work, the walk home and the yard.
static func parts(job:Dictionary) -> Array:
	# An idle quarry (no job) shows the crane at rest.
	var out:=Waytimes.seconds(job,job.trail) if job.has("trail") else 0.
	var back:=Waytimes.seconds(job,job.trail,true) if job.has("trail") else 0.
	return [LEAVE*BASE,out,WORK,back,(1.-YARD)*BASE]

const MARKS:=[0.,LEAVE,CUT,HAUL,YARD,1.]

static func seconds(job:Dictionary) -> float:
	var total:=0.
	for d in parts(job):total+=d
	return total

# Convert both ways so effects, animation, recalls and production agree.
static func moment(job:Dictionary,part:float) -> float:
	var spans:=parts(job)
	var time:=0.
	for i in spans.size():
		if part<=MARKS[i+1]:
			return time+spans[i]*inverse_lerp(MARKS[i],MARKS[i+1],part)
		time+=spans[i]
	return time

static func phase(job:Dictionary,time:float) -> float:
	var spans:=parts(job)
	for i in spans.size():
		if time<spans[i]:
			return lerpf(MARKS[i],MARKS[i+1],time/spans[i]) if spans[i]>0. else MARKS[i+1]
		time-=spans[i]
	return 1.

static func head(s:Dictionary,cell:int,turn:=0) -> Vector2:
	return Way.Measurements.PULLEYS[s.culture]*Way.direction(s.culture,"quarry",G.side(s.sites[cell].facing,turn))

static func ground(tip:Vector2) -> Vector2:
	return Vector2(tip.x*.79,25.-absf(tip.x)*.17)

static func route(s:Dictionary,trail:Array,turn:=0) -> PackedVector2Array:
	var ridge:=G.pos(trail[-1],turn)
	var toward:=(G.pos(trail[-2],turn)-ridge).normalized()
	# The pick strikes 17 pixels to one side. Step to the left of the
	# seam on a head-on approach so the pick can swing horizontally.
	var stance:=Vector2(17 if toward.x>0 else -17,12)
	return Way.trail(s,trail,Way.entry(s,trail[0],turn),ridge+stance,turn)

static func motion(s:Dictionary,cell:int,job:Dictionary,part:float,way:PackedVector2Array,turn:=0) -> Dictionary:
	var tip:=head(s,cell,turn)
	var foot:=ground(tip)+Vector2(-signf(tip.x)*14,8)
	var home:=G.pos(cell,turn)
	var face:int=G.side(s.sites[cell].facing,turn)
	var travel:=way
	var walk:=1.
	if part<CUT:
		walk=Waytimes.fraction(job,clampf((part-LEAVE)/(CUT-LEAVE),0.,1.))
	elif part>=HAUL and part<YARD:
		travel=PackedVector2Array([home+foot])
		Way.around(travel,home,Way.side_of(foot),G.AXES.find(face))
		travel.append_array(way.slice(1))
		walk=1.-Waytimes.fraction(job,(part-HAUL)/(YARD-HAUL),true)
	elif part>=YARD:
		travel=Way.through(home,face,Way.entry(s,cell,turn),foot)
		walk=clampf((ENTER-part)/(ENTER-RETURN),0.,1.)
	return {"pos":Way.along(travel,walk),"route":travel,"walk":walk}

static func outing(s:Dictionary,p:Dictionary,turn:=0) -> PackedVector2Array:
	var job:Dictionary=p.outing
	var part:=phase(job,p.work_at*seconds(job))
	var here:=motion(s,p.site,job,part,route(s,job.trail,turn),turn)
	var walked:=Way.first(here.route,here.walk)
	if part>=HAUL and part<YARD:
		var yard:=Way.through(G.pos(p.site,turn),G.side(s.sites[p.site].facing,turn),Way.entry(s,p.site,turn),walked[0]-G.pos(p.site,turn))
		yard.append_array(walked.slice(1))
		return yard
	return walked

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
		if not job.get("trail") is Array or job.trail.size()<2 or job.trail.front()!=cell:return false
		if job.trail.size()-1>Trails.OUT or G.hops(cell,job.trail.back())>Trails.REACH.quarry:return false
		var seen:={cell:true}
		for i in range(1,job.trail.size()):
			var n=job.trail[i]
			if not n is int or seen.has(n) or not s.land.has(n) or s.sites.has(n):return false
			if n-job.trail[i-1] not in G.STEPS:return false
			seen[n]=true
		if not Waytimes.valid(s,job,job.trail) or b.progress>=seconds(job):return false
		var face:int=job.trail.back()
		# Two older workers can be at the same face when an island
		# first migrates. Never permit more claims than actual blocks.
		if claims.has(face) and (claims[face].new_shift or job.has("grades")):return false
		if not claims.has(face):claims[face]={"new_shift":job.has("grades"),"count":0}
		claims[face].count+=1
		if claims[face].count>left(s,face):return false
	return true
