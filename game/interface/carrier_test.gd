extends "../tests/play_scene.gd"

const Profile = preload("carrier.gd")

func run() -> void:
	start()
	var sim = game.sim
	sim.begin(144,"shore")
	sim.s.sites[sim.of_kind("terrace")].paused=true
	var source := G.at(-3,0)
	assert(sim.pave(G.at(-3,1),G.at(0,1))=="")
	sim.put(source,"lodge",true)
	sim.s.sites[source].paused = true
	sim.s.sites[source].stock = {"log":29}
	sim.s.sites[G.HOME].stock.harness = 2
	sim.reindex()
	var p: Dictionary = sim.s.carriers.filter(func(c):return c.line.has(G.at(-2,1))).front()
	assert(Profile.manifest(sim.s,p).is_empty())
	game.act("person/"+str(p.id))
	await frame("waiting")
	assert(game.selected==p.line.front() and game.citizen<0)
	assert(preload("../tests/shift.gd").until(sim,func():return p.has("staff")))
	game.act("person/"+str(p.id))
	await frame("called")
	var lead: int=game.citizen
	assert(lead in p.staff)
	hit("follow")
	assert(game.follow)
	var inspected := {}
	for tick in 4000:
		sim.advance()
		if p.job>=0:
			var current := Profile.manifest(sim.s,p)
			assert(current.loads[0].order==p.job)
			assert(Profile.passage(current.loads[0])=="Woodcutters  →  Harbour hall")
			assert(current.loads.size()==(2 if p.extra>=0 else 1))
		elif p.runs:
			assert(Profile.manifest(sim.s,p)==p.receipt)
		var stage := Profile.status(sim.s,p)
		if not inspected.has(stage):
			inspected[stage] = true
			if p.has("staff"):
				game.act("person/"+str(p.id))
				game.act("follow")
			await frame(stage.to_snake_case())
		if p.extra>=0 and not inspected.has("paired"):
			assert(Profile.manifest(sim.s,p).loads[1].order==p.extra)
			game.act("resident/"+str(p.staff[0]))
			inspected.paired = true
			await frame("paired")
	assert(inspected.has_all(["Going to collect","Carrying together","Setting down","Leading the mule","paired","On duty"]))
	assert(Profile.time_since(733)=="1m ago")
	assert(Profile.time_since(11)=="1s ago")
	assert(Profile.time_since(0)=="Just now")
	game.act("resident/"+str(lead))
	await frame("rest")
	assert(game.citizen==lead and game.resident<0 and sim.s.people[lead].trips>0)
	hit("follow")
	assert(not game.follow)
	for a in Profile.Book.NAMES:
		for b in Profile.Book.NAMES:
			assert(game.hud.length_of(Profile.passage({"from":a,"to":b}),14)<263)
	print("PASS first order, active team, paired manifest, idle receipt, all workshop labels and following")
	await finish()
