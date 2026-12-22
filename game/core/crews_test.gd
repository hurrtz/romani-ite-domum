extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G
const Staff = Sim.Assignments
const Shift = preload("../tests/shift.gd")
const Disk = preload("../storage/saves.gd")
const Modest = preload("../tests/modest.gd")

func _init() -> void:
	var sim := Sim.new()
	for kind in Sim.Trades.JOBS:
		sim.begin(144,"village")
		Modest.shrink(sim)
		# The sand pit and salt pans work only with a coast within seven
		# points of their flag (Settlers II); the shipyard reaches eight.
		var coast:bool=Sim.Book.SHORE_WORK.get(kind,8)<8
		var cell := G.at(-1,-2) if coast else G.at(-2,2)
		if coast:
			# Order it for its door and street, then finish it at once.
			assert(sim.build(cell,kind)=="")
			sim.put(cell,kind,true,true,sim.s.sites[cell].facing)
		else:
			sim.put(cell,kind,true)
		sim.reindex()
		var b: Dictionary = sim.s.sites[cell]
		assert(not Staff.ready(b) and Staff.count(b)==0)
		# Supply every ingredient now. No production until the last worker.
		if kind=="pavilion":
			assert(sim.Fair.request(sim,cell,sim.s.culture)=="")
		if kind=="factor":
			assert(sim.commission(cell,0,false)=="")
		if kind=="barracks":
			# The barracks trains only for an open bed: a finished fort
			# asks for more soldiers than the Hall's four.
			var fort:int=G.near(G.HOME,9.).filter(func(c):return sim.can_build(c,"fort")=="").front()
			sim.put(fort,"fort",true)
			sim.reindex()
		if kind=="stall":
			assert(sim.Surplus.list_goods(sim,cell,"hide",4)=="")
			b.sale.pair=true
		b.stock = sim.needs(b).duplicate()
		assert(sim.missing(cell).is_empty() and not sim.producing(cell))
		var expected:=Staff.jobs(b)
		var pattern := {}
		assert(Staff.offer(sim,sim.Hiring.new(sim.s),cell,b))
		if kind=="barracks":
			assert(b.crew.size()==1 and b.present==0)
			assert(Staff.offer(sim,sim.Hiring.new(sim.s),cell,b))
		assert(b.crew.size()==expected.size() and b.present==0)
		for i in 200:
			assert(b.progress==0 and b.output==0,kind)
			pattern[Staff.count(b)] = true
			if Staff.ready(b): break
			sim.work(cell)
			assert(b.progress==0 and b.output==0,kind)
			Shift.step(sim)
		# Everybody walks from the Hall at one pace, so a crew may arrive
		# together; work still waits for the last of them.
		assert(Staff.count(b)==expected.size() and pattern.has(0) and pattern.has(expected.size()),kind)
		for i in b.crew.size():
			var p: Dictionary=sim.s.people[b.crew[i]]
			assert(p.phase=="ready" and p.role==expected[i] and p.tool==Sim.Trades.KIT.get(p.role,""))
		sim.work(cell)
		assert(b.progress>0,kind)
	# Exercise the real flag network and serialize an approach mid-walk.
	sim.begin(144,"village")
	Modest.shrink(sim)
	# A medium plot between the two southern streets of the prepared village.
	var saw := G.at(1,2)
	assert(sim.build(saw,"saw")=="")
	var shop: Dictionary=sim.s.sites[saw]
	assert(Shift.until(sim,func():
		return shop.ready and shop.has("crew") and sim.s.people[shop.crew.back()].phase=="out" and sim.s.people[shop.crew.back()].position>1.2))
	var disk := Disk.new()
	var saved := {"version":Disk.VERSION,"state":sim.s.duplicate(true),"center":Vector2.ZERO,"zoom":1.0}
	var b: Dictionary = saved.state.sites[saw]
	assert(b.crew.size()==2 and disk.valid(saved))
	var apprentice: int=b.crew.back()
	for invalid in [null,NAN,INF,-7.0,"door",1,100.0]:
		var broken := saved.duplicate(true)
		broken.state.people[apprentice].position = invalid
		assert(not disk.valid(broken))
	var broken := saved.duplicate(true)
	broken.state.people[apprentice].path[1] = G.at(12,0)
	assert(not disk.valid(broken))
	var restored := Sim.new()
	restored.restore(saved.state.duplicate(true))
	for i in 1300:
		sim.advance()
		restored.advance()
	assert(sim.s==restored.s and sim.amount(G.HOME,"board")>15)
	restored.restore(saved.state)
	var ids: Array=b.crew.duplicate()
	assert(restored.retire(saw)=="")
	for id in ids:
		assert(restored.s.people[id].phase=="back")
	assert(Shift.until(restored,func():return not restored.s.sites.has(saw)))
	assert(disk.valid({"version":Disk.VERSION,"state":restored.s,"center":Vector2.ZERO,"zoom":1.0}))
	print("PASS %d operating teams, hires from the Hall, full tools, interrupted hiring and exact replay" % Sim.Trades.JOBS.size())
	quit()
