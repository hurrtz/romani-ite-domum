extends SceneTree

const G = preload("../core/grid.gd")
const Island = preload("../island.tscn")
var game

func _init() -> void:
	run.call_deferred()

func click(p: Vector2, mouse_button := MOUSE_BUTTON_LEFT) -> void:
	for is_down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = mouse_button
		event.position = p
		event.pressed = is_down
		game._input(event)
	await process_frame
	await process_frame

func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	game._input(event)
	await process_frame
	await process_frame

func hit_command(cmd: String) -> void:
	for i in range(game.hud.hits.size()-1,-1,-1):
		var hit: Array = game.hud.hits[i]
		if hit[1] == cmd and game.hud.hit(hit[0].get_center()) == cmd:
			await click(hit[0].get_center())
			return
	assert(false, "Missing control " + cmd)

func plot(cell: int) -> Vector2:
	return game.screen(G.pos(cell))

func run() -> void:
	game = Island.instantiate()
	var retina: Rect2i = game.fit_window(Rect2i(0,66,3456,2168),2.0)
	assert(retina == Rect2i(288,250,2880,1800))
	for area in [Rect2i(0,25,1280,775),Rect2i(-2000,0,2000,1080),Rect2i(0,66,2560,1534)]:
		var fitted: Rect2i = game.fit_window(area,1.0)
		assert(area.encloses(fitted))
		assert(fitted.size.x*10 == fitted.size.y*16)
	game.isolated = true
	root.add_child(game)
	game.capture = "fixed-frame"
	game._process(0.17)
	game._process(0.4)
	assert(game.sim.s.tick == 0 and game.accumulator == 0.0)
	game.capture = ""
	await process_frame
	await process_frame
	await press(KEY_P)
	assert(game.speed == 0)
	var pt:=Vector2.INF
	for step in 12:
		for i in 8: game.sim.advance()
		await process_frame
		await process_frame
		for centre in game.world.life.carriers.values():
			var hand: Vector2=game.world.life.elevated(centre)-Vector2(0,15)
			if game.flag_at(hand)<0 and game.world.life.find_person(hand)>=0:
				pt=hand
				break
		if pt.is_finite(): break
	assert(pt.is_finite())
	var point:Vector2=game.world.to_global(pt)
	var under:int=game.pick(point)
	var centre:Vector2=game.center
	await click(point)
	assert(not game.close_up and game.center==centre and game.shipment.key<0)
	# A road point between two flags opens the plot menu instead.
	assert(game.selected==(under if game.sim.s.sites.has(under) or game.sim.s.markers.has(under) else -1))
	assert(game.world.life.subject<0)
	game.reset_tools()
	# The carrier may stand in front of a building; close its panel.
	if game.modal=="site":game.cancel()
	assert(game.modal=="")
	await process_frame
	await process_frame
	# A free flag west of the Hall starts the manual road below; flags on
	# the prepared streets already stand two edges apart.
	var start:=G.at(-2,-1)
	var end:=G.at(-5,-5)
	assert(game.sim.add_flag(start)=="")
	await hit_command("home")
	await hit_command("palette")
	assert(game.palette)
	await hit_command("auto")
	await hit_command("choose/saw")
	assert(game.tool == "build" and game.kind == "saw")
	var cell := G.at(1,2)
	var count:int=game.sim.s.sites.size()
	await click(plot(cell))
	assert(game.sim.s.sites[cell].kind == "saw")
	assert(game.sim.s.sites.size() == count+1)
	await click(plot(cell))
	assert(game.selected == cell)
	var prev: Vector2 = game.center
	await hit_command("watch")
	assert(game.close_up and game.world.life.focus == cell and game.magnification == 3.2)
	await hit_command("watch")
	assert(not game.close_up and game.world.life.focus == -1 and game.center == prev)
	await hit_command("priority")
	assert(game.sim.s.sites[cell].priority)
	await hit_command("hold")
	assert(game.sim.s.sites[cell].paused)
	await hit_command("hold")
	await press(KEY_ESCAPE)
	await hit_command("stock/bread")
	assert(game.modal == "stock" and game.commodity == "bread")
	await hit_command("stock/flour")
	await hit_command("stock/grain")
	assert(game.allocation.producer == "farm")
	await hit_command("inspect/"+str(game.sim.of_kind("farm")))
	assert(game.selected == game.sim.of_kind("farm") and game.modal == "")
	await hit_command("ledger")
	await hit_command("stock/board")
	assert(game.allocation.requests.size() == 1)
	assert(game.allocation.requests[0].cell == cell)
	await hit_command("inspect/"+str(cell))
	assert(game.selected == cell and game.modal == "")
	await hit_command("stock/flour")
	await hit_command("choose/mill")
	assert(game.kind == "mill" and game.modal == "")
	await press(KEY_ESCAPE)
	await hit_command("home")
	var streets:Dictionary=game.sim.s.roads.duplicate()
	await press(KEY_R)
	await click(plot(start))
	await click(plot(end))
	assert(not game.sim.s.roads.has(end))
	await press(KEY_F)
	assert(game.sim.s.roads.has(end))
	await click(plot(cell), MOUSE_BUTTON_RIGHT)
	await press(KEY_ESCAPE)
	# Put a flag on the new road where the spacing rule allows one.
	var span := -1
	for c in game.sim.s.roads:
		if not streets.has(c) and c!=end and game.sim.flag_issue(c)=="":span=c
	assert(span>=0)
	game.act("inspect/"+str(span))
	await process_frame
	await process_frame
	await hit_command("flag")
	assert(game.sim.s.markers.has(span))
	await hit_command("cut")
	assert(game.modal=="cut" and game.sim.s.markers.has(span))
	await hit_command("cutnow")
	assert(not game.sim.s.markers.has(span) or game.sim.s.get("cuts",{}).has(span))
	await hit_command("home")
	var junction := G.at(2,3)
	# Rows are 27.7 px apart now, so point a third of a row above the junction.
	assert(game.pick(plot(junction)+Vector2(-7,-12)*game.magnification) == junction)
	await click(plot(junction))
	assert(game.selected == junction)
	var stone:int=game.sim.amount(G.HOME,"stone")
	assert(not game.hud.hits.any(func(row):return row[1]=="pave"))
	game.act("pave")
	assert(not G.stone(game.sim.s.paving,junction) and game.sim.amount(G.HOME,"stone")==stone)
	await hit_command("extend")
	assert(game.tool == "road" and game.road_start == junction)
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	await press(KEY_T)
	assert(game.traffic)
	await press(KEY_F10)
	assert(game.hidden_ui)
	await press(KEY_L)
	assert(not game.hidden_ui and game.modal == "ledger")
	await hit_command("shelf/Gear")
	await hit_command("stock/mule")
	assert(game.allocation.producer == "stable")
	await press(KEY_ESCAPE)
	await press(KEY_L)
	await hit_command("shelf/Country")
	await hit_command("stock/leather")
	assert(game.allocation.producer == "tanner")
	await hit_command("stock/hide")
	await hit_command("stock/hide/butcher")
	assert(game.allocation.producer == "butcher")
	await hit_command("stock/cattle")
	assert(game.allocation.producer == "ranch")
	await hit_command("stock/water")
	assert(game.allocation.producer == "well")
	await hit_command("ledger")
	await hit_command("shelf/Mining")
	await hit_command("stock/coin")
	await hit_command("stock/coal")
	await hit_command("stock/log")
	await hit_command("ledger")
	var tick: int = game.sim.s.tick
	game.sim.s.sites[G.HOME].stock.grain=5
	var timber:int=game.sim.amount(G.HOME,"log")
	await hit_command("buy/log")
	assert(game.sim.amount(G.HOME,"grain")==3 and game.sim.amount(G.HOME,"log")==timber+1)
	assert(game.sim.s.tick == tick)
	await press(KEY_ESCAPE)
	await hit_command("charter")
	await hit_command("track")
	assert(game.selected == cell)
	await hit_command("retire")
	await hit_command("close")
	assert(game.sim.s.sites.has(cell))
	await hit_command("retire")
	await hit_command("demolish")
	assert(not game.sim.s.sites.has(cell))
	await hit_command("zoomin")
	assert(game.magnification > 1.6)
	await hit_command("home")
	assert(game.center == game.HOME_CAMERA)
	await press(KEY_P)
	assert(game.speed == 1)
	await hit_command("menu")
	await hit_command("new")
	await hit_command("culture/2")
	await hit_command("mode/race")
	await hit_command("seed/first")
	await hit_command("begin")
	assert(game.sim.rival != null)
	assert(game.sim.s.culture == 2 and game.sim.rival.s.culture == 2)
	await hit_command("visit")
	await press(KEY_B)
	assert(game.watching and not game.palette)
	var goods:Dictionary=game.sim.s.sites[G.HOME].stock.duplicate()
	game.act("buy/log")
	junction=game.shown().front(G.HOME)
	game.world_click(junction,false)
	assert(game.selected == junction)
	game.act("pave")
	assert(game.shown().s.paving.is_empty() and game.sim.s.paving.is_empty())
	assert(game.sim.s.sites[G.HOME].stock==goods)
	await hit_command("stock/stone")
	assert(game.modal == "stock")
	assert(not game.hud.hits.any(func(item): return item[1] == "choose/quarry"))
	await hit_command("close")
	await click(plot(G.HOME))
	assert(game.selected == G.HOME)
	await hit_command("visit")
	assert(not game.watching and game.selected == -1)
	await hit_command("menu")
	await hit_command("new")
	await hit_command("mode/shore")
	await hit_command("begin")
	assert(game.sim.s.sites.keys() == [G.HOME] and game.sim.rival == null)
	await hit_command("choose/lodge")
	assert(game.kind == "lodge")
	print("PASS HUD, construction, manual roads, trade, inspection, camera and cancellation")
	await game.shutdown()
