extends "../tests/play_scene.gd"

func run() -> void:
	start()
	game.act("auto")
	var sim = game.sim
	# Mark a stop by hand before the first order. The prepared streets
	# already carry a flag every two edges, so it goes on open meadow.
	var stop:=-1
	for cell in G.near(G.HOME,4):
		if sim.flag_issue(cell)=="":
			stop=cell
			break
	assert(stop>=0)
	game.act("marker")
	game.world_click(stop,false)
	assert(sim.s.markers.has(stop))
	# Order the charter's workshops through the palette, each on the legal
	# plot a player would pick: near the Hall and no larger than needed.
	# Under the Settlers II rules the starting claim holds too few plots
	# for the whole charter, so a picket claims more ground when an order
	# finds no room. The lighthouse waits for the quay's first ships.
	var later := ["saw","mill","oven","well","wharf","fold","loom","light"]
	var picket:=-1
	for tick in 20000:
		sim.advance()
		if tick%10==0:
			for kind in later.duplicate():
				if kind=="light" and sim.s.orders<3:break
				var cell:=plot(sim,kind)
				if cell<0:
					if kind!="light" and (picket<0 or sim.Garrison.roster(sim.s,picket)):picket=claim(sim)
					break
				game.act("choose/"+kind)
				game.world_click(cell,false)
				assert(sim.s.sites.has(cell) and sim.s.sites[cell].kind==kind,"%s %s" % [kind,G.offset(cell)])
				later.erase(kind)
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

# The legal plot nearest the Hall with a road, counting two more hops for
# each size class the plot could hold beyond this building's.
func plot(sim, kind: String) -> int:
	var size:int=sim.Blueprint.size_of(kind)
	var best:=-1
	var cost:=INF
	for cell in sim.open_land:
		if sim.can_build(cell,kind)!="":continue
		var c:=G.hops(cell,G.HOME)+2*maxi(0,mini(sim.capacity(cell),sim.Blueprint.Size.LARGE)-size)
		if c<cost or (c==cost and cell<best):
			best=cell
			cost=c
	return best

# Order a picket where it claims the most open land.
func claim(sim) -> int:
	var best:=0
	var site:=-1
	for cell in sim.open_land:
		if sim.can_build(cell,"picket")!="":continue
		var gain:=0
		for n in G.within(cell,sim.Book.GARRISONS.picket.reach):
			if sim.s.land.get(n)=="" and not sim.territory.has(n):gain+=1
		if gain>best or (gain==best and cell<site):
			best=gain
			site=cell
	if site<0:return -1
	game.act("choose/picket")
	game.world_click(site,false)
	assert(sim.s.sites.has(site))
	sim.s.sites[site].priority=true
	return site

# This coastline needs a stop on a newly claimed road. Opening the
# survey or dismissing it must never leave a flag behind.
func side_road() -> void:
	const Crossing:=preload("../core/crossing.gd")
	var sim
	for number in range(90,150):
		sim=preload("../core/voyage.gd").new()
		sim.begin(number,"village")
		# A road across the new approach leaves a clear plot for the yard,
		# with access only by adding a stop in the middle of the road.
		sim.s.ribbon=true
		var plan:=Crossing.suggest(sim)
		if plan.get("kind")!="post" or sim.build(plan.cell,plan.kind)!="":continue
		sim.s.sites[plan.cell].ready=true
		sim.s.guards[0].station=plan.cell
		sim.reindex()
		# From the street's east flag south past the post; the yard door can
		# then only join it at a new stop.
		if sim.pave(G.at(4,1),G.at(9,12))=="" and Crossing.suggest(sim).has("flag"):break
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
