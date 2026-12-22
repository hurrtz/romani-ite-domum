extends "../tests/play_scene.gd"

const Atlas = preload("../core/landmarks.gd")
const Party = preload("../core/expedition.gd")
const Modest = preload("../tests/modest.gd")
var sim

func run() -> void:
	start()
	sim = game.sim
	await frame("island")
	hit("council")
	await frame("compass")
	var outpost: String = game.council.suggestion.kind
	assert(outpost in ["picket","post"])
	var cache: int = game.council.cell
	hit("frontier")
	await frame("survey")
	assert(game.suggested >= 0)
	var site: int = game.suggested
	game.act("auto")
	assert(game.auto_road)
	click(game.screen(G.pos(site)))
	assert(sim.s.sites[site].kind == outpost)
	for i in 1200:
		sim.advance()
		if sim.s.landmarks[cache].found >= 0:
			break
	assert(sim.s.landmarks[cache].found >= 0)
	await frame("discovered")
	hit("council")
	await frame("chest")
	assert(game.council.cell == cache)
	hit("showland")
	await frame("cache")
	# Another landmark stands on the next row below the cache; aim at the
	# upper part of the cache's picture so the nearer one does not take the click.
	click(game.screen(G.pos(cache)+Vector2(-10,-30)))
	await frame("opened-from-map")
	assert(game.modal == "council" and game.council.cell == cache)
	hit("send")
	await journey("search")
	assert(sim.relics.has(Atlas.MOVEMENT))
	await contact(false)
	await contact(true)
	game.act("close")
	game.act("menu")
	game.act("new")
	game.act("mode/race")
	game.act("begin")
	game.act("visit")
	await frame("visitor")
	game.act("council")
	game.act("send")
	assert(game.modal == "" and game.sim.s.mission.is_empty())
	assert(not game.hud.hits.any(func(row): return row[1]=="council"))
	print("PASS compass, real post, cache found on map, envoy, victory, follow and visitor")
	await finish()

func contact(fight: bool) -> void:
	game.reset_tools()
	game.modal = ""
	# On seed 144 the weakest neighbouring village now lies beyond every fort
	# plot of the starting claim. This island has one within a fort's reach.
	sim.begin(24,"village",2)
	Modest.shrink(sim)
	game.set_speed(0)
	var cell: int = sim.s.landmarks.keys()[1]
	var e: Dictionary = sim.s.landmarks[cell]
	# The nearest legal fort plot; the suggested post only needs a medium plot.
	var site:=-1
	for plot in sim.open_land:
		if G.distance(plot,cell)<=7.0 and sim.can_build(plot,"fort")=="" and (site<0 or G.hops(plot,cell)<G.hops(site,cell)):
			site=plot
	assert(site>=0)
	assert(sim.build(site,"fort") == "")
	sim.s.sites[site].ready = true
	for i in 170:
		sim.advance()
	assert(sim.Garrison.roster(sim.s,site).size()==4 and e.found >= 0)
	game.act("inspect/"+str(site))
	await frame("full-fort")
	game.act("watch")
	await frame("fort")
	hit("council")
	await frame("choices")
	hit("landmark/%d"%cell)
	await frame("treaty")
	assert(game.council.cell == cell and game.council.post==site)
	if fight:
		hit("approach/battle")
		await frame("battle")
		hit("squad/-1")
		assert(game.council.squad == 2)
		hit("squad/1")
		hit("send")
		await frame("confirm")
		assert(game.modal == "battle" and sim.s.mission.is_empty())
		hit("review")
		await frame("back")
		hit("approach/battle")
		await frame("retry")
		hit("send")
		await frame("confirm-again")
		hit("crew/3")
		assert(game.council.selected()==[0,1,2,3])
		assert(game.council.exposed(sim.s)==[site])
		hit("crew/3")
		assert(game.council.selected()==[0,1,2])
		hit("crew/0")
		hit("crew/3")
		await frame("changed")
		assert(game.council.selected()==[1,2,3])
		for id in [1,2,3]:
			hit("crew/%d"%id)
		await frame("empty")
		assert(game.council.selected().is_empty())
		assert(not game.hud.hits.any(func(row): return row[1]=="send"))
		hit("strongest")
		hit("crew/0")
		hit("crew/2")
		await frame("even")
		assert(game.council.selected()==[1])
		hit("crew/3")
		await frame("chosen")
	hit("send")
	if fight:
		assert(sim.s.mission.crew==[1,3])
	for i in 10:
		sim.advance()
	await frame("shortage")
	assert(sim.s.mission.stage == "packing")
	hit("council")
	await frame("packing")
	if not fight:
		hit("recall")
		assert(sim.s.mission.is_empty())
		await frame("cancelled")
		hit("send")
	else:
		hit("close")
	sim.s.sites[G.HOME].stock.merge(Party.supplies(sim.s),true)
	await journey("battle" if fight else "offer")
	assert(sim.s.landmarks[cell].choice == ("battle" if fight else "offer"))
	if fight:
		for g in sim.s.guards:
			assert(g.rank==0 and g.wins==(1 if g.id in [1,3] else 0))
	game.act("landmark/%d"%cell)
	await frame("alliance" if not fight else "victory")

func journey(choice: String) -> void:
	for i in 950:
		sim.advance()
		if sim.s.mission.stage == "out":
			break
	assert(sim.s.mission.stage == "out")
	await frame(choice+"-out")
	hit("journey")
	assert(game.council.following)
	for i in 1200:
		sim.advance()
		var m: Dictionary = sim.s.mission
		if m.is_empty():
			break
		if m.elapsed in [10,33,58]:
			game.center = game.Landscape.Life.Visits.point(m,0.0,sim.s)+Vector2(0,-8)
			await frame("%s-%s%d"%[choice,m.stage,m.elapsed])
	await frame(choice+"-returned")
	assert(sim.s.mission.is_empty() and not game.council.following)
	assert(sim.s.report.result == choice)
