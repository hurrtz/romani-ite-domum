extends SceneTree

# Record independent channels, then put the listener above a busy street.
# Keep the mix deterministic and exercise normal quit with active streams.
const Island = preload("../island.tscn")
const G = preload("../core/grid.gd")
const FPS := 30

func _init() -> void:
	run.call_deferred()

func run() -> void:
	var game = Island.instantiate()
	game.isolated = true
	root.add_child(game)
	game.set_process_input(false)
	game.act("music")
	game.act("effects")
	for frame in 22*FPS:
		match frame:
			120:
				game.act("voices")
				game.act("effects")
				game.act("inspect/"+str(game.sim.of_kind("lodge")))
				game.act("watch")
			225:
				game.act("choose/saw")
				game.world_click(G.at(-2,2),false)
			270:
				game.act("effects")
				game.act("music")
			420:
				game.act("voices")
				game.act("effects")
				for channel in ["music","effects","voices"]:
					game.act("volume/"+channel+"/100")
				game.act("home")
				game.act("speed/4")
				game.act("listen")
				game.sound.cue("discovery")
			495:
				game.sound.cue("bell")
				game.act("listen")
			570:
				game.act("music")
				game.act("effects")
				game.act("voices")
		await process_frame
	game.act("music")
	game.act("effects")
	game.act("voices")
	game.act("listen")
	game.sound.cue("discovery")
	await process_frame
	await process_frame
	assert(game.sound.narrator.playing and game.sound.sounds.discovery.playing)
	print("PASS isolated audio recording, normal exit with active streams")
	game.act("quit")
