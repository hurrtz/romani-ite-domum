extends "../tests/play_scene.gd"

const Watch = preload("watch.gd")
const Party = preload("../core/expedition.gd")
const Modest = preload("../tests/modest.gd")

func run() -> void:
	start()
	var sim = game.sim
	for culture in 4:
		sim.begin(144,"village",culture)
		Modest.shrink(sim)
		# The nearest plot of the prepared village that takes a citadel, and
		# the nearest community it can reach. Landmarks stand where legal
		# pickets fit, so look them up instead of fixing their place.
		var site:=G.at(6,4)
		var target:=-1
		for mark in sim.s.landmarks:
			if sim.s.landmarks[mark].id<Party.Atlas.CULTURE or G.distance(mark,site)>Watch.Guard.radius("citadel",7):continue
			if target<0 or G.distance(mark,site)<G.distance(target,site):target=mark
		assert(target>=0)
		# This drill keeps its sentry. Countershots have a separate scenario.
		sim.s.landmarks[target].battery={"stone":0,"ready":0}
		# Isolate the parade from recruitment timing. Include one of each
		# neighbour's volunteers and one decorated local at the gate.
		assert(sim.build(site,"citadel")=="")
		var b: Dictionary = sim.s.sites[site]
		b.ready = true
		for i in 3:
			Watch.Guard.recruit(sim.s,site,[],(culture+i+1)%4)
		sim.s.guards[0].wins = 3
		sim.s.guards[0].rank = 3
		for i in 220:
			sim.advance()
		assert(Watch.Guard.valid(sim.s))
		game.act("watch/"+str(site))
		game.center = G.pos(site)+Vector2(12,-36)
		await frame("citadel%d"%culture)
		assert(onsite() == 7)
		game.world_click(site)
		await frame("muster%d"%culture)
		assert(game.hud.has("house/%d"%site))
		game.hud.close_all()
		b.stock.coin = 1
		sim.advance()
		assert(b.has("promotion"))
		await frame("exercise%d"%culture)
		b.stock.ration = 6
		Modest.full(sim)
		Modest.quiet(sim)
		assert(Party.begin(sim,target,site,"battle",6)=="")
		sim.advance()
		assert(sim.s.mission.stage=="out" and sim.s.mission.rally==0)
		var forming:int=Party.assembly_ticks(sim.s,sim.s.mission)
		for j in forming:
			if j==4:await frame("gather%d"%culture)
			sim.advance()
		assert(sim.s.mission.stage=="out" and not sim.s.mission.has("rally") and onsite()==1)
		for i in 31:
			if sim.s.mission.elapsed<Party.duration(sim.s.mission)-6:sim.advance()
		await frame("sentry%d"%culture)
		game.world_click(site)
		await frame("away%d"%culture)
		game.hud.close_all()
		game.act("journey")
		var members := []
		game.Landscape.Life.Visits.collect(game.world.life,members)
		assert(members.filter(func(entry):return entry[1]=="party").size()==6)
		await frame("march%d"%culture)
		var track:Array=sim.field_trips()[site]
		assert(preload("march.gd").gate(sim.s,sim.s.mission,0)==Watch.Doors.entry(sim.s,site))
		assert(track[1]==sim.front(site) and G.hops(track[-1],target)<=2)
		for i in 910:
			sim.advance()
			if sim.s.mission.is_empty():
				break
		var dead:int=sim.s.guards.filter(func(g):return g.has("dead")).size()
		assert(sim.s.mission.is_empty() and dead<6 and sim.s.guards.any(func(g):return g.wins>0))
		# Those still alive pass indoors together. The sentry stays on watch.
		assert(Watch.Guard.roster(sim.s,site).size()==7-dead and onsite()==1)
		assert(sim.s.guards.filter(func(g):return g.get("arrived")==sim.s.tick).size()==6-dead)
		await frame("inside%d"%culture)
		for i in 45:
			sim.advance()
			if onsite()==7-dead:break
		assert(onsite()==7-dead)
		await frame("returned%d"%culture)
		assert(not sim.field_trips().has(site))
		game.drop_tools()
	print("PASS seven visible posts, one sentry, homecoming and captain across all four communities")
	await finish()

func onsite() -> int:
	var items := []
	Watch.collect(game.world.life,items)
	for item in items:
		if item[1]=="watch":
			var count: int = item[4].size()
			assert(count <= Watch.Book.GARRISONS[item[3].kind].capacity)
			return count
	return 0
