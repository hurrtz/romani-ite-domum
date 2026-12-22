extends SceneTree

const G = preload("grid.gd")
const Sim = preload("voyage.gd")
const Shift = preload("../tests/shift.gd")
const Wood = preload("woodland.gd")
const Trails = preload("trails.gd")
const Waytimes = preload("waytimes.gd")

func _init() -> void:
	var sim := Sim.new()
	sim.begin(144,"village")
	var origin := G.at(-3,0)
	var other := G.at(-2,-1)
	var nursery := sim.of_kind("forester")
	sim.s.sites[nursery].paused = true
	assert(sim.build(other,"lodge") == "")
	var b: Dictionary = sim.s.sites[origin]
	# The woodcutter rests 789 GF inside before every trip.
	assert(Shift.until(sim,func():return b.has("rest_until")))
	var rested_at:int=b.rest_until
	assert(rested_at-sim.s.tick<=Trails.ticks(Trails.REST_GF.lodge))
	assert(Shift.until(sim,func():return b.has("harvest")))
	assert(sim.s.tick>=rested_at)
	var tree:int=b.harvest.tree
	assert(b.harvest.trail.front()==origin and b.harvest.trail.back()==tree)
	assert(G.hops(origin,tree)<=Trails.REACH.lodge and b.harvest.trail.size()-1<=Trails.OUT)
	assert(Wood.valid(sim.s))
	# One walking pace: a third of a second per flat edge, slower uphill.
	var walk:float=Waytimes.seconds(b.harvest,b.harvest.trail)
	assert(walk>=(b.harvest.trail.size()-1)*Trails.EDGE_SECONDS-.001)
	assert(is_equal_approx(Wood.times(b.harvest)[0],walk))
	# 148 GF of work at the tree.
	var ends:=Wood.times(b.harvest)
	assert(is_equal_approx(ends[3]-ends[0],148/60.))
	b.harvest.trail=b.harvest.trail+[tree]
	assert(not Wood.valid(sim.s))
	b.harvest.trail.pop_back()
	assert(Wood.valid(sim.s))
	# A tree being felled is nobody else's.
	for i in 30:
		sim.s.tick+=1
		var rival:=Wood.choose(sim.s,other)
		assert(rival.is_empty() or rival.back()!=tree)
	var phases := {}
	var checked:=false
	while b.has("harvest"):
		phases[Wood.phase(b.harvest,b.progress)] = true
		if Wood.phase(b.harvest,b.progress)==Wood.Phase.TRIM and not checked:
			checked=true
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
	assert(checked and phases.size() == Wood.Phase.size() and sim.s.stumps.has(tree) and b.output == 1)
	# The log goes to the flag. After that comes the rest indoors.
	assert(b.has("errand"))
	while b.has("errand"):sim.advance()
	assert(b.stock.get("log",0)==0)
	assert(b.rest_until>sim.s.tick-2)
	# A planted sapling is not felled until it has grown: 3 x (835+15) GF.
	assert(Wood.REGROW==Trails.ticks(3*(835+15)))
	sim.s.sites[other].paused = true
	sim.s.land[tree]="tree"
	sim.s.stumps.erase(tree)
	sim.s.regrowth[tree]=sim.s.tick
	sim.refresh_land()
	for i in 20:
		sim.s.tick+=1
		var walk_to:=Wood.choose(sim.s,origin)
		assert(walk_to.is_empty() or walk_to.back()!=tree)
	sim.s.regrowth[tree]=sim.s.tick-Wood.REGROW+1
	Wood.grow(sim.s)
	assert(sim.s.regrowth.has(tree))
	sim.s.tick+=1
	Wood.grow(sim.s)
	assert(not sim.s.regrowth.has(tree))
	# Granite all round the flag: no walk out; an opening gives the way
	# through. Nobody leaves the house except by its own flag.
	var blocked := Sim.new()
	blocked.begin(5,"shore")
	blocked.put(origin,"lodge",true)
	for cell in G.near(origin,7):
		if blocked.s.land.get(cell)=="tree":blocked.s.land[cell]=""
	var flag:int=blocked.front(origin)
	var ahead:int=flag-origin
	blocked.s.land[flag+2*ahead]="tree"
	for step in G.STEPS:
		if flag+step!=origin:blocked.s.land[flag+step] = "rock"
	assert(Wood.choose(blocked.s,origin).is_empty())
	blocked.s.land[flag+ahead] = ""
	var path := Wood.choose(blocked.s,origin)
	assert(path==[origin,flag,flag+ahead,flag+2*ahead])
	assert(Wood.valid(sim.s))
	print("PASS rest before each trip, random tree in reach, RttR work time, one pace, pause, cancellation, growth and detour")
	quit()
