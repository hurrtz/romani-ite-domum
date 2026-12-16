extends SceneTree

const G = preload("grid.gd")
const Sim = preload("voyage.gd")
const Disk = preload("../storage/saves.gd")

func _init() -> void:
	var sim := Sim.new()
	sim.begin(144,"shore")
	var start := G.at(-3,0)
	var middle := G.at(-2,1)
	assert(sim.pave(G.at(-3,1),G.at(0,1)) == "")
	sim.put(start,"lodge",true)
	sim.s.sites[start].paused = true
	sim.s.sites[start].stock = {"log":29}
	sim.reindex()
	var disk := Disk.new()
	assert(sim.s.carriers.size() == 3)
	assert(sim.toggle_flag(G.at(-3,1)) != "")
	var first: int = sim.s.serial
	var stops := {}
	var waiting := false
	var doubled := false
	var edited := 0
	var snapshot := {}
	for tick in 2200:
		sim.advance()
		assert(sim.total_stock().log == 32)
		assert(sim.s.carriers.size() == sim.sections.lines.size())
		for key in sim.s.freight:
			var q: Dictionary = sim.s.freight[key]
			if q.aboard and q.runner == -1:
				waiting = waiting or sim.sections.flags.has(q.path[q.cursor])
			if q.runner >= 0:
				var p: Dictionary = sim.s.carriers[q.runner]
				assert(key in [p.job,p.extra])
				if key == first:
					stops[p.id] = true
				doubled = doubled or (p.mule and p.extra >= 0 and p.loaded)
		if sim.s.deliveries > 0 and edited < 10 and tick % 23 == 0:
			assert(sim.toggle_flag(middle) == "")
			edited += 1
			assert(sim.s.carriers.size() == 3 + edited%2)
		if tick%10 == 0:
			assert(disk.valid({"version":Disk.VERSION,"state":sim.s,"center":Vector2.ZERO,"zoom":1.0}))
		if doubled and snapshot.is_empty():
			snapshot = sim.s.duplicate(true)
	assert(stops.size() == 3 and waiting and doubled and edited == 10)
	assert(sim.s.fortified.size() == 5 and sim.s.paving.size() == 4)
	assert(sim.s.deliveries == 29 and sim.s.handoffs > 50)
	assert(sim.amount(G.HOME,"log") == 32 and sim.s.freight.is_empty())
	var copy := Sim.new()
	copy.restore(snapshot)
	while copy.s.tick < sim.s.tick:
		copy.advance()
	assert(sim.s == copy.s)
	print("PASS staffed relay, real queues, ten edits in flight, stone, mule pairs and exact resumption")
	quit()
