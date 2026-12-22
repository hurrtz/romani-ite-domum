extends SceneTree

const G = preload("../core/grid.gd")
const Sim = preload("../core/voyage.gd")
const Disk = preload("saves.gd")
const Modest = preload("../tests/modest.gd")

func valid(s: Dictionary) -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0})

func _init() -> void:
	var sim := Sim.new()
	sim.begin(144,"shore")
	Modest.shrink(sim,true)
	var source := G.at(-3,0)
	assert(sim.add_flag(G.at(-3,1))=="")
	assert(sim.pave(G.at(-3,1),G.at(0,1))=="")
	sim.put(source,"lodge",true)
	for b in sim.s.sites.values(): b.paused=true
	sim.s.sites[source].stock = {"log":29}
	sim.reindex()
	# The street has earned its traffic upgrade, so as in Settlers II one
	# donkey works it beside the carrier and a receipt holds two parcels.
	for key in sim.sections.owner:sim.s.fortified[key]=true
	var captured := {}
	var counter := 0
	var last := {}
	for tick in 3400:
		sim.advance()
		assert(sim.total_stock().log==32)
		for p in sim.s.carriers:
			assert(p.has("receipt")==bool(p.runs))
			assert(p.has("hitched")==p.mule)
			assert(p.has("called")==bool(p.job>=0))
			if not p.runs or p.receipt.tick!=sim.s.tick:
				continue
			assert(p.wait==Sim.Relay.RELEASE_TICKS+Sim.Relay.unloading_gap(p.receipt) and p.job<0)
			assert(last.get(p.badge,-1)<p.receipt.tick)
			last[p.badge] = p.receipt.tick
			for item in p.receipt.loads:
				assert(item.good=="log" and item.from=="lodge" and item.to=="hall")
				counter += 1
			if p.receipt.loads.size()>1 and captured.is_empty():
				captured = sim.s.duplicate(true)
		if sim.s.deliveries==29: break
	assert(counter==29*2 and sim.s.deliveries==29)
	assert(not captured.is_empty() and valid(captured))
	var restored := Sim.new()
	restored.restore(captured.duplicate(true))
	while restored.s.tick<sim.s.tick:
		restored.advance()
	assert(sim.s==restored.s)
	# The receipt protects both parcels while the crew finishes setting down.
	# Inactive historical receipts remain optional.
	var legacy := captured.duplicate(true)
	for p in legacy.carriers:
		if not p.has("staff"):
			p.erase("receipt")
	assert(valid(legacy))
	restored.restore(legacy)
	while restored.s.tick<sim.s.tick:
		restored.advance()
	assert(restored.s.deliveries==29 and restored.total_stock()==sim.total_stock())
	var tampered := captured.duplicate(true)
	var p: Dictionary = tampered.carriers.filter(func(c):return c.get("receipt",{}).get("loads",[]).size()==2).front()
	for field in ["called","hitched"]:
		p[field] = captured.tick+1
		assert(not valid(tampered))
		p.erase(field)
	for change in [{"tick":-1},{"mule":false},{"loads":[]},{"loads":[12]}]:
		var receipt: Dictionary = p.receipt
		p.receipt = receipt.merged(change,true)
		assert(not valid(tampered))
		p.receipt = receipt
	for change in [{"good":"magic"},{"from":0},{"to":"not a trade"},{"order":p.receipt.loads[1].order}]:
		var first: Dictionary = p.receipt.loads[0]
		p.receipt.loads[0] = first.merged(change,true)
		assert(not valid(tampered))
		p.receipt.loads[0] = first
	assert(valid(tampered))
	print("PASS 58 crew receipts, paired loads, preserved receipts, malformed data and receipt-free resume")
	quit()
