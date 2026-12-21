extends SceneTree

const Sim = preload("../core/charter.gd")
const Voyage = preload("../core/voyage.gd")
const G = preload("../core/grid.gd")
const Saves = preload("saves.gd")

func _init() -> void:
	var folder := OS.get_cache_dir().path_join("alderwake-test-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	var disk := Saves.new(folder)
	var sim := Sim.new()
	sim.start()
	assert(sim.build(G.at(-2,2), "saw") == "")
	for i in range(71):
		sim.advance()
	assert(sim.s.freight.values().any(func(p): return p.aboard))
	var stone:int=sim.s.links.keys().front()
	sim.s.paving[stone]=true
	assert(disk.write("auto",sim,Vector2(12,9),1.85) == OK)
	var snapshot := disk.read("auto")
	assert(snapshot.center == Vector2(12,9) and snapshot.zoom == 1.85)
	assert(snapshot.state.paving == {stone:true})
	# A save from before link paving keeps the stone between its paved points.
	var older := snapshot.duplicate(true)
	older.state.paving={floori(stone/float(G.COUNT)):true,stone%G.COUNT:true}
	Saves.Records.link_stone(older.state)
	assert(older.state.paving.has(stone) and disk.valid(older))
	var legacy := snapshot.duplicate(true)
	legacy.state.paving[G.HOME] = true
	assert(not disk.valid(legacy))
	legacy.state.erase("paving")
	assert(disk.valid(legacy))
	var old := Sim.new()
	old.s = legacy.state
	old.reindex()
	assert(old.s.paving == {})
	var restored := Sim.new()
	restored.s = snapshot.state
	restored.reindex()
	for i in range(1400):
		sim.advance()
		restored.advance()
	assert(sim.s == restored.s)
	assert(disk.write("auto",sim,Vector2.ZERO,1.5) == OK)
	assert(disk.read("auto").state.tick == 1471)
	var invalid := FileAccess.open(disk.path("auto"),FileAccess.WRITE)
	invalid.store_string("incomplete")
	invalid.close()
	assert(disk.read("auto").recovered)
	assert(disk.read("auto").state.tick == 71)
	assert(disk.write("auto",sim,Vector2.ZERO,1.5) == OK)
	assert(disk.read("auto").state.tick == 1471)
	assert(disk.read_file(disk.path("auto")+".bak").state.tick == 71)
	assert(disk.summaries().two == "Empty")
	var race := Voyage.new()
	race.begin(144,"race",3)
	for i in 1450:
		race.advance()
	assert(disk.write("two",race,Vector2.ZERO,1.6) == OK)
	var again := Voyage.new()
	again.restore(disk.read("two").state)
	assert(again.s.culture == 3 and again.rival.s.culture == 3)
	assert(again.rate("farm") == 1.25 and again.rate("mine") == 1.0)
	for i in 1800:
		race.advance()
		again.advance()
	assert(again.s == race.s and again.rival.s == race.rival.s)
	assert(again.rival.s.tick == again.s.tick and again.s.opponent.tick == again.s.tick)
	again.rival.s.tick += 1
	assert(disk.write("two",again,Vector2.ZERO,1.6) == ERR_INVALID_DATA)
	assert(disk.read("two").state.tick == 1450)
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	print("PASS exact delivery resume, corruption detection and backup recovery")
	quit()
