extends RefCounted

const Relay = preload("../core/relay.gd")
const Pen = preload("brush.gd")
const CREW = preload("../art/lifters.png")
const CARGO = preload("../art/freight.png")
const LOADS := ["log","board","stone","ore","furniture","barrel","glass","clay","sand"]

static func formation(centre: Vector2, v: Vector2, hands: int) -> Array:
	var axis := Vector2(signf(v.x),signf(v.y)*.5)
	if hands==3:
		return [centre,centre+axis*16,centre-axis*16]
	if hands==2:
		return [centre+axis*12,centre-axis*12]
	return [centre]

static func parcel(on: Node2D, good: String, p: Vector2, v: Vector2, animal: bool, small := false) -> void:
	var size := Vector2(72,52)
	var source := Rect2(Vector2(LOADS.find(good),int(animal))*size,size)
	var scale := (.59 if small else .73) if animal else 1.0
	on.draw_set_transform(p.round(),0.0,Vector2(-scale if v.x*v.y<0 else scale,scale))
	on.draw_texture_rect_region(CARGO,Rect2(Vector2(-36,-27),size),source)
	on.draw_set_transform(Vector2.ZERO)

static func panniers(on: Node2D, point: Vector2, person: Dictionary, v: Vector2, step: int) -> void:
	var saddle := point+Vector2(-7*signf(v.x),-17-roundf(sin(step*PI*.5)))
	var load: String = on.model.s.freight[person.job].good
	var extra: String = on.model.s.freight[person.extra].good if person.extra>=0 else ""
	if load not in LOADS and extra in LOADS:
		var swap := load
		load = extra
		extra = swap
	if LOADS.find(load)>=4 and LOADS.find(extra)>=4:
		# Wide parcels balance one per side. The farther basket sits
		# higher in the projection, close to the back of the saddle.
		parcel(on,extra,saddle+Vector2(-1*signf(v.x),-2),v,true,true)
		parcel(on,load,saddle+Vector2(7*signf(v.x),4),v,true,true)
		return
	if load in LOADS:
		parcel(on,load,saddle,v,true)
	else:
		Pen.icon(on,load,point+Vector2(-5 if extra else 0,-20),14)
	if extra:
		if extra in LOADS:
			parcel(on,extra,saddle-Vector2(0,7),v,true)
		else:
			Pen.icon(on,extra,saddle+Vector2(6,-6),13)

static func frame(p: Dictionary, count: int, step: int) -> int:
	# Sink into the lift before the first loaded step.
	if p.wait>0 and p.loaded:
		return mini(11,7+ceili(4.0*p.wait/count))
	return step if p.velocity else 0

static func team(on: Node2D, person: Dictionary, p: Vector2, v: Vector2, dir: int, step: int, positions: Array) -> void:
	var n: int = on.model.s.culture
	var f := frame(person,positions.size(),step)
	var dy := -15+(2*(f-7) if f>=8 else (-1 if f in [2,6] else 0))
	var wrists := []
	var size := Vector2(48,48)
	for i in positions.size():
		var foot: Vector2 = positions[i].round()
		var slot: int = Relay.helper(person.badge,i)%Pen.PORTERS.size()
		on.draw_line(foot-Vector2(7,0),foot+Vector2(7,0),Color("35253269"),4)
		if not person.loaded:
			Pen.person(on,n,Pen.PORTERS[slot],dir,Pen.Pose.WALK if person.velocity else Pen.Pose.IDLE,(f+2*i)%8,foot)
			continue
		var cell := Vector2(12*dir+f,n*12+slot)*size
		var origin := Vector2(24,43)
		on.draw_texture_rect_region(CREW,Rect2(foot-origin,size),Rect2(cell,size))
		var wrist := Vector2(-2*signf(v.x),dy+(0 if v.y>0 else 2))-Vector2(2,2)
		wrists.append([foot+wrist,cell+origin+wrist])
	if person.loaded:
		parcel(on,on.model.s.freight[person.job].good,p+Vector2(0,dy),v,false)
		# The near hand overlaps the bark, lashings or shoulder pole.
		var palm := Vector2(5,5)
		for pair in wrists:
			on.draw_texture_rect_region(CREW,Rect2(pair[0],palm),Rect2(pair[1],palm))
