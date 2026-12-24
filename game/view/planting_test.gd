extends "../tests/play_scene.gd"

const Trees = preload("../core/forester.gd")
const Plant = preload("nursery.gd")
const Work = preload("../audio/work.gd")

func test_sight() -> void:
	var wood = preload("forestry.gd")
	var s := {"stumps":{},"regrowth":{},"tick":320}
	# A pine well beyond the old 103-point limit can cover the party.
	var tip := Rect2(-2,-30,4,43)
	var tree := [129,"tree",Vector2(0,129),4,1.16,77]
	assert(wood.screens(s,tree,tip,0))
	assert(not wood.screens(s,tree,tip,130))
	assert(not wood.screens(s,tree,Rect2(25,0,15,12),0))
	s.regrowth[77]=s.tick
	assert(not wood.screens(s,tree,tip,0))
	assert(wood.screens(s,tree,Rect2(-4,110,8,17),106))
	s.tick+=wood.Wood.REGROW
	assert(wood.screens(s,tree,tip,0))
	s.regrowth.clear()
	s.stumps[77]=s.tick
	assert(not wood.screens(s,tree,tip,0))
	s.stumps.clear()
	for i in 6:
		tree[3]=i
		assert(wood.screens(s,tree,Rect2(-4,69,8,24),50))
		assert(not wood.screens(s,tree,tip,0) or i in [3,4])

func run() -> void:
	test_sight()
	start()
	for culture in 4:
		var sim = game.sim
		sim.begin(144,"village",culture)
		var hut:int=sim.of_kind("forester")
		var lodge:int=sim.of_kind("lodge")
		var b:Dictionary=sim.s.sites[hut]
		game.act("watch/"+str(hut))
		game.hidden_ui=false
		await frame("forest"+str(culture))
		var anchors:Dictionary=game.world.life.trees.duplicate()
		var snapshots:={}
		var effects:=[]
		var aim:=Vector2.ZERO
		b.rest_until=sim.s.tick
		for i in 600:
			var before:float=b.progress
			sim.advance()
			var tone:=Work.work(sim,hut,before)
			if tone:effects.append(tone)
			if not b.has("tending"):
				if snapshots.size()==5:break
				continue
			var action:=Plant.job(sim,hut,0)
			var n:int=action.phase
			if aim==Vector2.ZERO:
				aim=action.root
				assert(sim.s.land[action.tree]=="" and G.hops(hut,action.tree)<=sim.Trails.REACH.forester)
			assert(aim==action.root)
			if snapshots.has(n) or action.fraction<(.59 if n==2 else .41):
				continue
			b.paused=true
			assert(Plant.job(sim,hut,.71)==action)
			if not snapshots.size():
				var pan := InputEventPanGesture.new()
				pan.delta = Vector2(10,4)
				game._input(pan)
				assert(not game.close_up)
				game.act("watch/"+str(hut))
			b.paused=false
			snapshots[n]=action
			await frame("plant%d-%d"%[culture,n])
			assert(game.center.is_equal_approx(action.pos+Vector2(39,-24)))
			if n==Trees.Phase.WATER:
				assert(sim.s.regrowth.has(action.tree) and b.output==1)
				assert(game.world.life.trees[action.tree]==aim)
				for tree in anchors:
					if sim.s.stumps.has(tree):assert(not game.world.life.trees.has(tree))
					else:assert(anchors[tree]==game.world.life.trees[tree])
		assert(effects==["dig","dig","rake","water"],str(effects))
		assert(snapshots.size()==5 and not b.has("tending"),str([snapshots.keys(),b.has("tending")]))
		# The woodcutter keeps working beside him after his first rest.
		for i in 400:
			if sim.s.sites[lodge].has("harvest") or sim.s.sites[lodge].output>=1:break
			sim.advance()
		assert(sim.s.sites[lodge].has("harvest") or sim.s.sites[lodge].output>=1)
		game.drop_tools()
		game.hidden_ui=true
		game.center=aim
		for i in 104:
			sim.advance()
		await frame("sprout"+str(culture))
		await restore_shot("sprout"+str(culture),"resumed"+str(culture))
	print("PASS five visible planting stages, stable roots, sounds, camera and seasonal saplings")
	await finish()
