extends RefCounted

const Waytimes=preload("waytimes.gd")
const G = preload("grid.gd")
const Herd = preload("wildlife.gd")
const Trails = preload("trails.gd")
const RADIUS:int = Trails.REACH.hunter
enum Phase { LEAVE, TRACK, PURSUIT, WRAP, HOME }
const LABELS := ["Stalking the game","Taking aim","Walking to the kill","Gutting the catch","Carrying the catch"]

# Seconds from the moment the arrow strikes, at the end of TRACK. The
# hunter draws the bow on arrival, shoots for 16 GF and the animal
# falls (RttR figures/nofHunter.cpp:323-334); then he walks to it.
const AIM:=.88
const SHOOT:=16/60.
const DRAW:=-(AIM+SHOOT)
const RELEASE:=-SHOOT
const CHASE:=0.
const HIDDEN:=0.
const GUT:=80/60.
# The animal stops when the hunter comes within seven edges; he shoots
# from a point four edges away that he reaches in six
# (nofHunter.cpp:236-307).
const NEAR:=7
const RANGE:=4
const STALK:=6

static func direction(job:Dictionary,turn:=0) -> float:
	var path:Array=job.trail
	var from:=G.pos(path[job.get("shot",path.size()-2)],turn)
	var side:=signf(G.pos(path[-1],turn).x-from.x)
	return side if side else 1.

static func stand(s:Dictionary,job:Dictionary,turn:=0) -> Vector2:
	if not job.has("shot"):
		var animal:Dictionary=s.wildlife[job.animal]
		return Herd.ground(animal,job.trail.back(),turn)+Vector2(-39*direction(job,turn),5)
	return G.pos(job.trail[job.shot],turn)+Vector2(0,8)

static func task(job:Dictionary,elapsed:float) -> String:
	var since:float=elapsed-times(job)[Phase.TRACK]
	if since>=DRAW and since<RELEASE:return "Drawing the bow"
	if since>=RELEASE and since<0.:return "Releasing the arrow"
	return LABELS[phase(job,elapsed)]

static func huntable(a:Dictionary) -> bool:
	return not a.has("hunter") and not a.has("dead") and not a.has("gone")

# nofHunter.cpp:236-286: walk towards the animal until it is nearer than
# seven edges, then take the first point four edges from it, in six
# directions from a random one, that is reachable within six edges.
# Then walk to the carcass within six edges.
static func plan(s:Dictionary,hut:int,index:int,approach:Array) -> Dictionary:
	var animal:int=s.wildlife[index].cell
	var near:=approach.size()-1
	for i in approach.size():
		if G.hops(approach[i],animal)<NEAR:
			near=i
			break
	if near<1:near=1
	var from:int=approach[near]
	var first:=Trails.random(s,G.seed_key(hut)+1,6)
	for k in 6:
		var spot:int=animal+G.FAN[(first+k)%6]*RANGE
		if spot<0 or spot>=G.COUNT or G.hops(spot,animal)!=RANGE or spot==hut:continue
		if spot!=from and not Trails.passable(s,spot):continue
		var stalk:=Trails.walk(s,from,spot,STALK)
		if stalk.is_empty():continue
		var kill:=Trails.walk(s,spot,animal,STALK)
		if kill.size()<2:continue
		var trail:Array=approach.slice(0,near+1)+stalk.slice(1)
		var shot:=trail.size()-1
		trail+=kill.slice(1)
		return {"animal":index,"trail":trail,"shot":shot}
	return {}

# A random animal within nineteen edges that the hunter can reach in a
# walk of fifty (nofHunter.cpp:140-205). An animal caught on the plot of a
# building moves on first; nobody hunts it through the house.
static func choose(s: Dictionary, hut:int) -> Dictionary:
	var area:=Trails.reach(s,hut,Trails.HUNT)
	var options:=[]
	for index in s.wildlife.size():
		var a: Dictionary = s.wildlife[index]
		if huntable(a) and G.hops(hut,a.cell)<=RADIUS and area.depth.has(a.cell) and Trails.passable(s,a.cell):options.append(index)
	while options:
		var pick:int=options.pop_at(Trails.random(s,G.seed_key(hut),options.size()))
		var job:=plan(s,hut,pick,Trails.route(area,s.wildlife[pick].cell))
		if job:return job
	return {}

