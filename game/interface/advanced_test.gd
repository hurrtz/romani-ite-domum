extends "../tests/play_scene.gd"

# The second page of New island, from the first press to the island itself
# and to the next one.
const Options:=G.Options
const Disk:=preload("../storage/saves.gd")
var folder:=OS.get_cache_dir().path_join("alderwake-advanced-%d"%Time.get_ticks_usec())

# A game that saves, in a folder of its own.
func launch() -> void:
	game=Island.instantiate()
	game.disk=Disk.new(folder)
	game.sound.file=folder.path_join("sound.cfg")
	root.add_child(game)
	game.set_process_input(false)

func words() -> String:
	return page().Advanced.outlook(page().preview.s)

func page():
	return game.hud.find("new").page

func open_new() -> void:
	game.front=true
	game.hud.front.open(game)
	await frame("title")
	hit("open/new")
	await frame("new")

func chosen(key:String) -> int:
	return Options.pick(game.next_options,key)

func run() -> void:
	launch()
	await open_new()
	assert(not game.hud.hits.any(func(item):return item[1].begins_with(".seasons")) and Options.changed(game.next_options)==0)
	hit(".advanced")
	await frame("usual")
	assert(page().title()=="Advanced settings" and words()=="The first winter comes after 45 minutes.")
	# Nothing to set back, and no first attack without opponents.
	assert(not game.hud.hits.any(func(item):return item[1]==".usual" or item[1].begins_with(".advance/truce")))
	for item in game.hud.hits:
		if item[1].begins_with(".advance"):assert(item[2],item[1])
	hit(".advance/opening/3")
	hit(".advance/severity/3")
	await frame("winter")
	assert(words()=="It is winter from the start. People work at quarter speed until a bathhouse near them is heated.")
	hit(".advance/severity/0")
	assert(not game.next_options.has("seasons") and words().ends_with("nobody minds."))
	hit(".usual") if game.hud.hits.any(func(item):return item[1]==".usual") else null
	await frame("set-back")
	assert(Options.changed(game.next_options)==0 and game.next_options.seasons and chosen("severity")==2)
	# Bad commands change nothing.
	var before:Dictionary=game.next_options.duplicate()
	for command in [".advance/moon/1",".advance/span/9",".advance/span/-1",".advance/span"]:game.act(command,"new")
	assert(game.next_options==before)
	for command in ["opening/2","span/0","map/2","mines/1","guards/0","fight/1"]:hit(".advance/"+command)
	assert(words()=="The first winter comes after 8 minutes.")
	assert(not page().about(0).contains("Soldiers"))
	hit(".island")
	await frame("island")
	assert(page().title()=="New island" and page().about(0)!="" and Options.changed(game.next_options)==6)
	hit(".option/landscape/2")
	assert(words()=="This land has no winter. The first heatwave comes after 23 minutes.",words())
	hit(".option/landscape/0")
	hit(".mode/battle")
	await frame("battle")
	hit(".advanced")
	await frame("truce")
	hit(".advance/truce/4")
	hit(".setup")
	await frame("opponents")
	assert(page().title()=="Opponents")
	hit("begin")
	game.set_speed(0)
	await frame("begun")
	var s:Dictionary=game.sim.s
	assert(s.mode=="battle" and s.guards.size()==20 and game.sim.season()==2 and game.sim.revealed and not game.world.mist.visible)
	assert(Options.changed(s.options)==7 and s.foes[0].options==s.options)
	# The next island begins with the same choices, also without cold and heat.
	await open_new()
	assert(Options.changed(game.next_options)==7 and chosen("truce")==4 and not game.next_options.has("opponents"))
	hit(".advanced")
	await frame("remembered")
	hit(".usual")
	hit(".advance/severity/0")
	hit(".island")
	await frame("village")
	hit(".mode/village")
	await frame("quiet")
	hit("begin")
	game.set_speed(0)
	await frame("second")
	assert(not game.sim.s.options.has("seasons") and game.sim.s.options.severity==0 and not game.sim.revealed)
	await open_new()
	assert(chosen("severity")==0 and not game.next_options.has("seasons"))
	for name in DirAccess.get_files_at(folder):DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
	print("PASS choose, set back, refuse and remember the advanced settings, and an island that begins with them")
	await finish()
