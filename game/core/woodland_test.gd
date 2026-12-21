extends SceneTree

const G = preload("grid.gd")
const Sim = preload("voyage.gd")
const Shift = preload("../tests/shift.gd")
const Wood = preload("woodland.gd")

func _init() -> void:
	var sim := Sim.new()
	sim.begin(144,"village")
	var origin := G.at(-3,0)
	# Buildings never touch, so the rival lodge stands two points away,
	# beside the same tree.
	var other := G.at(-2,-1)
	var tree := G.at(-3,-1)
	# Keep the northern tree nearest when testing the walk around both walls.
	sim.s.land[G.at(-4,-1)]=""
	sim.refresh_land()
	var nursery := sim.of_kind("forester")
	sim.s.sites[nursery].paused = true
	assert(sim.build(other,"lodge") == "")
	var b: Dictionary = sim.s.sites[origin]
	assert(Shift.until(sim,func():return b.has("harvest")))
	assert(b.harvest.tree == tree and b.harvest.trail == [origin,tree])
	assert(b.harvest.turns==2 and Wood.valid(sim.s))
	var old:Dictionary=b.harvest.duplicate()
	old.erase("turns")
	old.erase("grades")
	assert(Wood.times(old)[0]==1.15 and Wood.times(b.harvest).back()>Wood.times(old).back())
	b.harvest.turns=1
	assert(not Wood.valid(sim.s))
	b.harvest.turns=2
	assert(tree not in Wood.choose(sim.s,other))
	var phases := {}
	var checked:=false
	while b.has("harvest"):
		phases[Wood.phase(b.harvest,b.progress)] = true
		if Wood.phase(b.harvest,b.progress)==Wood.Phase.TRIM and not checked:
			checked=true
			assert(Wood.phase(b.harvest,b.progress) == Wood.Phase.TRIM)
			var cut: float = b.progress
			b.paused = true
			for i in 50:
				sim.advance()
			assert(cut == b.progress and not sim.s.regrowth.has(tree))
			var retiring := Sim.new()
			retiring.restore(sim.s.duplicate(true))
			assert(retiring.retire(origin) == "")
			assert(retiring.s.stumps.has(tree) and retiring.s.land[tree]=="" and retiring.open_land.has(tree))
			assert(retiring.s.made.get("log",0) == 0)
			b.paused = false
		assert(b.output == 0)
		sim.advance()
	assert(checked and phases.size() == 6 and sim.s.stumps.has(tree) and b.output == 1)
	assert(sim.total_stock().log == 8)
	sim.s.sites[other].paused = true
	b.paused = true
	for i in Wood.REGROW*3:
		sim.advance()
		assert(sim.s.stumps.has(tree) and not sim.s.regrowth.has(tree))
		assert(sim.open_land.has(tree) and sim.s.land[tree]=="")
	sim.s.sites[nursery].paused = false
	for i in 490:
		sim.advance()
		if sim.s.regrowth.has(tree):
			break
	assert(sim.s.regrowth.has(tree) and not sim.s.stumps.has(tree))
	assert(sim.s.sites[nursery].output==1)
	for i in Wood.REGROW-1:
		sim.advance()
		assert(sim.s.regrowth.has(tree))
	sim.advance()
	assert(not sim.s.regrowth.has(tree))
	var blocked := Sim.new()
	blocked.begin(5,"shore")
	blocked.put(origin,"lodge",true)
	for step in G.STEPS:
		blocked.s.land[origin+step] = "rock"
	assert(Wood.choose(blocked.s,origin).is_empty())
	blocked.s.land[origin-G.SIDE] = ""
	var walk := Wood.choose(blocked.s,origin)
	assert(walk.size() >= 3 and walk[1] == origin-G.SIDE)
	assert(Wood.valid(sim.s))
	print("PASS exclusive nearest grove, six phases, pause, cancellation, persistent free ground, planted growth and detour")
	quit()
