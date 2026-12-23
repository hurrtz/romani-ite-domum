extends RefCounted

const Pen=preload("brush.gd")
const Granite=preload("../core/granite.gd")
const Fieldwork=preload("../art/fieldwork_atlas.gd")

# The blow has 24 steps, and the pick lands at Granite.IMPACT of them.
const STEPS:=24
# One pixel of a figure.
const GRIT:=.625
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
	# Splinters fly off low, fall and lie for a moment; dust hangs where the
	# pick struck. Two pixels of the figure are the largest piece.
	var ground:=p.y-hit.y+3.
	for i in 11:
		var spin:=fposmod(i*.618,1.)
		var fall:=age*(age*190.-24.-26.*spin)
		var chip:=Vector2(side*(-6.-16.*spin+(5.*(i%4)))*age*2.,minf(fall,ground+i%3))
		var size:=GRIT*(2. if i%4==0 else 1.)
		on.draw_rect(Rect2(((hit+chip)/GRIT).round()*GRIT,Vector2(size,size)),Color("efe3c4" if i%3 else "9c8f86",1.-smoothstep(.32,.5,age)))
	for i in 3:
		var puff:=Vector2(side*(i-1)*(1.5+age*6.),-age*(4.+3.*i))
		on.draw_circle(hit+puff,1.2+age*5.,Color(.9,.86,.77,.3*(1.-smoothstep(.05,.42,age))))
