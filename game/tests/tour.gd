extends SceneTree

# A scripted playthrough for local movie capture. All stock and milestones
# come from the normal simulation. Cuts omit the wait between deliveries.
const G = preload("../core/grid.gd")
const Island = preload("../island.tscn")
const Activity = preload("../view/activity.gd")
const FPS := 30
const LENGTH := 48
var game
var sim
var yard := -1
var light := -1
var yard_view := Vector2.ZERO
var last_view := Vector2.ZERO
var launch := PackedVector2Array()

func _init() -> void:
	run.call_deferred()

func skip_until(check: Callable, label: String) -> void:
	for tick in 10000:
		if check.call():
			break
		sim.advance()
	assert(check.call(), "No progress at " + label)
	sim.notices.clear()
	game.message_left = 0.0
	print("Tour  ·  %s  ·  %.1f s  ·  %d deliveries" % [label,sim.s.tick*sim.STEP,sim.s.deliveries])

func site(kind: String, cell: int) -> void:
	game.act("choose/"+kind)
	game.world_click(cell,false)
	assert(sim.s.sites.has(cell) and sim.s.sites[cell].kind == kind,kind)

func place_suggestion() -> int:
	game.act("survey")
	var cell: int = game.suggested
	assert(cell >= 0)
	game.world_click(cell,false)
	assert(sim.s.sites.has(cell))
	return cell

func run() -> void:
	game = Island.instantiate()
	game.isolated = true
	root.add_child(game)
	game.set_process_input(false)
	sim = game.sim
	for i in 51:
		sim.advance()
	var plans := [
		["mill",G.at(0,3)],["oven",G.at(0,2)],["house",G.at(2,2)],
		["house",G.at(2,0)],["wharf",G.at(4,2)],["fold",G.at(-2,0)],["loom",G.at(1,4)]
	]
	for frame in FPS * LENGTH:
		var t := float(frame)/FPS
		match frame:
			90:
				game.act("palette")
				game.sound.cue("touch")
			147:
				game.act("choose/saw")
			171:
				game.world_click(G.at(-2,2),false)
				game.set_speed(2)
			210:
				game.hidden_ui = true
				game.set_speed(4)
			315:
				skip_until(func(): return sim.count("saw") > 0,"sawmill")
			450:
				skip_until(func(): return sim.s.tick >= 675,"working village")
				game.set_speed(2)
			555:
				skip_until(func(): return sim.s.tick >= 1120,"evening")
				game.set_speed(1)
			645:
				skip_until(func(): return sim.s.tick >= 1530,"traffic")
				game.act("home")
				game.hidden_ui = false
				game.act("traffic")
				for person in sim.s.carriers:
					if person.loaded and person.mule:
						game.act("person/"+str(person.id))
						game.act("follow")
						break
			753:
				game.act("home")
				game.reset_tools()
				game.act("traffic")
				game.hidden_ui = true
				skip_until(func(): return sim.s.orders >= 3,"third sailing")
				game.set_speed(2)
				for cell in sim.open_land:
					if sim.can_build(cell,"light") == "":
						light = cell
						site("light",cell)
						break
				assert(light >= 0)
			870:
				skip_until(func(): return sim.s.ribbon,"lighthouse")
				game.set_speed(1)
			960:
				game.hidden_ui = false
				game.act("crossing")
			1020:
				place_suggestion()
				skip_until(func(): return sim.Garrison.roster(sim.s,sim.of_kind("post")).size() > 0,"watch post")
				skip_until(func(): return sim.s.tick >= 3930,"stock for the outer coast")
				game.act("crossing")
				game.act("survey")
			1050:
				yard = game.suggested
				assert(yard >= 0 and game.kind == "yard")
				game.world_click(yard,false)
				game.act("inspect/"+str(yard))
				game.act("priority")
				game.hidden_ui = true
				game.reset_tools()
				skip_until(func(): return sim.count("yard") == 1,"yard")
				launch = Activity.channel(sim,yard)
				yard_view = G.pos(yard).lerp(launch[0],0.27)-Vector2(0,26)
				last_view = launch[0] + launch[1]*0.64 - Vector2(0,37)
			1100:
				skip_until(func(): return sim.s.sites[yard].stage == 1,"hull")
			1165:
				skip_until(func(): return sim.s.sites[yard].stage == 2,"rigging")
			1220:
				skip_until(func(): return sim.s.has("launch_tick"),"launch")
				game.sound.cue("bell")
				game.set_speed(2)

		if frame >= 345 and frame < 450 and (frame-345)%15 == 0:
			var job: Array = plans[floori((frame-345)/15.0)]
			site(job[0],job[1])
		if frame >= 210 and frame < 450:
			var close := smoothstep(7.0,9.5,t)*(1.0-smoothstep(10.5,14.7,t))
			game.center = game.HOME_CAMERA.lerp(Vector2(-210,-27),close)
			game.magnification = 1.6+0.33*close-0.31*smoothstep(10.5,15.0,t)
		elif frame >= 450 and frame < 645:
			game.center = Vector2(-60,28).lerp(Vector2(68,45),smoothstep(15,21.5,t))
			game.magnification = 1.29+0.10*smoothstep(15,21.5,t)
		elif frame >= 753 and frame < 960:
			var shift := smoothstep(25.1,31.8,t)
			game.center = Vector2(110,121).lerp(G.pos(light)-Vector2(0,44),shift)
			game.magnification = 1.42+0.27*shift
		elif frame >= 1050:
			var pan := smoothstep(40.9,48.5,t)
			game.center = yard_view.lerp(last_view,pan)
			game.magnification = lerpf(1.6,2.1,smoothstep(35.0,40.5,t)) + 0.12*pan
		await process_frame
	assert(sim.s.ribbon and sim.s.has("launch_tick"))
	print("PASS isolated gameplay tour from settlement to Skylark")
	game.sound.shutdown()
	await create_timer(0.15).timeout
	game.queue_free()
	quit()
