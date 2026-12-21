extends "../tests/play_scene.gd"

func run() -> void:
	start()
	var sim = game.sim
	# Military buildings stand four hops from the Hall; this door is the east street flag.
	var cell := G.at(4,2)
	await frame("village")
	hit("palette")
	await frame("village-menu")
	hit("group/Watch")
	await frame("watch-menu")
	hit("choose/post")
	await frame("planning")
	click(game.screen(G.pos(cell)))
	assert(sim.s.sites[cell].kind == "post")
	var walking := false
	for i in 1450:
		sim.advance()
		if not walking and sim.Garrison.marching(sim.s,cell):
			for j in 17:
				sim.advance()
			await frame("road")
			walking = true
		if sim.Garrison.roster(sim.s,cell).size() == 2:
			break
	assert(walking and sim.Garrison.roster(sim.s,cell).size() == 2)
	game.act("inspect/"+str(cell))
	await frame("inspection")
	hit("watch")
	await frame("close-up")
	hit("garrison")
	await frame("garrison")
	hit("staff/-1")
	assert(sim.s.sites[cell].beds == 1)
	await frame("recall")
	hit("staff/1")
	hit("train")
	assert(sim.s.sites[cell].train)
	await frame("training")
	hit("stock/coin")
	await frame("coin")
	assert(game.allocation.producer == "mint")
	hit("close")
	for i in 120:
		sim.advance()
	await frame("staffed")
	hit("garrison")
	await frame("garrison-full")
	hit("recruit")
	assert(game.tool == "build" and game.kind == "barracks")
	print("PASS garrison placement, inspection, recall, staffing, paid practice and links")
	await finish()
