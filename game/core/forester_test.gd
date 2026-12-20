extends SceneTree

const Sim = preload("voyage.gd")
const Trees = Sim.Forester
const Shift = preload("../tests/shift.gd")
const Wood = Sim.Woodland
const G = Sim.G
const Saves = preload("../storage/saves.gd")

func envelope(s: Dictionary) -> Dictionary:
	return {"version":Saves.VERSION,"center":Vector2.ZERO,"zoom":1.0,"state":s.duplicate(true)}

func _init() -> void:
	var sim := Sim.new()
	sim.begin(144,"shore")
	var spot := G.at(-2,1)
	var plot := G.at(-2,0)
	var other := G.at(-1,-1)
	sim.s.sites[G.HOME].stock.clear()
	for tree in sim.s.land:
		if sim.s.land[tree]=="tree":
			sim.s.land[tree]=""
	sim.reindex()
	assert(sim.can_build(other,"lodge").begins_with("Needs a walk"))
	assert(sim.build(spot,"forester")=="")
	assert(Trees.order(sim,spot,plot)!="")
	assert(Shift.until(sim,func():return sim.count("forester")==1))
	assert(sim.count("forester")==1)
	assert(Trees.order(sim,spot,G.HOME)!="")
	assert(Trees.order(sim,spot,G.at(4,1))!="")
	var natural_veins:=sim.veins
	sim.veins=sim.open_land.duplicate()
	assert(Trees.order(sim,spot,plot).contains("mineral"))
	assert(Trees.choose(sim,spot).is_empty())
	sim.veins=natural_veins
	var automatic:=Trees.choose(sim,spot)
	assert(automatic)
	for d in G.ROADS:assert(not sim.s.sites.has(automatic.back()+d))
	var land:=sim.open_land
	sim.open_land={plot:true}
	assert(Trees.choose(sim,spot).is_empty())
	sim.open_land=land
	assert(Trees.order(sim,spot,plot)=="")
	assert(Trees.order(sim,spot,plot)!="")
	assert(not sim.road_point(plot) and sim.can_build(plot,"house")=="Marked for planting")
	var b: Dictionary = sim.s.sites[spot]
	var seen := {}
	var disk := Saves.new()
	var copy := Sim.new()
	for i in 600:
		sim.advance()
		if not b.has("tending"):
			continue
		var stage := Trees.phase(b.tending,b.progress)
		if seen.has(stage):
			continue
		seen[stage] = true
		var record := envelope(sim.s)
		assert(disk.valid(record))
		copy.restore(record.state.duplicate(true))
		if stage==Trees.Phase.DIG:
			assert(Trees.cancel(copy,plot)=="")
			assert(copy.s.land[plot]=="" and copy.open_land.has(plot))
			assert(not copy.s.sites[spot].has("tending"))
			copy.restore(sim.s.duplicate(true))
			assert(copy.retire(spot)=="")
			assert(not copy.s.plots.has(plot))
			copy.restore(sim.s.duplicate(true))
			var elapsed: float = b.progress
			b.paused = true
			for n in 40:
				sim.advance()
			assert(b.progress==elapsed and sim.s.land[plot]=="")
			b.paused = false
			copy.restore(sim.s.duplicate(true))
			record.state.sites[spot].tending.tree = G.HOME
			assert(not disk.valid(record))
		if stage==Trees.Phase.WATER:
			assert(b.output==1 and plot in sim.s.regrowth)
			assert(Trees.cancel(sim,plot)!="")
		for n in 3:
			sim.advance()
			copy.advance()
			assert(sim.s==copy.s)
	assert(seen.size()==5 and sim.s.land[plot]=="tree")
	for i in Wood.REGROW:
		sim.advance()
	assert(not sim.s.regrowth.has(plot))
	# A fresh planting pays for a new supply even after imports run out.
	assert(sim.build(other,"lodge")=="")
	for i in 950:
		sim.advance()
	assert(sim.total_stock().log>0 and sim.s.sites[other].output>0 and b.output>=2)
	var two := Sim.new()
	two.begin(144,"village")
	var original := two.of_kind("forester")
	two.s.sites[two.of_kind("lodge")].paused = true
	two.s.sites[original].paused=true
	spot = G.at(-2,2)
	assert(two.build(spot,"forester")=="")
	assert(Shift.until(two,func():return two.count("forester")==2))
	var first := G.at(-3,-1)
	var second := G.at(-4,0)
	two.s.sites[original].paused=false
	for tree in [first,second]:
		two.s.stumps[tree]=0
		two.s.land[tree]=""
	two.refresh_land()
	two.s.sites[spot].planting=Trees.Policy.MARKED
	assert(Trees.order(two,spot,plot)=="")
	assert(Shift.until(two,func():
		return two.s.sites[spot].has("tending") and two.s.sites[original].has("tending"),300))
	assert(two.s.sites[spot].tending.tree==plot)
	assert(two.s.sites[original].tending.tree==second)
	var service:=Trees.coverage(two,[first,second])
	assert(service.hut==original and service.total==2 and service.active==2 and service.covered==2)
	assert(Trees.coverage(two,[plot]).hut==spot)
	assert(Trees.order(two,original,first)=="")
	two.s.sites[original].planting=Trees.Policy.MARKED
	two.s.sites[original].paused=true
	assert(Trees.coverage(two,[second]).hut==spot)
	two.s.sites[original].paused=false
	assert(Shift.until(two,func():return two.s.stumps.is_empty()))
	assert(two.s.stumps.is_empty())
	assert(two.s.sites[spot].output+two.s.sites[original].output==3)
	var before := envelope(two.s)
	before.version = 3
	before.state.erase("stumps")
	before.state.erase("plots")
	var young: Dictionary = before.state.regrowth.duplicate()
	assert(not young.is_empty())
	assert(disk.migrate(before) and before.state.regrowth==young)
	assert(before.state.stumps.is_empty() and before.state.plots.is_empty())
	print("PASS free planting at zero stock, five phases, exact reload, competition, cancellation and V3 saplings")
	quit()
