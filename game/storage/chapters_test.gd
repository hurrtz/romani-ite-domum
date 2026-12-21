extends "../tests/play_scene.gd"

const IslandFrames = preload("../view/frames.gd")
const Disk = preload("saves.gd")
const Plan = preload("../tests/route.gd")
var folder := OS.get_cache_dir().path_join("alderwake-story-%d"%Time.get_ticks_usec())
var disk := Disk.new(folder)

func boot() -> void:
	game = Island.instantiate()
	game.disk = disk
	game.sound.file = folder.path_join("sound.cfg")
	root.add_child(game)
	game.set_process_input(false)
	assert(game.front and game.journal.folder==folder)

func run() -> void:
	boot()
	assert(not game.begin_chapter(1,2))
	assert(not disk.exists("auto"))
	assert(game.begin_chapter(0,2) and game.sim.s.culture==0)
	assert(not game.begin_chapter(0,2))
	var plan := Plan.new()
	plan.plan(game.sim)
	for i in 550:
		assert(not game.step())
		if i%10==0: plan.command(game.sim)
	game.center = Vector2(-30,77)
	game.act("title")
	assert(game.front and game.journal.times.is_empty())
	game.queue_free()
	await process_frame
	assert(IslandFrames._loading.is_empty(),"A removed island still holds a pending texture read")
	boot()
	assert(game.welcome.current.port==0 and game.journal.unlocked==0)
	game.act("continue")
	assert(game.center==Vector2(-30,77) and game.sim.s.tick==550)
	# Exercise the real frame loop on the final few seconds at top speed.
	# On the Settlers II lattice the quay and the light wait for pickets to
	# claim more coast, so the light is placed later than on the old grid.
	for i in range(550,12000):
		if game.sim.of_kind("light")>=0:
			break
		assert(not game.step())
		if i%10==0: plan.command(game.sim)
	assert(game.sim.of_kind("light")>=0)
	game.hidden_ui = true
	game.set_speed(4)
	for i in ceili(224./(.20*game.speed*game.GAME_SECONDS_PER_SECOND)):
		game._process(.20)
		if game.modal: break
	assert(game.modal=="arrival" and not game.hidden_ui)
	var done: int = game.sim.s.campaign.done
	assert(done>550 and done==game.sim.s.tick and game.accumulator==0)
	game._process(.25)
	assert(game.sim.s.tick==done and game.journal.unlocked==1)
	assert(disk.read("auto").state.campaign.done==done and not game.save_issue)
	assert(disk.summaries().auto.begins_with("Chapter I "))
	assert(game.store_game("one"))
	game.act("close")
	game._process(.15)
	assert(game.sim.s.tick>done and game.sim.s.campaign.done==done and game.modal=="")
	var seal: String = game.journal.path(0)
	assert(FileAccess.file_exists(seal))
	game.queue_free()
	await process_frame
	assert(IslandFrames._loading.is_empty(),"A removed island still holds a pending texture read")
	boot()
	assert(game.journal.best(0)==done and game.journal.unlocked==1)
	game.act("continue")
	assert(game.sim.s.tick==done and game.modal=="")
	assert(not game.step())
	game.act("title")
	assert(game.begin_chapter(1,3))
	assert(game.sim.s.culture==2 and disk.read("previous").state.campaign.done==done)
	game.act("new")
	game.act("begin")
	assert(not game.sim.s.has("campaign") and game.journal.unlocked==1)
	game.queue_free()
	await process_frame
	assert(IslandFrames._loading.is_empty(),"A removed island still holds a pending texture read")
	# Recover the chapter from its finished manual slot. A failure to
	# write the stamp must not prevent the island from loading.
	assert(DirAccess.remove_absolute(seal)==OK)
	boot()
	assert(game.journal.unlocked==0 and not FileAccess.file_exists(seal))
	game.journal.folder = disk.path("one")
	assert(game.resume_game("one"))
	assert(game.journal.pending and game.journal.unlocked==1)
	game.act("title")
	game.quit_safely()
	assert(game.front and game.modal=="exit_story")
	game.act("close")
	game.journal.folder = folder
	game.act("retry")
	assert(not game.journal.pending and FileAccess.file_exists(seal))
	assert(game.begin_chapter(0,0))
	assert(game.journal.unlocked==1 and game.journal.best(0)==done)
	assert(game.sim.s.campaign.done<0 and game.sim.s.tick==0)
	game.queue_free()
	await process_frame
	assert(IslandFrames._loading.is_empty(),"A removed island still holds a pending texture read")
	for name in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
	print("PASS chapter writes, 4x finish, mid-voyage Continue, play on, replay, independent scores and recovery on resume")
	quit()
