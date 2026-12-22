extends "../tests/play_scene.gd"

const Labels=preload("site_labels.gd")
const Shift=preload("../tests/shift.gd")
const Inspection=preload("inspection.gd")

func press(key:Key) -> void:
	var event:=InputEventKey.new()
	event.keycode=key
	event.pressed=true
	game._input(event)

func run() -> void:
	start()
	var town=game.sim
	assert(not game.building_info)
	await frame("clear")
	hit("menu")
	await frame("menu")
	hit("building_info")
	assert(game.building_info and game.modal=="menu")
	hit("close")
	var original:=hash(town.s)
	await frame("labels")
	assert(hash(town.s)==original)
	# The nearest plot where a saw fits with its door to the south.
	var saw:=G.at(-2,2)
	assert(town.build(saw,"saw",false,G.SIDE)=="")
	assert(Labels.detail(town,saw)=="Needs a road")
	assert(town.pave(saw,G.HOME)=="")
	var b:Dictionary=town.s.sites[saw]
	assert(Labels.detail(town,saw)=="Waiting for crew")
	b.paused=true
	assert(Labels.detail(town,saw)=="Paused")
	b.paused=false
	assert(Shift.until(town,func():return b.ready))
	b.stock.clear()
	assert(Labels.detail(town,saw)=="Waiting for goods")
	town.s.sites[G.HOME].stock.board=500
	b.stock.board=town.LOCAL_LIMIT
	assert(Labels.detail(town,saw)=="Waiting for pickup")
	assert(Inspection.status(town,saw)=="Waiting for pickup")
	await frame("pickup")
	b.stock={"log":2}
	assert(Shift.until(town,func():return b.progress>0 and town.Reports.summary(b).percent>0))
	assert(Labels.detail(town,saw)=="%d%% active"%town.Reports.summary(b).percent)
	await frame("working")
	var home:Vector2=game.screen(G.pos(G.HOME))
	click(home)
	assert(game.selected==G.HOME)
	game.reset_tools()
	press(KEY_I)
	assert(not game.building_info)
	for code in game.PASSPHRASE:press(code)
	assert(not game.building_info and game.winter)
	press(KEY_I)
	press(KEY_F10)
	assert(game.hidden_ui and game.building_info)
	press(KEY_F10)
	game.magnification=.65
	await frame("distant")
	# Point the real preference write at an isolated file.
	var file:=OS.get_cache_dir().path_join("alderwake-info-%d.cfg"%Time.get_ticks_usec())
	game.sound.file=file
	game.sound.isolated=false
	press(KEY_I)
	press(KEY_I)
	var stored:=ConfigFile.new()
	assert(stored.load(file)==OK and stored.get_value("view","building_info")==true)
	game.sound.isolated=true
	DirAccess.remove_absolute(file)
	print("PASS optional building labels, live production and shortages, independent camera, shortcut and saved setting")
	await finish()
