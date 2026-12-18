extends SceneTree

const G = preload("../core/grid.gd")
const Sim = preload("../core/voyage.gd")
const Saves = preload("saves.gd")
var disk: RefCounted

func version_one() -> Dictionary:
	# A V1 courier could walk from one workshop to another before pickup.
	# Another worker is already carrying a log, one is just out for a walk.
	var old := Sim.new()
	old.begin(144,"village")
	old.s.sites.erase(G.at(-4,1))
	old.s.land[G.at(-4,1)] = "tree"
	old.reindex()
	var hall := G.HOME
	var wood: int = old.of_kind("lodge")
	var stone: int = old.of_kind("quarry")
	var build := G.at(-2,2)
	assert(old.build(build,"saw")=="")
	var post := G.at(2,2)
	assert(old.build(post,"post")=="")
	var site: Dictionary = old.s.sites[post]
	site.ready = true
	for key in ["beds","train","drill"]:
		site.erase(key)
	var carry := old.route(wood,build)
	var approach := old.route(hall,stone)
	var drop := old.route(stone,build)
	var walk := old.route(stone,hall)
	old.s.sites[wood].stock.log = 2
	old.s.sites[wood].progress = 3.2
	var people := [
		{"cell":carry[1],"cursor":1,"pick":0,"path":carry,"from":wood,"to":build,"good":"log","aboard":true},
		{"cell":hall,"cursor":0,"pick":approach.size()-1,"path":approach+drop.slice(1),"from":stone,"to":build,"good":"stone","aboard":false},
		{"cell":stone,"cursor":0,"pick":-1,"path":walk,"from":-1,"to":hall,"good":"","aboard":false}
	]
	return {
		"seed":144,"land":old.s.land,"roads":old.s.roads,"sites":old.s.sites,"carriers":people,
		"tick":32,"shells":5,"orders":0,"deliveries":0,"made":{},"eaten":0,"history":[],
		"traffic":{},"chapter":0,"ribbon":false,"paving":{G.at(1,1):true}
	}

func save_fixture(data: Dictionary) -> void:
	var buffer := var_to_bytes(data)
	var f := FileAccess.open(disk.path("one"),FileAccess.WRITE)
	f.store_buffer(disk.digest(buffer))
	f.store_buffer(buffer)
	f.close()

func _init() -> void:
	var folder := OS.get_cache_dir().path_join("alderwake-migration-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	assert(DirAccess.make_dir_recursive_absolute(folder)==OK)
	disk = Saves.new(folder)
	for race in [false,true]:
		var data := {"version":1,"state":version_one(),"center":Vector2(12,9),"zoom":1.85}
		if race:
			data.state.mode = "race"
			data.state.opponent = version_one()
			data.state.opponent.mode = "guild"
		save_fixture(data)
		var original := FileAccess.get_file_as_bytes(disk.path("one"))
		var migrated: Dictionary = disk.read("one")
		assert(not migrated.is_empty() and migrated.version==Saves.VERSION)
		assert(migrated.center==data.center and migrated.zoom==data.zoom)
		assert(original==FileAccess.get_file_as_bytes(disk.path("one")))
		var game := Sim.new()
		game.restore(migrated.state)
		assert(game.s.mode==("race" if race else "village"))
		assert((game.rival!=null)==race)
		for town in ([game,game.rival] if race else [game]):
			var s: Dictionary = town.s
			assert(s.culture==0 and s.tick==32 and not s.has("shells"))
			assert(s.carriers.size()==town.sections.lines.size())
			assert(s.freight.size()==2 and s.freight[0].cursor==1 and s.freight[1].cursor==0)
			assert(town.total_stock().log==7 and town.total_stock().stone==11)
			assert(town.stock_report("log").moving==1 and town.stock_report("stone").booked==1)
			var old_order: Dictionary=data.state.carriers[1]
			assert(s.freight[1].path==old_order.path.slice(old_order.pick))
			assert(town.territory.has(G.at(6,4)) and town.Garrison.roster(s,G.at(2,2)).size()==1)
			assert(s.landmarks.size()==6 and s.paving.has(G.at(1,1)))
			assert(s.sites[town.of_kind("lodge")].progress==3.2)
		for i in 2400:
			game.advance()
			if game.s.made.get("board",0)>0: break
		assert(game.count("saw")==1 and game.s.made.get("board",0)>0)
		assert(disk.write("one",game,Vector2.ZERO,1.6)==OK)
		assert(original==FileAccess.get_file_as_bytes(disk.path("one")+".bak"))
		var after: Dictionary = disk.read("one")
		assert(after.state==game.s)
		var copy := Sim.new()
		copy.restore(after.state)
		for i in 450:
			copy.advance()
			game.advance()
		assert(game.s==copy.s)
	for file in DirAccess.get_files_at(folder):
		assert(DirAccess.remove_absolute(folder.path_join(file))==OK)
	assert(DirAccess.remove_absolute(folder)==OK)
	print("PASS v1 race and village, held and carried stock, claimed ground, retained file, backup and exact replay")
	quit()
