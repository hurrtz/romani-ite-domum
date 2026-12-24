extends RefCounted

# The fisher as in Settlers II (RttR figures/nofFisher.cpp:95-137): he
# walks to a point within seven edges that people can stand on and that
# has water with fish beside it, fishes for 129 GF and catches with a
# chance of (40 + 10 x fish there)%. Every catch takes one fish from that
# water point; the inexhaustible-fish addon is off by default.
const G=preload("grid.gd")
const Trails=preload("trails.gd")
const Waytimes=preload("waytimes.gd")
const Lots=preload("building_sites.gd")

# Settlers II maps put fish amount 7 on every water point.
const SHOAL:=7
enum Phase { LEAVE, WORK, HOME }
const LABELS:=["Walking to the shore","Fishing","Returning to the hut"]
const WORK:=129/60.

static func water(s:Dictionary,n:int) -> bool:
	return n>=0 and n<G.COUNT and not s.land.has(n)

static func fish(s:Dictionary,n:int) -> int:
	if not water(s,n):return 0
	return s.get("fish",{}).get(n,SHOAL)

static func quality(s:Dictionary,taken:Dictionary) -> Callable:
	return func(n:int) -> int:
		if taken.has(n) or not Trails.passable(s,n):return -1
		for d in G.FAN:
			if fish(s,n+d)>0:return 0
		return -1

static func taken(s:Dictionary) -> Dictionary:
	var used:={}
	for b in s.sites.values():
		if b.has("fishing"):used[b.fishing.trail.back()]=true
	return used

static func choose(s:Dictionary,cell:int) -> Array:
	return Trails.choose(s,cell,"pier",quality(s,taken(s)))

# Anything to fish within reach of this hut.
static func any(s:Dictionary,cell:int) -> bool:
	if not shore(s,cell,Trails.REACH.pier):return false
	return not Trails.targets(s,cell,"pier",quality(s,{})).is_empty()

# The same for the many questions of the interface. The answer changes with
# the land or when a shoal is fished out.
static func reachable(town,cell:int) -> bool:
	var key:=[cell,"pier"]
	if not town.footpaths.has(key):town.footpaths[key]=any(town.s,cell)
	return town.footpaths[key]

# Settlers II tells the player once that a hut has no more fish in range
# (nobUsual::onOutOfResources). Several huts can share the last shoal.
static func emptied(town,n:int) -> void:
	for cell in town.s.sites:
		var b:Dictionary=town.s.sites[cell]
		if b.kind!="pier":continue
		var before:bool=town.footpaths.get([cell,"pier"],true)
		town.footpaths.erase([cell,"pier"])
		if b.ready and before and G.hops(cell,n)<=Trails.REACH.pier+1 and not reachable(town,cell):
			town.notice("Land",cell,"No more fish in range of this hut.")

# With a closed season one fish comes back every half hour to each point
# near a fishery that has been fished.
const REFILL:=6000
static func refill(town) -> void:
	var s:Dictionary=town.s
	if s.tick%REFILL:return
	var huts:Array=s.sites.keys().filter(func(cell):return s.sites[cell].kind=="pier" and s.sites[cell].ready)
	for n in s.get("fish",{}).keys():
		if not huts.any(func(cell):return G.hops(cell,n)<=Trails.REACH.pier+1):continue
		s.fish[n]+=1
		if s.fish[n]>=SHOAL:s.fish.erase(n)
	for cell in huts:town.footpaths.erase([cell,"pier"])

# A coast point within reach, for the shipyard (nofShipWright.cpp:27,57)
# and for workshops that use the shore.
static var _shores:={}
static func shore(s:Dictionary,cell:int,reach:int) -> bool:
	var key:=Vector4i(s.seed,G.Options.chart(s),cell,reach)
	if _shores.has(key):return _shores[key]
	var found:=false
	for ring in Trails.rings(cell,reach):
		for n in ring:
			if s.land.has(n) and Lots.wet_faces(s,n)>0:
				found=true
				break
		if found:break
	if _shores.size()>256:_shores.clear()
	_shores[key]=found
	return found

static func times(job:Dictionary) -> Array:
	var out:=Waytimes.seconds(job,job.trail)
	return [out,out+WORK,out+WORK+Waytimes.homeward(job,job.trail)]

static func phase(job:Dictionary,elapsed:float) -> int:
	var ends:=times(job)
	for i in ends.size():
		if elapsed+.0001<ends[i]:return i
	return Phase.HOME

# On arrival he picks a neighbour with fish from a random direction and
# the catch is decided at once (nofFisher.cpp:95-112).
static func cast(s:Dictionary,cell:int,job:Dictionary) -> void:
	var spot:int=job.trail.back()
	var first:=Trails.random(s,G.seed_key(cell)+2,6)
	for k in 6:
		var n:int=spot+G.FAN[(first+k)%6]
		var amount:=fish(s,n)
		if amount<=0:continue
		job.water=n
		if Trails.random(s,G.seed_key(cell)+3,100)<40+10*amount:
			job.caught=true
			if not s.has("fish"):s.fish={}
			s.fish[n]=amount-1
		return

static func work(town,cell:int,b:Dictionary) -> void:
	var s:Dictionary=town.s
	if not b.has("fishing"):
		if not town.producing(cell) or not Trails.rested(s,b):return
		var path:=choose(s,cell)
		if path.is_empty():
			Trails.rest(s,b)
			return
		b.fishing={"trail":path,"grades":Waytimes.profile(s,path),"cast":false,"caught":false}
	var job:Dictionary=b.fishing
	b.progress+=town.STEP*town.pace(cell)
	if not job.cast and b.progress+.0001>=times(job)[Phase.LEAVE]:
		job.cast=true
		cast(s,cell,job)
		if job.caught and not fish(s,job.water):emptied(town,job.water)
	if b.progress+.0001>=times(job).back():
		if job.caught:town.deposit(b,{"fish":1})
		# A rowing boat delivered meanwhile is in use from the next trip;
		# it no longer changes the walk to the shore.
		if b.has("light_hull"):b.light_hull=true
		b.erase("fishing")
		b.progress=0.
		Trails.rest(s,b)
		town.Doorstep.arrive(town,cell)

static func valid(s:Dictionary) -> bool:
	if not s.get("fish",{}) is Dictionary:return false
	for n in s.get("fish",{}):
		if not n is int or not water(s,n) or not s.fish[n] is int or s.fish[n]<0 or s.fish[n]>=SHOAL:return false
	for cell in s.sites:
		var b:Dictionary=s.sites[cell]
		if not b.has("fishing"):continue
		if b.kind!="pier" or not b.ready or b.closing or not b.fishing is Dictionary:return false
		var job:Dictionary=b.fishing
		if not job.get("trail") is Array or job.trail.size()<2 or job.trail.front()!=cell or job.trail[1]!=cell+b.facing:return false
		if not job.get("cast") is bool or not job.get("caught") is bool or job.caught and not job.cast:return false
		if job.trail.size()-1>Trails.OUT or G.hops(cell,job.trail.back())>Trails.REACH.pier:return false
		for i in range(1,job.trail.size()):
			if not s.land.has(job.trail[i]) or job.trail[i]-job.trail[i-1] not in G.STEPS:return false
		if not Waytimes.valid(s,job,job.trail):return false
		if job.cast!=(phase(job,b.progress)>=Phase.WORK) or b.progress>=times(job).back():return false
	return true
