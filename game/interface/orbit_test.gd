extends "../tests/play_scene.gd"

const Lens=preload("../view/lens.gd")
const Disk=preload("../storage/saves.gd")

func press(left:=false) -> void:
	var event:=InputEventKey.new()
	event.keycode=KEY_Q
	event.pressed=true
	event.shift_pressed=left
	game._input(event)

func run() -> void:
	start()
	game.sim.begin(144,"village")
	# At the Settlers II pace the first crews are still walking at tick 20.
	for i in 20:game.sim.advance()
	var original:Dictionary=game.sim.s.duplicate(true)
	var focus:=G.pos(G.at(-1,1))+Vector2(-13.25,4.5)
	game.center=focus
	game.magnification=1.48
	var n:=0
	var seen:={}
	for turn in 4:
		await frame("bearing%d"%turn)
		assert(Lens.turn==turn and game.sim.s==original and game.speed==0)
		assert(Lens.to_map(game.center)==focus)
		var home_point:Vector2=game.screen(Lens.pos(G.HOME))
		assert(game.pick(home_point-Vector2(0,27))==G.HOME,str([turn,home_point,game.pick(home_point-Vector2(0,27))]))
		for cell in game.sim.s.markers:
			var pixel:Vector2=game.screen(Lens.pos(cell),Vector2(3,-21))
			assert(game.pick(pixel)==cell,str([turn,cell,pixel,game.pick(pixel)]))
			n+=1
		for cell in game.world.life.trees:
			assert(Lens.pick(game.world.life.trees[cell])==cell)
		for p in game.sim.s.people.values():
			if p.path.size()<2 or p.phase not in ["collect","out","back"]:continue
			var foot:Vector2=game.world.life.Errands.locate(game.sim.s,p,.5)
			assert(foot.is_finite() and foot.distance_to(Lens.point(p.path,p.position))<130.)
			seen[p.id]=true
		if turn!=0:
			game.act("plots")
			await frame("plots")
			var chosen:=-1
			var marks:Dictionary=game.plans.marks(game.sim,"",false,0)
			for c in marks:
				var box:=preload("../view/site_mark.gd").rect(game.plans.mark_position(game.sim,c),marks[c],game.magnification)
				if game.plans.mark_at(game.sim,box.get_center())==c:
					chosen=c
					break
			assert(chosen>=0)
			game.act("plots")
		if turn==1:
			game.hidden_ui=true
			await frame("turned")
			await restore_shot("turned","turned-again")
			assert(Lens.turn==turn)
			game.hidden_ui=false
			await frame("loaded")
		if turn%2:hit("turnview/right")
		else:press()
	assert(game.center==focus and Lens.turn==0 and game.sim.s==original)
	assert(seen.size()>=1)
	press(true)
	await frame("counter")
	assert(Lens.turn==3)
	hit("turnview/left")
	await frame("reverse")
	assert(Lens.turn==2)
	var map:Rect2=game.hud.map_rect
	var spot:Vector2=game.hud.Cartography.pos(map,G.at(2,1),G.Options.scale_of(game.sim.s))
	assert(game.hud.map_position(spot).distance_to(Lens.pos(G.at(2,1)))<1.)
	game.act("chart")
	await frame("chart")
	game.chart.pin=G.at(2,1)
	game.act("travel")
	assert(game.center==Lens.pos(G.at(2,1)))
	var label:=str(OS.get_process_id())
	var disk:=Disk.new("user://rotation-"+label)
	assert(disk.write("one",game.sim,game.center,game.magnification,Lens.turn)==OK)
	var stored:=disk.read("one")
	assert(stored.bearing==2 and stored.center==game.center)
	stored.bearing=4
	assert(not disk.valid(stored))
	DirAccess.remove_absolute(disk.path("one"))
	DirAccess.remove_absolute(disk.folder)
	var copy=game.Sim.new()
	copy.restore(original)
	for i in 120:
		game.sim.advance()
		press()
		copy.advance()
		assert(copy.s==game.sim.s)
	print("PASS Q and Shift Q, minimap turns, north-up travel, %d flags, %d walkers, reload, four angles and identical simulation"%[n,seen.size()])
	await finish()
