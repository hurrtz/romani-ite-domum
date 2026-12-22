extends "../tests/play_scene.gd"

const Guide = preload("handbook.gd")

func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	game._input(event)

func measure(entry: Array) -> void:
	var hud=game.hud
	assert(hud.length_of(entry[2],20,hud.heavy)<=613,entry[2])
	var line:=""
	var rows:=1
	for word in entry[3].split(" "):
		var next: String=line+" "+word if line!="" else word
		if hud.length_of(next,18)>613:
			rows+=1
			line=word
		else:
			line=next
	assert(rows<=4,entry[3])

func run() -> void:
	start()
	await frame("start")
	assert(Guide.TOPICS.size()==Guide.LESSONS.size()+3)
	for page in Guide.LESSONS+[Guide.VOYAGES]:
		for entry in page:measure(entry)
	for item in Guide.TOPICS:assert(game.hud.length_of(item[1],17,game.hud.heavy)<160,item[1])
	hit("help")
	game.set_speed(4)
	for page in Guide.TOPICS.size():
		await frame("page%d" % page)
		assert(game.modal == "help" and game.topic == page and game.sim.s.tick == 0)
		assert(game.hud.hits.any(func(row):return row[1]=="topic/"+str(page) and game.hud.hit(row[0].get_center())==row[1]))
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
	for page in [11,12,13,14,15,16,17,18]:
		for link in Guide.links(game,page):
			game.act("topic/"+str(page))
			await frame(link[0])
			hit(link[2])
			var id: String = link[2].get_slice("/",1)
			if link[2].begins_with("chain/"):
				assert(game.modal=="recipes" and game.recipes.focus==id)
			elif link[2] in ["census","equipment"]:
				assert(game.modal=="census" and (game.census.kit!="")==(link[2]=="equipment"))
			else:
				assert(game.tool=="build" and game.kind==id)
	var pavilion:=preload("../tests/fairgrounds.gd").pavilion(game.sim)
	game.act("topic/18")
	await frame("pavilion")
	hit("inspect/"+str(pavilion))
	assert(game.modal=="" and game.selected==pavilion and game.center==G.pos(pavilion))
	for mode in game.Sim.MODES:
		for culture in preload("res://core/communities.gd").NAMES.size():
			var town = game.Sim.new()
			town.begin(144,mode,culture)
			game.replace_game(town,game.HOME_CAMERA,game.DEFAULT_ZOOM)
			game.set_speed(0)
			game.act("topic/0")
			await frame("%s%d" % [mode,culture])
			measure(Guide.opening(game))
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
	hit("topic/18")
	await frame("guest-pavilion")
	assert(not game.hud.hits.any(func(row):return row[1]=="choose/pavilion" or row[1].begins_with("inspect/")))
	hit("visit")
	assert(not game.watching and game.modal=="")
	game.sim.s.ribbon = true
	game.act("topic/0")
	await frame("later")
	assert(Guide.opening(game)[0]=="yard")
	hit("crossing")
	assert(game.modal=="crossing")
	game.act("title")
	game.act("topic/21")
	await frame("voyages")
	hit("campaign")
	await frame("first-chapter")
	hit("setsail")
	game.set_speed(0)
	game.act("topic/0")
	await frame("guidance")
	assert(Guide.opening(game)[2]=="First Light")
	hit("logbook")
	assert(game.modal=="logbook")
	print("PASS handbook mouse and keys, every chapter, paused clock, twelve openings, visiting and voyage")
	await finish()
