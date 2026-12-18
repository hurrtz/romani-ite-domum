extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")

func run() -> void:
	start()
	game.sim.begin(144,"shore")
	var site := G.at(-2,0)
	var stone := G.at(0,-2)
	game.magnification = 1.8
	for kind in ["lodge","quarry","apiary","pan"]:
		var cell := site if kind in ["lodge","apiary"] else stone
		game.act("choose/"+kind)
		game.center = G.pos(cell)
		await frame("entry")
		game.set_process(false)
		game.hover = cell
		game.plans.queue_redraw()
		game.hud.queue_redraw()
		await frame(kind)
		assert(game.sim.can_build(cell,kind)=="")
		var survey: Dictionary = game.plans.prospect(game.sim,cell,kind)
		assert(not survey.targets.is_empty() and not survey.waiting)
		if kind in ["lodge","quarry"]:
			assert(survey.way.front()==cell and survey.way.back()==survey.targets.front())
			assert(survey.way==game.sim.gathering_routes(cell,kind).front())
		else:
			assert(survey.way.is_empty())
		if kind=="lodge":
			for tree in game.sim.s.land:
				if game.sim.s.land[tree]=="tree":
					game.sim.s.regrowth[tree] = 0
			assert(game.plans.prospect(game.sim,cell,kind).waiting)
			game.plans.queue_redraw()
			game.hud.queue_redraw()
			await frame("regrowth")
			game.sim.s.regrowth.clear()
		game.set_process(true)
	game.act("choose/lodge")
	game.center = G.pos(site)
	await frame("placing")
	click(game.screen(G.pos(site)))
	assert(not game.sim.connected(site))
	game.act("road")
	game.world_click(site,false)
	game.world_click(G.HOME,false)
	assert(game.sim.connected(site))
	assert(game.sim.s.sites[site].kind=="lodge")
	assert(Shift.until(game.sim,func():return game.sim.s.sites[site].has("harvest"),1300))
	assert(game.sim.s.sites[site].harvest.trail==game.sim.gathering_routes(site,"lodge").front())
	print("PASS work trail preview, waiting for trees, deposits and a real first cut")
	await finish()
