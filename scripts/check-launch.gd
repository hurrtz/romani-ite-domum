extends SceneTree

# Loaded by the signed release executable, outside the game's resource pack.
# Release builds strip assert(), so report each failure to the packager.
func _init() -> void:
	run.call_deferred()

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" or OS.has_feature("editor") or args.size()!=4 or args[0]!="--sandbox" or args[1]!="--title":
		push_error("Expected a headless, isolated Mac export")
		quit(1)
		return
	if ProjectSettings.get_setting("application/config/name")!="Romani ite domum":
		push_error("Unexpected game name")
		quit(1)
		return
	if ProjectSettings.get_setting("application/config/version")!=args[2] or ProjectSettings.get_setting("application/config/custom_user_dir_name")!=args[3]:
		push_error("Game version or save profile does not match the app")
		quit(1)
		return
	var scene:PackedScene=load(ProjectSettings.get_setting("application/run/main_scene"))
	var game=scene.instantiate()
	root.add_child(game)
	await process_frame
	var issue:=exercise(game)
	if issue:
		push_error(issue)
		quit(1)
		return
	print("PASS headless export ",args[3]," ",args[2]," · title, Free play, campaign, first objective and all Harbour races")
	await game.shutdown()

func exercise(game) -> String:
	if not game.isolated or not game.front or game.modal!="title":return "Title did not open in isolation"
	game.act("new")
	if game.modal!="new":return "Free play did not open"
	game.act("begin")
	var town:Dictionary=game.sim.s
	if game.front or town.sites.keys()!=[game.G.HOME] or town.sites[game.G.HOME].kind!="hall" or town.people.size()<100 or town.markers.size()!=1 or not town.links.is_empty():
		return "Expected one Harbour Hall with its Settlers II staff and one flag"
	for i in 63:game.sim.advance()
	if town.tick!=63:return "The new settlement did not advance"
	game.act("title")
	game.act("campaign")
	if game.modal!="campaign":return "Campaign did not open"
	game.act("setsail")
	game.act("logbook")
	if game.front or game.modal!="logbook" or game.sim.s.campaign.port!=0:return "First chapter did not start"
	if not game.sim.s.land.has(game.sim.s.campaign.gate):return "The first chapter has no gate"
	for culture in load("res://core/communities.gd").NAMES.size():
		game.act("title")
		game.act("new")
		game.act("mode/race")
		game.act("culture/"+str(culture))
		game.act("begin")
		if not game.sim.rival or game.sim.s.culture!=culture:return "Race did not start"
		for i in 3870:game.sim.advance()
		game.act("visit")
		if not game.watching or game.shown()!=game.sim.rival or game.shown().s.tick!=3870:
			return "Could not visit the rival town"
		game.act("visit")
	return ""
