extends "../tests/play_scene.gd"

func run() -> void:
	start()
	var sim=game.sim
	var hut:int=sim.of_kind("forester")
	var lodge:int=sim.of_kind("lodge")
	game.act("inspect/"+str(lodge))
	await frame("timber")
	var desk=preload("inspection.gd")
	var service:=desk.grove(sim,lodge)
	assert(service.hut==hut and service.active>0 and service.total>=service.active)
	hit("inspect/"+str(hut))
	assert(game.selected==hut)
	sim.s.sites[hut].paused=true
	game.act("inspect/"+str(lodge))
	await frame("paused")
	assert(desk.grove(sim,lodge).active==0)
	sim.s.sites[hut].closing=true
	await frame("none")
	assert(desk.grove(sim,lodge).hut<0)
	sim.s.sites[hut].closing=false
	sim.s.sites[hut].paused=false
	await frame("both")
	hit("choose/forester")
	await frame("place")
	assert(game.kind=="forester")
	game.act("inspect/"+str(hut))
	await frame("hut")
	# Settlers II: no marked plots and no planting policy to choose.
	assert(game.hud.hits.all(func(row):return row[1] not in ["plant","groves"]))
	hit("hold")
	var b:Dictionary=sim.s.sites[hut]
	assert(b.paused)
	for i in 300:
		sim.advance()
		if sim.s.stumps:break
	assert(not b.has("tending") and not sim.s.stumps.is_empty())
	game.world_click(sim.s.stumps.keys().front(),false)
	assert(game.modal=="site" and game.selected<0)
	game.act("inspect/"+str(hut))
	await frame("waiting")
	hit("hold")
	var planted:int=b.output
	for i in 400:sim.advance()
	await frame("greening")
	assert(b.output>planted and not sim.s.regrowth.is_empty())
	for tree in sim.s.regrowth:assert(sim.s.land[tree]=="tree")
	game.act("palette")
	await frame("palette")
	hit("group/Craft")
	await frame("craft")
	hit("choose/forester")
	assert(game.kind=="forester")
	var race=game.Sim.new()
	race.begin(144,"race")
	game.replace_game(race,Vector2.ZERO,1.8)
	game.set_speed(0)
	game.act("visit")
	game.act("inspect/"+str(hut))
	await frame("visitor")
	assert(game.watching and game.hud.hits.all(func(row):return row[1]!="plant"))
	print("PASS grove service, no planting plots, pause, free replanting, craft cards and visitor")
	await finish()
