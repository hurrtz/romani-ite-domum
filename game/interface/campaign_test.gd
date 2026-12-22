extends "../tests/play_scene.gd"

const Plan = preload("../tests/route.gd")
const Story = Plan.Story

func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	game._input(event)

func test_orders(port: int) -> void:
	var before: Dictionary = game.sim.s.duplicate(true)
	var actions := [
		["saw","mill","wharf","charter"],
		["lodge","forester","hunter","well","pantry"],
		["council","council","council"],
		["sandpit","potter","factor","cheese"],
		["wharf","council","charter"]
	]
	await frame("welcome%d"%port)
	hit("fold")
	await frame("folded%d"%port)
	assert(game.fold_goal)
	hit("fold")
	await frame("card%d"%port)
	hit("logbook")
	for i in actions[port].size():
		await frame("chapter%d-goal%d"%[port,i])
		assert(game.modal=="logbook")
		hit("task/%d"%i)
		var action: String = actions[port][i]
		if action in ["charter","council"]:
			assert(game.modal==action)
			if action=="council":
				var e: Dictionary = game.sim.s.landmarks[game.council.cell]
				assert((e.id<Story.Places.CULTURE)==(port==2 and i==0))
			game.cancel()
		else:
			assert(game.tool=="build" and game.kind==action,"%s %s"%[game.kind,action])
			game.cancel()
		press(KEY_V)
	assert(game.sim.s==before)
	press(KEY_V)
	assert(not game.modal)
	press(KEY_F10)
	press(KEY_V)
	assert(game.modal=="logbook" and not game.hidden_ui)
	await frame("goaldetail%d"%port)
	if port==3:
		hit("chain/oil")
		assert(game.modal=="recipes" and game.recipes.focus=="oil")
		await frame("oilmap")
	game.cancel()
	assert(game.modal=="")

func cross(port: int) -> void:
	var plan := Plan.new()
	plan.plan(game.sim)
	var visited := {}
	for tick in 60000:
		if game.step():
			break
		if tick%10!=0:
			continue
		plan.command(game.sim)
		var stage := Story.outstanding(game.sim.s)
		if visited.has(stage):
			continue
		visited[stage]=true
		game.act("logbook")
		await frame("during%d-%d"%[port,stage])
		hit("close")
		await frame("progress%d-%d"%[port,stage])
	assert(game.modal=="arrival" and game.journal.unlocked==port+1)
	if not game.sound.silent:
		assert(game.sound.narrator.event=="landfall%d"%port)
	var time: int = game.sim.s.campaign.done
	assert(time>0 and game.journal.best(port,game.sim.s.culture)==time)
	await frame("arrived%d"%port)
	hit("close")
	assert(not game.step() and game.sim.s.campaign.done==time)
	await frame("stay%d"%port)
	hit("arrival")
	await frame("again%d"%port)
	hit("nextchapter")
	assert(game.front and game.modal=="campaign" and game.campaign.port==mini(port+1,4))

func run() -> void:
	start()
	game.act("title")
	await frame("home")
	hit("campaign")
	await frame("map")
	assert(game.campaign.port==0 and game.front)
	hit("port/3")
	await frame("preview")
	assert(not game.hud.hits.any(func(r):return r[1]=="setsail"))
	game.act("setsail")
	assert(game.front)
	press(KEY_RIGHT)
	assert(game.campaign.port==4)
	press(KEY_ESCAPE)
	assert(game.front and game.modal=="title")
	press(KEY_C)
	for i in Story.PORTS.size():
		await frame("select%d"%i)
		assert(game.campaign.port==i)
		if i==4:
			hit("pilot/2")
			await frame("choose")
		hit("setsail")
		game.set_speed(0)
		assert(not game.front and game.sim.s.campaign.port==i)
		assert(game.sim.s.culture==Story.culture(i,2))
		if not game.sound.silent:
			assert(game.sound.narrator.event=="story%d"%i)
		await test_orders(i)
		await cross(i)
		await frame("after%d"%i)
		hit("port/%d"%i)
		await frame("stamp%d"%i)
		hit("reply")
		await frame("letter%d"%i)
		assert(game.campaign.reply)
		hit("port/%d"%mini(i+1,4))
		assert(not game.campaign.reply)
	assert(game.journal.times.size()==5 and not game.journal.pending)
	press(KEY_1)
	await frame("all")
	hit("setsail")
	assert(game.sim.s.campaign=={"port":0,"done":-1,"gate":game.sim.s.campaign.gate,"found":-1})
	assert(game.journal.unlocked==5)
	print("PASS five playable chapters, choices, live objectives, story letters, keepsakes, continued settlement and replay")
	await finish()
