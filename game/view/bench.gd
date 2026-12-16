extends RefCounted

const Pen = preload("brush.gd")
const Book = preload("../core/catalog.gd")
const STATIONS = preload("../art/stations.png")
const INK := Color("3c2631")
const WOOD := Color("81402a")
const SUN := Color("e4a654")
const LIGHT := Color("ffe6a5")
const METAL := Color("bfbab0")

static func prop(on: Node2D, id: int, p: Vector2, scale := 1.0) -> void:
	var source := Rect2(id%8*80,floori(id/8.0)*64,80,64)
	on.draw_texture_rect_region(STATIONS,Rect2((p-Vector2(40,49)*scale).round(),Vector2(80,64)*scale),source)

static func hand(on: Node2D, role: int, p: Vector2, pose: int, t: float, left := false, cargo := "") -> void:
	var speed := 12.0 if pose == Pen.Pose.WALK else 8.0
	var f := int(t*speed) % 8
	on.draw_line(p-Vector2(6,0),p+Vector2(7,0),Color("34243974"),4)
	Pen.person(on,on.model.s.get("culture",0),role,1 if left else 0,pose,f,p)
	if cargo:
		Pen.cargo(on,cargo,p,Vector2.LEFT if left else Vector2.RIGHT,f,role)

static func cloud(on: Node2D, p: Vector2, t: float, color: Color, scatter := false) -> void:
	for i in 6:
		var age := fmod(t*(2.5 if scatter else 0.62)+i/6.0,1.0)
		var drift := Vector2(sin(i*12.7),-1)
		var pos := p+drift*Vector2(5,20)*age
		var size := 1.5+3.0*age
		if scatter:
			pos = p + Vector2((-13+i*5)*age,7*age-sin(PI*age)*9)
			size = 2
		on.draw_rect(Rect2(pos.round(),Vector2(size,size)),Color(color,(1-age)*color.a))
