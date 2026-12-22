extends "../tests/play_scene.gd"

const Siege=preload("../core/siege.gd")

func run() -> void:
	start()
	for seed_value in [144,143]:
		var town=game.Sim.new()
		town.begin(seed_value,"race")
		var s:Dictionary=town.s
		var cell:int=s.landmarks.keys().front()
		var e:Dictionary=town.rival.s.landmarks[cell]
		e.found=0
		e.resolved=0
		e.hall=G.HOME
		e.choice="search"
		town.rival.update_sight()
		game.replace_game(town,game.HOME_CAMERA,game.DEFAULT_ZOOM)
		game.set_speed(0)
		await frame("race")
		hit("siege")
		await frame("stakes")
		hit("close")
		assert(not s.has("siege"))
		game.act("inspect/"+str(G.HOME))
		await frame("challenge")
		hit("siege")
		await frame("confirm")
		hit("challenge")
		game.set_speed(0)
		assert(s.has("siege") and not game.modal)
		var ticks:int=Siege.Party.Duel.TICKS
		for i in 2*ticks+38:game.step()
		await frame("rounds")
		assert(game.read_only() and not game.tool)
		game.act("palette")
		assert(not game.palette)
		for i in 3*ticks:
			if game.step():break
		assert(game.modal=="siege")
		if Siege.won(s):
			await frame("win")
			hit("close")
			game.act("visit")
			game.world_click(G.HOME,false)
			await frame("ruins")
			hit("hallrelics")
			await frame("finds")
			hit("siege")
			await frame("recover")
			hit("recover")
			game.set_speed(0)
			while s.salvage.stage!="back":town.advance()
			await frame("cleared")
			for i in 50:town.advance()
			hit("siege")
			await frame("ship")
			hit("close")
			game.act("visit")
			while s.salvage.stage!="deposit":town.advance()
			await frame("return")
			while s.siege.stage!="claimed":town.advance()
			game.act("inspect/"+str(G.HOME))
			game.act("hallrelics")
			await frame("home")
			assert(s.spoils==[0] and s.landmarks[cell].resolved<0 and town.relics.has(0))
			hit("relic/"+str(cell))
			await frame("exhibit")
			assert(game.modal=="treasury")
			hit("close")
		else:
			await frame("loss")
			hit("close")
			game.act("palette")
			game.act("choose/well")
			game.world_click(G.HOME,false)
			await frame("lost")
			assert(game.read_only() and not game.palette and game.selected==G.HOME)
			for i in 550:game.step()
			assert(s.siege.stage=="claimed" and s.tick==0)
	print("PASS guard challenge opt-in, both verdicts, closed island, ruins, scout ship, captured exhibit and local discovery")
	await finish()
