extends SceneTree

const G = preload("../core/grid.gd")
const Island = preload("../island.tscn")
var game
var album := ""

func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--album="):
			album = arg.trim_prefix("--album=")
	run.call_deferred()

func frame(label: String) -> void:
	await process_frame
	await process_frame
	if album != "" and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		assert(image.save_png(album.path_join(label+".png")) == OK)

func hit(command: String) -> void:
	for item in game.hud.hits:
		var point: Vector2 = item[0].get_center()
		if item[1] == command and game.hud.hit(point) == command:
			click(point)
			return
	assert(false,"Button missing " + command)

func click(point: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = point
		game.mouse_button(event)

func run() -> void:
	game = Island.instantiate()
	game.isolated = true
	root.add_child(game)
	game.set_process_input(false)
	game.set_speed(0)
	var sim = game.sim
	var queue := {
		G.at(-2,2): "saw", G.at(0,3): "mill", G.at(0,2): "oven",
		G.at(2,2): "house", G.at(2,0): "house", G.at(4,2): "wharf",
		G.at(-2,0): "fold", G.at(1,4): "loom"
	}
	for cell in queue:
		game.act("choose/"+queue[cell])
		game.world_click(cell,false)
		assert(sim.s.sites.has(cell))
	for tick in 8000:
		sim.advance()
		if sim.s.orders >= 3 and sim.of_kind("light") < 0:
			for cell in sim.open_land:
				if sim.can_build(cell,"light") == "":
					game.act("choose/light")
					game.world_click(cell,false)
					break
		if sim.s.ribbon:
			break
	assert(sim.s.ribbon)
	await frame("charter-finished")
	for kind in ["post","yard"]:
		hit("crossing")
		await frame("crossing-"+kind)
		assert(game.modal == "crossing" and game.survey.kind == kind)
		hit("survey")
		await frame("suggest-"+kind)
		assert(game.tool == "build" and game.kind == kind and game.suggested >= 0)
		var plot: int = game.suggested
		click(game.world.to_global(G.pos(plot)))
		assert(sim.s.sites[plot].kind == kind and game.suggested == -1)
		for tick in 2200:
			sim.advance()
			if sim.count(kind) and (kind != "post" or sim.Garrison.roster(sim.s,plot).size() > 0):
				break
		assert(sim.count(kind) == 1)
		await frame("completed-"+kind)
	hit("crossing")
	await frame("crossing-work")
	hit("survey")
	await frame("shipyard")
	assert(game.selected == sim.of_kind("yard"))
	hit("priority")
	var yard: Dictionary = sim.s.sites[game.selected]
	assert(yard.priority)
	for phase in 3:
		for tick in 9000:
			sim.advance()
			if yard.stage > phase:
				break
		assert(yard.stage == phase+1)
		await frame("skylark-%d" % yard.stage)
	assert(sim.s.has("launch_tick"))
	hit("crossing")
	await frame("crossing-record")
	hit("survey")
	assert(game.selected == sim.of_kind("yard"))
	print("PASS guided extension, shipyard placement, three visible ship stages and voyage record")
	game.sound.shutdown()
	await create_timer(0.15).timeout
	game.queue_free()
	await process_frame
	quit()
