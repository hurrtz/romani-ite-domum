extends "../tests/play_scene.gd"

const Guide = preload("handbook.gd")

func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	game._input(event)

func run() -> void:
	start()
	await frame("start")
	hit("help")
	game.set_speed(4)
	for page in Guide.TOPICS.size():
		await frame("page%d" % page)
		assert(game.modal == "help" and game.topic == page and game.sim.s.tick == 0)
		for entry in Guide.links(game,page):
			var command: String = entry[2]
			assert(game.hud.hits.any(func(row): return row[1] == command and game.hud.hit(row[0].get_center()) == command))
		press(KEY_RIGHT)
	assert(game.topic == 0)
	press(KEY_LEFT)
	assert(game.topic == Guide.TOPICS.size()-1)
	await frame("keys")
	hit("audio")
	assert(game.modal == "audio")
	game.set_speed(0)
	press(KEY_ESCAPE)
	press(KEY_F1)
	await frame("returned")
	hit("topic/2")
	await frame("supplies")
	hit("chain/ration")
	assert(game.modal=="recipes" and game.recipes.focus=="ration")
	game.act("topic/6")
	await frame("challenge")
	hit("council")
	assert(game.modal=="council")
	for good in ["meal","cider"]:
		game.act("topic/8")
		await frame("banquet-"+good)
		hit("chain/"+good)
		assert(game.modal=="recipes" and game.recipes.focus==good)
	game.act("topic/9")
	await frame("partners")
	hit("council")
	assert(game.modal=="council")
	for page in [11,12,13]:
		for link in Guide.links(game,page):
			game.act("topic/"+str(page))
			await frame(link[0])
			hit(link[2])
			var id: String = link[2].get_slice("/",1)
			if link[2].begins_with("chain/"):
				assert(game.modal=="recipes" and game.recipes.focus==id)
			else:
				assert(game.tool=="build" and game.kind==id)
	for mode in game.Sim.MODES:
		for culture in 4:
			var town = game.Sim.new()
			town.begin(144,mode,culture)
			game.replace_game(town,game.HOME_CAMERA,game.DEFAULT_ZOOM)
			game.set_speed(0)
			game.act("topic/0")
			await frame("%s%d" % [mode,culture])
			assert(Guide.opening(game)[0]==("lodge" if mode=="shore" else "saw"))
			hit("track")
			assert(game.kind==town.next_kind() and game.modal=="")
			game.act("topic/5")
			await frame("post%d" % culture)
			hit("choose/post")
			assert(game.tool=="build" and game.kind=="post")
	game.visit()
	game.act("topic/0")
	await frame("guest")
	assert(Guide.opening(game)[0]=="hall")
	hit("topic/5")
	await frame("guest-watch")
	assert(not game.hud.hits.any(func(row): return row[1] in ["choose/post","council"]))
	hit("topic/9")
	await frame("guest-partners")
	assert(not game.hud.hits.any(func(row): return row[1]=="council"))
	hit("topic/13")
	await frame("guest-orders")
	assert(not game.hud.hits.any(func(row): return row[1] in ["choose/factor","choose/store"]))
	hit("visit")
	assert(not game.watching and game.modal=="")
	game.sim.s.ribbon = true
	game.act("topic/0")
	await frame("later")
	assert(Guide.opening(game)[0]=="yard")
	hit("crossing")
	assert(game.modal=="crossing")
	print("PASS handbook mouse and keys, every chapter, paused clock, twelve openings, visiting and voyage")
	await finish()
