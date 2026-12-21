extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const Ore=Town.Geology
const Shift=preload("../tests/shift.gd")
const Disk=preload("../storage/saves.gd")

func valid(s:Dictionary) -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.})

func exhaust(kind:String) -> void:
	var sim:=Town.new()
	sim.begin(144,"village")
	var cell:=mine_plot(sim,kind)
	var s:=sim.s
	var b:Dictionary=s.sites[cell]
	var initial:=Ore.left(s,cell)
	var recipe:Dictionary=Town.Book.RECIPES[kind]
	var product:String=recipe.out
	assert(s.assays[cell]==kind and initial>=80 and initial<=112 and initial%recipe.units==0)
	assert(valid(s))
	# Keep this bench supplied and drain each finished pair. Use actual
	# production steps with the miner who walked here. Never debit a tick
	# of walking, a partial batch, an interrupted job or a full rack.
	for n in range(0,initial,recipe.units):
		b.stock=recipe.needs.duplicate()
		sim.work(cell)
		assert(b.progress>0. and Ore.left(s,cell)==initial-n)
		b.paused=true
		var clock:float=b.progress
		sim.work(cell)
		assert(clock==b.progress and Ore.left(s,cell)==initial-n)
		b.paused=false
		if n==recipe.units:
			var loaded:Dictionary=bytes_to_var(var_to_bytes(s))
			assert(valid(loaded))
			var other:=Town.new()
			other.restore(loaded)
			assert(Ore.left(loaded,cell)==initial-n)
			other.work(cell)
			sim.work(cell)
			assert(loaded==s)
		for step in 300:
			if not b.progress:break
			sim.work(cell)
		assert(b.progress==0 and b.stock[product]==recipe.units)
		assert(b.output==n+recipe.units and b.output+Ore.left(s,cell)==initial)
	assert(valid(s) and sim.status(cell)=="Seam depleted")
	assert(sim.needs(b).is_empty() and not sim.producing(cell))
	assert(not sim.Assignments.needed(sim,cell,b))
	assert(s.reports.filter(func(r):return r.message.contains("seam depleted")).size()==1)
	for bad in [-2,1,initial,2.0]:
		var broken:=s.duplicate(true)
		broken.ore_left[cell]=bad
		assert(not valid(broken))
	for i in 25:sim.advance()
	assert(not b.has("crew") and b.output==initial and not s.freight.values().any(func(q):return q.to==cell))
	assert(sim.retire(cell)=="")
	assert(s.burns.has(cell) and Ore.left(s,cell)==0 and not sim.count(kind))
	assert(Shift.until(sim,func():return not s.sites.has(cell) and not s.get("burns",{}).has(cell)))
	assert(Ore.left(s,cell)==0 and sim.can_build(cell,kind,false).contains("depleted"))
	# Striped mountain ground takes only mines, so show the cleared plot
	# is open again by its capacity rather than with a well.
	assert(sim.can_build(cell,"well",false).begins_with("Mountain ground"))
	assert(sim.capacity(cell)==Town.Blueprint.Size.SMALL and valid(s))
	print("PASS %s, %d ore, interrupted shifts, restored reserves, no deliveries after exhaustion, clearing leaves zero"%[kind,initial])

# Shift.fit filters vein plots with a well, which mountain ground no
# longer takes. Stage the mine the same way on the nearest open seam.
func mine_plot(town,kind:String) -> int:
	for plot in G.near(G.HOME,7.5):
		if town.veins.get(plot)!=kind:continue
		if not town.can_build(plot,"well",true,0).begins_with("Mountain ground"):continue
		Shift.survey(town,plot,true)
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
