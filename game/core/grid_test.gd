extends SceneTree

const G = preload("grid.gd")

func _init() -> void:
	for i in G.COUNT:
		assert(G.pick(G.pos(i)) == i)
	assert(G.pick(Vector2(10000, 0)) == -1)
	for world_seed in range(128):
		var land := G.generate(world_seed)
		assert(land == G.generate(world_seed))
		assert(land.size() >= 410)
		for tile in land:
			var p := G.offset(tile)
			assert(absf(p.x) < G.CENTER and absf(p.y) < G.CENTER)
			assert(G.elevation(p, world_seed) > 0.35)
		assert(land[G.at(-4, 0)] == "tree" and land[G.at(0, -4)] == "rock")
		assert(land[G.at(4, 0)] == "" and G.coast(land, G.at(4, 0)))
		assert(land[G.HOME] == "")
	var roads := {G.at(1, 0): true, G.at(1, 1): true, G.at(4, 0): true}
	assert(G.connected(roads).size() == 3)
	assert(G.path(G.HOME, G.at(1, 1), roads) == [G.HOME, G.at(1, 0), G.at(1, 1)])
	assert(G.path(G.HOME, G.at(4, 0), roads).is_empty())
	assert(G.path(G.at(2, 1), -1, {}, G.connected(roads)) == [G.at(2, 1), G.at(1, 1)])
	print("PASS grid and 128 island seeds")
	quit()
