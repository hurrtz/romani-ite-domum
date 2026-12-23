extends RefCounted

# Fixed diagnostics for the signed export. Release builds omit assertions
# and no longer run external check scripts. Only the sandbox calls this.
const RESERVED := 0x7fffffff

static func run(game) -> void:
	var tree:SceneTree=game.get_tree()
	await tree.process_frame
	var issue:=await check(game)
	if issue:
		push_error(issue)
		tree.quit(1)
		return
	await game.shutdown()

static func check(game) -> String:
	var args:=OS.get_cmdline_user_args()
	if OS.has_feature("editor") or not game.isolated or args.size()!=5 or args[0]!="--sandbox" or args[1]!="--title":
		return "Expected an isolated Mac export"
	if ProjectSettings.get_setting("application/config/name")!="Romani ite domum":
		return "Unexpected game name"
	if ProjectSettings.get_setting("application/config/version")!=args[3] or ProjectSettings.get_setting("application/config/custom_user_dir_name")!=args[4]:
		return "Game version or save profile does not match the app"
	if args[2]=="--verify-session":
		return await draw_session(game)
	if args[2]!="--verify-build" or DisplayServer.get_name()!="headless":
		return "Expected the headless launch check"
	var issue:=renderer()
	if issue:return issue
	issue=exercise(game)
	if issue:return issue
	print("PASS headless export ",args[4]," ",args[3]," · title, new island, every window, campaign and all Harbour races")
	return ""

# Issue bare IDs until just before the boundary. Only the final numbers
# need real canvas items. A normal session can take hours to get here.
static func renderer() -> String:
	var start := rid_allocate_id()
	if start < 0 or start >= RESERVED - 32:
		return "Run the renderer check in a fresh process"
	for i in RESERVED - start - 32:
		rid_allocate_id()
	var previous := 0
	for i in 64:
		var item := RenderingServer.canvas_item_create()
		var generation := item.get_id() >> 32
		RenderingServer.free_rid(item)
		if generation == RESERVED:
			return "Canvas item received the reserved RID validator 0x7fffffff"
		if previous == RESERVED - 1 and generation == 1:
			print("PASS renderer skipped the reserved RID validator")
			return ""
		previous = generation
	return "Did not observe the canvas resource counter roll over"

static func draw_session(game) -> String:
	if not RenderingServer.get_rendering_device():return "Expected native rendering"
	var data:Dictionary=game.disk.read_file("user://verification.wake")
	if data.is_empty():return "Expected a validated island in the test profile"
	var town=game.Sim.new()
	town.restore(data.state)
	var tick:int=town.s.tick
	game.replace_game(town,data.center,data.zoom,data.get("bearing",0))
	game.set_speed(0)
	for i in 6:await RenderingServer.frame_post_draw
	var start:=rid_allocate_id()
	if start>=game.RID_PERIOD-100:return "Expected a fresh process"
	for i in game.RID_PERIOD-start-100:rid_allocate_id()
	for i in 220:
		town.advance()
		await RenderingServer.frame_post_draw
	if rid_allocate_id()<game.RID_PERIOD+game.RID_MARGIN or town.s.tick!=tick+220:
		return "The island did not advance across resource rollover"
	print("PASS native export · 220 island redraws across resource rollover")
	return ""

static func exercise(game) -> String:
	if not game.isolated or not game.front or game.hud.panes:return "Title did not open in isolation"
	game.act("open/new")
	if not game.hud.has("new"):return "New island did not open"
	game.act("begin")
	var town:Dictionary=game.sim.s
	if game.front or town.sites.keys()!=[game.G.HOME] or town.sites[game.G.HOME].kind!="hall" or town.people.size()<100 or town.markers.size()!=1 or not town.links.is_empty():
		return "Expected one Harbour Hall with its Settlers II staff and one flag"
	for i in 63:game.sim.advance()
	if town.tick!=63:return "The new settlement did not advance"
	# Every kind of window has its script and pictures in the export.
	for key in ["map","menu","mail","shares","haulage","tools","figures","made","stock","houses","output","army","fleet","charter","options","house/%d"%game.G.HOME]:
		game.act("open/"+key)
		if not game.hud.has(key):return "No window "+key
	game.act("title")
	game.act("open/route")
	if not game.hud.has("route"):return "Campaign did not open"
	game.act("setsail/0/0")
	if game.front or not game.hud.has("letter") or game.sim.s.campaign.port!=0:return "First chapter did not start"
	if not game.sim.s.land.has(game.sim.s.campaign.gate):return "The first chapter has no gate"
	for culture in load("res://core/communities.gd").NAMES.size():
		game.act("title")
		game.act("open/new")
		game.act(".mode/race","new")
		game.act(".people/"+str(culture),"new")
		game.act("begin")
		if not game.sim.rival or game.sim.s.culture!=culture:return "Race did not start"
		for i in 3870:game.sim.advance()
		game.act("visit")
		if not game.watching or game.shown()!=game.sim.rival or game.shown().s.tick!=3870:
			return "Could not visit the rival town"
		game.act("visit")
	return ""
