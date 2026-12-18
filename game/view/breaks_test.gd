extends "../tests/play_scene.gd"

const Rest = preload("breaks.gd")
const Citizen = preload("../interface/citizen.gd")
const Shift = preload("../tests/shift.gd")

func run() -> void:
	start()
	for n in 4:
		var sim = game.Sim.new()
		sim.begin(144,"shore",n)
		assert(sim.pave(G.at(-3,1),G.at(0,1))=="")
		var flag:=G.at(-3,1)
		for b in sim.s.sites.values(): b.paused=true
		var road: Dictionary=sim.s.carriers[sim.Posts.at(sim,G.at(-2,1))]
		assert(sim.Posts.quota(sim,road.id,1)=="")
		assert(Shift.until(sim,func(): return sim.Posts.waiting(sim.s,road).size()==1,300))
		var p: Dictionary=sim.s.people[road.crew.front()]
		game.replace_game(sim,G.pos(sim.Posts.station(road)),3.2)
		game.set_speed(0)
		game.act("resident/"+str(p.id))
		var found := {}
		var still := -1
		var phases := {}
		for tick in 670:
			sim.advance()
			var pose := Rest.action(sim.s,p,0.)
			if pose<0:
				continue
			phases[pose] = true
			var action := floori(float(pose)/Rest.FRAMES)
			if pose%Rest.FRAMES!=8 or found.has(action):
				continue
			assert(Citizen.task(sim,p)==Rest.ACTIONS[action])
			found[action] = true
			await frame("rest%d-%d"%[n,action])
			for phase in ["out","carry","post","back","idle"]:
				var next := p.duplicate()
				next.phase=phase
				assert(Rest.action(sim.s,next,0.)==-1)
			if found.size()==4:
				still = pose
				break
		assert(still>=0 and phases.size()>54)
		assert(Rest.action(sim.s,p,0.)==still)
		game.hidden_ui = true
		await frame("still%d"%n)
		await restore_shot("still%d"%n,"again%d"%n)
		assert(Rest.action(game.sim.s,game.sim.s.people[p.id],0.)==still)
	var waiting := {}
	var sim = game.Sim.new()
	sim.begin(144,"village")
	for tick in 380:
		sim.advance()
		for p in sim.s.people.values():
			var id := Rest.action(sim.s,p,0.)
			if id>=0:
				waiting[id] = true
	assert(waiting.size()>10)
	print("PASS four roadside gestures, interrupted by walks, loads and mule work, all four banks and exact reload")
	await finish()
