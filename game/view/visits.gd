extends RefCounted

const Lens=preload("lens.gd")

const Way=preload("walkway.gd")
const Rounds = preload("rounds.gd")
const Games = preload("games.gd")
const Caravan = preload("caravan.gd")
const March = preload("march.gd")
const Atlas = preload("../core/landmarks.gd")
const Cairn = Atlas.Cairn
const Artifacts = preload("../core/artifacts.gd")
const Allies = preload("../core/allies.gd")
const Errands=preload("errands.gd")
const Party = preload("../core/expedition.gd")
const Watch = preload("watch.gd")
const Work = preload("workshop.gd")
const Works = preload("construction.gd")
const Outfit = preload("outfit.gd")
const Pen = preload("brush.gd")
const Hearth = preload("hearth.gd")
const Livery = preload("livery.gd")
const G = preload("../core/grid.gd")
const SUN := Color("ffdb68")
const INK := Color("342734")
# The foot of the flagpole on the roof of each village's main house.
const MAST := [Vector2(-12,-58),Vector2(-7,-60),Vector2(-10,-61),Vector2(0,-58),Vector2(0,-60)]

# The merchant who walks up and down outside a village.
static func greeting(t:float) -> Dictionary:
	return Rounds.between(Vector2(-8,28),Vector2(24,33),t,1.58,2.)

static func screened(p: Vector2, group: Rect2) -> bool:
	return group.has_area() and group.intersects(Rect2(p-Vector2(53,78),Vector2(106,91)))

static func point(m: Dictionary, alpha: float, state := {}) -> Vector2:
	if m.stage=="delivery":
		return Errands.locate(state,state.people[m.scout],alpha) if state else Lens.pos(m.post)
	if m.stage == "packing" or m.has("rally"):
		return Lens.pos(m.post)
	if m.stage == "meet":
		return Lens.pos(m.get("yard",m.cell))
	if m.has("columns"):return March.member(state,m,0,alpha).origin
	var center := March.sample(m.route,Party.distance(m,alpha)).origin
	var group := Rect2(center,Vector2.ZERO)
	for i in March.count(m):
		group = group.expand(March.member(state,m,i,alpha).origin)
	# At the ends of the route the camera belongs to the gate or meeting.
	var pos := Party.distance(m,alpha)
	var end: float = minf(pos,m.route.size()-1-pos)
	return center.lerp(group.get_center(),smoothstep(0,.61,end))

# Frame the physical party while the camera is following or stopped nearby.
# Include heads, panniers and the centre of the group on very tight bends.
static func sight(on) -> Rect2:
	var s: Dictionary = on.model.s
	var m: Dictionary = s.mission
	if m.get("stage") not in ["out","back"] or m.has("rally"):
		return Rect2()
	var area := Rect2()
	for i in March.count(m):
		var pos := March.member(s,m,i,on.fraction).origin
		var frame := Rect2(pos-Vector2(16,42),Vector2(32,44))
		area = frame if i==0 else area.merge(frame)
	if on.tracking or (on.focus<0 and on.global_scale.x>=1.8 and on.visible_area.get_center().distance_to(area.get_center())<121):
		return area
	return Rect2()

static func collect(on, objects: Array) -> void:
	var s: Dictionary = on.model.s
	for cell in s.landmarks:
		var e: Dictionary = s.landmarks[cell]
		if e.found < 0 or not Atlas.blocks(s,cell):
			continue
		var p := Lens.pos(cell)
		if on.visible_area.has_point(p):
			objects.append([p.y,"landmark",p,e,cell])
	if Cairn.covers(s,Cairn.at(s)) and on.visible_area.has_point(Lens.pos(Cairn.at(s))):
		objects.append([Lens.pos(Cairn.at(s)).y,"landmark",Lens.pos(Cairn.at(s)),Cairn.record(s),Cairn.at(s)])
	March.collect(on,objects)
	var m: Dictionary = s.mission
	if m.is_empty() or m.stage in ["packing","delivery"] or m.has("rally"):
		return
	var p := point(m,on.fraction,s)
	if m.stage == "meet":
		if m.has("fight") or not on.visible_area.has_point(p):return
		p = Lens.pos(m.cell)
		objects.append([p.y+185,"meeting",p,m])
	else:
		for i in March.count(m):
			var pose := March.member(s,m,i,on.fraction)
			if m.stage=="back" and m.crew:pose.origin=on.fray.settle(Vector3i(0,s.get("seat",0),m.crew[i]),pose.origin,s.tick+on.fraction)
			if pose.y==Vector2.ZERO or not on.visible_area.has_point(pose.origin):continue
			objects.append([pose.origin.y+2,"party",pose.origin,m,pose.x,i])

static func sparkle(on, p: Vector2, t: float) -> void:
	for i in 5:
		var age := fmod(t*0.68+i*0.2,1.0)
		var star := p+Vector2(sin(32.0*i+t)*17,-12-age*30)
		var size := sin(PI*age)*3
		var color := Color("fff7a4",sin(age*PI))
		on.draw_rect(Rect2((star-Vector2(0,size)).round(),Vector2(1,2*size)),color)
		on.draw_rect(Rect2((star-Vector2(size,0)).round(),Vector2(2*size,1)),color)

