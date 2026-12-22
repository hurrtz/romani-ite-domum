extends RefCounted

const Rounds=preload("rounds.gd")
const Pen = preload("brush.gd")
const Freight = preload("freight.gd")
const Book = preload("../core/catalog.gd")
const STATIONS = preload("../art/stations_atlas.gd")
const INK := Color("3c2631")
const WOOD := Color("81402a")
const SUN := Color("e4a654")
const LIGHT := Color("ffe6a5")
const METAL := Color("bfbab0")

static func prop(on: Node2D, id: int, p: Vector2, scale := 1.0) -> void:
	Pen.Frames.draw(on,STATIONS,id,p,scale)

static func rounds(on:Node2D,role:int,walk:Dictionary,t:float,gesture:=false,part:="") -> void:
	var pose:=Pen.Pose.WALK if walk.walking else (Pen.Pose.GREET if gesture else Pen.Pose.IDLE)
	if part:pose=Pen.Pose.LADEN
	var frame:int=walk.frame if walk.walking else (0 if part else -1)
	hand(on,role,walk.point,pose,t*.55,walk.left,part,frame,walk.toward if walk.walking else Vector2.ZERO)

static func walking_hand(on:Node2D,role:int,p:Vector2,t:float,toward:Vector2,cargo:="") -> void:
	hand(on,role,p,Pen.Pose.LADEN if cargo else Pen.Pose.WALK,t,toward.x<0,cargo,-1,toward)

static func hand(on: Node2D, role: int, p: Vector2, pose: int, t: float, left := false, cargo := "", frame:=-1, toward:=Vector2.ZERO) -> void:
	on.staff.place(role,p)
	var speed := 12.0 if pose == Pen.Pose.WALK else 8.0
	var f := frame if frame>=0 else int(t*speed) % 8
	on.draw_line(p-Vector2(4,0),p+Vector2(5,0),Color("34243974"),3)
	var dir:=int(left)
	if not toward.is_zero_approx():dir=Pen.Face.of(toward)
	elif pose in [Pen.Pose.LADEN,Pen.Pose.WALK]:dir=Pen.Face.LEFT if left else Pen.Face.RIGHT
	var home:Dictionary=on.model.s.sites.get(on.staff.cell,{})
	if home:role=Pen.dressed(home.kind,role)
	if cargo and role>=Pen.RESIDENTS:
		Freight.bring(on,on.model.s.culture,role,cargo,p,dir,f)
		return
	Pen.person(on,on.model.s.get("culture",0),role,dir,pose,f,p)
	if cargo:
		Pen.cargo(on,on.model.s.culture,cargo,p,Pen.Face.vector(dir),f,role)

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
