extends SceneTree

const Sim = preload("voyage.gd")
const Trees = Sim.Forester
const Shift = preload("../tests/shift.gd")
const Wood = Sim.Woodland
const Trails = preload("trails.gd")
const G = Sim.G
const Saves = preload("../storage/saves.gd")

func envelope(s: Dictionary) -> Dictionary:
	return {"version":Saves.VERSION,"center":Vector2.ZERO,"zoom":1.0,"state":s.duplicate(true)}

func _init() -> void:
	var sim := Sim.new()
	sim.begin(144,"shore")
	var spot := G.at(-2,1)
	var other := G.at(-3,-2)
	sim.s.sites[G.HOME].stock={"board":30,"stone":30}
	for tree in sim.s.land:
		if sim.s.land[tree]=="tree":
			sim.s.land[tree]=""
	sim.reindex()
	# Settlers II: a woodcutter may stand anywhere, trees or not.
	assert(sim.can_build(other,"lodge")=="")
	assert(sim.build(spot,"forester")=="")
	assert(Shift.until(sim,func():return sim.count("forester")==1))
	# Points on veins are not planted; every other free meadow point
	# within six edges without a building beside it is.
	var natural_veins:=sim.veins
	sim.veins=sim.open_land.duplicate()
	assert(Trees.choose(sim,spot).is_empty())
	sim.veins=natural_veins
	var picks:={}
	for i in 40:
		sim.s.tick+=1
		var automatic:=Trees.choose(sim,spot)
		assert(automatic.front()==spot and G.hops(spot,automatic.back())<=Trails.REACH.forester)
		for d in G.STEPS:assert(not sim.s.sites.has(automatic.back()+d))
		assert(not sim.s.roads.has(automatic.back()) and sim.s.land[automatic.back()]=="")
		picks[automatic.back()]=true
	# Random among the nearest two rings with a free point.
	assert(picks.size()>3)
	var ring:=G.hops(spot,picks.keys()[0])
	for p in picks:assert(absi(G.hops(spot,p)-ring)<=1)
	var b: Dictionary = sim.s.sites[spot]
	var seen := {}
	var disk := Saves.new()
	var copy := Sim.new()
	var plot:=-1
	for i in 900:
		sim.advance()
		if not b.has("tending"):
			continue
		plot=b.tending.tree
		var stage := Trees.phase(b.tending,b.progress)
		if seen.has(stage):
			continue
		seen[stage] = true
		var record := envelope(sim.s)
		assert(disk.valid(record))
		copy.restore(record.state.duplicate(true))
		if stage==Trees.Phase.DIG:
			copy.restore(sim.s.duplicate(true))
			assert(copy.retire(spot)=="")
			assert(copy.s.land[plot]=="")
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
		for n in 3:
			sim.advance()
			copy.advance()
			assert(sim.s==copy.s)
		if seen.size()==5:break
	assert(seen.size()==5 and sim.s.land[plot]=="tree")
	# He rests 304 GF before the next walk out.
	assert(Shift.until(sim,func():return not b.has("tending")))
	assert(b.rest_until-sim.s.tick<=Trails.ticks(Trails.REST_GF.forester) and b.rest_until>=sim.s.tick-1)
	for i in Wood.REGROW:
		sim.advance()
	assert(not sim.s.regrowth.has(plot))
	# A fresh planting pays for a new supply even after imports run out.
	if sim.can_build(other,"lodge")!="":
		for n in Trails.rings(spot,4)[3]+Trails.rings(spot,4)[4]:
			if sim.can_build(n,"lodge")=="":
				other=n
				break
	sim.s.sites[G.HOME].stock.board=2
	assert(sim.build(other,"lodge")=="")
	for i in 1500:
		sim.advance()
	assert(sim.s.sites[other].output>0 and b.output>=2)
	# A point that is taken while he walks out stays as it is.
	var two := Sim.new()
	two.begin(144,"village")
	var hut := two.of_kind("forester")
	two.s.sites[two.of_kind("lodge")].paused = true
	var c: Dictionary = two.s.sites[hut]
	assert(Shift.until(two,func():return c.has("tending")))
	var target:int=c.tending.tree
	two.s.land[target]="rock"
	var planted:int=c.output
	assert(Shift.until(two,func():return not c.has("tending")))
	assert(c.output==planted and two.s.land[target]=="rock" and not two.s.regrowth.has(target))
	# Two foresters never pick the same point.
	two.s.land[target]=""
	two.refresh_land()
	var second := G.at(-2,-1)
	assert(two.build(second,"forester")=="")
	assert(Shift.until(two,func():return two.count("forester")==2))
	assert(Shift.until(two,func():
		return two.s.sites[second].has("tending") and c.has("tending"),900))
	assert(two.s.sites[second].tending.tree!=c.tending.tree)
	var before := envelope(two.s)
	assert(disk.valid(before) and not before.state.has("plots"))
	print("PASS forester plants random free meadow within six, rests, five phases, exact reload, competition and saved saplings")
	quit()
