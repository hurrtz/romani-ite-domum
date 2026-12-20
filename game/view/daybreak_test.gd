extends SceneTree

const Rise = preload("daybreak.gd")

func _init() -> void:
	var scene:=Rise.new()
	var image:=scene.texture.get_size()
	assert(image==Vector2(1672,941))
	for view in [Vector2(1440,900),Vector2(1600,900),Vector2(2100,900),Vector2(1440,1080),Vector2(2880,1800)]:
		scene.render(view)
		var bounds:=Rect2(scene.position,image*scene.scale)
		var screen:=Rect2(Vector2.ZERO,view)
		assert(bounds.grow(.5).encloses(screen))
		for point in [Vector2(1176,192),Vector2(856,444),Vector2(1045,647)]:
			var projected:Vector2=point*scene.scale+scene.position
			assert(screen.has_point(projected) and projected.x>view.x*.4)
		var original:=scene.transform
		scene.render(view)
		assert(scene.transform==original and not scene.material and scene.get_child_count()==0)
	scene.free()
	print("PASS still harbour and unobscured ship and beacon in five window shapes")
	quit()
