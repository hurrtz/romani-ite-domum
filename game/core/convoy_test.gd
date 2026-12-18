extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const Trains=Town.PackTrains
const Store=Town.Relay.FlagStore
const Disk=preload("../storage/saves.gd")
const Crews=preload("../tests/crews.gd")

func valid(s:Dictionary) -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0})

static func setup(town) -> Dictionary:
	town.begin(144,"shore")
	var s:Dictionary=town.s
	var source:=G.at(-4,0)
	var first:=G.at(-4,1)
	var next:=G.at(-1,1)
	assert(town.pave(first,next)=="" and town.pave(next,G.at(0,1))=="")
	s.land[source]=""
	town.put(source,"lodge",true)
	for b in s.sites.values():b.paused=true
	s.sites[source].stock.grain=8
	s.sites[G.HOME].stock.mule=3
	s.sites[G.HOME].stock.harness=2
	town.reindex()
	var lane:Dictionary=s.carriers[town.sections.owner[G.edge(first,first+1)]]
	assert(Trains.capacity(s,lane)==0 and Trains.limit(town,lane.id,1)!="")
	for i in Town.Relay.PAVE:
		var q:={"path":lane.line,"cursor":0}
		for step in lane.line.size()-1:town.Relay.pass_edge(town,q)
		var stage:=0 if i+1<Town.Relay.REINFORCE else (1 if i+1<Town.Relay.PAVE else 3)
		assert(Trains.capacity(s,lane)==stage)
		if stage==1:assert(Trains.limit(town,lane.id,2)!="" and not s.paving)
	assert(Trains.limit(town,lane.id,3)=="")
	assert(Trains.assigned(lane).size()==3)
	for id in Trains.assigned(lane):
		var animal:Dictionary=s.mules[id]
		assert(animal.phase=="out" and animal.path.front()==G.HOME and animal.path.back()==town.Posts.station(lane))
	Crews.post(town,lane)
	for i in 145:Crews.move(town)
	assert(lane.mule and lane.crew.size()==1)
	for i in 8:
		var key:int=s.serial
		town.request(source,G.HOME,"grain")
		var q:Dictionary=s.freight[key]
		town.Relay.pickup(s,q)
		town.Relay.pass_edge(town,q)
		town.Relay.unload(s,key)
	assert(Store.new(s).count(first)==8)
	return lane

func _init() -> void:
	var sim:=Town.new()
	var p:=setup(sim)
	var s:=sim.s
	var first:int=p.line.front()
	var next:int=p.line.back()
	var total:int=sim.total_stock().grain
	var phases:={}
	var saved:={}
	for i in 130:
		Crews.move(sim)
		assert(valid(s) and sim.total_stock().grain==total,str([i,p]))
		if not p.has("staff"):
			if p.runs:break
			continue
		assert(p.staff==p.crew and p.crew.size()==1 and Trains.travelling(p).size()==3)
		var store:=Store.new(s)
		assert(store.count(next)==6)
		if p.job>=0:
			assert(Store.manifest(p).size()==6)
			if not p.loaded:
				assert(store.count(first)==8)
				phases.approach=true
			elif p.wait:
				assert(store.count(first)==5)
				phases.loading=true
			else:
				assert(store.count(first)==2)
				if not saved and p.position<1.0:
					saved=s.duplicate(true)
					assert(Trains.limit(sim,p.id,0)=="")
					assert(Trains.assigned(p).size()==3)
					phases.crossing=true
		else:
			assert(p.receipt.loads.size()==6 and store.waiting[next].size()==6)
			phases.unloading=true
	assert(phases.size()==4 and saved and p.runs==1,str(phases))
	for change in ["duplicate","oversize","missing","extra"]:
		var corrupt:=saved.duplicate(true)
		var bad:Dictionary=corrupt.carriers[p.id]
		match change:
			"duplicate":bad.spares[0]=bad.pack
			"oversize":bad.bales.append(bad.job)
			"missing":bad.train.pop_back()
			"extra":bad.bales[0]=bad.extra
		assert(not valid(corrupt),change)
	for split in [true,false]:
		var town:=Town.new()
		town.restore(saved.duplicate(true))
		if split:assert(town.add_flag(first+1)=="")
		else:assert(town.remove_road(next)=="")
		assert(valid(town.s))
		var copy:=Town.new()
		copy.restore(bytes_to_var(var_to_bytes(town.s)))
		for i in 1700:
			town.advance()
			copy.advance()
			if i%10==0:assert(valid(town.s) and town.total_stock().grain==total,str([split,i]))
			if not town.s.freight and not town.closing:break
		assert(copy.s==town.s and town.s.deliveries==8 and not town.closing and town.amount(G.HOME,"grain")==total)
		if not split:assert(town.s.mules.all(func(m):return m.phase=="idle"))
	for i in 900:sim.advance()
	assert(s.mules.all(func(m):return m.phase=="idle") and s.deliveries==8 and valid(s))
	print("PASS three traffic tiers, six real loads on three mules, two-beat transfers, split, limit, cut, replay and conservation")
	quit()
