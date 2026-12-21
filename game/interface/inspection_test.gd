extends "../tests/play_scene.gd"

const Inspection = preload("inspection.gd")
const Book = preload("../core/catalog.gd")

func control(command: String) -> bool:
	return game.hud.hits.any(func(row): return row[1] == command and row[0].position.x>game.hud.size.x-389 and row[0].position.y>90 and game.hud.hit(row[0].get_center())==command)

func check(cell: int) -> void:
	var sim = game.shown()
	var title := Inspection.status(sim,cell)
	var detail := Inspection.details(sim,cell)
	var b: Dictionary = sim.s.sites[cell]
	assert(game.hud.length_of(title,17,game.hud.heavy) <= 326,title)
	assert(game.hud.length_of(detail,15) <= 326,detail)
	var missing: Dictionary = sim.missing(cell,true)
	var schedule: Dictionary = sim.needs(b)
	for row in Inspection.materials(sim,cell):
		assert(control("stock/"+row.good),row.good)
		assert(row.here==sim.input_count(cell,row.good))
		assert(row.due==sim.incoming(cell,row.good))
		assert(row.need==schedule.get(row.good,0))
		assert(row.short==missing.get(row.good,0))
	if b.ready and not b.closing and b.kind in Book.RECIPES:
		var recipe:Dictionary=Book.RECIPES[b.kind]
		if recipe.has("tool"):assert(control("equipment/"+b.get("making",recipe.tool)))
		else:assert(control("chain/"+recipe.out))
	assert(control("watch"))
	assert(control("retire") == (cell!=G.HOME and not game.watching and not b.closing))

func run() -> void:
	start()
	var sim = game.sim
	game.act("inspect/"+str(G.HOME))
	await frame("store")
	check(G.HOME)
	for shelf in Book.SHELVES:
		hit("shelf/"+shelf)
		await frame("shelf-"+shelf)
		for good in Book.SHELVES[shelf]:
			assert(control("stock/"+good))
	var plot := G.at(4,6)
	assert(sim.build(plot,"citadel")=="")
	game.act("inspect/"+str(plot))
	var active := false
	for i in 550:
		sim.advance()
		if sim.incoming(plot,"board") and sim.amount(plot,"board") and sim.missing(plot,true).has("iron"):
			active = true
			break
	assert(active)
	await frame("actual")
	check(plot)
	for item in game.hud.hits:
		if item[1]=="stock/iron" and item[0].position.y > 100:
			click(item[0].get_center())
			break
	assert(game.modal=="stock" and game.commodity=="iron")
	game.act("close")
	# Exercise every illustration and all material table shapes without
	# creating an artificial economic scenario in production code.
	for kind in Book.NAMES:
		if kind=="hall":
			continue
		sim.begin(144,"race",Book.CIVIC[kind].shore if kind in Book.CIVIC else hash(kind)%4)
		# A free point beside a flag of the prepared village, so homes are connected and fed.
		var cell := G.at(4,2) if kind in Book.COASTAL else G.at(1,3)
		sim.put(cell,kind,false)
		sim.reindex()
		game.act("inspect/"+str(cell))
		await frame(kind+"-build")
		check(cell)
		var b: Dictionary = sim.s.sites[cell]
		b.ready = true
		sim.Residents.settle(sim.s,cell)
		if b.kind in Book.GARRISONS:
			b.train = true
		sim.reindex()
		await frame(kind)
		check(cell)
		if kind=="terrace":
			b.stock={"bread":1,"meat":1}
			sim.work(cell)
			for j in 17:
				sim.advance()
			b.stock.bread=1
			sim.work(cell)
			var tally:=Inspection.materials(sim,cell)
			for row in tally:
				assert(row.fed=={"bread":2,"meat":1}.get(row.good,0))
				assert(row.left==(41 if row.fed else 0))
			await frame("terrace-table")
			check(cell)
		if control("hold"):
			hit("hold")
			assert(b.paused)
			await frame(kind+"-pause")
			check(cell)
		if kind in ["market","wharf"]:
			for i in 4:
				sim.s.contracts = i
				sim.s.orders = i
				await frame(kind+str(i))
				check(cell)
		if kind=="yard":
			for i in [1,2,3]:
				b.stage = i
				if i==3:
					sim.s.launch_tick = 0
				await frame("stage%d"%i)
				check(cell)
	game.visit()
	game.act("inspect/"+str(game.shown().of_kind("farm")))
	await frame("other")
	check(game.selected)
	assert(not control("hold") and not control("priority"))
	hit("chain/grain")
	assert(game.modal=="recipes")
	print("PASS live assignment and shortage, all site panels, contracts, shipyards, shelves and visitor")
	await finish()
