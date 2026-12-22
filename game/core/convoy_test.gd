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
	# Flags stand two edges apart and a road starts at a flag, so the
	# long lane runs four edges north-west from a flag two edges past
	# the Hall's own. Its middle point is free for a splitting flag.
	var source:=G.at(-7,-6)
	var first:=G.at(-6,-5)
	var next:=G.at(-2,-1)
	assert(town.pave(G.at(0,1),next)=="" and town.pave(next,first)=="")
	s.land[source]=""
	town.put(source,"lodge",true)
	assert(town.front(source)==first)
	for b in s.sites.values():b.paused=true
	s.sites[source].stock.grain=8
	s.sites[G.HOME].stock.mule=3
	s.sites[G.HOME].stock.harness=2
	town.reindex()
	var lane:Dictionary=s.carriers[town.sections.owner[G.edge(first,first+G.SIDE+1)]]
	assert(lane.line.size()==5)
	assert(Trains.capacity(s,lane)==0 and Trains.limit(town,lane.id,1)!="")
	# Settlers II: one donkey on a widened road, also once it is paved.
	for i in 4:
		for tick in Town.Relay.Use.WINDOW:Town.Relay.Use.sample(town,lane,true)
		assert(Trains.capacity(s,lane)==1 and Trains.limit(town,lane.id,2)!="")
		assert(s.paving.is_empty()==(i<3))
	assert(Trains.limit(town,lane.id,1)=="")
	assert(Trains.assigned(lane).size()==1)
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
	var load:=0
	for i in 130:
		Crews.move(sim)
		assert(valid(s) and sim.total_stock().grain==total,str([i,p]))
		# With more on the pile the donkey turns round for it at once.
		if p.runs and (p.job>=0 or not p.has("staff")):break
		if not p.has("staff"):continue
		assert(p.staff.is_empty() and s.people[p.crew[0]].phase=="ready" and p.crew.size()==1 and Trains.travelling(p).size()==1)
		var store:=Store.new(s)
		if p.job>=0:
			if not load:load=Store.manifest(p).size()
			assert(Store.manifest(p).size()==load and store.count(next)==load)
			if not p.loaded:
				assert(store.count(first)==8)
				phases.approach=true
			elif p.wait:
				# One beat for each basket.
				assert(store.count(first)==8-(load/2 if p.wait>1 else load))
				phases.loading=true
			else:
				assert(store.count(first)==8-load)
				if not saved and p.position<1.0:
					saved=s.duplicate(true)
					assert(Trains.limit(sim,p.id,0)=="")
					assert(Trains.assigned(p).size()==1)
					phases.crossing=true
		else:
			assert(p.receipt.loads.size()==load and store.waiting[next].size()==load)
			phases.unloading=true
	assert(phases.size()==4 and saved and p.runs==1,str(phases))
	# A second donkey in the train or among the spares is refused.
	for change in ["duplicate","train"]:
		var corrupt:=saved.duplicate(true)
		var bad:Dictionary=corrupt.carriers[p.id]
		match change:
			"duplicate":bad.spares=[bad.pack]
			"train":bad.train=[bad.pack]
		assert(not valid(corrupt),change)
	for split in [true,false]:
		var town:=Town.new()
		town.restore(saved.duplicate(true))
		if split:assert(town.add_flag(p.line[2])=="")
		else:assert(town.remove_road(next)=="")
		assert(valid(town.s))
		# Wares carried on a removed road are lost with it (Settlers II).
		var kept:int=town.total_stock().grain
		var lost:=total-kept
		assert(lost==0 if split else lost>0)
		var copy:=Town.new()
		copy.restore(bytes_to_var(var_to_bytes(town.s)))
		for i in 1700:
			town.advance()
			copy.advance()
			if i%10==0:assert(valid(town.s) and town.total_stock().grain==kept,str([split,i]))
			if not town.s.freight and (split or town.s.mules.all(func(m):return m.phase=="idle")):break
		assert(copy.s==town.s and town.s.deliveries==8-lost and not town.closing and town.amount(G.HOME,"grain")==kept)
		if not split:assert(town.s.mules.all(func(m):return m.phase=="idle"))
	for i in 900:sim.advance()
	assert(s.mules.all(func(m):return m.phase=="idle") and s.deliveries==8 and valid(s))
	print("PASS one donkey on a widened and a paved road, real loads, two-beat transfers, split, limit, cut, replay and conservation")
	quit()
