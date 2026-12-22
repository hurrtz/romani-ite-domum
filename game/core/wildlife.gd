extends RefCounted

const G = preload("grid.gd")
const Atlas = preload("landmarks.gd")
const Terrain = preload("terrain.gd")
const DEER := 0
const HIND := 1
const HARE := 2
const NAMES := ["Stag","Hind","Hare"]
# Settlers II wildlife (RttR gameData/AnimalConsts.h:30-37,
# nodeObjs/noAnimal.cpp, nodeObjs/noTree.cpp:36-43). Deer and hares walk
# an edge in 20 game frames, pause 50-99 GF after every 5-19 edges, and a
# dead animal lies for 300 GF. One tree in twenty brings out an animal
# every 6,000-8,000 GF. Ticks are 6 GF.
const STRIDE := 3
const CARCASS := 50
const SPAWNING := 20

static func ticks(gf:int) -> int:
	return roundi(gf/6.)

# All species stand a little in front of a tree root. Follow this
# individual spot when the hunter reads the tracks, even on a reload.
static func ground(a:Dictionary,plot:int,turn:=0) -> Vector2:
	return G.pos(plot,turn)+Vector2(posmod(G.seed_key(a.home)*7,21)-10,10+posmod(G.seed_key(a.home),5))

# Meadow or woodland free of objects, buildings and people's roads.
static func clear(s: Dictionary, cell: int) -> bool:
	return s.land.get(cell) in ["","tree"] and Terrain.meadow(s,cell) and not G.occupied(s,cell) and not s.roads.has(cell) and not s.landmarks.has(cell)

# Too many animals cost time on every tick; the island's natural herd
# size limits how many trees can bring out at once.
static func limit(s:Dictionary) -> int:
	return 320 if s.land.size()>1000 else 64

static func born(s:Dictionary,cell:int,kind:int,key:int) -> Dictionary:
	return {"kind":kind, "home":cell, "from":cell, "cell":cell, "left":s.tick,
		"arrived":s.tick, "next":s.tick+1+key%12, "cycle":0, "steps":5+posmod(key>>4,15)}

static func start(s: Dictionary) -> void:
	s.wildlife = []
	s.dens = {}
	var homes := {}
	# (4,-1) is always cleared by the island generator and stays free
	# beside the prepared terrace at (3,-2).
	var places := [G.at(-2,3),G.at(-2,-2),G.at(4,-1),G.at(0,4)]
	var density: float = G.Options.GAME_DENSITY[s.get("options",G.Options.STANDARD).resources]
	var wide:bool=s.land.size()>1000
	var count := clampi(roundi(s.land.size()/(32. if wide else 24.)*density),8,320 if wide else 52)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(s.seed,1743))
	var choices: Array = s.land.keys().filter(func(cell):return s.land[cell]=="" and G.distance(cell)>=4.2 and clear(s,cell))
	for i in range(choices.size()-1,0,-1):
		var other := rng.randi_range(0,i)
		var swap: int = choices[i]
		choices[i] = choices[other]
		choices[other] = swap
	# Spread the herd first. A small wooded island then takes the rest of
	# it wherever there is meadow left.
	for spread in [true,false]:
		for cell in places+choices if spread else choices:
			if s.wildlife.size()>=count:break
			if homes.has(cell) or not clear(s,cell):continue
			if spread and cell not in places and homes.keys().any(func(den):return G.distance_squared(cell,den)<5):continue
			homes[cell] = true
			var kind: int = [DEER,HARE,HIND,HARE][s.wildlife.size()%4]
			s.wildlife.append(born(s,cell,kind,rng.randi()))
	for cell in s.land:
		if s.land[cell]=="tree":sprout(s,cell)

# noTree.cpp:36-43: a new tree has a one in twenty chance to bring out
# animals, the first after 6,000-8,000 GF.
static func sprout(s:Dictionary,cell:int) -> void:
	if not s.has("dens"):s.dens={}
	var key:=hash(Vector3i(s.seed,G.seed_key(cell),s.tick))
	if posmod(key,SPAWNING)==0 and Terrain.meadow(s,cell):s.dens[cell]=s.tick+ticks(6000+posmod(key>>8,2000))

static func forget(s:Dictionary,cell:int) -> void:
	if s.has("dens"):s.dens.erase(cell)

