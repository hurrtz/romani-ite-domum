extends SceneTree

# Record independent channels, then put the listener above a busy street.
# Keep the mix deterministic and exercise normal quit with active streams.
const Island = preload("../island.tscn")
const G = preload("../core/grid.gd")
const FPS := 30
const Plan = preload("fairgrounds.gd")

func _init() -> void:
	run.call_deferred()

func run() -> void:
	var game = Island.instantiate()
	game.isolated = true
	root.add_child(game)
	game.set_process_input(false)
	game.act("music")
	game.act("effects")
	for frame in 35*FPS:
		match frame:
			120:
				game.act("voices")
				game.act("effects")
				game.act("inspect/"+str(game.sim.of_kind("lodge")))
				game.act("watch")
			225:
				if not game.auto_road:game.act("auto")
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
				game.set_speed(4)
				game.act("listen")
				game.sound.cue("discovery")
			495:
				game.sound.cue("bell")
				game.act("listen")
			570:
				game.act("music")
				game.act("effects")
				game.act("voices")
			660:
				game.act("music")
				game.act("effects")
				game.act("voices")
				open_fair(game)
			696:
				assert(game.sound.dance.playing and game.sound.dance.guest==3)
				assert(game.sound.narrator.speak("pavilion"))
			831:
				assert(game.sound.narrator.speak("pavilion1"))
			909:
				assert(game.sound.dance.playing)
			978:
				assert(not game.sound.dance.playing and game.sim.s.fairs[3]==1)
				assert(game.sound.narrator.event=="lantern_nights")
		await process_frame
	game.act("listen")
	game.sound.cue("discovery")
	await process_frame
	await process_frame
	assert(game.sound.narrator.playing and game.sound.sounds.discovery.playing)
	print("PASS isolated audio recording, normal exit with active streams")
	game.act("quit")

func open_fair(game) -> void:
	var sim=game.Sim.new()
	sim.begin(144,"village",3)
	var site:=Plan.pavilion(sim)
	assert(sim.Fair.request(sim,site,3)=="")
	Plan.Partner.add(sim,sim.Fair.EVENTS[3].cost)
	assert(Plan.Shift.until(sim,func():return sim.s.fair.stage=="open",3500))
	sim.notices.clear()
	game.replace_game(sim,G.pos(site),1.85)
	game.set_speed(4)
