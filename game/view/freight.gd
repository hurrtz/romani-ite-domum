extends RefCounted

const Relay = preload("../core/relay.gd")
const Haul = preload("hauling.gd")
const Pen = preload("brush.gd")
const CREW = preload("../art/lifters_atlas.gd")
const GRIPS = preload("../art/grips_atlas.gd")
const CARGO = preload("../art/freight_atlas.gd")
const LOADS := ["log","board","stone","ore","furniture","barrel","glass","clay","sand"]

static func formation(centre: Vector2, v: Vector2, hands: int, gather := 1.0) -> Array:
	# Keep each end in the same pair of hands when everyone turns.
	var axis := Vector2(signf(v.x*v.y),.5)
	if hands==3:
		return [centre,centre+axis*(12+4*gather),centre-axis*(12+4*gather)]
	if hands==2:
		return [centre+axis*(12*gather),centre-axis*12]
	return [centre]

static func parcel(on: CanvasItem, good: String, p: Vector2, v: Vector2, animal: bool, small: bool, base: Transform2D) -> void:
	var i := LOADS.find(good)+int(animal)*LOADS.size()
	var scale := (.59 if small else .73) if animal else 1.0
	var local:=Transform2D(0,Vector2(-scale if v.x*v.y<0 else scale,scale),0,p.round())
	on.draw_set_transform_matrix(base*local)
	Pen.Frames.draw(on,CARGO,i,Vector2.ZERO)
	on.draw_set_transform_matrix(base)

static func panniers(on: CanvasItem, s: Dictionary, point: Vector2, person: Dictionary, v: Vector2, step: int, base:=Transform2D.IDENTITY) -> void:
	var saddle := point+Vector2(-7*signf(v.x),-17-roundf(sin(step*PI*.5)))
	var load := Haul.goods(s,person)
	var extra := Haul.goods(s,person,true)
	if load not in LOADS and extra in LOADS:
		var swap := load
		load = extra
		extra = swap
	if LOADS.find(load)>=4 and LOADS.find(extra)>=4:
		# Wide parcels balance one per side. The farther basket sits
		# higher in the projection, close to the back of the saddle.
		parcel(on,extra,saddle+Vector2(-1*signf(v.x),-2),v,true,true,base)
		parcel(on,load,saddle+Vector2(7*signf(v.x),4),v,true,true,base)
		return
	if load in LOADS:
		parcel(on,load,saddle,v,true,false,base)
	else:
		Pen.icon(on,load,point+Vector2(-5 if extra else 0,-20),14)
	if extra:
		if extra in LOADS:
			parcel(on,extra,saddle-Vector2(0,7),v,true,false,base)
		else:
			Pen.icon(on,extra,saddle+Vector2(6,-6),13)

static func team(on: CanvasItem, s: Dictionary, alpha: float, person: Dictionary, p: Vector2,
		v: Vector2, dir: int, step: int, positions: Array, base:=Transform2D.IDENTITY) -> void:
	var n: int = s.culture
	var f := Haul.lift(s,person,alpha,positions.size(),step)
	var gather := Haul.gather(s,person,alpha)
	var load := Haul.goods(s,person)
	var dy := -15+(2*(f-7) if f>=8 else (-1 if f in [2,6] else 0))
	var wrists := []
	for i in ([2,0,1] if positions.size()==3 else [1,0]):
		var foot: Vector2 = positions[i].round()
		var slot: int = Relay.helper(person.badge,i)%Pen.PORTERS.size()
		var visible := 1.0 if i==0 else minf(1.0,1.8*gather)
		if visible<=0:
			continue
		var tint := Color(Color.WHITE,visible)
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
		parcel(on,load,p+Vector2(0,dy),v,false,false,base)
		# Draw just the near arm over the bark or carrying pole.
		for pair in wrists:
			Pen.Frames.draw(on,GRIPS,pair[0],pair[1],1.0,pair[2])
