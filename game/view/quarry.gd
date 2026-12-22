extends RefCounted

const Pen=preload("brush.gd")
const Granite=preload("../core/granite.gd")
const Fieldwork=preload("../art/fieldwork_atlas.gd")

# The blow has 24 steps, and the pick lands at Granite.IMPACT of them.
const STEPS:=24
static func step(fraction:float) -> int:
	return floori(fraction*Granite.STROKES*STEPS)%STEPS

# Where the point of the pick is, on the ground plane.
static func point(p:Vector2,f:int,side:int,scale:float) -> Vector2:
	return p.round()+Fieldwork.POINT[f]*Vector2(side,1)*scale

# One step of a trade of the open land, seen from the side it works to.
static func scene(on,p:Vector2,side:int,culture:int,frame:int) -> void:
	Pen.Frames.transform(on,p.round(),0.,Vector2(side,1))
	Pen.Frames.draw(on,Fieldwork,culture*Fieldwork.EACH+frame,Vector2.ZERO)
	Pen.Frames.transform(on,Vector2.ZERO)

static func draw(on, action: Dictionary) -> void:
	var p:Vector2=action.pos
	var side:=-1 if action.facing.x<0 else 1
	scene(on,p,side,on.model.s.culture,Fieldwork.QUARRY+action.frame)
	var age:=fposmod(action.fraction*Granite.STROKES,1.)-Granite.IMPACT
	if age<0.:return
	var hit:=point(p,roundi(Granite.IMPACT*STEPS),side,Pen.Frames.scale(on))
	for i in 7:
		var chip:=Vector2((i-3)*age*9.,age*(age*125.-31.-(i%3)*7.))
		on.draw_rect(Rect2((hit+chip).round(),Vector2(2,2)),Color("ebdbb3" if i%2 else "b5a090"))
