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
			if G.offset(a.home).length()<=5:
				seen[a.kind] = true
		assert(seen.size()==3)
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
	# An animal whose only way on crosses a road dies there; the carcass
	# lies for 300 GF (noAnimal.cpp:268-320).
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