# Removing an animal keeps every hunter's reference to the others.
static func remove(s:Dictionary,index:int) -> void:
	s.wildlife.remove_at(index)
	for b in s.sites.values():
		if b.has("hunt") and b.hunt.animal>index:b.hunt.animal-=1
	for p in s.get("people",{}).values():
		if p.get("outing",{}).get("animal",-1)>index:p.outing.animal-=1

static func standing(s:Dictionary,cell:int) -> bool:
	for a in s.wildlife:
		if a.cell==cell or (a.arrived>s.tick and a.from==cell):return true
	return false

# noAnimal::findDir (noAnimal.cpp:270-330): try the six directions from
# a random one. Take the first neighbour on meadow with no object and no
# other animal. If that point lies on a road there is no way on. Swamp,
# desert, mountain and water are no ground for them (TerrainDesc.cpp:125);
# an animal stands a little below its point, so none of the six triangles
# may be of that kind.
static func direction(s:Dictionary,a:Dictionary,taken:Dictionary,key:int) -> int:
	var first:=posmod(key,6)
	for i in 6:
		var n:int=a.cell+G.FAN[(first+i)%6]
		if not s.land.has(n) or not Terrain.meadow(s,n):continue
		if s.land[n] not in ["","tree"] or G.occupied(s,n) or s.markers.has(n) or Atlas.blocks(s,n) or s.landmarks.has(n):continue
		if taken.has(n):continue
		if s.roads.has(n):return -1
		return n
	return -1

static func advance(s: Dictionary) -> void:
	if not s.has("dens"):s.dens={}
	var taken := {}
	for other in s.wildlife:
		taken[other.cell] = true
		if other.arrived>s.tick:
			taken[other.from] = true
	for i in range(s.wildlife.size()-1,-1,-1):
		var a:Dictionary=s.wildlife[i]
		if a.has("dead"):
			if not a.has("hunter") and s.tick>=a.dead+CARCASS:remove(s,i)
			continue
		if a.next>s.tick or a.has("hunter"):
			continue
		a.cycle += 1
		var key := hash(Vector3i(s.seed,G.seed_key(a.home),a.cycle))
		a.from = a.cell
		a.left = s.tick
		a.arrived = s.tick
		if a.steps<=0:
			a.steps = 5+posmod(key>>4,15)
			a.next = s.tick+ticks(50+posmod(key>>10,50))
			continue
		var goal:=direction(s,a,taken,key)
		if goal<0:
			a.dead=s.tick
			a.next=s.tick
			continue
		a.cell = goal
		taken[goal] = true
		a.arrived = s.tick+STRIDE
		a.next = a.arrived
		a.steps -= 1
	if s.wildlife.size()>=limit(s):return
	for den in s.dens.keys():
		if s.dens[den]>s.tick:continue
		if s.land.get(den)!="tree":
			s.dens.erase(den)
			continue
		# Two animals never share a point: wait until the tree is free.
		if standing(s,den):continue
		var key:=hash(Vector3i(s.seed,G.seed_key(den),s.tick))
		s.dens[den]=s.tick+ticks(6000+posmod(key,2000))
		if s.wildlife.size()<limit(s):
			s.wildlife.append(born(s,den,[DEER,HIND,HARE][posmod(key>>12,3)],key))

static func valid(s: Dictionary) -> bool:
	if not s.get("wildlife") is Array or s.wildlife.size()>limit(s):
		return false
	if not s.get("dens",{}) is Dictionary:return false
	for den in s.get("dens",{}):
		# A den whose tree was felled, burnt or built over is dropped
		# when it is next due.
		if not den is int or not s.dens[den] is int or not s.land.has(den):return false
	var occupied := {}
	for a in s.wildlife:
		if not a is Dictionary:
			return false
		for field in ["kind","home","from","cell","left","arrived","next","cycle","steps"]:
			if not a.get(field) is int or a[field]<0:
				return false
		if a.kind>=NAMES.size():
			return false
		if not s.land.has(a.home) or not s.land.has(a.cell) or not s.land.has(a.from):
			return false
		if G.hops(a.from,a.cell)>1:
			return false
		if a.has("hunter") and not a.hunter is int:
			return false
		if a.has("dead") and (not a.dead is int or a.dead>s.tick):
			return false
		if a.left>s.tick or a.arrived<a.left or a.next<a.arrived and not a.has("dead"):
			return false
		if not a.has("dead"):
			if occupied.has(a.cell):return false
			occupied[a.cell] = true
	return true
