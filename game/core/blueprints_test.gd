extends SceneTree

const Sim = preload("voyage.gd")
const Plan = Sim.Blueprint
const Shift = preload("../tests/shift.gd")
const Disk = preload("../storage/saves.gd")
const G = Sim.G
const Book = Sim.Book

func _init() -> void:
	var sim := Sim.new()
	for kind in Book.NAMES:
		if kind=="hall":
			continue
		assert(Plan.PLANS.has(kind),kind)
		assert(Plan.crew(kind) in [3,4,5,6])
		assert(Plan.grade(kind)>=3 and Plan.assembly(kind)>=3)
		# Isolate the exact on-site interval for every design with all
		# required material waiting at its flag.
		sim.begin(144,"village")
		var cell := G.at(-2,2)
		sim.put(cell,kind,false)
		sim.reindex()
		var b: Dictionary = sim.s.sites[cell]
		b.stock = Book.COST[kind].duplicate()
		# The measured grading and assembly intervals start at arrival.
		# No materials are spent during either walk or the shovel work.
		Shift.staff(sim,cell)
		assert(b.crew.size()==1 and sim.s.people[b.crew[0]].tool=="spade")
		for i in Plan.grade(kind)*sim.HZ:
			assert(Plan.grading(b) and b.stock==Book.COST[kind])
			sim.work(cell)
		assert(not Plan.grading(b) and not sim.Assignments.ready(b))
		var grade:float=b.progress
		sim.work(cell)
		assert(b.progress==grade)
		Shift.staff(sim,cell)
		assert(sim.Assignments.count(b)==Plan.crew(kind))
		for i in Plan.assembly(kind)*sim.HZ:
			assert(not b.ready and b.stock==Book.COST[kind],kind)
			sim.work(cell)
		assert(b.ready and b.progress==0.0,kind)
		assert(b.stock.values().all(func(n):return n==0))
	var last := 0
	for kind in ["well","lodge","house","brew","mill","fort","light","citadel"]:
		assert(Plan.seconds(kind)>last,kind)
		last = Plan.seconds(kind)
		print("%s %ds + %ds, %d builders" % [kind,Plan.grade(kind),Plan.assembly(kind),Plan.crew(kind)])
	# A disconnected plot cannot start. A cut-off supply chain does not
	# block shovel work. Pause, a save and the last load all preserve time.
	sim.begin(144,"shore")
	var plot := G.at(-2,2)
	assert(sim.build(plot,"well",false)=="")
	var site: Dictionary = sim.s.sites[plot]
	for i in 50:
		sim.advance()
	assert(site.progress==0)
	assert(sim.pave(G.HOME,plot)=="")
	assert(Shift.until(sim,func():return site.progress>=1.3))
	assert(sim.status(plot)=="Levelling the ground" and is_equal_approx(site.progress,1.3))
	site.paused = true
	for i in 31:
		sim.advance()
	assert(is_equal_approx(site.progress,1.3))
	var disk := Disk.new()
	var record := {"version":Disk.VERSION,"center":Vector2.ZERO,"zoom":1.0,"state":sim.s.duplicate(true)}
	assert(disk.valid(record))
	sim.restore(record.state)
	site = sim.s.sites[plot]
	site.paused = false
	for i in 210:
		sim.advance()
	assert(site.progress==Plan.grade("well") and not site.ready)
	assert(sim.missing(plot)=={"stone":2})
	site.stock.stone = 2
	assert(Shift.until(sim,func():return site.ready))
	assert(site.ready and site.stock.stone==0)
	# Half-built on both islands.
	sim.begin(144,"race")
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
	print("PASS grading, staged supplies, volume, complexity, all construction clocks and race saves")
	quit()
