extends "../tests/play_scene.gd"

func run() -> void:
	start()
	var sim = game.sim
	sim.begin(144,"shore")
	# Roads start at a flag and flags keep one point apart, so the street
	# runs four edges west to the lodge flag and the split lands halfway.
	var a := G.at(-4,0)
	var middle := G.at(-2,1)
	assert(sim.pave(G.at(0,1),G.at(-4,1))=="")
	sim.s.land[a]=""
	sim.put(a,"lodge",true,true,G.SIDE)
	sim.s.sites[a].paused = true
	sim.s.sites[a].stock = {"log":29}
	sim.reindex()
	var camera = game.shipment
	assert(camera.choose(sim,"log")==-1)
	var order: int = sim.s.serial
	sim.request(a,G.HOME,"log")
	game.act("stock/log")
	await frame("supply")
	hit("parcel/"+str(order))
	await frame("source")
	assert(camera.key==order and camera.target==G.HOME and game.modal=="")
	var target: Dictionary = sim.s.freight[order]
	var badges := {}
	var places := {}
	var saved := {}
	var split := false
	var unbroken: Dictionary
	var done := 0.0
	for i in 620:
		sim.advance()
		if not sim.s.freight.has(order):
			break
		for phase in [0.,.5,1.]:
			var progress: float = camera.progress(sim,target,phase)
			assert(progress+.00001>=done)
			done = progress
		var cell: int = target.path[target.cursor]
		var runner: int = target.runner
		if runner>=0:
			var p: Dictionary = sim.s.carriers[runner]
			badges[p.badge] = true
			if not split and p.line.size()>2 and p.loaded:
				unbroken=sim.s.duplicate(true)
				assert(sim.add_flag(middle)=="")
				await frame("split")
				assert(camera.key==order and camera.runner==target.runner)
				assert(sim.s.markers.has(middle))
				p=sim.s.carriers[target.runner]
				split = true
			if target.aboard and p.loaded and not p.wait and p.line.size()>2 and saved.is_empty():
				saved = sim.s.duplicate(true)
				await frame("travelling")
				assert(game.world.life.subject==target.runner)
		elif target.aboard:
			places[cell] = true
			await frame("queue"+str(places.size()))
			assert(camera.key==order and camera.runner==-1)
			assert(camera.spot==camera.Life.queue_spot(cell,target.slot))
		camera.refresh(game,1./60)
		if target.has("slot"):
			assert(camera.spot==camera.Life.queue_spot(cell,target.slot))
		assert(camera.key==order)
	await frame("delivered")
	assert(game.selected==G.HOME and camera.key==-1 and sim.s.deliveries==1)
	assert(badges.size()==3 and places.size()==2 and not saved.is_empty() and split)
	game.act("parcel/"+str(order))
	assert(camera.key==-1 and game.message.contains("arrived"))
	# Follow the second pannier independently, then test both ways out.
	sim.restore(unbroken)
	var paired := false
	# Enough at once for a widened road and full panniers.
	sim.s.sites[a].stock.log+=24
	for i in 24:sim.request(a,G.HOME,"log")
	for tick in 4250:
		sim.advance()
		for p in sim.s.carriers:
			if p.extra<0 or not p.loaded:
				continue
			var second: int = p.extra
			game.act("inspect/"+str(middle))
			await frame("two")
			hit("parcel/"+str(second))
			await frame("pannier")
			assert(camera.key==second and camera.runner==p.id)
			hit("close")
			assert(camera.key==-1)
			game.act("parcel/"+str(second))
			game.release_camera()
			assert(camera.key==-1)
			paired = true
			break
		if paired:
			break
	assert(paired)
	# The same read-only action works on a visit and cannot follow across towns.
	sim.begin(144,"race")
	for i in 100:
		sim.advance()
	game.act("visit")
	var other: Dictionary = sim.rival.s
	assert(other.freight.size()>0)
	game.act("parcel/"+str(other.freight.keys()[0]))
	await frame("visiting")
	assert(camera.key>=0 and game.watching)
	game.act("visit")
	assert(camera.key==-1 and not game.watching)
	print("PASS parcel from supply to receipt through three flags, live split, second pannier, pan and visit")
	await finish()
