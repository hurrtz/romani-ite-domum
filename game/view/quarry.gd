extends RefCounted

const Pen=preload("brush.gd")
const Granite=preload("../core/granite.gd")
const INK:=Color("362633")

# The shaft and two iron points rotate together around the posed hand.
# At contact the near point, not the eye, must meet the granite.
const SWING:=[-1.42,-1.96,-2.36,-1.91,-1.42,-1.05,-1.17,-1.34]
static func pick_points(p:Vector2,f:int,side:int,scale:float) -> PackedVector2Array:
	var flip:=Vector2(side,1)
	var grip:Vector2=p.round()+Pen.Hands.STRIKE[f]*flip*scale
	var u:=Vector2.from_angle(SWING[f])
	var across:=-u.orthogonal()*flip*scale
	var shaft:=u*flip*scale
	var eye:=grip+shaft*20.
	return PackedVector2Array([grip-shaft*4.,eye,eye-across*8.-shaft*2.,eye+across*8.-shaft*2.])

static func pickaxe(on,p:Vector2,f:int,side:int) -> void:
	var tool:=pick_points(p,f,side,Pen.Frames.scale(on))
	var eye:=tool[1]
	var shaft:=(eye-tool[0]).normalized()
	on.draw_line(tool[0],eye,INK,2.7)
	on.draw_line(tool[0],eye,Color("d49651"),1.2)
	for tip in [tool[2],tool[3]]:
		var cheek:=eye.lerp(tip,.5)+shaft*.6
		on.draw_line(eye,cheek,INK,3.)
		on.draw_line(cheek,tip,INK,1.8)
		on.draw_line(eye,cheek,Color("a4b9c9"),1.8)
		on.draw_line(cheek,tip,Color("e5f1ee"),.9)
	on.draw_rect(Rect2(eye-Vector2.ONE,Vector2(2,2)),Color("6b655d"))

static func draw(on, action: Dictionary) -> void:
	var p:Vector2=action.pos
	var f:int=action.frame
	var side:=-1 if action.facing.x<0 else 1
	Pen.person(on,on.model.s.culture,action.role,int(side<0),action.pose,f,p)
	pickaxe(on,p,f,side)
	var age:=fposmod(action.fraction*Granite.STROKES,1.)-Granite.IMPACT
	if age<0.:return
	var hit:=pick_points(p,5,side,Pen.Frames.scale(on))[3]
	for i in 7:
		var chip:=Vector2((i-3)*age*9.,age*(age*125.-31.-(i%3)*7.))
		on.draw_rect(Rect2((hit+chip).round(),Vector2(2,2)),Color("ebdbb3" if i%2 else "b5a090"))
