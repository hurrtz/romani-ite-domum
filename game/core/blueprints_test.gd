extends SceneTree

const Sim = preload("voyage.gd")
const Plan = Sim.Blueprint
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
		# This prepared site has no paving. The last member walks the
		# full route plus an additional stagger behind each colleague.
		var edges := float(sim.route(G.HOME,cell).size()-1)
		var walk: int = ceili((edges+sim.Builders.GAP*(Plan.crew(kind)-2))*sim.HZ/sim.Builders.PACE)
		var wait := maxi(0,walk-1-Plan.grade(kind)*sim.HZ)
		for i in Plan.seconds(kind)*sim.HZ+wait:
			assert(not b.ready and b.stock == Book.COST[kind],kind)
			assert(Plan.grading(b)==(i<Plan.grade(kind)*sim.HZ),kind)
			if i>=Plan.grade(kind)*sim.HZ and i<Plan.grade(kind)*sim.HZ+wait:
				assert(b.progress==Plan.grade(kind) and sim.status(cell)=="Builders on the road")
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
	for i in 13:
		sim.advance()
	assert(sim.status(plot)=="Levelling the ground" and is_equal_approx(site.progress,1.3))
	site.paused = true
	for i in 31:
		sim.advance()
	assert(is_equal_approx(site.progress,1.3))
	var disk := Disk.new()
	var record := {"version":Disk.VERSION,"center":Vector2.ZERO,"zoom":1.0,"state":sim.s.duplicate(true)}
	assert(disk.migrate(record))
	sim.restore(record.state)
	site = sim.s.sites[plot]
	site.paused = false
	for i in 210:
		sim.advance()
	assert(site.progress==Plan.grade("well") and not site.ready)
	assert(sim.missing(plot)=={"stone":2})
	site.stock.stone = 2
	for i in Plan.assembly("well")*sim.HZ:
		sim.advance()
	assert(site.ready and site.stock.stone==0)
	# Half a former assembly period is still half-built on upgrade.
	sim.begin(144,"race")
	for town in [sim,sim.rival]:
		assert(town.build(plot,"mill")=="")
		town.s.sites[plot].stock = Book.COST.mill.duplicate()
		town.s.sites[plot].progress = 2.0
	record.state = sim.s
	record.version = 2
	assert(disk.migrate(record))
	assert(disk.migrate(record))
	for s in [sim.s,sim.rival.s]:
		assert(is_equal_approx(Plan.built("mill",s.sites[plot].progress),.5))
	print("PASS grading, staged supplies, volume, complexity, all construction clocks and previous games")
	quit()
