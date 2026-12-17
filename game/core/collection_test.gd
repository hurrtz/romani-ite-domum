extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G
const Disk = preload("../storage/saves.gd")

func _init() -> void:
	var sim := Sim.new()
	sim.begin(144,"shore")
	assert(sim.pave(G.at(-3,1),G.at(0,1))=="")
	assert(sim.pave(G.at(0,1),G.at(2,1))=="")
	for x in [-2,-1]: assert(sim.add_flag(G.at(x,1))=="")
	var sources := []
	# More than one full manifest at the first two workshops. Force
	# contention while keeping construction and normal demand out.
	for pos in [[-3,0,"lodge"],[-2,2,"saw"],[-1,2,"oven"],[2,0,"joiner"]]:
		var cell := G.at(pos[0],pos[1])
		sim.put(cell,pos[2],true)
		sources.append(cell)
		sim.s.sites[cell].paused = true
		sim.s.sites[cell].stock[sim.Book.RECIPES[pos[2]].out] = 18
	sim.reindex()
	# Isolate 72 workshop exports from the terrace’s ordinary meal orders.
	sim.s.sites[sim.of_kind("terrace")].paused=true
	var arrivals := {}
	var first := 0
	var replay := Sim.new()
	for i in 3700:
		sim.advance()
		if i==4:
			assert(sim.s.freight.size()==7 and sim.s.last_supplier==sources[0])
			assert(Disk.new().valid({"version":Disk.VERSION,"state":sim.s,"center":Vector2.ZERO,"zoom":1.0}))
			replay.restore(sim.s.duplicate(true))
		for q in sim.s.freight.values():
			arrivals[q.from] = true
		if not first and arrivals.size()==4:
			first = sim.s.deliveries
		if sim.s.deliveries==72:
			break
	assert(first>0 and first<=7, "Newer suppliers kept waiting behind a full queue")
	assert(sim.s.deliveries==72 and sim.total_stock().furniture==18)
	while replay.s.tick<sim.s.tick:
		replay.advance()
	assert(sim.s==replay.s)
	print("PASS four workshops collected within %d deliveries, 72 goods complete, order persisted" % first)
	quit()
