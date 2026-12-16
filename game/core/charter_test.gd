extends SceneTree

const Sim = preload("charter.gd")
const G = preload("grid.gd")

func _init() -> void:
	for world_seed in [144, 9, 5027]:
		var town := Sim.new()
		town.start(world_seed)
		var queue := {
			G.at(-2, 2): "saw", G.at(0, 3): "mill", G.at(0, 2): "oven",
			G.at(2, 2): "house", G.at(2, 0): "house", G.at(4, 2): "wharf",
			G.at(-2, 0): "fold", G.at(1, 4): "loom"
		}
		for cell in queue:
			var why := town.build(cell, queue[cell])
			assert(why == "", "%s %s" % [queue[cell], why])
		assert(town.build(G.at(4, -1), "light") != "")
		for i in range(10000):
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
		assert(town.s.shells >= 80)
		assert(town.s.deliveries > 100)
		print("Charter %d completed in %.1f s with %d deliveries" % [world_seed, town.s.tick * Sim.STEP, town.s.deliveries])
		var before: int = town.s.shells
		assert(town.buy("cloth") == "")
		assert(town.s.shells == before - 6)
		assert(town.retire(G.HOME) != "")
		assert(town.retire(G.at(2, 2)) == "")
		for i in range(400):
			town.advance()
		assert(town.count("house") == 2)
		assert(town.s.carriers.size() == town.people())
	print("PASS charter completion, imports and salvage")
	quit()
