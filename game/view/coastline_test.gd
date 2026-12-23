extends "../tests/play_scene.gd"

const Map = preload("../interface/cartography.gd")
const Activity = preload("activity.gd")
const Options = G.Options

func run() -> void:
	start()
	var sim=game.sim
	var page=game.hud.open("map")
	var atlas=page.paper
	game.center = Map.CENTER
	game.magnification = .52
	for size in 3:
		var settings := {"size":size,"resources":1,"supplies":1}
		sim.begin(144,"village",2,settings)
		await frame("coast%d"%size)
		assert(is_equal_approx(game.world.surface.get_shader_parameter("island_radius"),Options.RADII[size]))
		assert(atlas.current_size==size)
		for cell in sim.s.land:
			var p := Map.pos(page.sheet,cell,Options.scale_of(sim.s))
			assert(page.sheet.has_point(p))
			assert(G.pick(Map.world_at(page.sheet,p,Options.scale_of(sim.s)))==cell)
		var normal=atlas.texture
		var paper=atlas.terrain
		settings.resources=2
		sim.begin(144,"village",2,settings)
		await frame("rich%d"%size)
		assert(atlas.texture!=normal and atlas.terrain==paper)
		var initial=atlas.texture
		paper=atlas.terrain
		# The woodcutter rests 789 GF before his first trip.
		for i in 700:
			sim.advance()
			if not sim.s.stumps.is_empty():break
		assert(not sim.s.stumps.is_empty())
		await frame("stump%d"%size)
		assert(atlas.texture!=initial and atlas.terrain==paper)
	var tested := 0
	for world_seed in 16:
		for size in [0,2]:
			sim.begin(world_seed,"village",2,{"size":size,"resources":2,"supplies":1})
			for cell in sim.s.land:
				if sim.s.land[cell]!="" or not G.coast(sim.s.land,cell): continue
				var lane := Activity.channel(sim,cell)
				for step in 5:
					var pos := lane[0]+lane[1]*.25*step
					for dx in [-55,0,55]:
						var depth := G.elevation(G.unproject(pos+Vector2(dx,0)),world_seed,size)
						assert(depth<-.08,str([world_seed,size,cell,depth]))
				tested+=1
	print("PASS settings, large map bounds, living woodland and %d small and large island shipping lanes"%tested)
	await finish()
