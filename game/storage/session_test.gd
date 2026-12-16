extends SceneTree

const Island = preload("../island.tscn")
const Saves = preload("saves.gd")
const G = preload("../core/grid.gd")

func _init() -> void:
	run.call_deferred()

func run() -> void:
	var dir := OS.get_cache_dir().path_join("alderwake-session-%d" % Time.get_ticks_usec())
	var store := Saves.new(dir)
	var game = Island.instantiate()
	game.disk = store
	root.add_child(game)
	game.world_click(G.at(-2,2),false)
	game.act("choose/saw")
	game.world_click(G.at(-2,2),false)
	for i in 200:
		game.sim.advance()
	assert(game.sim.count("saw") == 1)
	game.act("saves")
	game.act("save/one")
	assert(store.exists("one"))
	game.act("new")
	game.next_seed = 22
	game.act("begin")
	assert(game.sim.s.seed == 22 and game.sim.count("saw") == 0)
	assert(store.read("previous").state.seed == 144)
	game.act("saves")
	game.act("save/one")
	assert(game.modal == "overwrite" and store.read("one").state.seed == 144)
	game.act("close")
	game.act("saves")
	game.act("load/one")
	assert(game.modal == "restore")
	game.act("restore")
	assert(game.sim.count("saw") == 1)
	game.auto_elapsed = 61
	game._process(0.01)
	assert(store.read("auto").state.seed == 144)
	game.queue_free()
	await process_frame
	var loaded = Island.instantiate()
	loaded.disk = store
	root.add_child(loaded)
	assert(loaded.sim.count("saw") == 1)
	assert(loaded.sim.s.tick >= 200)
	loaded.queue_free()
	await process_frame
	for file in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(file))
	DirAccess.remove_absolute(dir)
	print("PASS manual save, overwrite guard, new island checkpoint and automatic resume")
	quit()
