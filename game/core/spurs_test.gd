extends SceneTree

const Sim=preload("voyage.gd")
const G=Sim.G

func _init() -> void:
	var sim:=Sim.new()
	sim.begin(144,"shore")
	var start:=G.at(-4,1)
	var end:=G.at(0,1)
	var middle:=G.at(-2,1)
	var door:=G.at(-2,2)
	assert(sim.pave(end,start)=="")
	var before:=sim.s.duplicate(true)
	var plan:=sim.spur(door)
	assert(plan.size()>2 and plan.back() in [start,end] and not plan.has(middle) and before==sim.s)
	assert(sim.build(door,"well")=="")
	assert(sim.connected(door) and not sim.sections.flags.has(middle) and not sim.sections.owner.has(G.edge(middle,door)))
	sim.restore(before.duplicate(true))
	# Turn the door south-east so its own flag stands two edges from the
	# middle of the road and both can carry a flag.
	assert(sim.build(door,"well",false,G.SIDE+1)=="")
	assert(not sim.connected(door) and not sim.sections.flags.has(middle))
	assert(sim.add_flag(middle)=="")
	var front:=sim.front(door)
	assert(front!=middle and sim.s.markers.has(front))
	assert(not sim.connected(door) and not sim.sections.owner.has(G.edge(middle,door)))
	assert(sim.pave(door,middle)=="")
	assert(sim.connected(door) and sim.route(door,G.HOME)[1]==front)
	sim.restore(before.duplicate(true))
	assert(sim.add_flag(middle)=="")
	assert(sim.spur(door)==[door,middle] and sim.build(door,"well")=="")
	assert(sim.s.roads.size()==before.roads.size() and sim.connected(door))
	print("PASS automatic and manual side doors leave the player’s unmarked road alone")
	quit()
