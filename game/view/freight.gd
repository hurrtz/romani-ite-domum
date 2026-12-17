extends RefCounted

const Relay = preload("../core/relay.gd")
const Haul = preload("hauling.gd")
const Pen = preload("brush.gd")
const CREW = preload("../art/lifters_atlas.gd")
const GRIPS = preload("../art/grips_atlas.gd")
const CARGO = preload("../art/freight_atlas.gd")
const LOADS := ["log","board","stone","ore","furniture","barrel","glass","clay","sand"]

# The axis is oriented along the loaded journey, even while the crew
# walks empty to collect it. Preserve identity at both ends of a bend.
static func formation(centre: Vector2, axis: Vector2, hands: int) -> Array:
	if hands<2: return [centre]
	var step:=axis.normalized()*(17.89 if hands==3 else 13.42)
	if hands==3:return [centre+step,centre,centre-step]
	return [centre+step,centre-step]

static func frame(good: String, axis: Vector2) -> int:
	var turn:=posmod(roundi(axis.angle()*CARGO.ROWS/PI),CARGO.ROWS)
	return turn*CARGO.COLUMNS+LOADS.find(good)

static func parcel(on: CanvasItem, good: String, point: Vector2, axis:=Vector2.RIGHT) -> void:
	if good in LOADS:
		Pen.Frames.draw(on,CARGO,frame(good,axis),point)
	elif good=="mule":
		Pen.mover(on,Pen.MULES,0,8,point+Vector2(0,7),.68)
	else:
		Pen.icon(on,good,point,14)

static func panniers(on: CanvasItem, s: Dictionary, point: Vector2, person: Dictionary, v: Vector2, step: int, _base:=Transform2D.IDENTITY) -> void:
	var saddle:=point+Vector2(-9*signf(v.x),-18-roundf(sin(step*PI*.5)))
	var load:=Haul.goods(s,person)
	var extra:=Haul.goods(s,person,true)
	if extra:
		parcel(on,extra,saddle+Vector2(1,-10))
		saddle+=Vector2(-1,2)
	parcel(on,load,saddle)

static func team(on: CanvasItem, s: Dictionary, alpha: float, person: Dictionary, p: Vector2,
		v: Vector2, dir: int, step: int, positions: Array, _base:=Transform2D.IDENTITY) -> void:
	var n: int = s.culture
	var f := Haul.lift(s,person,alpha,positions.size(),step)
	var gather := Haul.gather(s,person,alpha)
	var load := Haul.goods(s,person)
	var dy := -15+(2*(f-7) if f>=8 else (-1 if f in [2,6] else 0))
	var wrists := []
	var order:=range(positions.size())
	order.sort_custom(func(a,b):return positions[a].y<positions[b].y)
	for i in order:
		var foot: Vector2 = positions[i].round()
		var slot: int = person.staff[i]%Pen.PORTERS.size()
		var tint := Color.WHITE
		on.draw_line(foot-Vector2(7,0),foot+Vector2(7,0),Color("35253269")*tint,4)
		if not load and f<8:
			var walking: bool = person.velocity!=0 or gather<1
			var pose := Pen.Pose.WALK if walking else Pen.Pose.IDLE
			var phase := step if person.velocity else roundi(4*gather)
			var body := Pen.body(Pen.PORTERS[slot],dir,pose,(phase+2*i)%8)
			Pen.Frames.draw(on,Pen.PEOPLE[n],body,foot,1.0,tint)
			continue
		var index: int = (n*12+slot)*48+dir*12+f
		Pen.Frames.draw(on,CREW,index,foot,1.0,tint)
		wrists.append([index,foot,tint])
	if load:
		parcel(on,load,p+Vector2(0,dy),v)
		# Draw just the near arm over the bark or carrying pole.
		for pair in wrists:
			Pen.Frames.draw(on,GRIPS,pair[0],pair[1],1.0,pair[2])
