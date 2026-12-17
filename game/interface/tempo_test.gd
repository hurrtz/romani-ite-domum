extends "../tests/play_scene.gd"

func run() -> void:
	start()
	game.set_process(false)
	var town=game.sim
	var expected=game.Sim.new()
	town.begin(144,"race")
	expected.begin(144,"race")
	var tick:=0
	for rate in [1,2,4,0,1]:
		game.act("speed/%d"%rate)
		var frames:=60 if rate!=2 else 120
		for i in frames:
			game._process(1.0/frames)
		tick+=5*rate
		for i in 5*rate:expected.advance()
		assert(town.s.tick==tick and town.rival.s.tick==tick)
		assert(town.s==expected.s and absf(game.accumulator)<1e-8)
	game._process(.1)
	assert(town.s.tick==tick and is_equal_approx(game.accumulator,.05))
	game.act("speed/0")
	game._process(.2)
	game.act("speed/4")
	game.act("ledger")
	game._process(.2)
	assert(town.s.tick==tick and is_equal_approx(game.accumulator,.05))
	game.act("close")
	game._process(.025)
	assert(town.s.tick==tick+1 and game.accumulator<1e-8)
	print("PASS 5, 10 and 20 steps per real second on both shores with continuous fractional time and pause")
	await finish()
