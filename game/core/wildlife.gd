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

# Game keeps away from people (owner, 2026-12-23; in Settlers II it walks
# through the town). Within so many edges of a house no animal feels safe,
# of a road or flag fewer. The trades of the forest live among the animals.
const SHY:=4
const SHY_ROAD:=2
const RURAL:=["lodge","forester","hunter","lookout","quarry","post","catapult"]

# For every point near people the number of steps to the open country, and
# nothing for the open country itself. Where the town has left no way out
# there is a -1. It depends on the houses, the roads and the shape of the
# island only, so a loaded game finds the same ways.
static var _ways:={}
static func ways(s:Dictionary) -> Dictionary:
	var kinds:=[s.seed,s.get("culture",0),s.land.size()]
	var towns:Array=[s]+s.get("foes",[])
	for town in towns:
		for cell in town.sites:
			kinds.append(cell)
			kinds.append(town.sites[cell].kind)
		kinds.append(town.roads.keys())
	var key:=hash(kinds)
	if _ways.has(key):return _ways[key]
	var fear:={}
	for town in towns:
		for cell in town.sites:startle(s,fear,cell,SHY_ROAD if town.sites[cell].kind in RURAL else SHY)
		for cell in town.roads:startle(s,fear,cell,SHY_ROAD)
	# Where people have settled nearly everything, the quietest corners
	# have to do.
	var calm:=[]
	var bound:=0
	while bound<=SHY:
		calm=s.land.keys().filter(func(cell):return fear.get(cell,0)<=bound and open(s,cell) and not s.roads.has(cell))
		if calm.size()>=24:break
		bound+=1
	var result:={}
	for cell in fear:
		if fear[cell]>bound:result[cell]=-1
	var reached:={}
	for cell in calm:reached[cell]=true
	var steps:=0
	while calm:
		steps+=1
		var next:=[]
		for cell in calm:
			for d in G.FAN:
				var n:int=cell+d
				if reached.has(n) or not result.has(n) or not open(s,n):continue
				reached[n]=true
				result[n]=steps
				next.append(n)
		calm=next
	if _ways.size()>7:_ways.clear()
	_ways[key]=result
	return result

static func startle(s:Dictionary,fear:Dictionary,cell:int,reach:int) -> void:
	for n in G.within(cell,reach+.5):
		var level:int=reach+1-G.hops(cell,n)
		if level>fear.get(n,0) and s.land.has(n):fear[n]=level

# Ground an animal can cross, whatever grows there at the moment.
static func open(s:Dictionary,cell:int) -> bool:
	return s.land.has(cell) and Terrain.meadow(s,cell) and not G.occupied(s,cell) and not s.landmarks.has(cell)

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
	var town:=ways(s)
	var places := [G.at(-2,3),G.at(-2,-2),G.at(4,-1),G.at(0,4)].filter(func(cell):return not town.has(cell))
	var density: float = G.Options.GAME_DENSITY[s.get("options",G.Options.STANDARD).resources]
	var wide:bool=s.land.size()>1000
	var count := clampi(roundi(s.land.size()/(32. if wide else 24.)*density),8,320 if wide else 52)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(s.seed,1743))
	var choices: Array = s.land.keys().filter(func(cell):return s.land[cell]=="" and G.distance(cell)>=4.2 and not town.has(cell) and clear(s,cell))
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

# Where the young are left in peace, time runs twice as fast for them: the
# next animal comes out of every tree inside the border after half as long.
const PEACE:=10
static func tend(town) -> void:
	var s:Dictionary=town.s
	if s.tick%PEACE:return
	for den in s.get("dens",{}):
		if s.dens[den]>s.tick and town.territory.has(den):s.dens[den]-=PEACE

static func forget(s:Dictionary,cell:int) -> void:
	if s.has("dens"):s.dens.erase(cell)

# Removing an animal keeps every hunter's reference to the others. Towns on
# one island hunt the same game, so there it waits for the end of the tick.
static func remove(s:Dictionary,index:int) -> void:
	if s.has("camps"):s.wildlife[index].gone=true
	else:strike(s,[s],index)

static func strike(s:Dictionary,towns:Array,index:int) -> void:
	s.wildlife.remove_at(index)
	for town in towns:
		for b in town.sites.values():
			if b.has("hunt") and b.hunt.animal>index:b.hunt.animal-=1
		for p in town.get("people",{}).values():
			if p.get("outing",{}).get("animal",-1)>index:p.outing.animal-=1

static func sweep(world:Dictionary) -> void:
	for i in range(world.wildlife.size()-1,-1,-1):
		if world.wildlife[i].has("gone"):strike(world,[world]+world.foes,i)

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
# With a town in sight (ways) no animal walks towards it. One that is in
# there takes the shortest way out, over a road if need be, or waits.
static func direction(s:Dictionary,a:Dictionary,taken:Dictionary,key:int,town:={}) -> int:
	var first:=posmod(key,6)
	if town.has(a.cell):
		var best:int=town[a.cell] if town[a.cell]>0 else 1000
		var way:int=a.cell
		for i in 6:
			var n:int=a.cell+G.FAN[(first+i)%6]
			var left:int=town.get(n,0)
			if left<0 or left>=best or taken.has(n) or not open(s,n):continue
			if s.land[n] not in ["","tree"] or s.markers.has(n) or Atlas.blocks(s,n):continue
			best=left
			way=n
		return way
	var shy:=false
	for i in 6:
		var n:int=a.cell+G.FAN[(first+i)%6]
		if not s.land.has(n) or not Terrain.meadow(s,n):continue
		if s.land[n] not in ["","tree"] or G.occupied(s,n) or s.markers.has(n) or Atlas.blocks(s,n) or s.landmarks.has(n):continue
		if taken.has(n):continue
		if town.has(n):
			shy=true
			continue
		if s.roads.has(n):return -1
		return n
	# In a quiet corner between houses it waits.
	return a.cell if shy else -1

static func advance(s: Dictionary) -> void:
	if not s.has("dens"):s.dens={}
	var taken := {}
	for other in s.wildlife:
		taken[other.cell] = true
		if other.arrived>s.tick:
			taken[other.from] = true
	var town:=ways(s)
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
		if a.steps<=0 and not town.has(a.cell):
			a.steps = 5+posmod(key>>4,15)
			a.next = s.tick+ticks(50+posmod(key>>10,50))
			continue
		var goal:=direction(s,a,taken,key,town)
		if goal==a.cell:
			# Shut in between houses and roads: keep still.
			a.next=s.tick+ticks(50+posmod(key>>10,50))
			continue
		if goal<0:
			a.dead=s.tick
			a.next=s.tick
			continue
		a.cell = goal
		taken[goal] = true
		a.arrived = s.tick+STRIDE
		a.next = a.arrived
		a.steps = maxi(0,a.steps-1)
	if s.wildlife.size()>=limit(s):return
	for den in s.dens.keys():
		if s.dens[den]>s.tick:continue
		if s.land.get(den)!="tree":
			s.dens.erase(den)
			continue
		# Two animals never share a point: wait until the tree is free.
		if standing(s,den):continue
		# Nor does one come out in the middle of a town.
		if town.has(den):
			s.dens[den]=s.tick+ticks(1000)
			continue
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
		if a.has("hunter") and not a.hunter is int or a.has("gone") and not s.has("camps"):
			return false
		if a.has("dead") and (not a.dead is int or a.dead>s.tick):
			return false
		if a.left>s.tick or a.arrived<a.left or a.next<a.arrived and not a.has("dead"):
			return false
		if not a.has("dead"):
			if occupied.has(a.cell):return false
			occupied[a.cell] = true
	return true
