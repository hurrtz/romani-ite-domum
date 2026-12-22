extends SceneTree

const G = preload("grid.gd")
const Sim = preload("voyage.gd")
const Saves = preload("../storage/saves.gd")
const Modest = preload("../tests/modest.gd")

func _init() -> void:
	test_return()
	test_territory()
	test_replanning()
	print("PASS cancellation in transit, claim protection and mixed road edits")
	quit()

func test_return() -> void:
	var sim := Sim.new()
	sim.begin(144,"village")
	Modest.shrink(sim)
	var target := G.at(1,2)
	assert(sim.build(target,"oven") == "")
	var dispatched := false
	for i in 450:
		sim.advance()
		if sim.s.freight.values().any(func(p): return p.to == target and p.aboard):
			dispatched = true
			break
	assert(dispatched)
	assert(sim.retire(target) == "")
	assert(sim.s.sites[target].closing)
	# Settlers II: goods on their way turn round, those at the site are lost.
	var boards:int=sim.total_stock().board
	var stones:int=sim.total_stock().stone-sim.s.made.get("stone",0)
	assert(boards<=55 and stones<=51)
	for i in 650:
		sim.advance()
	assert(not sim.s.sites.has(target) and not sim.s.freight.values().any(func(q):return q.to==target))
	# At most one load was already in the last hands before the door.
	assert(sim.amount(G.HOME,"board")>=boards-1 and sim.total_stock().stone-sim.s.made.get("stone",0)>=stones-1)

func test_territory() -> void:
	var sim := Sim.new()
	sim.begin(331,"village")
	Modest.shrink(sim)
	var base := sim.territory.duplicate()
	# Military buildings stand at least four edges from the Hall; take the
	# first legal plot for a watch post.
	var extension := -1
	for cell in G.near(G.HOME,7.5):
		if sim.can_build(cell,"post") == "":
			extension = cell
			break
	assert(extension >= 0)
	assert(sim.build(extension,"post") == "")
	for i in 2100:
		sim.advance()
		if sim.Garrison.roster(sim.s,extension).size()==sim.Book.GARRISONS.post.capacity: break
	assert(sim.territory.size() > base.size())
	# A watch post may stay visible while its salvage is carried home.
	var clearing := Sim.new()
	clearing.restore(sim.s.duplicate(true))
	assert(clearing.retire(extension) == "")
	assert(clearing.s.sites[extension].closing)
	assert(clearing.territory == base)
	var restored := Sim.new()
	restored.restore(clearing.s.duplicate(true))
	assert(restored.territory == base)
	var outside := -1
	for cell in sim.open_land:
		if not base.has(cell) and sim.build(cell,"well") == "":
			outside = cell
			break
	assert(outside>=0)
	assert(sim.connected(outside) and sim.toll(extension)==[outside])
	# Settlers II: what stands on the land it held burns with it.
	assert(sim.retire(extension) == "")
	assert(sim.territory == base and (not sim.s.sites.has(outside) or sim.s.sites[outside].closing))

func test_replanning() -> void:
	var rng := RandomNumberGenerator.new()
	var disk := Saves.new()
	var choices := ["farm","well","lodge","saw","mill","oven","fold","loom","post"]
	var changes := 0
	for world_seed in [0,14,144,19278]:
		rng.seed = world_seed
		var town := Sim.new()
		town.begin(world_seed,"village")
		Modest.shrink(town)
		for step in range(160):
			var open := town.open_land.keys()
			var sites: Array = town.s.sites.keys()
			var roads: Array = town.s.roads.keys()
			match rng.randi_range(0,4):
				0,1:
					if open.size() > 0 and sites.size() < 32:
						var kind: String = choices[rng.randi_range(0,choices.size()-1)]
						if town.build(open[rng.randi_range(0,open.size()-1)],kind) == "":
							changes += 1
				2:
					if sites.size() > 6 and town.retire(sites[rng.randi_range(6,sites.size()-1)]) == "":
						changes += 1
				3:
					if roads.size() > 0 and town.remove_road(roads[rng.randi_range(0,roads.size()-1)]) == "":
						changes += 1
				4:
					# A road starts at a flag: lead it out from the Hall.
					if open.size() > 0 and town.pave(G.HOME,open[rng.randi_range(0,open.size()-1)]) == "":
						changes += 1
			for i in 32:
				town.advance()
			assert(disk.valid({"version":Saves.VERSION,"state":town.s,"center":Vector2.ZERO,"zoom":1.0}))
			for cell in town.s.sites:
				if not town.connected(cell):
					assert(not town.s.sites[cell].has("crew"))
					# What had left before the cut goes on to its receiver.
					assert(town.s.freight.values().all(func(q):return q.to!=cell and (q.from!=cell or q.cursor>0)))
				for good in town.s.sites[cell].stock:
					assert(town.available(cell,good) >= 0)
			for person in town.s.freight.values():
				for j in range(person.cursor+1,person.path.size()):
					assert(town.sections.owner.has(G.edge(person.path[j-1],person.path[j])))
					assert(not (town.s.sites.has(person.path[j]) and town.s.sites.has(person.path[j-1])))
	assert(changes > 120)
	print("Verified %d mixed topology changes" % changes)
