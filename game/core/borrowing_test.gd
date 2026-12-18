extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const Hiring=Town.Hiring
const People=Town.Residents

func _init() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	var s:=sim.s
	var well:=G.at(2,0)
	var pit:=sim.of_kind("quarry")
	var mine:=G.at(-3,-4)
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
	assert(p.phase=="fetch" and People.unclaimed(s,"pick")==0)
	var phases:={}
	for i in 300:
		if p.phase=="back" and not p.tool:break
		pool=Hiring.new(s)
		assert(pool.call_up(sim,mine,["Iron miner"],"shop").is_empty() and pool.missing=="pick")
		phases[p.phase]=true
		if p.phase=="ready":People.recall(sim,p)
		s.tick+=1
		People.advance(sim)
	assert(phases.has_all(["fetch","collect","out","ready","back"]))
	assert(p.phase=="back" and not p.trade and not p.tool and p.path.front()==G.HOME)
	assert(p.since==s.tick+People.PICKUP and People.unclaimed(s,"pick")==1)
	var next:int=Hiring.new(s).call_up(sim,mine,["Iron miner"],"shop").front()
	assert(next!=cutter and next!=drawer and s.people[next].phase=="fetch")
	assert(People.unclaimed(s,"pick")==0)
	print("PASS water without a tool and a single pick handed over at the Hall before the stonecutter is home")
	quit()
