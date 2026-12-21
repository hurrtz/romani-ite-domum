extends "../tests/play_scene.gd"

func run() -> void:
	start()
	game.sim.begin(144,"village")
	var here:=G.at(-11,3)
	game.center=G.pos(here)
	game.magnification=2.
	game.world_click(here,false)
	assert(game.modal=="")
	for key in game.PASSPHRASE+[KEY_F7]:
		var event:=InputEventKey.new()
		event.pressed=true
		event.keycode=key
		game._input(event)
	assert(game.winter and game.sim.revealed)
	await frame("before")
	click(game.screen(G.pos(here)))
	await frame("landing")
	assert(game.modal=="landing")
	hit("close")
	assert(game.sim.count("hall")==1)
	game.act("foundhall")
	await frame("cancelled")
	assert(game.sim.count("hall")==1)
	click(game.screen(G.pos(here)))
	await frame("retry")
	hit("foundhall")
	await frame("stores")
	assert(game.sim.count("hall")==2 and game.selected==here and game.modal=="")
	hit("shelf/Gear")
	await frame("equipment")
	var third:=-1
	for cell in game.sim.s.land:
		if game.sim.landing(cell):
			third=cell
			break
	assert(third>=0)
	game.center=G.pos(third)
	await frame("third-site")
	click(game.screen(game.center))
	await frame("third-prompt")
	assert(game.modal=="landing" and game.selected==third)
	hit("foundhall")
	assert(game.winter and game.sim.count("hall")==3)
	game.hidden_ui=true
	game.sim.revealed=false
	await frame("town")
	await restore_shot("town","restored")
	assert(not game.winter and game.sim.count("hall")==3)
	print("PASS winter landing, cancellation, local inventory, restored settlement without overrides")
	await finish()
