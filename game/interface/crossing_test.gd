extends "../tests/play_scene.gd"

func run() -> void:
	start()
	game.act("auto")
	var sim = game.sim
	for x in [-2,2,3]:
		game.act("marker")
		game.world_click(G.at(x,1),false)
		assert(sim.s.markers.has(G.at(x,1)))
	var queue := {
		G.at(-2,2): "saw", G.at(0,3): "mill", G.at(0,2): "oven",
		G.at(2,2): "house", G.at(2,0): "house", G.at(4,2): "wharf",
		G.at(-2,0): "fold", G.at(1,4): "loom"
	}
	for cell in queue:
		game.act("choose/"+queue[cell])
		game.world_click(cell,false)
		assert(sim.s.sites.has(cell))
	for tick in 15000:
		sim.advance()
		if sim.s.orders >= 3 and sim.of_kind("light") < 0:
			for cell in sim.open_land:
				if sim.can_build(cell,"light") == "":
					game.act("choose/light")
					game.world_click(cell,false)
					break
		if sim.s.ribbon:
			break
	assert(sim.s.ribbon)
	await frame("charter-finished")
	for kind in ["post","yard"]:
		hit("crossing")
		await frame("crossing-"+kind)
		assert(game.modal == "crossing" and game.survey.kind == kind)
		hit("survey")
		await frame("suggest-"+kind)
		assert(game.tool == "build" and game.kind == kind and game.suggested >= 0)
		var plot: int = game.suggested
		click(game.screen(G.pos(plot)))
		assert(sim.s.sites[plot].kind == kind and game.suggested == -1)
		for tick in 5800:
			sim.advance()
			if sim.count(kind) and (kind != "post" or sim.Garrison.roster(sim.s,plot).size() > 0):
				break
		assert(sim.count(kind) == 1)
		await frame("completed-"+kind)
	hit("crossing")
	await frame("crossing-work")
	hit("survey")
	await frame("shipyard")
	assert(game.selected == sim.of_kind("yard"))
	hit("priority")
	var yard: Dictionary = sim.s.sites[game.selected]
	assert(yard.priority)
	for phase in 3:
		for tick in 9000:
			sim.advance()
			if yard.stage > phase:
				break
		assert(yard.stage == phase+1)
		await frame("skylark-%d" % yard.stage)
	assert(sim.s.has("launch_tick"))
	hit("crossing")
	await frame("crossing-record")
	hit("survey")
	assert(game.selected == sim.of_kind("yard"))
	await side_road()
	print("PASS guided extension, shipyard placement, three visible ship stages and voyage record")
	await finish()

# This coastline needs a stop on a newly claimed road. Opening the
# survey or dismissing it must never leave a flag behind.
func side_road() -> void:
	var sim:=preload("../core/voyage.gd").new()
	sim.begin(536,"village")
	# Replay this wooded coast as it was settled before new islands
	# cleared mineral seams. A ridge blocks the alternative beach.
	sim.s.erase("bare_seams")
	sim.s.land=G.generate(sim.s.seed,sim.s.options,false,false)
	sim.restore(sim.s)
	sim.s.ribbon=true
	for i in 4:
		var plan:=preload("../core/crossing.gd").suggest(sim)
		if plan.has("flag"): break
		assert(plan.kind=="post" and sim.build(plan.cell,plan.kind)=="")
		sim.s.sites[plan.cell].ready=true
		sim.s.guards[i].station=plan.cell
		sim.reindex()
	game.replace_game(sim,Vector2.ZERO,1.0)
	game.set_speed(0)
	var markers: Dictionary=sim.s.markers.duplicate()
	for i in 2:
		await frame("coast")
		hit("crossing")
		await frame("coast-stop")
		assert(game.survey.has("flag"))
		hit("survey")
		await frame("coast-suggest")
		assert(game.tool=="marker" and game.suggested==game.survey.flag)
		assert(sim.s.markers==markers)
		if i==0: game.cancel()
	var flag: int=game.suggested
	click(game.screen(G.pos(flag)))
	await frame("coast-ready")
	assert(sim.s.markers.size()==markers.size()+1 and sim.s.markers.has(flag))
	assert(game.tool=="build" and game.kind=="yard" and game.suggested==game.survey.cell)
	click(game.screen(G.pos(game.suggested)))
	assert(sim.of_kind("yard")==game.survey.cell)
