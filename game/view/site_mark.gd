extends RefCounted

const SIGNS=preload("../art/sites.png")
const WIDTHS:=[17,16,17,18,19]

static func rect(pos:Vector2,category:int,zoom:float,card:=false) -> Rect2:
	var pixels:=1.6 if card else clampf(zoom*1.65,1.3,2.4)/zoom
	var size:Vector2=Vector2.ONE*WIDTHS[category]*pixels
	var centre:=pos if card else pos-Vector2(0,size.y*.5+2.5/zoom)
	return Rect2((centre-size*.5).round(),size)

static func draw(on:CanvasItem,pos:Vector2,category:int,zoom:float,card:=false) -> void:
	var box:=rect(pos,category,zoom,card)
	if not card:
		on.draw_set_transform(pos,0.,Vector2(1.,.32))
		on.draw_circle(Vector2.ZERO,box.size.x*.47,Color("1324339c"))
		on.draw_circle(Vector2.ZERO,box.size.x*.24,Color("fff0bcaa"))
		on.draw_set_transform(Vector2.ZERO)
	on.draw_texture_rect_region(SIGNS,box,Rect2(category*24,0,24,24))
