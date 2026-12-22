extends "../tests/play_scene.gd"

func turn(reverse:=false) -> void:
	var key:=InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_R
	key.shift_pressed=reverse
	game._input(key)

func preview(site:int, label:String) -> void:
	game.set_process(false)
	game.hover=site
	game.plans.queue_redraw()
	game.hud.queue_redraw()
	await frame(label)
	game.set_process(true)

func run() -> void:
	start()
	var sim=game.sim
	# This plot takes a door on all six sides. Settlers II has no homes,
	# so the well stands in for the former house.
	var plot:=G.at(-2,2)
	sim.begin(144,"shore")
	game.center=G.pos(plot)
	game.magnification=2.15
	await frame("start")
	hit("palette")
	await frame("menu")
	assert(not game.auto_road)
	hit("auto")
	assert(game.auto_road)
	hit("group/Village")
	await frame("village")
	hit("choose/well")
	var before:=hash(sim.s)
	await frame("choosing")
	hit("orient/1")
	for i in G.FAN.size():
		var side:int=G.FAN[i]
		assert(game.facing==side and game.tool=="build")
		var plan:Array=sim.Entrances.plan(sim,plot,game.auto_road,side)
		assert(plan[1]==plot+side)
		await preview(plot,"direction%d"%i)
		if i%2:hit("rotate")
		else:turn()
	assert(game.facing==1)
	turn(true)
	assert(game.facing==-G.SIDE)
	hit("orient/0")
	assert(game.facing==0 and hash(sim.s)==before)
	hit("orient/"+str(G.SIDE))
	await preview(plot,"lower-left")
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
		event.shift_pressed=true
		event.position=game.screen(G.pos(plot))
		game.mouse_button(event)
	assert(sim.front(plot)==plot+G.SIDE and sim.connected(plot))
	assert(game.tool=="build" and game.facing==G.SIDE)
	# Above the Hall the lower-left entrance has no clear flag point.
	var blocked:=G.at(0,-2)
	game.center=G.pos(blocked)
	await preview(blocked,"blocked")
	assert(not game.plans.plots(sim,"well",true,G.SIDE).has(blocked))
	assert(sim.build(blocked,"well",true,G.SIDE).contains("Turn"))
	hit("orient/1")
	assert(game.plans.plots(sim,"well",true,1).has(blocked))
	game.act("auto")
	await preview(blocked,"manual")
	click(game.screen(G.pos(blocked)))
	assert(sim.front(blocked)==blocked+1 and sim.s.markers.has(blocked+1) and not sim.connected(blocked))
	assert(game.tool=="" and game.facing==0)
	turn()
	assert(game.tool=="road")
	await frame("road")
	click(game.screen(G.pos(blocked)))
	click(game.screen(G.pos(G.HOME)))
	assert(sim.connected(blocked))
	await frame("connected")
	print("PASS clicked orientation, R and Shift+R, preview validity, Shift repeat, manual flag and road to the Hall")
	await finish()
