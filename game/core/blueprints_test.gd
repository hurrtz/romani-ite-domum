extends SceneTree

const Sim = preload("voyage.gd")
const Plan = Sim.Blueprint
const Shift = preload("../tests/shift.gd")
const Disk = preload("../storage/saves.gd")
const Modest = preload("../tests/modest.gd")
const G = Sim.G
const Book = Sim.Book

# An open plot for a house-sized building with uneven ground beside it.
func uneven_plot(town,kind:String) -> int:
	var order:Array=town.open_land.keys()
	order.sort_custom(func(a,b):return G.distance_squared(a,G.HOME)<G.distance_squared(b,G.HOME))
	for cell in order:
		if town.can_build(cell,kind)!="":continue
		var link:Array=town.Entrances.plan(town,cell,true,town.Entrances.AUTO,kind)
		if Plan.uneven(town.s,cell,kind,link[1]-cell):return cell
	return -1

func _init() -> void:
	var sim := Sim.new()
	for kind in Book.NAMES:
		if kind=="hall":
			continue
		assert(Plan.PLANS.has(kind),kind)
		assert(Plan.crew(kind) in [3,4,5,6])
		assert(Plan.assembly(kind)>=3)
		# Only house- and castle-sized sites are levelled (RttR).
		assert(Plan.grade(kind)==(Plan.LEVEL_SECONDS if Plan.levels(kind) else 0))
		# Isolate the exact on-site interval for every design with all
		# required material waiting at its flag, on uneven ground.
		sim.begin(144,"village")
		Modest.shrink(sim)
		var cell := G.at(-2,2)
		var facing:int=sim.Entrances.district(sim.s,cell)
		sim.s.rise[cell+Plan.ring(facing)[0]]=sim.s.rise[cell]+3
		sim.put(cell,kind,false,true,facing)
		sim.reindex()
		var b: Dictionary = sim.s.sites[cell]
		b.stock = Book.COST[kind].duplicate()
		if Plan.levels(kind):
			# The measured levelling and assembly intervals start at arrival.
			# No materials are spent during either walk or the shovel work.
			assert(Plan.grading(b))
			Shift.staff(sim,cell)
			assert(b.crew.size()==1 and sim.s.people[b.crew[0]].tool=="spade")
			for i in Plan.grade(kind)*sim.HZ:
				assert(Plan.grading(b) and b.stock==Book.COST[kind])
				sim.work(cell)
			assert(not Plan.grading(b) and not sim.Assignments.ready(b))
			assert(sim.s.rise[cell+Plan.ring(facing)[0]]==sim.s.rise[cell])
			var grade:float=b.progress
			sim.work(cell)
			assert(b.progress==grade)
		else:
			assert(not Plan.grading(b) and b.progress==0.0)
		Shift.staff(sim,cell)
		assert(sim.Assignments.count(b)==Plan.crew(kind))
		for i in Plan.assembly(kind)*sim.HZ:
			assert(not b.ready and b.stock==Book.COST[kind],kind)
			sim.work(cell)
		assert(b.ready and b.progress==0.0,kind)
		assert(b.stock.values().all(func(n):return n==0))
	# A house-sized site on level ground needs no leveller.
	sim.begin(144,"village")
	Modest.shrink(sim)
	var level := G.at(-2,2)
	for d in G.FAN:sim.s.rise[level+d]=sim.s.rise[level]
	sim.put(level,"mill",false)
	assert(not Plan.grading(sim.s.sites[level]) and sim.s.sites[level].progress==Plan.grade("mill"))
	var last := 0
	for kind in ["well","lodge","house","brew","mill","fort","light","citadel"]:
		assert(Plan.seconds(kind)>last,kind)
		last = Plan.seconds(kind)
		print("%s %ds + %ds, %d builders" % [kind,Plan.grade(kind),Plan.assembly(kind),Plan.crew(kind)])
	# A disconnected plot cannot start. A hut has no groundwork and waits
	# for its last load; a save keeps its place.
	sim.begin(144,"shore")
	Modest.shrink(sim,true)
	var plot := G.at(-2,2)
	assert(sim.build(plot,"well",false)=="")
	sim.s.sites[G.HOME].stock.board=1
	var site: Dictionary = sim.s.sites[plot]
	for i in 50:
		sim.advance()
	assert(site.progress==0 and not Plan.grading(site))
	assert(sim.pave(G.HOME,plot)=="")
	var disk := Disk.new()
	var record := {"version":Disk.VERSION,"center":Vector2.ZERO,"zoom":1.0,"state":sim.s.duplicate(true)}
	assert(disk.valid(record))
	sim.restore(record.state)
	site = sim.s.sites[plot]
	# One of its two planks is not to be had yet.
	assert(Shift.until(sim,func():return sim.missing(plot)=={"board":1}))
	for i in 100:
		sim.advance()
	assert(site.progress==0.0 and not site.ready)
	site.stock.board = 2
	assert(Shift.until(sim,func():return site.ready))
	assert(site.ready and site.stock.board==0)
	# A cut-off supply chain does not block shovel work. Pause and a
	# save preserve time.
	sim.begin(144,"shore")
	Modest.shrink(sim,true)
	plot = uneven_plot(sim,"mill")
	assert(plot>=0 and sim.build(plot,"mill")=="")
	site = sim.s.sites[plot]
	assert(Shift.until(sim,func():return site.progress>=1.3))
	assert(sim.status(plot)=="Levelling the ground" and is_equal_approx(site.progress,1.3))
	site.paused = true
	for i in 31:
		sim.advance()
	assert(is_equal_approx(site.progress,1.3))
	record = {"version":Disk.VERSION,"center":Vector2.ZERO,"zoom":1.0,"state":sim.s.duplicate(true)}
	assert(disk.valid(record))
	sim.restore(record.state)
	site = sim.s.sites[plot]
	site.paused = false
	assert(Shift.until(sim,func():return not Plan.grading(site)))
	assert(site.progress==Plan.grade("mill") and not site.ready)
	# Half-built on both islands.
	sim.begin(144,"race")
	Modest.shrink(sim)
	Modest.shrink(sim.rival)
	# A medium plot between the two southern streets of the prepared village.
	plot = G.at(1,2)
	for town in [sim,sim.rival]:
		assert(town.build(plot,"mill")=="")
		town.s.sites[plot].stock = Book.COST.mill.duplicate()
		town.s.sites[plot].progress = Plan.grade("mill") + Plan.assembly("mill")*.5
	record.state = sim.s
	assert(disk.valid(record))
	for s in [sim.s,sim.rival.s]:
		assert(is_equal_approx(Plan.built("mill",s.sites[plot].progress),.5))
	print("PASS levelling only on uneven house sites, staged supplies, volume, complexity, all construction clocks and race saves")
	quit()
