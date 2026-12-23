extends SceneTree

const G = preload("../core/grid.gd")
const Island = preload("../island.tscn")
var game
var album := ""

func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--album="):
			album = arg.trim_prefix("--album=")
	run.call_deferred()

func frame(label: String) -> void:
	await process_frame
	await process_frame
	if album != "" and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		assert(image.save_png(album.path_join(label+".png")) == OK)

# Save and restore during a paused world shot. Rendered albums also check
# every pixel, including lighting, interpolated hands and visible cargo.
func restore_shot(before: String, after: String) -> void:
	var disk = preload("../storage/saves.gd").new()
	var record := {"version":disk.VERSION,"state":game.sim.s,"center":game.center,"zoom":game.magnification,"bearing":game.Lens.turn}
	var data: Dictionary = bytes_to_var(var_to_bytes(record))
	assert(disk.valid(data))
	var copy = game.Sim.new()
	copy.restore(data.state)
	game.replace_game(copy,data.center,data.zoom,data.bearing)
	game.set_speed(0)
	game.hidden_ui = true
	await frame(after)
	if album and DisplayServer.get_name()!="headless":
		var a := Image.load_from_file(album.path_join(before+".png"))
		var b := Image.load_from_file(album.path_join(after+".png"))
		assert(a.get_data()==b.get_data(),"Image changed after loading "+before)

func hit(command: String) -> void:
	for item in game.hud.hits:
		var point: Vector2 = item[0].get_center()
		if item[1] == command and game.hud.hit(point) == command:
			click(point*game.hud.scale.x)
			return
	assert(false,"Button missing " + command)

func click(point: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = point
		game.mouse_button(event)

func run() -> void:
	pass

func start() -> void:
	game = Island.instantiate()
	game.isolated = true
	root.add_child(game)
	game.set_process_input(false)
	game.set_speed(0)

func finish() -> void:
	await game.shutdown()
