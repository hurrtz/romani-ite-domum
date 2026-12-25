extends RefCounted

# Grain fields and the farmer as in Settlers II (RttR
# figures/nofFarmer.cpp:60-157, nodeObjs/noGrainfield.cpp). A field is a
# point object like granite: nothing may be built on it, its neighbours
# take only a flag, roads and walkers go round it.
const G=preload("grid.gd")
const Trails=preload("trails.gd")
const Waytimes=preload("waytimes.gd")
const Research=preload("research.gd")

# Three times 1,100 GF of waiting and 16 GF of growing, then ripe for
# 3,000-3,999 GF, then withering for 20 GF (noGrainfield.cpp:17-19,86-120).
const GROW:=3*(1100+16)
const RIPE:=3000
const WITHER:=20
enum Phase { LEAVE, WORK, HOME }
const LABELS:=["Walking to the field","Working the field","Returning to the farm"]
# The farmer works 117 GF at the field (gameData/JobConsts.cpp:26).
const WORK:=117/60.

static func age(s:Dictionary,cell:int) -> int:
	return s.tick-s.fields[cell]

static func ripens(s:Dictionary) -> int:
	return Trails.ticks(GROW)

static func ripe_for(s:Dictionary,cell:int) -> int:
	return Trails.ticks(RIPE+posmod(hash(Vector3i(s.seed,G.seed_key(cell),s.fields[cell])),1000))

static func withers(s:Dictionary,cell:int) -> int:
	return ripens(s)+ripe_for(s,cell)

# 0 to 3 as the field's drawn size, ripe at 3.
static func size(s:Dictionary,cell:int) -> int:
	return mini(3,floori(age(s,cell)/(Trails.ticks(GROW)/3.)))

# 0 to 1 while growing, 1 while ripe, past 1 while withering.
static func growth(s:Dictionary,cell:int,alpha:=0.) -> float:
	var t:=age(s,cell)+alpha
	if t<ripens(s):return t/ripens(s)
	if t<withers(s,cell):return 1.
	return 1.+(t-withers(s,cell))/Trails.ticks(WITHER)

static func ripe(s:Dictionary,cell:int) -> bool:
	return s.get("fields",{}).has(cell) and age(s,cell)>=ripens(s) and age(s,cell)<withers(s,cell)

static func count(town,cell:int) -> int:
	var n:=0
	for ring in Trails.rings(cell,Trails.span(town.s,"farm")):
		for p in ring:
			if town.s.land.get(p)=="field":n+=1
	return n

# Points in reach where grain grows or could be sown now.
static func room(town,cell:int) -> int:
	var n:=0
	for ring in Trails.rings(cell,Trails.span(town.s,"farm")):
		for p in ring:
			if town.s.land.get(p)=="field" or sowable(town,p):n+=1
	return n

static func taken(s:Dictionary) -> Dictionary:
	var used:={}
	for b in s.sites.values():
		if b.has("farming"):used[b.farming.trail.back()]=true
	return used

# nofFarmer.cpp:60-82: a new field needs a free meadow point with no road
# and no field, building or building site beside it.
static func sowable(town,n:int) -> bool:
	var s:Dictionary=town.s
	if s.land.get(n)!="" or G.occupied(s,n) or s.roads.has(n) or s.landmarks.has(n) or town.footprints.has(n):return false
	# Not beside another field or a building's own point; the extension
	# points of a large building may border a field (nofFarmer.cpp:78-85).
	for d in G.FAN:
		if s.sites.has(n+d) or s.land.get(n+d)=="field":return false
	return Trails.vital(s,town.veins,n) or Research.has(s,"paddies") and not town.veins.has(n) and Trails.Terrain.wet(s,n)

# Harvesting a ripe field is preferred to sowing (nofFarmer.cpp:144-157).
static func quality(town) -> Callable:
	var s:Dictionary=town.s
	return func(n:int) -> int:
		if s.land.get(n)=="field":return 0 if ripe(s,n) else -1
		return 1 if sowable(town,n) else -1

