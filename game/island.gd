extends Node2D

const Sim = preload("core/charter.gd")
const Landscape = preload("view/landscape.gd")

var sim := Sim.new()
var world := Landscape.new()
var center := Vector2(0, 4)
var magnification := 1.6
var speed := 1
var accumulator := 0.0
var capture := ""

func _ready() -> void:
	sim.start()
	add_child(world)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			capture = arg.trim_prefix("--capture=")
	if not capture.is_empty():
		for i in 63:
			sim.advance()
		save_frame()

func save_frame() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var result := img.save_png(capture)
	print("Captured ", img.get_size(), " ", capture, " result ", result)
	get_tree().quit(result)

func _process(delta: float) -> void:
	accumulator += minf(delta, 0.2) * speed
	while accumulator >= Sim.STEP:
		sim.advance()
		accumulator -= Sim.STEP
	world.render(sim, center, magnification, get_viewport_rect().size, accumulator / Sim.STEP)
