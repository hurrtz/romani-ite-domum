extends RefCounted

const G = preload("grid.gd")
const DEER := 0
const HIND := 1
const HARE := 2
const NAMES := ["Stag","Hind","Hare"]
const RAMBLE := 3.3

# All species stand a little in front of a tree root. Follow this
# individual spot when the hunter reads the tracks, even on a reload.
static func ground(a:Dictionary,plot:int,turn:=0) -> Vector2:
	return G.pos(plot,turn)+Vector2(posmod(G.seed_key(a.home)*7,21)-10,10+posmod(G.seed_key(a.home),5))

static func clear(s: Dictionary, cell: int) -> bool:
	return s.land.get(cell) in ["","tree"] and not G.occupied(s,cell) and not s.roads.has(cell) and not s.landmarks.has(cell)

static func start(s: Dictionary) -> void:
	s.wildlife = []
	var homes := {}
	var places := [G.at(-2,3),G.at(-2,-2),G.at(3,-2),G.at(0,4)]
	var density: float = G.Options.GAME_DENSITY[s.get("options",G.Options.STANDARD).resources]
	var wide:bool=s.land.size()>1000
	var count := clampi(roundi(s.land.size()/(32. if wide else 24.)*density),8,320 if wide else 52)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(s.seed,1743))
	var choices: Array = s.land.keys()
	# Seed a few familiar clearings and then spread out across the island.
	# Avoid global RNG and iteration over all pairs of land plots.
	for turn in maxi(420,count*7):
		var cell: int = places[turn] if turn<places.size() else choices[rng.randi_range(0,choices.size()-1)]
		if homes.has(cell) or not clear(s,cell):
			continue
		if turn>=places.size():
			if s.land[cell]!="" or G.offset(cell).length()<4.2:
				continue
			var crowded := false
			for den in homes:
				if G.offset(cell).distance_squared_to(G.offset(den))<5:
					crowded = true
					break
			if crowded:
				continue
		homes[cell] = true
		var kind: int = [DEER,HARE,HIND,HARE][s.wildlife.size()%4]
		s.wildlife.append({
			"kind":kind, "home":cell, "from":cell, "cell":cell, "left":s.tick,
			"arrived":s.tick, "next":s.tick+rng.randi_range(12,48), "cycle":0
		})
		if s.wildlife.size()>=count:
			break

static func target(s: Dictionary, a: Dictionary, taken: Dictionary, key: int) -> int:
	var origin := G.offset(a.home)
	var best: int = a.cell
	var score := -100
	for i in G.STEPS.size():
		var neighbour: int = a.cell+G.STEPS[i]
		if not clear(s,neighbour) or taken.has(neighbour):
			continue
		var distance := origin.distance_squared_to(G.offset(neighbour))
		if distance>RAMBLE*RAMBLE:
			continue
		var value := (key>>(5*i))&31
		if s.land[neighbour]=="tree" and not s.stumps.has(neighbour):
			value -= 12
		if neighbour==a.from:
			value -= 16
		if value>score:
			score = value
			best = neighbour
	return best

static func advance(s: Dictionary) -> void:
	var taken := {}
	for a in s.wildlife:
		if a.next>s.tick or a.has("hunter"):
			continue
		a.erase("return_at")
		if taken.is_empty():
			for other in s.wildlife:
				taken[other.cell] = true
				if other.arrived>s.tick:
					taken[other.from] = true
		a.cycle += 1
		var key := hash(Vector3i(s.seed,G.seed_key(a.home),a.cycle))
		var goal := target(s,a,taken,key)
		a.from = a.cell
		a.cell = goal
		taken[goal] = true
		a.left = s.tick
		var gait := 12 if a.kind==HARE else 18
		a.arrived = s.tick+(0 if goal==a.from else gait)
		a.next = a.arrived+23+key%42

static func valid(s: Dictionary) -> bool:
	if not s.get("wildlife") is Array or s.wildlife.size()>(320 if s.land.size()>1000 else 64):
		return false
	var occupied := {}
	var homes := {}
	for a in s.wildlife:
		if not a is Dictionary:
			return false
		for field in ["kind","home","from","cell","left","arrived","next","cycle"]:
			if not a.get(field) is int or a[field]<0:
				return false
		if a.kind>=NAMES.size() or homes.has(a.home) or occupied.has(a.cell):
			return false
		if not s.land.has(a.home) or not s.land.has(a.cell) or not s.land.has(a.from):
			return false
		if G.offset(a.from).distance_squared_to(G.offset(a.cell))>1:
			return false
		if G.offset(a.home).distance_squared_to(G.offset(a.cell))>RAMBLE*RAMBLE:
			return false
		if a.has("hunter") and not a.hunter is int:
			return false
		if a.has("return_at"):
			if not a.return_at is int or a.next!=a.return_at or a.next<=s.tick or a.next>s.tick+620:
				return false
		if a.left>s.tick or a.arrived<a.left or a.next<a.arrived:
			return false
		homes[a.home] = true
		occupied[a.cell] = true
	return true
