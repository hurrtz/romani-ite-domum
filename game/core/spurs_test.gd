extends SceneTree

const Sim=preload("voyage.gd")
const G=Sim.G

func _init() -> void:
	var sim:=Sim.new()
	sim.begin(144,"shore")
	var start:=G.at(-3,1)
	var end:=G.at(0,1)
	var middle:=G.at(-2,1)
	var door:=G.at(-2,2)
	assert(sim.pave(start,end)=="")
	var before:=sim.s.duplicate(true)
	var plan:=sim.spur(door)
	assert(plan.size()>2 and plan.back() in [start,end] and not plan.has(middle) and before==sim.s)
	assert(sim.build(door,"well")=="")
	assert(sim.connected(door) and not sim.sections.flags.has(middle) and not sim.sections.owner.has(G.edge(middle,door)))
	sim.restore(before.duplicate(true))
	assert(sim.build(door,"well",false)=="")
	assert(not sim.connected(door) and not sim.sections.flags.has(middle))
	assert(sim.add_flag(middle)=="")
	assert(sim.connected(door) and sim.sections.owner.has(G.edge(middle,door)))
	sim.restore(before.duplicate(true))
	assert(sim.add_flag(middle)=="")
	assert(sim.spur(door)==[door] and sim.build(door,"well")=="")
	assert(sim.s.roads.size()==before.roads.size() and sim.connected(door))
	print("PASS automatic and manual side doors leave the player’s unmarked road alone")
	quit()
