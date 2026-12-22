extends SceneTree

const Sim = preload("voyage.gd")
const G = Sim.G
const Disk = preload("../storage/saves.gd")

func valid(s: Dictionary) -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0})

func _init() -> void:
	var sim := Sim.new()
	sim.begin(144,"shore")
	# Both stores share the flag at the end of a five-edge street. The
	# scouting tower later uses a flag two edges from them and three from
	# the Hall (no homes under Settlers II rules).
	var bin := G.at(-4,2)
	var other := G.at(-5,0)
	var site := G.at(-3,0)
	assert(sim.pave(G.at(0,1),G.at(-5,1))=="")
	sim.put(bin,"store",true,true,-G.SIDE-1)
	sim.put(other,"store",true,true,G.SIDE)
	sim.reindex()
	var s := sim.s
	s.sites[G.HOME].stock = {"board":10,"stone":12}
	assert(sim.provision(G.HOME,"board")!="")
	assert(sim.provision(bin,"nothing")!="")
	assert(sim.provision(bin,"board")=="")
	assert(sim.provision(other,"board")=="")
	for i in 1600:
		sim.advance()
		for q in s.freight.values():
			assert(q.from==G.HOME)
	assert(sim.amount(bin,"board")==8 and sim.amount(other,"board")==2)
	assert(s.deliveries==10 and s.freight.is_empty() and valid(s))
	# Even if the Hall has stock, supply a nearby site from the closer bin.
	s.sites[G.HOME].stock.board = 4
	assert(sim.add_flag(G.at(-3,1))=="")
	assert(sim.build(site,"lookout")=="")
	assert(sim.source_for(site,"board")==bin)
	sim.dispatch()
	assert(sim.stock_report("board").booked==8 and sim.stock_report("stone").booked==2)
	s.sites[other].paused = true
	assert(sim.provision(bin,"stone")=="")
	assert(valid(s))
	var copy := Sim.new()
	copy.restore(s.duplicate(true))
	for i in 2400:
		copy.advance()
		sim.advance()
		if i%30==0:
			assert(valid(s))
	assert(copy.s==s and s.sites[site].ready)
	assert(sim.amount(bin,"stone")==8 and sim.amount(bin,"board")==0)
	assert(sim.amount(other,"board")==6 and sim.amount(G.HOME,"board")==4)
	assert(sim.total_stock().stone==10 and sim.total_stock().board==10)
	assert(sim.provision(bin,"")=="")
	for i in 1600:
		sim.advance()
	assert(sim.amount(G.HOME,"stone")==10 and sim.amount(bin,"stone")==0 and valid(s))
	s.sites[other].stocking = "bogus"
	assert(not valid(s))
	print("PASS local supply, no cycling between stores, change with goods on the road, pause and clear")
	quit()
