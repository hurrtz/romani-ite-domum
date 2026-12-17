extends SceneTree

const Island = preload("../island.tscn")
const Growth = preload("growth.gd")
const BusyShore = preload("busy_shore.gd")
var game
var draws := 0

func rendered() -> void:
	draws += 1

func _init() -> void:
	run.call_deferred()

func usage(label: String) -> void:
	var elapsed := Time.get_ticks_msec()
	var resident := ""
	# Metal's texture counter can underflow when unloading a town.
	if OS.get_name()=="macOS":
		var out := []
		if OS.execute("/bin/ps",["-o","rss=","-p",str(OS.get_process_id())],out)==0 and out:
			resident = " | %.1f MiB process RSS" % (float(out[0])/1024.)
	print("%s | %d ms since engine start%s"%[label,elapsed,resident])

func measure(label: String) -> void:
	for i in 45:
		await process_frame
	var first := draws
	var samples := PackedFloat64Array()
	var peak_nodes := 0
	var draw_calls := 0.0
	for i in 180:
		var t := Time.get_ticks_usec()
		await process_frame
		samples.append(float(Time.get_ticks_usec()-t)/1000.0)
		peak_nodes = maxi(peak_nodes,get_node_count())
		draw_calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	assert(draws-first==samples.size(),"Missed renders during "+label)
	samples.sort()
	print("%s | %d frames | %.1f fps median | %.2f ms p95 | %.2f ms max | %d nodes | %.0f draws" % [
		label,draws-first,1000.0/samples[90],samples[171],samples[-1],peak_nodes,draw_calls/180.0
	])

func profile_fair() -> void:
	var sim = BusyShore.load_town("two")
	while sim.s.fair.stage=="arriving":
		sim.advance()
	assert(sim.s.fair.stage=="open")
	var pavilion: int = sim.of_kind("pavilion")
	var opening: Dictionary = sim.s
	print("Same fair at tick %d with %d people, %d buildings, %d road sections and %d deliveries" % [
		opening.tick,opening.people.size(),opening.sites.size(),opening.carriers.size(),opening.deliveries
	])
	for view in ["Harbour","Pavilion","Whole island","Traffic"]:
		for speed in [1,4]:
			var town = game.Sim.new()
			town.restore(opening.duplicate(true))
			game.replace_game(town,Vector2.ZERO,1.26)
			match view:
				"Pavilion":
					game.center = town.G.pos(pavilion)+Vector2(0,-14)
					game.magnification = 2.2
					game.act("inspect/"+str(pavilion))
				"Whole island","Traffic":
					game.magnification = .52
					game.traffic = view=="Traffic"
			game.set_speed(speed)
			await measure("%s %dx" % [view,speed])
			assert(town.s.tick>opening.tick and town.s.fair.stage=="open")
		usage(view)

func run() -> void:
	game = Island.instantiate()
	game.isolated = true
	root.add_child(game)
	game.set_process_input(false)
	await process_frame
	RenderingServer.frame_post_draw.connect(rendered)
	await RenderingServer.frame_post_draw
	usage("First frame")
	print("Render size ",root.get_texture().get_image().get_size())
	if "--fair" in OS.get_cmdline_user_args():
		await profile_fair()
	else:
		await profile_village()
	print("PASS frame sampling")
	await game.shutdown()

func profile_village() -> void:
	await measure("Starting village")
	game.sim.begin(144,"race")
	Growth.reach_light(game.sim)
	game.visit()
	game.set_speed(4)
	await measure("Two towns, visiting Gullhaven 4x")
	game.magnification = 0.56
	game.traffic = true
	await measure("Island and traffic 4x")
	game.act("ledger")
	await measure("Ledger")
	game.act("close")
	Growth.expand(game.sim)
	var town = game.shown()
	await measure("Expanded island, %d plots, %d residents, %d road sections at 4x" % [town.s.sites.size(),town.s.people.size(),town.s.carriers.size()])
	usage("Full town")
	for region in range(1,5):
		var island=game.Sim.new()
		var number:int=[144,960,1145,2132,2151][region]
		island.begin(number,"village",region%4,{"landscape":region,"size":2,"resources":2,"supplies":1})
		game.replace_game(island,Vector2(0,-100),.52)
		game.set_speed(4)
		var shore: String = island.G.Shores.NAMES[region]
		await measure(shore+" full view 4x")
		usage(shore+" after first harvest")