static func choose(town,cell:int) -> Array:
	return Trails.choose(town.s,cell,"farm",quality(town),taken(town.s))

static func times(job:Dictionary) -> Array:
	var out:=Waytimes.seconds(job,job.trail)
	return [out,out+WORK,out+WORK+Waytimes.homeward(job,job.trail)]

static func phase(job:Dictionary,elapsed:float) -> int:
	var ends:=times(job)
	for i in ends.size():
		if elapsed+.0001<ends[i]:return i
	return Phase.HOME

static func work(town,cell:int,b:Dictionary) -> void:
	var s:Dictionary=town.s
	if not b.has("farming"):
		if not town.producing(cell) or not Trails.rested(s,b):return
		var path:=choose(town,cell)
		if path.is_empty():
			Trails.rest(s,b)
			return
		b.farming={"trail":path,"grades":Waytimes.profile(s,path),"sow":s.land[path.back()]!="field","done":false}
	var job:Dictionary=b.farming
	var plot:int=job.trail.back()
	b.progress+=town.STEP*town.pace(cell)
	if not job.done and b.progress+.0001>=times(job)[Phase.WORK]:
		job.done=true
		if job.sow:
			if sowable(town,plot):
				if not s.has("fields"):s.fields={}
				s.land[plot]="field"
				s.fields[plot]=s.tick
				town.refresh_land()
		elif s.get("fields",{}).has(plot):
			s.fields.erase(plot)
			s.land[plot]=""
			job.grain=true
			town.refresh_land()
	if b.progress+.0001>=times(job).back():
		if job.get("grain",false):town.deposit(b,Research.yields(s,b,{"grain":1}))
		b.erase("farming")
		b.progress=0.
		Trails.rest(s,b)
		town.Doorstep.arrive(town,cell)

static func cancel(b:Dictionary) -> void:
	b.erase("farming")

# Fields wither on their own clock unless a farmer is on the way to
# harvest them.
static func advance(town) -> void:
	var s:Dictionary=town.s
	if not s.get("fields"):return
	var busy:={}
	var changed:=false
	for cell in s.fields.keys():
		if age(s,cell)<withers(s,cell)+Trails.ticks(WITHER):continue
		if busy.is_empty():busy=taken(s)
		if busy.has(cell):continue
		s.fields.erase(cell)
		s.land[cell]=""
		changed=true
	if changed:town.refresh_land()

static func valid(s:Dictionary) -> bool:
	if not s.get("fields",{}) is Dictionary:return false
	for cell in s.get("fields",{}):
		if not cell is int or s.land.get(cell)!="field" or not s.fields[cell] is int or s.fields[cell]>s.tick:return false
	for cell in s.land:
		if s.land[cell]=="field" and not s.get("fields",{}).has(cell):return false
	var claims:={}
	for cell in s.sites:
		var b:Dictionary=s.sites[cell]
		if not b.has("farming"):continue
		if b.kind!="farm" or not b.ready or b.closing or not b.farming is Dictionary:return false
		var job:Dictionary=b.farming
		if not job.get("trail") is Array or job.trail.size()<3 or job.trail.front()!=cell or job.trail[1]!=cell+b.facing:return false
		if not job.get("sow") is bool or not job.get("done") is bool:return false
		if job.trail.size()-1>Trails.OUT or G.hops(cell,job.trail.back())>Trails.span(s,"farm"):return false
		if claims.has(job.trail.back()):return false
		for i in range(1,job.trail.size()):
			if not s.land.has(job.trail[i]) or job.trail[i]-job.trail[i-1] not in G.STEPS:return false
		if not Waytimes.valid(s,job,job.trail):return false
		if job.done!=(phase(job,b.progress)>=Phase.HOME) or b.progress>=times(job).back():return false
		claims[job.trail.back()]=true
	return true
