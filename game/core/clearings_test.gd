extends SceneTree

const Town=preload("voyage.gd")
const Trees=Town.Forester
const G=Town.G
const Disk=preload("../storage/saves.gd")
const Shift=preload("../tests/shift.gd")
const Modest = preload("../tests/modest.gd")

func envelope(s:Dictionary) -> Dictionary:
	return {"version":Disk.VERSION,"state":s.duplicate(true),"center":Vector2.ZERO,"zoom":1.0}

# A road from a standing flag across this point to a new flag beyond it.
func crossing(town,cell:int) -> Array:
	for on in G.FAN:
		if town.flag_issue(cell+on)!="":continue
		for flag in town.s.markers:
			if G.hops(flag,cell)>5:continue
			var way:Array=town.plan_road(flag,cell)
			if way.size()<2 or way.has(cell+on):continue
			way.append(cell+on)
			if town.Streets.warning(town,way)=="":return way
	return []

func _init() -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	Modest.shrink(sim)
	var hut:=sim.of_kind("forester")
	var lodge:=sim.of_kind("lodge")
	# The nearest trees stand beside the lodge, where Settlers II spacing
	# leaves only a flag. Follow the woodcutter until a felled plot has
	# room for a small building (no homes in Settlers II).
	var cut:=-1
	for round_no in 12:
		assert(Shift.until(sim,func():return sim.s.sites[lodge].has("harvest")))
		var tree:int=sim.s.sites[lodge].harvest.tree
		var made:int=sim.s.sites[lodge].output
		assert(Shift.until(sim,func():return sim.s.sites[lodge].output==made+1))
		assert(sim.s.stumps.has(tree) and sim.s.land[tree]=="" and sim.open_land.has(tree))
		if sim.can_build(tree,"well")=="" and not crossing(sim,tree).is_empty():
			cut=tree
			break
	assert(cut>=0 and sim.road_point(cut))
	var disk:=Disk.new()
	var old:=envelope(sim.s)
	assert(disk.valid(old) and old.state.stumps[cut]==sim.s.tick)
	old.state.land[cut]="tree"
	assert(not disk.valid(old))
	for use in ["road","well","meadow"]:
		var other:=Town.new()
		other.restore(sim.s.duplicate(true))
		match use:
			"road":
				# Lead the road across the stump to a new flag beyond.
				var way:=crossing(other,cut)
				assert(way and other.lay_road(way)=="",str([G.offset(cut),way]))
			"well":assert(other.build(cut,"well")=="")
			"meadow":
				# A stump is ordinary meadow: no grace period, no claim.
				other.s.sites[hut].paused=true
				for i in 300:
					other.advance()
					assert(other.open_land.has(cut) and other.s.land[cut]=="")
				assert(other.can_build(cut,"well")=="" or other.can_build(cut,"well")=="Wait for the worker to return")
				assert(disk.valid(envelope(other.s)))
				continue
		assert(not other.s.stumps.has(cut))
		for i in 300:
			other.advance()
			assert(other.s.land[cut]=="")
		assert(disk.valid(envelope(other.s)))
		if use=="road":assert(other.s.roads.has(cut))
		else:assert(Shift.until(other,func():return other.s.sites[cut].ready))
	# The forester keeps planting free meadow, one sapling per point,
	# without stumps and without any marked plot.
	sim.begin(144,"village")
	Modest.shrink(sim)
	sim.s.sites[lodge].paused=true
	var b:Dictionary=sim.s.sites[hut]
	assert(Shift.until(sim,func():return b.output==4,2400))
	assert(sim.s.stumps.is_empty() and sim.s.regrowth.size()>=4)
	for plot in sim.s.regrowth:
		assert(sim.s.land[plot]=="tree" and G.hops(hut,plot)<=sim.Trails.REACH.forester)
	var record:=envelope(sim.s)
	assert(disk.valid(record))
	record.state.regrowth[G.HOME]=0
	assert(not disk.valid(record))
	print("PASS felled plots accept roads and small buildings, stumps are plain meadow, the forester keeps planting free points")
	quit()
