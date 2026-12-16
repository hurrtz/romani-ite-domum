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

func hit(command: String) -> void:
	for item in game.hud.hits:
		var point: Vector2 = item[0].get_center()
		if item[1] == command and game.hud.hit(point) == command:
			click(point)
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
	game.sound.shutdown()
	await create_timer(0.15).timeout
	game.queue_free()
	await process_frame
	quit()
