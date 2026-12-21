extends "../tests/play_scene.gd"
const Map = preload("cartography.gd")

func run() -> void:
	start()
	await frame("entry")
	var mini: Rect2 = game.hud.map_rect
	var preview := Rect2(762,142,441,242)
	var big := Rect2(140,72,928,544)
	for number in 256:
		for cell in G.generate(number):
			for box in [mini,preview,big]:
				var p := Map.pos(box,cell)
				assert(box.has_point(p))
				assert(G.pick(Map.world_at(box,p))==cell)
	var first: ImageTexture = game.hud.coast.texture
	game.act("choose/saw")
	await frame("build")
	assert(game.sim.build(G.at(1,2),"saw")=="")
	await frame("placed")
	assert(game.sim.revision==game.hud.coast.revision and first==game.hud.coast.texture)
	game.act("close")
	var goal := G.at(-4,1)
	var point := Map.pos(mini,goal)
	click(point)
	# Row heights are irrational now; the chart round trip keeps float32 precision.
	assert(game.center.distance_to(G.pos(goal))<.01)
	seed(20512)
	game.act("menu")
	game.act("new")
	await frame("seed")
	assert(game.hud.sample.current_seed==game.next_seed)
	var initial: ImageTexture = game.hud.sample.texture
	hit("seed/random")
	await frame("preview")
	assert(game.hud.sample.texture!=initial)
	assert(game.hud.sample.current_seed==game.next_seed)
	assert(game.hud.coast.texture==first)
	var chosen: Image = game.hud.sample.terrain
	var unmasked: ImageTexture = game.hud.sample.texture
	hit("begin")
	await frame("new")
	assert(game.hud.coast.current_seed==game.sim.s.seed and game.hud.coast.texture!=first)
	assert(game.hud.coast.terrain==chosen and game.hud.coast.texture!=unmasked)
	print("PASS map bounds and projection on 256 islands, click to travel, live perimeter and isolated previews")
	await finish()
