extends "../tests/play_scene.gd"

func run() -> void:
	start()
	game.act("auto")
	var sim = game.sim
	# The prepared streets already carry a flag every two edges. Mark the
	# doors of the first picket, the bakery and the quay before ordering them.
	for p in [Vector2i(0,-5),Vector2i(3,6),Vector2i(5,3)]:
		var flag:=G.at(p.x,p.y)
		game.act("marker")
		game.world_click(flag,false)
		assert(sim.s.markers.has(flag))
	# Under Settlers II rules the starting claim holds too few medium plots
	# for the whole charter, and its two coastal plots touch. A picket opens
	# the north; the quay takes one coastal plot at once.
	var queue := {
		G.at(0,-6): "picket", G.at(1,2): "saw", G.at(4,2): "mill",
		G.at(4,6): "oven", G.at(6,3): "wharf", G.at(-2,-2): "house",
		G.at(1,4): "house"
	}
	for cell in queue:
		game.act("choose/"+queue[cell])
		game.world_click(cell,false)
		assert(sim.s.sites.has(cell),"%s %s" % [queue[cell],G.offset(cell)])
	# A second picket, the weavery, the sheepfold and the lighthouse wait
	# for the ground the pickets claim. The eastern plot stays free for the
	# watch post the survey will suggest after the charter.
	var later := [[G.at(2,-8),"picket"],[G.at(2,-10),"loom"],[G.at(4,-10),"fold"],[G.at(4,-6),"light"]]
	for tick in 15000:
		sim.advance()
		if tick%10==0:
			for order in later.duplicate():
				if sim.can_build(order[0],order[1]) == "":
					game.act("choose/"+order[1])
					game.world_click(order[0],false)
					assert(sim.s.sites.has(order[0]))
					later.erase(order)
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
	# A road across the new approach leaves a clear plot for the yard,
	# with access only by adding a stop in the middle of the road.
	sim.s.ribbon=true
	var plan:=preload("../core/crossing.gd").suggest(sim)
	assert(plan.kind=="post" and sim.build(plan.cell,plan.kind)=="")
	sim.s.sites[plan.cell].ready=true
	sim.s.guards[0].station=plan.cell
	sim.reindex()
	# From the quay flag south past the post; the yard door can then only join it at a new stop.
	assert(sim.pave(G.at(4,1),G.at(5,6))=="")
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
