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
	var cutter:int=s.sites[sim.of_kind("terrace")].family.back()
	var p:Dictionary=s.people[cutter]
	p.trade="Stonecutter"
	p.tool="pick"
	s.equipment.pick-=1
	# Simulate a shift when only the stonecutter is available at the
	# well. An apprentice is free when the next call comes in.
	var pool:=Hiring.new(s)
	pool.idle[""]=[]
	pool.all=[cutter]
	var worker:=pool.call_up(sim,well,[Town.Trades.WATER],"shop",0,true)
	assert(worker==[cutter] and p.phase=="out" and p.tool=="pick")
	var free:int=s.sites[sim.of_kind("house")].family.back()
	pool.idle[""].append(free)
	pool.all.append(free)
	assert(pool.call_up(sim,pit,["Stonecutter"],"shop").is_empty())
	s.sites[well].crew=worker
	s.sites[well].present=0
	var phases:={}
	for i in 200:
		if p.phase=="idle":break
		pool=Hiring.new(s)
		assert(pool.call_up(sim,pit,["Stonecutter"],"shop").is_empty())
		assert(People.unclaimed(s,"pick")==1)
		phases[p.phase]=true
		if p.phase=="ready":sim.Assignments.release(sim,s.sites[well])
		s.tick+=1
		People.advance(sim)
	assert(phases.has_all(["out","ready","back"]) and p.phase=="idle")
	pool=Hiring.new(s)
	assert(pool.call_up(sim,pit,["Stonecutter"],"shop")==[cutter])
	assert(p.phase=="out" and p.path.front()==p.home)
	var second:=pool.call_up(sim,mine,["Iron miner"],"shop")
	assert(second.size()==1 and s.people[second[0]].phase=="fetch")
	assert(People.unclaimed(s,"pick")==0)
	print("PASS one stonecutter draws water, returns to the quarry and leaves a pickaxe for the iron miner")
	quit()
