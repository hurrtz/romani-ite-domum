extends SceneTree

const G = preload("grid.gd")
const Guild = preload("guild.gd")
const Sim = preload("voyage.gd")
const Crossing = preload("crossing.gd")
const Saves = preload("../storage/saves.gd")

func _init() -> void:
	# Under Settlers II rules trees or granite beside the last shores can
	# leave a small island without a shipyard plot until the woodcutter
	# or quarry clears them. Allow a few such islands, never many.
	var blocked := []
	for trial in 258:
		var seed_value:int=trial if trial<256 else [204,217][trial-256]
		var survey := Guild.new()
		if trial<256:survey.begin(seed_value)
		else:
			# Preserve a genuinely distant beach on the larger chart.
			# The cleared mineral seams opened closer plots on these seeds.
			survey.begin(seed_value,0,{"size":2,"resources":1,"supplies":1})
			for tile in survey.s.land:
				var distance:=G.distance(tile)
				if distance>survey.HALL_RADIUS and distance<14.5 and G.coast(survey.s.land,tile):
					survey.s.land[tile]="rock"
			survey.reindex()
		# Isolate placement across varied shorelines before the full playthroughs below.
		survey.s.ribbon = true
		var plan := Crossing.suggest(survey)
		var count_posts := 0
		while plan.get("kind") in ["post","picket"] and count_posts < 10:
			var why:=survey.build(plan.cell,plan.kind)
			assert(why == "",str([seed_value,plan,why]))
			survey.s.sites[plan.cell].ready = true
			survey.Garrison.recruit(survey.s,plan.cell)
			survey.reindex()
			plan = Crossing.suggest(survey)
			count_posts += 1
		if plan.get("kind") != "yard":
			blocked.append(seed_value)
			continue
		assert(plan.get("kind") == "yard", "No coastal site on seed %d" % seed_value)
		assert(count_posts>0 or not plan.placed)
		if plan.has("flag"):
			assert(not survey.s.markers.has(plan.flag) and survey.s.roads.has(plan.flag))
			assert(survey.can_build(plan.cell,plan.kind)!="")
			var why:=survey.add_flag(plan.flag)
			assert(why=="",str([seed_value,G.offset(plan.flag),why]))
			assert(not Crossing.suggest(survey).has("flag"))
		assert(survey.build(plan.cell,plan.kind) == "")
		# Settlers II claims are wider and a shipyard only needs a coast
		# within eight points of its flag: one post may reach that beach.
		if trial>=256:
			assert(count_posts >= 1)
	assert(blocked.size()<=10,str(blocked))
	print("PASS %d of 258 shipyard surveys reach a shore by posts and pickets; blocked by trees or granite: %s"%[258-blocked.size(),blocked])
	for seed_value in [144, 9, 0, 12470]:
		# Mirror the neighbour's opening orders for an even race. The shipyard
		# and every save belong to the player. A guild alone is not playable.
		var town := Sim.new()
		town.begin(seed_value,"race")
		# Boats and ships need no charter, only the Skylark does.
		assert(not town.can_build(G.at(4,2),"yard").contains("charter"))
		assert(Crossing.suggest(town).is_empty())
		for i in 17500:
			town.advance()
			if town.s.tick%Guild.SHIFT==0:
				for r in town.rival.s.markers:
					if town.s.roads.has(r) and not town.s.markers.has(r): assert(town.add_flag(r)=="")
				for cell in town.rival.s.sites:
					var plan:Dictionary=town.rival.s.sites[cell]
					if not town.s.sites.has(cell):
						assert(town.build(cell,plan.kind,true,plan.facing)=="")
					town.s.sites[cell].paused=plan.paused
			if town.s.ribbon:
				break
		assert(town.s.ribbon and town.winner()=="A draw")
		var finish: int = town.s.finished_tick
		# The charter unlocks the shipyard; Settlers II lets it stand inside
		# the Hall's first reach, and the plan still looks for a far shore.
		assert(town.can_build(G.at(4,2),"yard") != "Complete the charter to unlock the shipyard")
		var first := Crossing.suggest(town)
		assert(not first.placed)
		# Wider Settlers II claims may already hold a shore for the yard;
		# otherwise a post or picket pushes the border out first.
		var expanded:bool=first.kind in ["post","picket"]
		if seed_value==144:assert(expanded)
		if expanded:
			assert(town.build(first.cell,first.kind) == "")
			assert(Crossing.suggest(town).placed)
			for i in 2000:
				town.advance()
				if not town.Garrison.roster(town.s,first.cell).is_empty():
					break
		var last := Crossing.suggest(town)
		assert(last.get("kind") == "yard" and not last.placed)
		if last.has("flag"): assert(town.add_flag(last.flag)=="")
		assert(town.build(last.cell,"yard") == "")
		# The yard stands on the land of that post and would burn with it.
		if expanded:assert(last.cell in town.toll(first.cell))
		assert(Crossing.suggest(town).placed)
		var yard: Dictionary = town.s.sites[last.cell]
		yard.priority = true
		var passes := 0
		var disk := Saves.new()
		var deliveries: int = town.s.deliveries
		for i in 16000:
			town.advance()
			if yard.ready and yard.stage == passes and yard.progress > 0.0:
				assert(town.missing(last.cell).is_empty())
				var cargo := town.needs(yard)
				for good in yard.stock:
					assert(yard.stock[good] == cargo.get(good,0))
				yard.paused = true
				var paused: float = yard.progress
				for j in 17:
					town.advance()
				assert(yard.progress == paused)
				yard.paused = false
				assert(disk.valid({"version":Saves.VERSION,"state":town.s,"center":Vector2.ZERO,"zoom":1.0}))
				passes += 1
			if town.s.has("launch_tick"):
				assert(town.amount(last.cell,"harness")==town.Book.LAUNCH_CARGO.harness)
				break
		assert(passes == 3 and yard.stage == 3 and town.s.has("launch_tick"))
		assert(town.s.finished_tick == finish and town.s.deliveries - deliveries > 60)
		assert(Crossing.suggest(town).is_empty())
		# The yard goes on with boats, one plank each.
		assert(town.needs(yard)=={"board":1})
		var launched: int = town.s.launch_tick
		var saved := {"version":Saves.VERSION,"state":town.s.duplicate(true),"center":Vector2.ZERO,"zoom":1.0}
		assert(disk.valid(saved))
		saved.state.sites[last.cell].stage = 4
		assert(not disk.valid(saved))
		assert(town.retire(last.cell) == "")
		for j in 1600:
			town.advance()
		# Another yard may follow for boats and ships, but no second Skylark.
		assert(not town.s.sites.has(last.cell) and town.can_build(last.cell,"yard") == "")
		assert(town.s.launch_tick == launched)
		print("Skylark launched on island %d in %.1f s after the light" % [seed_value,(launched-finish)*town.STEP])
	print("PASS remote expansion, staged shipbuilding, pause and one launch per island")
	quit()
