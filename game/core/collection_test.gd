extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G
const Disk = preload("../storage/saves.gd")

# Settlers II puts no cap on goods in transit. An unstaffed quarry's
# stones all go to the Hall while five kilns keep ordering logs, and every
# stone leaves the rack physically before it counts as gone.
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
	assert(s.freight.size()<sim.manifest_limit() and sim.incoming(G.HOME,"stone")==sim.LOCAL_LIMIT)
	var booked:=false
	for i in 3600:
		for cell in shops:s.sites[cell].stock.log=0
		sim.advance()
		if not booked and sim.incoming(G.HOME,"stone"):
			assert(sim.rack_full(cutter)=="stone")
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
	# Four unstaffed workshops with 18 goods each; keep construction and
	# normal demand out.
	for pos in [[-3,0,"lodge"],[-2,2,"saw"],[0,2,"oven"],[2,0,"joiner"]]:
		var cell := G.at(pos[0],pos[1])
		sim.put(cell,pos[2],true)
		sources.append(cell)
		sim.s.sites[cell].paused = true
		sim.s.sites[cell].stock[sim.Book.RECIPES[pos[2]].out] = 18
	sim.reindex()
	var arrivals := {}
	var first := 0
	var replay := Sim.new()
	for i in 3700:
		sim.advance()
		if i==4:
			assert(sim.s.freight.size()>=72-sim.s.deliveries)
			assert(Disk.new().valid({"version":Disk.VERSION,"state":sim.s,"center":Vector2.ZERO,"zoom":1.0}))
			replay.restore(sim.s.duplicate(true))
		for q in sim.s.freight.values():
			arrivals[q.from] = true
		if not first and arrivals.size()==4:
			first = sim.s.deliveries
		if sim.s.deliveries==72:
			break
	# Without a cap every workshop is booked at once.
	assert(first>=0 and first<=7, "Newer suppliers kept waiting")
	assert(sim.s.deliveries==72 and sim.total_stock().furniture==18)
	while replay.s.tick<sim.s.tick:
		replay.advance()
	assert(sim.s==replay.s)
	print("PASS a full quarry rack drains to the Hall, four workshops collected within %d deliveries, 72 goods complete, order persisted" % first)
	quit()
