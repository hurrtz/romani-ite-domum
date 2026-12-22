extends SceneTree

const Sim=preload("voyage.gd")
const Crews=preload("../tests/crews.gd")
const G=Sim.G
const Store=Sim.Relay.FlagStore
const Leg=Sim.Doorstep.Leg
const Shift=preload("../tests/shift.gd")

func put_at_flag(town, key: int) -> void:
	var q:Dictionary=town.s.freight[key]
	town.Relay.pickup(town.s,q)
	town.Relay.pass_edge(town,q)
	town.Relay.unload(town.s,key)

# A sawmill beside a flag where eight sacks wait for a street without a
# carrier. Whoever has a board ready stays indoors until a place is free,
# and nobody takes that place from them on the few steps to the flag.
func _init() -> void:
	var sim:=Sim.new()
	sim.begin(144,"shore")
	var s:=sim.s
	# No logs on the road to the sawmill: this street carries only sacks.
	s.sites[G.HOME].stock.log=0
	var end:=G.at(0,1)
	var flag:=G.at(-4,1)
	var mill:=G.at(-4,0)
	assert(sim.pave(end,flag)=="")
	s.land[mill]=""
	sim.put(mill,"saw",true)
	sim.reindex()
	var street:Dictionary=s.carriers[sim.sections.owner[G.edge(flag,flag+1)]]
	for i in 400:
		sim.advance()
		if sim.Assignments.ready(s.sites[mill]) and street.crew and s.people[street.crew[0]].phase=="ready":break
	assert(sim.Assignments.ready(s.sites[mill]) and street.crew,str([s.sites[mill].get("crew"),street.crew]))
	for b in s.sites.values():b.paused=true
	# Nobody is called to this street any more once it is there.
	var remote:int=flag+2*G.SIDE
	assert(sim.pave(flag,remote)=="")
	var other:int=remote+G.SIDE+1
	s.land[other]=""
	sim.put(other,"saw",true,false)
	s.sites[other].paused=true
	sim.reindex()
	assert(sim.front(mill)==flag)
	street=s.carriers[sim.sections.owner[G.edge(flag,flag+1)]]
	s.sites[mill].stock={"grain":Store.CAPACITY,"board":1}
	for i in Store.CAPACITY:
		sim.request(mill,other,"grain")
		put_at_flag(sim,s.serial-1)
	assert(Store.new(s).count(flag)==Store.CAPACITY)
	# Full: the worker waits behind the door.
	for i in 60:
		Crews.move(sim)
		assert(sim.carry_out(mill))
		var e:Dictionary=s.sites[mill].errand
		assert(e.leg==Leg.OUT and e.step==0 and sim.Doorstep.waiting(s.sites[mill]),str([i,e]))
	assert(s.sites[mill].stock.board==1 and Store.new(s).leaving(flag)==0)
	# One sack leaves. The worker sets out, and only then a log for the
	# same flag turns up at the other end of the street.
	var sack:int=Store.new(s).waiting[flag][0]
	s.freight.erase(sack)
	Crews.move(sim)
	sim.carry_out(mill)
	assert(s.sites[mill].errand.step==1 and Store.new(s).leaving(flag)==1 and Store.new(s).leaving(flag,mill)==0)
	s.sites[G.HOME].stock.log=1
	sim.request(G.HOME,other,"log")
	var log:int=s.serial-1
	put_at_flag(sim,log)
	assert(s.freight[log].path[s.freight[log].cursor]==end)
	var steps:=0
	while s.sites[mill].errand.leg==Leg.OUT:
		assert(s.freight[log].runner<0 and not Store.new(s).open(s,flag,log))
		Crews.move(sim)
		sim.carry_out(mill)
		steps+=1
		assert(steps<20)
	assert(s.sites[mill].errand.leg==Leg.HOME and s.sites[mill].stock.board==0)
	assert(Store.new(s).count(flag)==Store.CAPACITY)
	# The board goes back along the street, so the carrier may now bring
	# the log and swap the two.
	for i in 200:
		Crews.move(sim)
		assert(Store.new(s).count(flag)<=Store.PLACES)
		if s.freight[log].runner<0 and s.freight[log].cursor>1:break
	assert(s.freight[log].path[s.freight[log].cursor]==flag)
	print("PASS a worker with a good waits for room at a full flag, and the place they set out for stays theirs for %d steps"%steps)
	quit()
