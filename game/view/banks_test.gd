extends "../tests/play_scene.gd"

const Frames = preload("frames.gd")
const Craft = preload("craft.gd")
const Pen = preload("brush.gd")

func run() -> void:
	start()
	game.hidden_ui = true
	var cell := G.at(-2,2)
	var scene = Craft.YARDS.saw
	for n in 4:
		var sim = game.Sim.new()
		sim.begin(144,"village",n)
		sim.put(cell,"saw",true)
		sim.reindex()
		game.replace_game(sim,G.pos(cell),2.6)
		game.set_speed(0)
		game.hidden_ui = true
		assert(Frames._ready_art.is_empty())
		var index := Craft.source("saw",n,.25)
		var path := Frames.path(scene,index)
		var first := Frames.texture(scene,index)
		assert(first==Frames.texture(scene,Craft.source("saw",n,.8)))
		assert(Frames._ready_art.keys()==[path])
		sim.s.sites[cell].progress = 2.0
		await frame("bank%d"%n)
		for other in 4:
			if n==other: continue
			assert(Frames.path(scene,Craft.source("saw",other,.25)) not in Frames._ready_art)
		# An unused bank can be released without a draw or an outstanding task.
		Frames.texture(Pen.PEOPLE[(n+1)%4],0)
	Frames.release()
	assert(Frames._ready_art.is_empty())
	print("PASS one bank per workshop, repeated requests, unused textures and release on a new island")
	await finish()
