extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G
const Staff = Sim.Crew
const Disk = preload("../storage/saves.gd")

func _init() -> void:
	var sim := Sim.new()
	for kind in Staff.JOBS:
		sim.begin(144,"village")
		var cell := G.at(-2,2)
		sim.put(cell,kind,false)
		sim.reindex()
		var b: Dictionary = sim.s.sites[cell]
		b.stock = Sim.Book.COST[kind].duplicate()
		b.progress = sim.work_seconds(b)-sim.STEP
		sim.work(cell)
		assert(b.ready and Staff.count(b)==1 and b.has("hiring"),kind)
		assert(Staff.valid(sim.s))
		# Supply every ingredient now. No production until the last worker.
		if kind=="factor":
			assert(sim.commission(cell,0,false)=="")
		if kind=="stall":
			assert(sim.Surplus.list_goods(sim,cell,"hide",4)=="")
			b.sale.pair=true
		b.stock = sim.needs(b).duplicate()
		assert(sim.missing(cell).is_empty() and not sim.producing(cell))
		assert(sim.remove_road(b.hiring.route[1])=="Workers are on their way to a new workshop")
		var frozen := b.duplicate(true)
		b.paused = true
		for i in 12:
			sim.work(cell)
		b.paused = false
		assert(b==frozen)
		var pattern := {}
		for i in 100:
			assert(b.progress==0 and b.output==0,kind)
			pattern[Staff.count(b)] = true
			if not b.has("hiring"):
				break
			assert(Staff.valid(sim.s))
			sim.work(cell)
		assert(Staff.count(b)==Staff.size_of(kind) and pattern.size()==Staff.count(b))
		sim.work(cell)
		assert(b.progress>0,kind)
	# Exercise the real flag network and serialize an approach mid-walk.
	sim.begin(144,"village")
	var saw := G.at(-2,2)
	assert(sim.build(saw,"saw")=="")
	for i in 600:
		sim.advance()
		if sim.s.sites[saw].has("hiring") and sim.s.sites[saw].hiring.positions[0]>1.2:
			break
	var disk := Disk.new()
	var saved := {"version":Disk.VERSION,"state":sim.s.duplicate(true),"center":Vector2.ZERO,"zoom":1.0}
	var b: Dictionary = saved.state.sites[saw]
	assert(b.has("hiring") and disk.valid(saved))
	for invalid in [null,NAN,INF,-7.0,"door",1,100.0]:
		var broken := saved.duplicate(true)
		broken.state.sites[saw].hiring.positions[0] = invalid
		assert(not disk.valid(broken))
	var broken := saved.duplicate(true)
	broken.state.sites[saw].hiring.route[1] = G.at(12,0)
	assert(not disk.valid(broken))
	var restored := Sim.new()
	restored.restore(saved.state.duplicate(true))
	for i in 480:
		sim.advance()
		restored.advance()
	assert(sim.s==restored.s and sim.amount(G.HOME,"board")>15)
	restored.restore(saved.state)
	assert(restored.retire(saw)=="")
	assert(not restored.Crew.on_route(restored.s,saw))
	assert(Staff.valid(restored.s))
	print("PASS %d operating teams, staggered hires, pause, road protection, interrupted hiring and exact replay" % Staff.JOBS.size())
	quit()
