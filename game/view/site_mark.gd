extends RefCounted

# A little gable with a lettering colour unique to each class. Keep
# the marks legible at chart-scale zoom without obscuring adjacent flags.
const COLOURS:=[Color.WHITE,Color("a7e5cd"),Color("ffda83"),Color("d4c5ff")]
const INITIALS:=["","S","M","L"]

static func draw(on:CanvasItem,pos:Vector2,category:int,zoom:float,face:Font,card:=false) -> void:
	if category<=0:return
	var scale:=1. if card else clampf(zoom,.76,1.3)/zoom
	var w:=10. if card else 7.+float(category)
	var outline:=PackedVector2Array([Vector2(-w,9),Vector2(w,9),Vector2(w,-6),Vector2(0,-11),Vector2(-w,-6)])
	var frame:=outline.duplicate()
	frame.append(outline[0])
	on.draw_set_transform(pos.round(),0.,Vector2.ONE*scale)
	on.draw_colored_polygon(outline,Color("102932ef"))
	on.draw_polyline(frame,Color("102029bf"),3.,true)
	on.draw_polyline(frame,COLOURS[category],1.3,true)
	on.draw_string(face,Vector2(-w,5),INITIALS[category],HORIZONTAL_ALIGNMENT_CENTER,2*w,13,COLOURS[category])
	on.draw_set_transform(Vector2.ZERO)
