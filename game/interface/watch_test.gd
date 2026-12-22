extends "../tests/play_scene.gd"

func run() -> void:
	start()
	# Every people's ranks fit the column in the Council.
	for list in game.sim.Garrison.RANKS:
		for word in list:
			assert(game.hud.length_of(word,13 if word.length()>14 else 15)<=136,word)
	var sim = game.sim
	# Military buildings keep five points from the Hall.
	var cell := G.at(-2,3)
	await frame("village")
	hit("palette")
	await frame("village-menu")
	# Its door is not on a street flag: lay the road with the building.
	hit("auto")
	assert(game.auto_road)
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
		if sim.Garrison.roster(sim.s,cell).size() == 3:
			break
	# A Settlers II guardhouse holds three guards.
	assert(walking and sim.Garrison.roster(sim.s,cell).size() == 3)
	game.act("inspect/"+str(cell))
	await frame("inspection")
	hit("watch")
	await frame("close-up")
	hit("garrison")
	await frame("garrison")
	hit("staff/-1")
	assert(sim.s.sites[cell].beds == 2)
	await frame("recall")
	hit("staff/1")
	assert(sim.s.sites[cell].coins)
	hit("coins")
	assert(not sim.s.sites[cell].coins)
	await frame("stopped")
	hit("coins")
	assert(sim.s.sites[cell].coins)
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
	print("PASS garrison placement, inspection, recall, staffing, coins and links")
	await finish()
