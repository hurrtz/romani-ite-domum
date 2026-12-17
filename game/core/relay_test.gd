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
	# One work order remains one item, regardless of the hands on the lift.
	var foreman: Dictionary = sim.s.carriers.front().duplicate()
	foreman.job = 8
	for good in Sim.Relay.HANDS.keys()+["bread"]:
		var shifts := {"freight":{8:{"good":good}}}
		assert(Sim.Relay.hands(shifts,foreman)==(3 if good=="log" else (1 if good=="bread" else 2)))
		foreman.mule = true
		assert(Sim.Relay.hands(shifts,foreman)==1)
		foreman.mule = false
	# Even with the lead already at the door, both helpers get to the
	# pickup before the log disappears from stock.
	var opening := Sim.new()
	opening.restore(sim.s.duplicate(true))
	opening.request(start,G.HOME,"log")
	var loader: Dictionary = opening.s.carriers.filter(func(c):return c.line.back()==start).front()
	loader.position = 1.0
	for tick in Sim.Relay.ASSEMBLE_TICKS:
		opening.advance()
		assert(loader.job>=0 and not loader.loaded and opening.amount(start,"log")==29)
	opening.advance()
	assert(loader.loaded and loader.wait==3 and opening.amount(start,"log")==28)
	var first: int = sim.s.serial
	var stops := {}
	var waiting := false
	var doubled := false
	var edited := 0
	var snapshot := {}
	var three := {}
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
				assert(sim.Relay.hands(sim.s,p)==(1 if p.mule else 3))
				if three.is_empty() and not p.mule and p.loaded and p.wait==3 and p.line.size()>2:
					three = sim.s.duplicate(true)
				if key == first:
					stops[p.id] = true
				doubled = doubled or (p.mule and p.extra >= 0 and p.loaded)
		if sim.s.deliveries > 0 and edited < 10 and tick % 23 == 0:
			assert(sim.toggle_flag(middle) == "")
			edited += 1
			assert(sim.s.carriers.size() == 3 + edited%2)
		if tick%10 == 0:
			assert(disk.valid({"version":Disk.VERSION,"state":sim.s,"center":Vector2.ZERO,"zoom":1.0}))
		if snapshot.is_empty() and sim.s.carriers.any(func(p): return p.loaded and p.extra >= 0 and p.line.size() > 2):
			snapshot = sim.s.duplicate(true)
	assert(stops.size() == 3 and waiting and doubled and edited == 10)
	assert(sim.s.fortified.size() == 5 and sim.s.paving.size() == 4)
	assert(sim.s.deliveries == 29 and sim.s.handoffs > 50)
	assert(sim.amount(G.HOME,"log") == 32 and sim.s.freight.is_empty())
	assert(not three.is_empty())
	var team := Sim.new()
	team.restore(three)
	var lead: Dictionary = team.s.carriers.filter(func(p):return p.loaded and p.wait==3 and p.line.size()>2).front()
	var section: int = lead.line[1]
	var task: int = lead.job
	assert(team.toggle_flag(section)=="")
	lead = team.s.carriers[team.s.freight[task].runner]
	assert(lead.wait==3 and team.Relay.hands(team.s,lead)==3)
	assert(team.toggle_flag(section)=="")
	lead = team.s.carriers[team.s.freight[task].runner]
	assert(lead.wait==3 and team.Relay.hands(team.s,lead)==3)
	assert(team.total_stock().log==32)
	var copy := Sim.new()
	assert(not snapshot.is_empty())
	copy.restore(snapshot.duplicate(true))
	# A flag on a section in use must keep the original team and both loads.
	var pair: Dictionary = snapshot.carriers.filter(func(p): return p.extra >= 0 and p.loaded and p.line.size() > 2)[0]
	var change := Sim.new()
	change.restore(snapshot.duplicate(true))
	var line: Array = pair.line
	assert(change.toggle_flag(line[1]) == "")
	var seated: Dictionary = change.s.carriers[change.s.freight[pair.job].runner]
	assert(seated.badge == pair.badge and seated.runs == pair.runs)
	assert(seated.mule and seated.extra == pair.extra and seated.loaded)
	assert(change.s.freight[pair.extra].runner == seated.id)
	assert(change.toggle_flag(line[1]) == "")
	assert(change.s.carriers[pair.id].badge == pair.badge)
	assert(change.s.carriers[pair.id].extra == pair.extra)
	while copy.s.tick < sim.s.tick:
		copy.advance()
	assert(sim.s == copy.s)
	print("PASS staffed relay, real queues, ten edits in flight, stone, mule pairs and exact resumption")
	quit()
