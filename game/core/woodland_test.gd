extends SceneTree

const G = preload("grid.gd")
const Sim = preload("voyage.gd")
const Wood = preload("woodland.gd")

func _init() -> void:
	var sim := Sim.new()
	sim.begin(144,"village")
	var origin := G.at(-3,0)
	var other := G.at(-2,0)
	var tree := G.at(-3,-1)
	assert(sim.build(other,"lodge") == "")
	var b: Dictionary = sim.s.sites[origin]
	sim.advance()
	assert(b.harvest.tree == tree and b.harvest.trail == [origin,tree])
	assert(tree not in Wood.choose(sim.s,other))
	var phases := {}
	while b.has("harvest"):
		phases[Wood.phase(b.harvest,b.progress)] = true
		if sim.s.tick == 47:
			assert(Wood.phase(b.harvest,b.progress) == Wood.Phase.TRIM)
			var cut: float = b.progress
			b.paused = true
			for i in 50:
				sim.advance()
			assert(cut == b.progress and not sim.s.regrowth.has(tree))
			var retiring := Sim.new()
			retiring.restore(sim.s.duplicate(true))
			assert(retiring.retire(origin) == "")
			assert(retiring.s.regrowth.has(tree))
			assert(retiring.s.made.get("log",0) == 0)
			b.paused = false
		assert(b.output == 0)
		sim.advance()
	assert(phases.size() == 6 and sim.s.regrowth.has(tree) and b.output == 1)
	assert(sim.total_stock().log == 8)
	sim.s.sites[other].paused = true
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
	print("PASS exclusive nearest grove, six phases, pause, cancellation, regrowth and detour")
	quit()