static func times(job: Dictionary) -> Array:
	var shot:int=job.get("shot",job.trail.size()-1)
	var stalk:=Waytimes.until(job,job.trail,shot)
	var kill:=Waytimes.seconds(job,job.trail)-stalk
	var home:=Waytimes.homeward(job,job.trail)
	var aimed:=stalk+AIM+SHOOT
	return [stalk,aimed,aimed+kill,aimed+kill+GUT,aimed+kill+GUT+home]

static func phase(job: Dictionary, elapsed: float) -> int:
	var ends := times(job)
	for i in ends.size():
		if elapsed+.0001<ends[i]:
			return i
	return Phase.HOME

static func deliver(town, b: Dictionary) -> void:
	var s:Dictionary=town.s
	var index:int=b.hunt.animal
	var a: Dictionary = s.wildlife[index]
	a.erase("hunter")
	if phase(b.hunt,b.progress)>=Phase.HOME:
		# Any animal is one cut of meat (nofHunter.cpp:412). The hide is ours.
		town.deposit(b,{"meat":1,"hide":1})
		# Gutting removes the carcass (nofHunter.cpp:388-400).
		b.erase("hunt")
		Herd.remove(s,index)
	else:
		# A called-off hunt leaves a shot animal lying as a carcass and
		# lets a living one walk on.
		b.erase("hunt")
		if not a.has("dead"):a.next = s.tick+1
	b.progress = 0.0
	Trails.rest(s,b)

static func work(town, cell: int, b: Dictionary) -> void:
	var s: Dictionary = town.s
	if not b.has("hunt"):
		if not town.producing(cell) or not Trails.rested(s,b):
			return
		var job := choose(s,cell)
		if job.is_empty():
			Trails.rest(s,b)
			return
		s.wildlife[job.animal].hunter = cell
		job.grades=Waytimes.profile(s,job.trail)
		b.hunt = job
	b.progress += town.STEP*town.rate(b.kind)
	var a:Dictionary=s.wildlife[b.hunt.animal]
	if not a.has("dead") and phase(b.hunt,b.progress)>=Phase.PURSUIT:
		a.dead=s.tick
	if b.progress+.0001>=times(b.hunt).back():
		deliver(town,b)
		town.Doorstep.arrive(town,cell)

static func valid(s: Dictionary) -> bool:
	var claimed := {}
	for cell in s.sites:
		var b: Dictionary = s.sites[cell]
		if not b.has("hunt"):
			continue
		if b.kind!="hunter" or not b.ready or b.closing or not b.hunt is Dictionary:
			return false
		var job: Dictionary = b.hunt
		if not job.get("animal") is int or job.animal<0 or job.animal>=s.wildlife.size() or claimed.has(job.animal):
			return false
		var a: Dictionary = s.wildlife[job.animal]
		if a.get("hunter")!=cell or a.arrived>s.tick and not job.has("shot"):
			return false
		if not job.get("trail") is Array or job.trail.size()<3 or job.trail.front()!=cell or job.trail[1]!=cell+b.facing or job.trail.back()!=a.cell:
			return false
		if job.trail.size()-1>Trails.HUNT+2*STALK:return false
		if job.has("shot") and (not job.shot is int or job.shot<1 or job.shot>=job.trail.size()-1):return false
		for i in range(1,job.trail.size()):
			var n = job.trail[i]
			if not n is int or not s.land.has(n) or n-job.trail[i-1] not in G.STEPS:
				return false
		if not Waytimes.valid(s,job,job.trail):return false
		if b.progress>=times(job).back():
			return false
		if a.has("dead")!=(phase(job,b.progress)>=Phase.PURSUIT):return false
		claimed[job.animal] = true
	# On a shared island the huts of the others have their game as well.
	for i in s.wildlife.size():
		var a:Dictionary=s.wildlife[i]
		if a.has("hunter")!=claimed.has(i) and not (s.has("camps") and a.has("hunter") and not s.sites.has(a.hunter)):
			return false
	return true
