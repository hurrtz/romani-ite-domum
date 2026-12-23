extends SceneTree

const G = preload("grid.gd")
const Sim = preload("voyage.gd")
const Life = preload("wildlife.gd")
const Saves = preload("../storage/saves.gd")

func _init() -> void:
	var sim := Sim.new()
	for world_seed in range(32):
		sim.begin(world_seed,"village",world_seed%4)
		var s: Dictionary = sim.s
		assert(s.wildlife.size()>=16 and Life.valid(s))
		var seen := {}
		for a in s.wildlife:
			assert(Life.clear(s,a.home) and Life.Terrain.meadow(s,a.home))
			# They keep away from the Hall, but not out of sight.
			assert(G.hops(a.home,G.HOME)>Life.SHY)
			if G.offset(a.home).length()<=13:
				seen[a.kind] = true
		assert(seen.size()==3,str([world_seed,seen]))
		var moving := {}
		for tick in 480:
			s.tick += 1
			Life.advance(s)
			if tick%24==0:
				assert(Life.valid(s))
				for a in s.wildlife:
					assert(Life.clear(s,a.cell))
					if a.arrived>s.tick:
						moving[a.kind] = true
		assert(moving.size()==3)
	sim.begin(144,"race")
	for i in 121:
		sim.advance()
	assert(sim.s.wildlife.any(func(a):return a.arrived>sim.s.tick))
	var copy := Sim.new()
	copy.restore(bytes_to_var(var_to_bytes(sim.s)))
	for i in 680:
		sim.advance()
		copy.advance()
	assert(sim.s==copy.s)
	var old := {"version":Saves.VERSION,"state":copy.s,"center":Vector2.ZERO,"zoom":1.0}
	var disk := Saves.new()
	assert(disk.valid(old))
	assert(Life.valid(copy.s) and Life.valid(copy.s.opponent))
	var animals: Array = copy.s.wildlife
	animals[0].cell=animals[1].cell
	assert(not disk.valid(old))
	check_roaming()
	check_shyness()
	print("PASS roaming stags, hinds and hares across 32 seeds, saved gait, distinct destinations, roads, carcasses and dens")
	quit()

func check_roaming() -> void:
	var sim := Sim.new()
	sim.begin(7,"village")
	var s: Dictionary = sim.s
	# Animals are not bound to a home: some wander well away from it.
	var far := false
	var pauses := {}
	for tick in 1500:
		s.tick += 1
		Life.advance(s)
		for a in s.wildlife:
			if not a.has("dead") and G.hops(a.home,a.cell)>4:far=true
			if a.next-s.tick>=Life.ticks(50) and a.arrived<=s.tick:pauses[a.next-s.tick]=true
	assert(far)
	# A pause after a walk lasts 50-99 GF.
	for p in pauses:assert(p<=Life.ticks(99))
	# One in twenty trees shelters a den, which sends out an animal
	# every 6,000-8,000 GF (noTree.cpp:36-43).
	var trees := 0
	for cell in s.land:
		if s.land[cell]=="tree":trees+=1
	assert(s.dens.size()>0 and s.dens.size()*8<trees)
	for den in s.dens:
		assert(s.dens[den]-s.tick<=Life.ticks(8000))
	s.wildlife.clear()
	var den:int=s.dens.keys()[0]
	s.dens[den]=s.tick
	s.tick+=1
	Life.advance(s)
	assert(s.wildlife.size()==1 and s.wildlife[0].home==den)
	assert(s.dens[den]-s.tick>=Life.ticks(6000)-1)
	# While an animal stands under the tree, the next one waits: two
	# animals on one point would make the save unreadable.
	var guest:Dictionary=s.wildlife[0]
	guest.merge({"cell":den,"from":den,"next":s.tick+100},true)
	s.dens[den]=s.tick
	var herd:int=s.wildlife.size()
	for i in 3:
		s.tick+=1
		Life.advance(s)
		assert(s.wildlife.size()==herd and Life.valid(s))
	guest.merge({"cell":G.HOME,"from":G.HOME,"next":s.tick+100},true)
	s.tick+=1
	Life.advance(s)
	assert(s.wildlife.size()==herd+1 and s.wildlife.back().home==den and Life.valid(s))
	s.wildlife.pop_back()
	# An animal that finds no way on dies there; the carcass lies for
	# 300 GF (noAnimal.cpp:268-320).
	var a:Dictionary=s.wildlife[0]
	var spot:=-1
	for cell in s.land:
		if Life.clear(s,cell) and G.hops(cell,G.HOME)>6 and G.FAN.all(func(d):return s.land.has(cell+d)):
			spot=cell
			break
	assert(spot>=0)
	a.cell=spot
	a.from=spot
	a.steps=5
	a.next=s.tick
	for d in G.FAN:s.land[spot+d]="rock"
	var lane:int=spot+G.FAN[0]
	s.land[lane]=""
	s.roads[lane]=true
	s.tick+=1
	Life.advance(s)
	# With people that near it is frightened and runs across, though.
	assert(not a.has("dead") and a.cell==lane)
	a.merge({"cell":spot,"from":spot,"steps":5,"next":s.tick},true)
	s.land[lane]="rock"
	s.roads.erase(lane)
	s.tick+=1
	Life.advance(s)
	assert(a.has("dead") and a.cell==spot)
	assert(Life.valid(s))
	for i in Life.CARCASS-1:
		s.tick+=1
		Life.advance(s)
	assert(s.wildlife.size()==1)
	s.tick+=1
	Life.advance(s)
	assert(s.wildlife.is_empty())
	s.roads.erase(lane)

