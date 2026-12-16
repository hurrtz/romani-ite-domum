extends "../tests/play_scene.gd"

const Atlas = preload("../core/landmarks.gd")
const Party = preload("../core/expedition.gd")
const Visits = preload("visits.gd")
const Saves = preload("../storage/saves.gd")

func run() -> void:
	start()
	var sim = game.sim
	for index in 3:
		sim.begin(144,"village",index)
		var cell: int = sim.s.landmarks.keys()[index*2]
		var plot := Atlas.suggest(sim,cell)
		assert(sim.build(plot.cell,plot.kind)=="")
		for i in 2000:
			sim.advance()
			if sim.s.landmarks[cell].found>=0:
				break
		assert(sim.s.landmarks[cell].found>=0)
		assert(Party.begin(sim,cell,plot.cell,"search",0)=="")
		for i in 1000:
			if sim.s.mission.stage=="meet":
				break
			sim.advance()
		assert(sim.s.mission.stage=="meet")
		game.center = G.pos(cell)+Vector2(0,-29)
		game.magnification = 3.2
		game.hidden_ui = true
		var seen := {}
		for tick in 46:
			var step := Visits.lid(sim.s.mission,cell,0)
			seen[step]=true
			assert(Visits.lid(sim.s.mission,cell-1,0)==0)
			if tick in [5,21,41]:
				await frame("chest%d-%d"%[index,tick])
			if tick==21:
				assert(step>0 and step<9)
				var data: Dictionary = bytes_to_var(var_to_bytes({"version":Saves.VERSION,"state":sim.s,"center":game.center,"zoom":game.magnification}))
				assert(Saves.new().valid(data))
				var copy = game.Sim.new()
				copy.restore(data.state)
				game.replace_game(copy,data.center,data.zoom)
				game.set_speed(0)
				game.hidden_ui = true
				sim = copy
				await frame("reload%d"%index)
				assert(Visits.lid(sim.s.mission,cell,0)==step)
				if album and DisplayServer.get_name()!="headless":
					var before := Image.load_from_file(album.path_join("chest%d-21.png"%index))
					var after := Image.load_from_file(album.path_join("reload%d.png"%index))
					assert(before.get_data()==after.get_data())
			sim.advance()
		assert(Visits.lid(sim.s.mission,cell,0)==9 and seen.size()>=9)
		assert(not sim.relics.has(index) and sim.s.mission.stage=="back")
		for i in 1000:
			if sim.s.mission.is_empty():
				break
			sim.advance()
		assert(sim.relics.has(index) and not Atlas.blocks(sim.s,cell))
		await frame("cleared%d"%index)
	print("PASS three treasure settings, opening lids at mid-save and rewards only on return")
	await finish()