static func lid(m: Dictionary, cell: int, alpha: float) -> int:
	if m.get("cell")!=cell or m.choice!="search":
		return 0
	if m.stage in ["back","delivery"]:
		return 9
	if m.stage!="meet":
		return 0
	return roundi(smoothstep(15,27,m.elapsed+alpha)*9)

# The buried find. Three strokes with the spade, of which the second opens
# the stones, then the piece comes up on the blade and into the hands. The
# spade stays in the earth.
const STROKE:=14.
const LIFT:=[6,6,7,7,7,8,9,10]
const BLADE:={8:Vector2(15,-10),9:Vector2(17,-15),10:Vector2(19,-20)}
const EARTH:=Color("a9794c")

static func digger() -> int:
	return Pen.dressed("builder",6)

static func opened(m: Dictionary, cell: int, alpha: float) -> bool:
	if m.get("cell")!=cell:return false
	return m.stage in ["back","delivery"] or m.stage=="meet" and m.elapsed+alpha>=1.5*STROKE

static func lifted(m: Dictionary, alpha: float) -> bool:
	return m.stage!="meet" or m.elapsed+alpha>=3.*STROKE+LIFT.size()

static func unearth(on, p: Vector2, m: Dictionary) -> void:
	var s: Dictionary = on.model.s
	var tick: float = m.elapsed+on.fraction
	var foot := p+March.DIG
	var piece := "artifact/%d"%Artifacts.find(s.campaign.port)
	if lifted(m,on.fraction):
		Pen.shade(on,foot,1.4)
		Pen.person(on,s.culture,digger(),1,Pen.Pose.LADEN,0,foot)
		Pen.cargo(on,s.culture,piece,foot,Vector2.LEFT,0,digger())
		sparkle(on,foot+Vector2(-12,-10),tick*on.model.STEP)
		return
	var frame:int=int(fmod(tick/STROKE,1.)*16) if tick<3.*STROKE else LIFT[int(tick-3.*STROKE)]
	Works.worker(on,foot,s.culture,frame)
	if tick<3.*STROKE:
		if frame in range(6,10):Work.cloud(on,foot+Vector2(20,-2),tick*on.model.STEP,EARTH,true)
	elif BLADE.has(frame):Pen.parcel(on,piece,foot+BLADE[frame])

static func place(on, p: Vector2, e: Dictionary, cell: int) -> void:
	var s: Dictionary = on.model.s
	var t: float = on.elapsed
	if e.id==Cairn.ID:
		var open:=opened(s.mission,cell,on.fraction)
		Pen.cairn(on,open,p,1.,on.frost)
		if open and lifted(s.mission,on.fraction):Pen.tool(on,"spade",p+Vector2(-13,-7),17.)
		if not open:sparkle(on,p,t)
		return
	var present: bool = s.mission.get("cell") == cell and s.mission.get("stage") == "meet"
	if e.id < Atlas.CULTURE:
		var step := lid(s.mission,cell,on.fraction)
		Pen.cache(on,e.id,step,p,1.0,on.frost)
		if step<9:
			sparkle(on,p,t)
		return
	var other: int = e.id-Atlas.CULTURE
	if screened(p,on.sight):
		Pen.dwelling(on,"outpost",p,other,Color(1,1,1,.26))
		return
	Pen.dwelling(on,"outpost",p,other,Color.WHITE,cell)
	Hearth.chimney(on,cell,p,other,"outpost")
	# A village that has joined flies the town's flag instead of its own.
	Pen.mover(on,Pen.FLAGS,s.culture if Allies.ours(s,e) else other,int(t*7)%8,p+MAST[other],1.0)
	if not present:
		var host:=greeting(t)
		var face:=Pen.Face.of(host.toward) if host.walking else int(host.left)
		Pen.person(on,other,1,face,Pen.Pose.WALK if host.walking else Pen.Pose.IDLE,host.frame,p+host.point)

# Somebody small with all they carry: one plane about the feet (frames.gd).
static func party(on, p: Vector2, m: Dictionary, v: Vector2, index: int) -> void:
	Pen.Frames.small(on,p.round())
	_party(on,p,m,v,index)
	Pen.Frames.full(on)

