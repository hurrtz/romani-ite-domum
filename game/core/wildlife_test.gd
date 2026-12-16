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
			assert(Life.clear(s,a.home))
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
	var old := {"version":3,"state":copy.s,"center":Vector2.ZERO,"zoom":1.0}
	for s in [copy.s,copy.s.opponent]:
		s.erase("wildlife")
	var disk := Saves.new()
	assert(disk.migrate(old))
	assert(Life.valid(copy.s) and Life.valid(copy.s.opponent))
	var animals: Array = copy.s.wildlife
	animals[0].cell=animals[1].cell
	assert(not disk.valid(old))
	print("PASS roaming stags, hinds and hares across 32 seeds, saved gait, migration and distinct destinations")
	quit()
