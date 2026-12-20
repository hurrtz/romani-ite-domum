extends Sprite2D

const HARBOUR:=preload("../art/harbour.png")

func _init() -> void:
	centered=false
	texture=HARBOUR

func render(view:Vector2) -> void:
	var size:=texture.get_size()
	scale=Vector2.ONE*maxf(view.x/size.x,view.y/size.y)
	position=((view-size*scale)*.5).round()
