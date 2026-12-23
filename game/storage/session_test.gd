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
	assert(game.front and not game.hud.panes and not store.exists("auto"))
	game.act("open/new")
	game.act("begin")
	assert(not game.front and not store.exists("previous") and store.read("auto").state.seed==144)
	# (-1, 2) is a steep small plot on the lattice; (-1, 1) shares the Hall flag.
	game.world_click(G.at(-1,1))
	assert(game.hud.has("ground/%d"%G.at(-1,1)))
	game.act("build/%d/saw/0"%G.at(-1,1))
	assert(game.sim.s.sites.has(G.at(-1,1)) and not game.hud.panes)
	assert(game.sim.connected(G.at(-1,1)))
	assert(preload("../tests/shift.gd").until(game.sim,func():return game.sim.count("saw")==1))
	assert(game.sim.count("saw") == 1)
	var finished: int=game.sim.s.tick
	game.act("open/saves/save")
	game.act(".save/one","saves/save")
	assert(store.exists("one"))
	game.act("title")
	game.act("open/new")
	game.next_seed = 22
	game.act("begin")
	assert(game.sim.s.seed == 22 and game.sim.count("saw") == 0)
	assert(store.read("previous").state.seed == 144)
	# A slot in use, and the island in play, are given up on a second click.
	game.act("open/saves/save")
	var page=game.hud.page_of("saves/save")
	game.act(".sure/one","saves/save")
	assert(page.sure=="one" and store.read("one").state.seed == 144)
	game.act("close/saves/save")
	game.act("open/saves/load")
	game.act(".load/one","saves/load")
	assert(not game.hud.panes)
	assert(game.sim.count("saw") == 1)
	game.auto_elapsed = 61
	game._process(0.01)
	assert(store.read("auto").state.seed == 144)
	game.queue_free()
	await process_frame
	var loaded = Island.instantiate()
	loaded.disk = store
	root.add_child(loaded)
	assert(loaded.front and not loaded.hud.panes and not loaded.hud.front.current.is_empty())
	loaded.act("continue")
	assert(not loaded.front)
	assert(loaded.sim.count("saw") == 1)
	assert(loaded.sim.s.tick >= finished)
	loaded.queue_free()
	await process_frame
	# The last island comes from an earlier version of the game. It keeps its
	# bytes under another name, and the new island is saved as usual.
	var kept:={}
	for suffix in ["",".bak"]:
		var data:=store.decode(store.path("auto")+suffix,Saves.MAX_BYTES)
		data.version=Saves.VERSION-1
		var body:=var_to_bytes(data)
		var file := FileAccess.open(store.path("auto")+suffix,FileAccess.WRITE)
		file.store_buffer(store.digest(body))
		file.store_buffer(body)
		file.close()
		kept[suffix]=FileAccess.get_file_as_bytes(store.path("auto")+suffix)
	for round in 2:
		var later = Island.instantiate()
		later.disk = store
		root.add_child(later)
		if round==0:
			# Looking around at the title moves no file.
			assert(later.hud.has("ask/recovery") and later.hud.halted())
			later.act("close/ask/recovery")
			for suffix in kept:assert(FileAccess.get_file_as_bytes(store.path("auto")+suffix)==kept[suffix])
			later.act("open/new")
			later.act("begin")
		else:
			assert(not later.hud.panes and not later.hud.front.current.is_empty())
			later.act("continue")
		assert(not later.front and not later.write_protected and later.save_issue.is_empty())
		for i in 25:later.sim.advance()
		later.auto_elapsed = 61
		later._process(0.01)
		assert(store.read("auto").state.tick==later.sim.s.tick)
		for suffix in kept:assert(FileAccess.get_file_as_bytes(dir.path_join("auto.v%d.wake"%(Saves.VERSION-1))+suffix)==kept[suffix])
		later.queue_free()
		await process_frame
	# Damaged files are kept the same way, whichever island comes next.
	for suffix in ["",".bak"]:
		var file := FileAccess.open(store.path("auto")+suffix,FileAccess.WRITE)
		file.store_string("partial save")
		file.close()
	var recovering = Island.instantiate()
	recovering.disk = store
	root.add_child(recovering)
	assert(recovering.write_protected and recovering.hud.has("ask/damaged"))
	recovering.act("close/ask/damaged")
	recovering.act("open/saves/load")
	recovering.act(".load/one","saves/load")
	assert(recovering.sim.count("saw") == 1 and not recovering.write_protected)
	recovering.auto_elapsed = 120
	recovering._process(0.1)
	assert(store.read("auto").state==recovering.sim.s)
	for suffix in ["",".bak"]:
		assert(FileAccess.get_file_as_string(dir.path_join("auto.damaged.wake")+suffix) == "partial save")
	assert(recovering.store_game("three"))
	var saved:Dictionary=store.read("three").state
	assert(saved==recovering.sim.s and saved.sites.size()==2)
	assert(saved.sites[G.HOME].founding and saved.sites[G.at(-1,1)].kind=="saw")
	recovering.queue_free()
	await process_frame
	var failed = Island.instantiate()
	failed.disk = Saves.new(store.path("three"))
	root.add_child(failed)
	failed.act("open/new")
	failed.act("begin")
	assert(failed.front and failed.hud.has("new") and not failed.save_issue.is_empty())
	# The automatic save breaks while the title is open.
	for suffix in ["",".bak"]:
		var file := FileAccess.open(store.path("auto")+suffix,FileAccess.WRITE)
		file.store_string("partial save")
		file.close()
	failed.disk = store
	failed.act("begin")
	assert(failed.front and not failed.save_issue.is_empty())
	assert(failed.resume_game("three") and not failed.front)
	failed.disk = Saves.new(store.path("three"))
	failed.hidden_ui = true
	failed.quit_safely()
	assert(failed.hud.has("ask/exit_error") and not failed.hidden_ui)
	assert(store.read("three").state==saved)
	failed.queue_free()
	await process_frame
	for file in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(file))
	DirAccess.remove_absolute(dir)
	print("PASS save slots, checkpoints, Continue, islands of an earlier version, damaged files and quit failure")
	quit()
