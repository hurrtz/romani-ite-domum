extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const Ore=Town.Geology
const Shift=preload("../tests/shift.gd")
const Disk=preload("../storage/saves.gd")

func valid(s:Dictionary) -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.})

# RttR figures/nofMiner.cpp: each shift takes its ore from the nearest
# point within two that still holds it; the mine stops when none is left.
func exhaust(kind:String) -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	var cell:=mine_plot(sim,kind)
	var s:=sim.s
	var b:Dictionary=s.sites[cell]
	var initial:=Ore.left(s,cell)
	var recipe:Dictionary=Town.Book.RECIPES[kind]
	var product:String=recipe.out
	assert(initial>=recipe.units and initial<=Ore.UNITS*19)
	assert(valid(s))
	# Keep this bench supplied and drain each finished batch. Never debit a
	# tick of walking, a partial batch, an interrupted job or a full rack.
	var shifts:=0
	while Ore.left(s,cell):
		var before:=Ore.left(s,cell)
		b.stock=recipe.needs.duplicate()
		sim.work(cell)
		assert(b.progress>0. and Ore.left(s,cell)==before)
		b.paused=true
		var clock:float=b.progress
		sim.work(cell)
		assert(clock==b.progress and Ore.left(s,cell)==before)
		b.paused=false
		if shifts==1:
			var loaded:Dictionary=bytes_to_var(var_to_bytes(s))
			assert(valid(loaded))
			var other:=Town.new()
			other.restore(loaded)
			assert(Ore.left(loaded,cell)==before)
			loaded=other.s
			other.work(cell)
			sim.work(cell)
			assert(loaded==s)
		# The miner takes each piece out before the next. Here it is simply
		# taken from their hands.
		var made:int=b.output
		for step in 300:
			if not b.progress:break
			if b.has("errand"):
				b.stock[b.errand.good]-=1
				b.erase("errand")
			sim.work(cell)
		assert(b.progress==0 and b.output==made+recipe.units)
		b.erase("errand")
		assert(Ore.left(s,cell)==maxi(0,before-recipe.units))
		b.stock[product]=0
		shifts+=1
	assert(shifts==ceili(initial/float(recipe.units)))
	assert(valid(s) and sim.status(cell)=="Seam depleted")
	assert(sim.needs(b).is_empty() and not sim.producing(cell))
	# Settlers II: the miner stays in a worked-out mine until it is removed.
	assert(sim.Assignments.needed(sim,cell,b))
	assert(s.reports.filter(func(r):return r.message.contains(Ore.LABEL[kind]+" worked out")).size()==1)
	for i in 25:sim.advance()
	assert(b.has("crew") and not s.freight.values().any(func(q):return q.to==cell))
	assert(sim.retire(cell)=="")
	assert(Shift.until(sim,func():return not s.sites.has(cell) and not s.get("burns",{}).has(cell)))
	# Mountain ground takes only mines, worked out or not (Settlers II).
	assert(Ore.left(s,cell)==0 and sim.can_build(cell,kind,false)=="")
	assert(sim.can_build(cell,"well",false).begins_with("Mountain ground"))
	print("PASS %s, %d ore within two points, interrupted shifts, restored reserves, no deliveries after exhaustion"%[kind,initial])

# Stage the mine on the nearest open mountain point with its ore in reach.
func mine_plot(town,kind:String) -> int:
	for plot in G.near(G.HOME,9.5):
		if not town.veins.has(plot) or Ore.left(town.s,plot,kind)<4:continue
		if town.can_build(plot,kind,true,0):continue
		assert(town.build(plot,kind,true,0)=="")
		var site:Dictionary=town.s.sites[plot]
		site.ready=true
		site.stock=town.needs(site).duplicate()
		town.reindex()
		Shift.staff(town,plot)
		return plot
	assert(false,kind+" plot missing")
	return -1

func _init() -> void:
	for kind in Ore.MINES:exhaust(kind)
	quit()
