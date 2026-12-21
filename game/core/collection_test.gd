extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G
const Disk = preload("../storage/saves.gd")

# Keep log orders coming while just one place at a time opens up.
# Every stone must leave the rack physically before production resumes.
func quarry() -> void:
	var sim:=Sim.new()
	sim.begin(144,"shore")
	var s:=sim.s
	for b in s.sites.values():b.paused=true
	# Extend the shore street west with flags two edges apart. The quarry
	# and five kilns stand a point apart around its flags.
	assert(sim.pave(G.at(0,1),G.at(-4,1))=="")
	assert(sim.add_flag(G.at(-2,1))=="")
	var cutter:=G.at(-3,0)
	sim.put(cutter,"quarry",true)
	s.sites[cutter].stock.stone=sim.LOCAL_LIMIT
	s.sites[cutter].paused=true
	var shops:=[]
	for p in [[-5,0],[-4,2],[-2,2],[0,2],[2,0]]:
		var cell:=G.at(p[0],p[1])
		sim.put(cell,"kiln",true)
		assert(s.markers.has(cell+s.sites[cell].facing))
		shops.append(cell)
	sim.reindex()
	s.sites[G.HOME].stock.log=180
	var initial:=sim.amount(G.HOME,"stone")
	assert(sim.rack_full(cutter)=="stone")
	sim.dispatch()
	assert(s.freight.size()==sim.manifest_limit() and sim.available(cutter,"stone")==sim.LOCAL_LIMIT)
	var booked:=false
	for i in 3600:
		for cell in shops:s.sites[cell].stock.log=0
		sim.advance()
		if not booked and sim.incoming(G.HOME,"stone"):
			assert(sim.rack_full(cutter)=="stone" and s.next_collection==s.serial+3)
			var save:={"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}
			assert(Disk.new().valid(save))
			booked=true
		if sim.amount(G.HOME,"stone")==initial+sim.LOCAL_LIMIT:break
	assert(booked and not sim.amount(cutter,"stone") and not sim.rack_full(cutter))
	assert(sim.amount(G.HOME,"stone")==initial+sim.LOCAL_LIMIT and sim.amount(G.HOME,"log")>0)

func _init() -> void:
	quarry()
	var sim := Sim.new()
	sim.begin(144,"shore")
	assert(sim.pave(G.at(0,1),G.at(-4,1))=="")
	assert(sim.add_flag(G.at(-2,1))=="")
	var sources := []
	# More than one full manifest at the first two workshops. Force
	# contention while keeping construction and normal demand out.
	for pos in [[-3,0,"lodge"],[-2,2,"saw"],[0,2,"oven"],[2,0,"joiner"]]:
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
