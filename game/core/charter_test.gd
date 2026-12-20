extends SceneTree

const Sim = preload("voyage.gd")
const G = preload("grid.gd")

func timber() -> void:
	for culture in preload("res://core/communities.gd").NAMES.size():
		var town:=Sim.new()
		town.begin(144,"shore",culture,{"size":1,"resources":0,"supplies":0})
		assert(town.s.sites[G.HOME].stock.is_empty() and not town.s.has("shells"))
		for order in [[-3,0,"lodge"],[-4,1,"forester"],[0,-3,"quarry"],[-2,2,"saw"]]:
			assert(town.build(G.at(order[0],order[1]),order[2])=="")
		for tick in 3600:
			town.advance()
			if town.s.made.get("board",0)>0:break
		assert(town.s.made.get("board",0)==2 and town.s.made.log>=5 and town.s.made.stone>=1)
		assert(town.s.sites[G.at(-4,1)].ready and not town.s.has("shells"))

func _init() -> void:
	timber()
	for scenario in [[144,"village"],[9,"village"],[5027,"village"],[144,"shore"],[2109,"shore"],[144,"race"]]:
		var world_seed: int = scenario[0]
		var town := Sim.new()
		town.begin(world_seed,scenario[1])
		if town.s.mode == "shore":
			assert(town.add_flag(G.at(1,1))=="")
			for path in [[-3,1,0,1],[1,1,4,1],[1,-3,1,-2],[1,1,1,3]]:
				assert(town.pave(G.at(path[0],path[1]),G.at(path[2],path[3])) == "")
			assert(town.add_flag(G.at(1,-1))=="")
			for x in [-1,0]:
				if not town.s.markers.has(G.at(x,1)): assert(town.add_flag(G.at(x,1))=="")
			assert(town.build(G.at(-3,0),"lodge") == "")
			assert(town.build(G.at(0,-3),"quarry") == "")
			assert(town.next_kind()=="forester" and town.current_hint().contains("replant"))
			assert(town.build(G.at(-4,1),"forester") == "")
			assert(town.next_kind()=="saw")
			assert(town.build(G.at(-1,2),"house") == "")
			assert(town.build(G.at(2,-1),"farm") == "")
			assert(town.build(G.at(4,0),"pier") == "")
		for x in [-2,2,3]:
			if not town.s.markers.has(G.at(x,1)): assert(town.add_flag(G.at(x,1))=="")
		var saw:=G.at(-2,2)
		if town.capacity(saw)<Sim.Blueprint.Size.MEDIUM:saw=G.at(-1,0)
		var queue := {
			saw: "saw", G.at(0, 3): "mill", G.at(0, 2): "oven",
			G.at(2, 2): "house", G.at(2, 0): "house", G.at(4, 2): "wharf",
			G.at(-2, 0): "fold", G.at(1, 4): "loom"
		}
		for cell in queue:
			var why := town.build(cell, queue[cell])
			assert(why == "", "%s %s" % [queue[cell], why])
		assert(town.build(G.at(4, -1), "light") != "")
		for i in range(18000):
			town.advance()
			if town.s.orders >= 3 and town.of_kind("light") < 0:
				var found := false
				for cell in town.open_land.keys():
					if town.build(cell, "light") == "":
						found = true
						break
				assert(found)
			if town.s.ribbon:
				break
		assert(town.s.ribbon, "Chapter %d, orders %d, made %s" % [town.s.chapter, town.s.orders, town.s.made])
		assert(town.s.last_sailing > 0 and town.s.last_sailing <= town.s.tick)
		assert(not town.s.has("shells"))
		if town.s.mode == "race":
			assert(town.winner() == "You won",str([town.s.finished_tick,town.rival.s.get("finished_tick",-1)]))
		assert(town.s.deliveries > 100)
		print("%s charter %d completed in %.1f s with %d deliveries" % [town.s.mode,world_seed, town.s.tick * Sim.STEP, town.s.deliveries])
		# A lean settlement may have spent its planks on the beacon.
		for i in 2400:
			if town.available(G.HOME,"board")>=4:break
			town.advance()
		var before:=town.amount(G.HOME,"board")
		var cloth:=town.amount(G.HOME,"cloth")
		assert(town.barter("cloth")=="")
		assert(town.amount(G.HOME,"board")==before-4 and town.amount(G.HOME,"cloth")==cloth+1)
		assert(town.retire(G.HOME) != "")
		assert(town.retire(G.at(2, 2)) == "")
		for i in range(1800):
			town.advance()
			if not town.s.sites.has(G.at(2,2)): break
		assert(town.count("house") == 2)
		assert(town.s.carriers.size() == town.sections.lines.size() and town.manifest_limit() == 13)
	print("PASS charter completion, imports and salvage")
	quit()