# Game keeps out of the town: what stands between the houses when they are
# built walks away, nothing new comes in, and the woodcutter's hut out in
# the forest does not count as a town.
func check_shyness() -> void:
	var sim := Sim.new()
	for world_seed in [7,144,3]:
		sim.begin(world_seed,"village")
		var s: Dictionary = sim.s
		var houses:=[]
		for cell in s.land.keys():
			if houses.size()>=14:break
			if G.hops(cell,G.HOME) in range(3,9) and Life.clear(s,cell) and houses.all(func(b):return G.hops(b,cell)>=3):houses.append(cell)
		assert(houses.size()>=10)
		for cell in houses:s.sites[cell]={"kind":"mill"}
		var town:Dictionary=Life.ways(s)
		assert(houses.all(func(cell):return town.has(cell)) and town.has(G.HOME))
		var inside:int=s.wildlife.filter(func(a):return town.has(a.cell)).size()
		assert(inside>0)
		var trapped:=0
		for tick in 1800:
			s.tick+=1
			var before:={}
			for a in s.wildlife:before[a.home]=town.has(a.cell)
			Life.advance(s)
			for a in s.wildlife:
				if before.has(a.home) and not before[a.home]:assert(not town.has(a.cell),"An animal walked into the town")
		for a in s.wildlife:
			if not town.has(a.cell):continue
			# Only without a way out does one stay, and it keeps still.
			assert(Life.direction(s,a,{},0,town)==a.cell,str([world_seed,a,town[a.cell]]))
			trapped+=1
		assert(trapped*3<=inside,str([world_seed,inside,trapped]))
		for cell in houses:s.sites.erase(cell)
	# The same houses give the same ways, others do not.
	var s:Dictionary=sim.s
	var one:Dictionary=Life.ways(s)
	assert(Life.ways(s.duplicate(true))==one)
	var far:int=-1
	for cell in s.land:
		if G.hops(cell,G.HOME)>12 and Life.clear(s,cell) and not one.has(cell):far=cell
	assert(far>=0)
	s.sites[far]={"kind":"forester"}
	var hut:int=Life.ways(s).size()-one.size()
	s.sites[far]={"kind":"mill"}
	assert(hut>0 and Life.ways(s).size()-one.size()>hut)
	s.sites.erase(far)
