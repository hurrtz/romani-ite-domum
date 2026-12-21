extends SceneTree

const Town=preload("voyage.gd")
const Trees=Town.Forester
const G=Town.G
const Disk=preload("../storage/saves.gd")
const Shift=preload("../tests/shift.gd")

func envelope(s:Dictionary) -> Dictionary:
	return {"version":Disk.VERSION,"state":s.duplicate(true),"center":Vector2.ZERO,"zoom":1.0}

func _init() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	var hut:=sim.of_kind("forester")
	var lodge:=sim.of_kind("lodge")
	# The nearest trees stand beside the lodge, where Settlers II spacing
	# leaves only a flag. Follow the woodcutter until a felled plot has
	# room for a house.
	var cut:=-1
	for round_no in 8:
		assert(Shift.until(sim,func():return sim.s.sites[lodge].has("harvest")))
		var tree:int=sim.s.sites[lodge].harvest.tree
		var made:int=sim.s.sites[lodge].output
		assert(Shift.until(sim,func():return sim.s.sites[lodge].output==made+1))
		assert(sim.s.stumps.has(tree) and sim.s.land[tree]=="" and sim.open_land.has(tree))
		if sim.can_build(tree,"house")=="":
			cut=tree
			break
	assert(cut>=0 and sim.road_point(cut))
	var disk:=Disk.new()
	var old:=envelope(sim.s)
	assert(disk.valid(old) and old.state.stumps[cut]==sim.s.tick)
	old.state.land[cut]="tree"
	assert(not disk.valid(old))
	for use in ["road","house","woodland"]:
		var other:=Town.new()
		other.restore(sim.s.duplicate(true))
		match use:
			"road":assert(other.pave(G.at(-3,1),cut)=="")
			"house":assert(other.build(cut,"house")=="")
			"woodland":
				for i in Trees.CLEAR_FOR-1:
					other.advance()
					assert(other.open_land.has(cut) and not other.s.plots.has(cut))
				assert(Shift.until(other,func():return other.s.regrowth.has(cut)))
				assert(other.s.cultivated.has(cut) and not other.s.stumps.has(cut))
				assert(disk.valid(envelope(other.s)))
				continue
		assert(not other.s.stumps.has(cut))
		for i in Trees.CLEAR_FOR*3:
			other.advance()
			assert(other.s.land[cut]=="" and not other.s.plots.has(cut))
		assert(disk.valid(envelope(other.s)))
		if use=="road":assert(other.s.roads.has(cut))
		else:assert(other.s.sites[cut].ready)
	# Plant without stumps or a single manually marked plot. The
	# automatic grove has a limit, even with ample room and time.
	sim.begin(144,"village")
	sim.s.sites[lodge].paused=true
	var b:Dictionary=sim.s.sites[hut]
	assert(Shift.until(sim,func():return b.has("tending")))
	var chosen:int=b.tending.tree
	assert(sim.s.plots.get(chosen)==hut and sim.can_build(chosen,"house")=="Marked for planting")
	assert(sim.s.land[chosen]=="" and sim.s.stumps.is_empty())
	assert(Trees.cancel(sim,chosen)=="")
	assert(sim.open_land.has(chosen))
	assert(Shift.until(sim,func():return b.output==Trees.NEW_GROVE,2400))
	for i in 720:sim.advance()
	assert(sim.s.cultivated.size()==Trees.NEW_GROVE and b.output==Trees.NEW_GROVE)
	assert(sim.open_land.has(chosen))
	b.planting=Trees.Policy.MARKED
	assert(Trees.order(sim,hut,chosen)=="")
	assert(Shift.until(sim,func():return sim.s.land[chosen]=="tree"))
	assert(b.output==Trees.NEW_GROVE+1)
	var record:=envelope(sim.s)
	assert(disk.valid(record))
	record.state.cultivated[G.HOME]=true
	assert(not disk.valid(record))
	print("PASS felled plots accept roads and occupied homes, 45 s grace, V8 clearance, bounded automatic groves and explicit orders")
	quit()
