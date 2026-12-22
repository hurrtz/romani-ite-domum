extends SceneTree

const Town=preload("voyage.gd")
const Modest = preload("../tests/modest.gd")
const G=Town.G
const Hiring=Town.Hiring
const People=Town.Residents

func _init() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	Modest.shrink(sim)
	var s:=sim.s
	var well:=G.at(2,0)
	var pit:=sim.of_kind("quarry")
	# On a street plot: nobody is hired for a mine without a road.
	var mine:=G.at(-2,2)
	sim.put(well,"well",true)
	sim.put(mine,"mine",true)
	sim.reindex()
	s.equipment.pick=1
	s.sites[pit].present=0
	s.sites[well].present=0
	var pool:=Hiring.new(s)
	var drawer:int=pool.call_up(sim,well,[Town.Trades.WATER],"shop").front()
	assert(s.people[drawer].phase=="out" and not s.people[drawer].tool)
	var cutter:int=pool.call_up(sim,pit,["Stonecutter"],"shop").front()
	var p:Dictionary=s.people[cutter]
	# Settlers II: a helper collects the only pick from his Hall.
	assert(p.phase=="collect" and People.unclaimed(s,"pick")==0)
	var phases:={}
	for i in 300:
		if p.phase=="ready":break
		pool=Hiring.new(s)
		assert(pool.call_up(sim,mine,["Iron miner"],"shop").is_empty() and pool.missing=="pick")
		phases[p.phase]=true
		s.tick+=1
		People.advance(sim)
	assert(phases.has_all(["collect","out"]) and p.phase=="ready" and p.tool=="pick" and s.equipment.pick==0)
	# The pick is used up: released, the stonecutter keeps trade and pick
	# and moves into the Hall. The mine still waits for a pick.
	People.recall(sim,p)
	for i in 300:
		if p.phase=="idle":break
		pool=Hiring.new(s)
		assert(pool.call_up(sim,mine,["Iron miner"],"shop").is_empty() and pool.missing=="pick")
		s.tick+=1
		People.advance(sim)
	assert(p.phase=="idle" and p.trade=="Stonecutter" and p.tool=="pick" and p.home==G.HOME and s.equipment.pick==0)
	# Only a new pick lets a helper go down the mine.
	s.equipment.pick=1
	var next:int=Hiring.new(s).call_up(sim,mine,["Iron miner"],"shop").front()
	assert(next!=cutter and next!=drawer and s.people[next].phase=="collect")
	assert(People.unclaimed(s,"pick")==0)
	print("PASS water without a tool, a single pick used up by the stonecutter and a new pick for the mine")
	quit()
