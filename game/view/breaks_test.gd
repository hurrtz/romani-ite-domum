extends "../tests/play_scene.gd"

const Rest = preload("breaks.gd")
const Portrait = preload("../interface/carrier.gd")

func run() -> void:
	start()
	for n in 4:
		var sim = game.Sim.new()
		sim.begin(144,"shore",n)
		assert(sim.pave(G.at(-3,1),G.at(0,1))=="")
		var p: Dictionary = sim.s.carriers.filter(func(c):return c.line.size()>2).front()
		var mid := G.pos(p.line.front()).lerp(G.pos(p.line.back()),.5)
		game.replace_game(sim,mid,3.2)
		game.set_speed(0)
		game.act("person/"+str(p.id))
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
			assert(Portrait.status(sim.s,p)==Rest.ACTIONS[action])
			found[action] = true
			await frame("rest%d-%d"%[n,action])
			for field in ["job","velocity","wait","mule"]:
				var next := p.duplicate()
				next[field] = 0 if field=="job" else 1
				assert(Rest.action(sim.s,next,0.)==-1)
			if found.size()==4:
				still = pose
				break
		assert(still>=0 and phases.size()>54)
		assert(Rest.action(sim.s,p,0.)==still)
		game.hidden_ui = true
		await frame("still%d"%n)
		await restore_shot("still%d"%n,"again%d"%n)
		assert(Rest.action(game.sim.s,game.sim.s.carriers[p.id],0.)==still)
	var waiting := {}
	var sim = game.Sim.new()
	sim.begin(144,"village")
	for tick in 100:
		sim.advance()
		for p in sim.s.carriers:
			var id := Rest.action(sim.s,p,0.)
			if id>=0:
				waiting[id] = true
	assert(waiting.size()>10)
	print("PASS four roadside gestures, interrupted by walks, loads and mule work, all four banks and exact reload")
	await finish()