static func _party(on, p: Vector2, m: Dictionary, v: Vector2, index: int) -> void:
	var s: Dictionary = on.model.s
	var f := int(on.elapsed*14)%8
	if m.choice=="caravan":
		Caravan.traveller(on,p,m,v,index)
		return
	if m.choice in Party.MATCHES:
		var g: Dictionary = s.guards[m.crew[index]]
		var column:=Party.column(m,g.station)
		var walk:=Way.beat(column.route,Party.distance(column,on.fraction),m.stage=="back",Watch.cycle(s,g))
		if m.choice=="battle":Watch.campaigner(on,p,g.get("origin",s.culture),Watch.Guard.identity(s,g),Watch.Guard.rank(g),Pen.Face.of(v),walk)
		else:Watch.soldier(on,p,g,v,false,false,1.,walk)
		if index == 0:
			Pen.mover(on,Pen.FLAGS,s.culture,f,p+Vector2(-10,-15),1.4)
			if Livery.worn(s):Livery.on_flag(on,Livery.seat(s),f,p+Vector2(-10,-15),1.4)
	elif index == 1:
		var ally := {"origin":s.landmarks[m.cell].id-Atlas.CULTURE,"rank":0}
		Watch.soldier(on,p,ally,v)
	else:
		var dir:=Pen.Face.of(v)
		var home: bool = m.stage == "back"
		if not m.has("former_scout") and Atlas.place(s,m.cell).id==Cairn.ID:
			f=Way.beat(m.route,Party.distance(m,on.fraction),home,Way.cycle(6))
			Pen.shade(on,p,1.4)
			Pen.person(on,s.culture,digger(),dir,Pen.Pose.LADEN,f,p)
			if home:Pen.cargo(on,s.culture,"artifact/%d"%Artifacts.find(s.campaign.port),p,v,f,digger())
			else:Outfit.carry(on,s.culture,digger(),dir,f,"spade",p)
			return
		var laden: bool = home or m.choice == "offer"
		var role:= (0 if m.has("porter") else 3) if m.choice=="search" else 2
		f=Way.beat(m.route,Party.distance(m,on.fraction),home,Way.cycle(role))
		Pen.shade(on,p,1.4)
		Pen.person(on,s.culture,role,dir,Pen.Pose.LADEN if laden else Pen.Pose.WALK,f,p)
		if laden:
			Pen.cargo(on,on.model.s.culture,"chest" if home else "treaty",p,v,f,role)

	if index==0 and m.stage=="back" and not m.has("goal") and Party.success(m):
		var id: int = Atlas.place(s,m.cell).id
		var point := p+Vector2(0,-62+sin(on.elapsed*4)*1.5)
		on.draw_circle(point,16,Color("2825448e"))
		on.draw_arc(point,15,0,TAU,32,SUN,1.0,true)
		if m.choice=="games":
			Pen.icon(on,"medal",point,23)
		else:
			Pen.relic(on,id,point,32)

# A meeting is as small as the people in it: one plane about its middle (frames.gd).
static func meeting(on, p: Vector2, m: Dictionary) -> void:
	Pen.Frames.small(on,p)
	_meeting(on,p,m)
	Pen.Frames.full(on)

static func _meeting(on, p: Vector2, m: Dictionary) -> void:
	var s: Dictionary = on.model.s
	var e: Dictionary = Atlas.place(s,m.cell)
	var t: float = (m.elapsed+on.fraction)*on.model.STEP
	var f := int(t*8)%8
	if m.choice=="caravan":
		Caravan.meet(on,p,m,e,t)
		return
	if e.id==Cairn.ID:
		unearth(on,p,m)
		return
	if m.choice=="search":
		var dig := p+Vector2(-20,11)
		if t<1.9:
			Pen.person(on,s.culture,0 if m.has("porter") else 3,0,Pen.Pose.STRIKE,f,dig)
			Work.mallet(on,dig,t,1)
			if f>=4:
				Work.cloud(on,dig+Vector2(12,-13),t,SUN,true)
		else:
			Pen.person(on,s.culture,0 if m.has("porter") else 3,0,Pen.Pose.GREET,f,dig)
	elif m.choice=="offer":
		var step := 37-21*smoothstep(0,2,t)+12*smoothstep(4,6,t)
		Pen.person(on,s.culture,2,0,Pen.Pose.GREET,f,p+Vector2(-step,26))
		Pen.person(on,e.id-Atlas.CULTURE,1,1,Pen.Pose.GREET,(f+2)%8,p+Vector2(step,26))
		Pen.icon(on,"treaty",p+Vector2(0,3-sin(PI*t/6)*13),20)
		if t>3:
			sparkle(on,p,t)
	else:
		Games.draw(on,p,m,e,t)
		scoreboard(on,p,m)
		return
	var reveal := smoothstep(2.4,3.8,t) if m.choice=="search" else smoothstep(3.2,4.7,t)
	if reveal>0.0:
		var y := (81 if e.id==Atlas.TRADE else 51) if m.choice=="search" else 85
		var point := p+Vector2(0,-8-y*reveal)
		sparkle(on,point+Vector2(0,26),t)
		Pen.relic(on,e.id,point,32,Color(Color.WHITE,reveal))

static func scoreboard(on, p: Vector2, m: Dictionary) -> void:
	# Three lit stones on either side decide the contest.
	for signum in [-1,1]:
		var count: int = m.rounds.count(signum<0)
		for i in 3:
			var bead := p+Vector2(signum*(9+i*9),-93)
			on.draw_circle(bead,4,INK)
			on.draw_circle(bead,2.7,(SUN if signum<0 else Color("f99772")) if i<count else Color("766156"))
