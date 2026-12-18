extends SceneTree

const Location = preload("../island.tscn")
const G = preload("../core/grid.gd")
const Layout = preload("workshop_town.gd")
var game
var album := ""
var culture := 0
var harvest := false
const GARDEN:=["claypit","potter","saltern","dairy","cheese","orchard","press","kitchen"]
const SHOPS:=["saw","brew","tanner"]

func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg=="--harvest":
			harvest = true
		if arg.begins_with("--album="):
			album = arg.trim_prefix("--album=")
		if arg.begins_with("--culture="):
			culture = arg.trim_prefix("--culture=").to_int()
	if album.is_empty():
		quit(1)
		return
	record.call_deferred()

func frame(label: String, center: Vector2, zoom: float) -> void:
	game.center = center
	game.magnification = zoom
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	assert(image.save_png(album.path_join(label+".png")) == OK)
	print(label," tick ", game.sim.s.tick)

func record() -> void:
	game = Location.instantiate()
	game.isolated = true
	root.add_child(game)
	game.set_process_input(false)
	game.set_speed(0)
	game.hidden_ui = true
	var town = game.sim
	town.begin(144,"village",culture)
	if harvest:
		Layout.develop(town,Layout.GARDEN)
	else:
		Layout.plan(town)
	var counts := {}
	var duration := 0
	# The first hide may miss daylight on several successive days.
	# Wait up to fourteen island days. Never photograph a paused batch.
	for tick in 21000:
		town.advance()
		if tick%3:
			continue
		var time: int = town.s.tick%1500
		if time > 670:
			continue
		for entry in (Layout.GARDEN if harvest else Layout.ORDERS):
			var kind: String = entry[2]
			if harvest and kind not in GARDEN:
				continue
			var cell := G.at(entry[0],entry[1])
			var site: Dictionary = town.s.sites[cell]
			if not site.ready or site.progress <= 0.0 or not town.Assignments.ready(site):
				continue
			var seq: Array = [0.08,0.36,0.58,0.74,0.91] if harvest or kind in SHOPS else [0.56]
			var counter: int = counts.get(kind,0)
			if counter >= seq.size():
				continue
			var phase: float = site.progress/town.work_seconds(site)
			if phase >= seq[counter] and phase < seq[counter]+0.08:
				game.selected = cell
				game.close_up = true
				await frame(kind+str(counter),G.pos(cell)+Vector2(0,-16),3.2)
				counts[kind] = counter+1
				duration += 1
		if complete(counts):
			break
	game.reset_tools()
	await frame("town",Vector2(0,0),1.22)
	assert(complete(counts),str([culture,counts]))
	print("PASS ",duration," active workshop frames")
	await game.shutdown()

func complete(counts:Dictionary) -> bool:
	for kind in (GARDEN if harvest else SHOPS):
		if counts.get(kind,0)!=5:return false
	return true
