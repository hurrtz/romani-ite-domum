extends "../tests/play_scene.gd"

const Plants=preload("understory.gd")
const Coast = preload("landscape.gd")
const Pen = preload("brush.gd")
const Saves = preload("../storage/saves.gd")

func run() -> void:
	start()
	assert(Pen.Measurements.STRIDE==Pen.TYPES.size())
	for houses in Pen.HOUSES:
		assert(houses.COLUMNS==Pen.Measurements.COLUMNS)
		assert(houses.PER_BANK==2*Pen.Measurements.STRIDE)
		for id in Pen.Measurements.STRIDE:
			assert(Pen.Frames.bounds(houses,id)==Pen.Frames.bounds(houses,id+Pen.Measurements.STRIDE))
	assert(Pen.NATURE.PER_BANK==80)
	for id in 40:
		assert(Pen.Frames.bounds(Pen.NATURE,id)==Pen.Frames.bounds(Pen.NATURE,id+40))
	assert(Plants.PATCHES.PER_BANK==4*Plants.BANK)
	var variants:={}
	for region in 5:
		for coast in [false,true]:
			for wood in [false,true]:
				for sample in 128:
					var v:=Plants.variant(region,sample,coast,wood)
					assert(v>=0 and v<Plants.BANK)
					if region==2:assert(v/4 in [Plants.Plant.ALOE,Plants.Plant.JUNIPER])
					if region==3 and coast:assert(v/4==Plants.Plant.IRIS)
					variants[v]=true
	assert(variants.size()==Plants.BANK)
	for v in Plants.BANK:
		var spring:=Pen.Frames.bounds(Plants.PATCHES,v)
		for bank in range(1,4):assert(spring==Pen.Frames.bounds(Plants.PATCHES,v+bank*Plants.BANK))
	var plants := {}
	for region in 5:
		for season in 4:
			for coast in [false,true]:
				for sample in 127:
					var plant:=Coast.Life.flora(region,season,sample,coast)
					assert(plant>=0 and plant<40 and plant not in Pen.OUTCROPS)
					if season==3:assert(plant in [11,22,38,39])
					plants[plant]=true
	assert(plants.size()+Pen.OUTCROPS.size()==40)
	assert(Coast.snow_cover(899.9)==0 and Coast.snow_cover(1200)==0)
	assert(Coast.snow_cover(944)==1 and Coast.snow_cover(1150)==1)
	for sec in 32:
		assert(Coast.snow_cover(900+sec)<Coast.snow_cover(901+sec))
		assert(Coast.snow_cover(1167+sec)>Coast.snow_cover(1168+sec))
		assert(is_equal_approx(Coast.snow_cover(900+sec),Coast.snow_cover(2100+sec)))
	var sim = game.sim
	game.hidden_ui = true
	for t in [240,3480,6200,9150,9560]:
		while sim.s.tick<t:
			sim.advance()
		await frame("day%d"%t)
		assert(game.world.life.frost==Coast.snow_cover(t/10.0))
		assert(game.world.life.season==sim.season())
	var folder := OS.get_cache_dir().path_join("alderwake-snow-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	var disk := Saves.new(folder)
	assert(disk.write("one",sim,game.center,game.magnification)==OK)
	var copy := disk.read("one")
	assert(not copy.is_empty())
	var other = game.Sim.new()
	other.restore(copy.state)
	game.replace_game(other,copy.center,copy.zoom)
	game.set_speed(0)
	# Replacing the settlement restores the interface. Hide it on both
	# sides of the comparison, as in PlayScene.restore_shot.
	game.hidden_ui = true
	await frame("reload")
	assert(game.world.life.frost==1 and other.s.tick==9560)
	if album and DisplayServer.get_name()!="headless":
		var a := Image.load_from_file(album.path_join("day9560.png"))
		var b := Image.load_from_file(album.path_join("reload.png"))
		assert(a.get_data()==b.get_data(),"Winter frame changed after reload")
	assert(DirAccess.remove_absolute(disk.path("one"))==OK)
	assert(DirAccess.remove_absolute(folder)==OK)
	for culture in range(1,4):
		other.begin(144,"village",culture)
		other.s.tick=9390
		other.reindex()
		await frame("winter%d"%culture)
	print("PASS seasonal atlas layout, frost and thaw, winter frame at loaded time and four communities")
	await finish()
