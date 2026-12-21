extends "../tests/play_scene.gd"

func run() -> void:
	start()
	var sim = game.sim
	# A medium plot on the main street beside the Hall.
	var cell := G.at(1,2)
	assert(sim.build(cell,"store")=="")
	for i in 1900:
		sim.advance()
		if sim.s.sites[cell].ready: break
	var b: Dictionary = sim.s.sites[cell]
	assert(b.ready)
	game.act("inspect/"+str(cell))
	await frame("idle")
	hit("stores")
	await frame("choices")
	for good in sim.Book.GOODS:
		var action: String = "provision/"+good
		assert(game.hud.hits.any(func(row):return row[1]==action and game.hud.hit(row[0].get_center())==action))
	hit("provision/board")
	assert(game.modal=="" and b.stocking=="board")
	await frame("order")
	for i in 600:
		sim.advance()
		if b.stock.get("board",0)==sim.Book.STOREHOUSE:break
	assert(b.stock.board==8)
	await frame("filled")
	hit("stock/board")
	assert(game.modal=="stock" and game.allocation.free>=8)
	game.act("close")
	await frame("back")
	hit("stores")
	await frame("selected")
	hit("provision/")
	assert(b.stocking=="")
	sim.begin(144,"race")
	game.visit()
	game.shown().put(cell,"store",true)
	game.shown().reindex()
	game.act("inspect/"+str(cell))
	await frame("visitor")
	assert(not game.hud.hits.any(func(row):return row[1]=="stores"))
	game.act("provision/log")
	assert(game.shown().s.sites[cell].stocking=="")
	print("PASS storehouse construction, all goods, stock at a local supplier, recall and visitor")
	await finish()
