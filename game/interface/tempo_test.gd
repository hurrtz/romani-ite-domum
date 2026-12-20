extends "../tests/play_scene.gd"

func press(key:Key,option:=false,physical:Key=KEY_NONE) -> void:
	var event:=InputEventKey.new()
	event.pressed=true
	event.keycode=key
	event.physical_keycode=physical
	event.alt_pressed=option
	game._input(event)

func run() -> void:
	start()
	game.set_process(false)
	var town=game.sim
	var expected=game.Sim.new()
	town.begin(144,"race")
	expected.begin(144,"race")
	var tick:=0
	press(KEY_P)
	for n in 6:
		press(KEY_1+n)
		press(KEY_1+n,true)
		assert(game.speed==1)
	press(KEY_F7)
	assert(not game.reveal)
	game.act("speed/4")
	assert(game.speed==1)
	press(KEY_W)
	press(KEY_N)
	assert(game.modal=="census")
	game.cancel()
	game.act("ledger")
	for key in game.PASSPHRASE:press(key)
	assert(not game.winter)
	game.cancel()
	game.reset_tools()
	for key in game.PASSPHRASE:press(key)
	assert(game.winter and not game.modal and not game.traffic and not game.tool)
	press(KEY_F7)
	assert(game.reveal)
	press(KEY_F7)
	assert(not game.reveal)
	press(KEY_UNKNOWN,true,KEY_3)
	assert(game.speed==3)
	for rate in [1,2,3,4,5,6,0,1]:
		if rate==0:press(KEY_P)
		else:press(KEY_1+rate-1,true)
		assert(game.speed==rate)
		var frames:=60 if rate!=2 else 120
		for i in 3*frames:
			game._process(1.0/frames)
		tick+=10*rate
		for i in 10*rate:expected.advance()
		assert(town.s.tick==tick and town.rival.s.tick==tick)
		assert(town.s==expected.s and absf(game.accumulator)<1e-8)
	game._process(.075)
	game._process(.075)
	assert(town.s.tick==tick and is_equal_approx(game.accumulator,.05))
	game.act("pause")
	game._process(.2)
	press(KEY_4,true)
	game.act("ledger")
	game._process(.2)
	assert(town.s.tick==tick and is_equal_approx(game.accumulator,.05))
	game.act("close")
	game._process(.0375)
	assert(town.s.tick==tick+1 and game.accumulator<1e-8)
	press(KEY_P)
	press(KEY_P)
	assert(game.speed==4)
	game.replace_game(town,Vector2.ZERO,1.)
	assert(not game.reveal and not game.winter and game.speed==1 and game.last_speed==1)
	print("PASS normal 1x, winter, physical Option and 1-6, F7, pause, clock continuity and replacement of both shores")
	await finish()
