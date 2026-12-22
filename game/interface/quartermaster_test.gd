extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Inspect = preload("inspection.gd")

func run() -> void:
	start()
	var sim = game.sim
	# A medium plot beside the main street, its door on the Hall street flag.
	var cell := G.at(1,2)
	assert(sim.can_build(cell,"quartermaster")=="")
	sim.put(cell,"quartermaster",true,true,G.at(0,1)-cell)
	sim.reindex()
	var b: Dictionary = sim.s.sites[cell]
	b.stock = {"cured":2,"bread":2,"oil":1,"barrel":1}
	game.act("inspect/"+str(cell))
	await frame("inputs")
	assert(Inspect.materials(sim,cell).size()==4)
	for row in Inspect.materials(sim,cell):
		assert(row.short==0 and row.here==row.need)
	hit("stock/ration")
	await frame("supplies")
	assert(game.allocation.producer=="quartermaster")
	hit("stock/ration/pantry")
	await frame("smoke")
	assert(game.allocation.producer=="pantry")
	hit("chain/ration")
	await frame("early")
	assert(not game.recipes.folded and game.recipes.sources.ration=="pantry")
	hit("chain/ration/quartermaster")
	await frame("packing")
	var graph = game.recipes
	assert(graph.folded and graph.nodes.size()==5 and graph.rows==4)
	for part in sim.Book.RECIPES.quartermaster.needs:
		assert(graph.sources.ration=="quartermaster" and graph.nodes.back().children.size()==4)
		hit("trace/"+part)
		await frame(part)
		assert(not graph.folded and graph.focus==part and graph.previous=="quartermaster")
		var panel: Rect2 = game.hud.hits.filter(func(row):return row[1]=="block").back()[0]
		assert(Rect2(Vector2.ZERO,game.hud.size).encloses(panel))
		hit("chain/ration/quartermaster")
		await frame("back")
	hit("stock/ration")
	await frame("again")
	assert(game.allocation.producer=="quartermaster")
	hit("inspect/"+str(cell))
	Shift.staff(sim,cell)
	b.stock.oil = 0
	for i in 300: sim.work(cell)
	assert(b.output==0 and sim.missing(cell)=={"oil":1})
	b.stock.oil = 1
	# Settlers II: the packs go out one by one, until the flag is full.
	assert(Shift.until(sim,func():return b.output==10 and not b.has("errand") and sim.amount(cell,"ration")==0,1500))
	assert(sim.total_stock().ration==10,str(sim.total_stock()))
	assert(b.stock.get("barrel",0)==0 and b.stock.get("oil",0)==0)
	await frame("full")
	print("PASS quartermaster batch, missing ingredient, both producers and four nested maps")
	await finish()
