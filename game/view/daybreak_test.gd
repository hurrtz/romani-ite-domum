extends SceneTree

const Rise = preload("daybreak.gd")

func _init() -> void:
	run.call_deferred()

func run() -> void:
	var scene := Rise.new()
	root.add_child(scene)
	for view in [Vector2(1440,900),Vector2(1600,900),Vector2(2100,900),Vector2(1440,1080),Vector2(2880,1800)]:
		scene.render(view,7.3)
		var bounds := Rect2(scene.position,scene.REGION.size*scene.scale)
		assert(bounds.grow(.5).encloses(Rect2(Vector2.ZERO,view)))
		for point in [Vector2(611,200),Vector2(770,109),Vector2(688,444),Vector2(782,442)]:
			assert(Rect2(Vector2.ZERO,view).has_point(point*scene.scale+scene.position))
		assert(scene.surface.get_shader_parameter("seconds")==7.3)
		await process_frame
	scene.render(Vector2(1440,900),0)
	assert(scene.scale==Vector2(2,2) and scene.position==Vector2(-400,-78))
	assert(scene.SKY.get_size()==scene.CLIFF.get_size() and scene.CLIFF.get_size()==scene.BLUFF.get_size())
	assert(scene.PAIR.get_size()==scene.FRAME*Vector2(8,2))
	print("PASS painted harbour in five window shapes, clock, travellers and shoreline registration")
	quit()
