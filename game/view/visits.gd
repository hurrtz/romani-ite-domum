extends RefCounted

const Lens=preload("lens.gd")

const Way=preload("walkway.gd")
const Guests = preload("guests.gd")
const Games = preload("games.gd")
const Caravan = preload("caravan.gd")
const March = preload("march.gd")
const Atlas = preload("../core/landmarks.gd")
const Errands=preload("errands.gd")
const Party = preload("../core/expedition.gd")
const Watch = preload("watch.gd")
const Work = preload("workshop.gd")
const Pen = preload("brush.gd")
const Hearth = preload("hearth.gd")
const G = preload("../core/grid.gd")
const SUN := Color("ffdb68")
const INK := Color("342734")
const HOST_MAST := Vector2(57,4)
const ALLY_MAST := Vector2(-65,2)

static func screened(p: Vector2, group: Rect2) -> bool:
	return group.has_area() and group.intersects(Rect2(p-Vector2(53,78),Vector2(106,91)))

static func point(m: Dictionary, alpha: float, state := {}) -> Vector2:
	if m.stage=="delivery":
		return Errands.locate(state,state.people[m.scout],alpha) if state else Lens.pos(m.post)
	if m.stage == "packing" or m.has("rally"):
		return Lens.pos(m.post)
	if m.stage == "meet":
		return Lens.pos(m.cell)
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
	if Guests.travelling(s) and on.focus==s.fair.site:
		var group:=Rect2(Guests.position(s,0,s.tick+on.fraction)-Vector2(15,42),Vector2(30,44))
		return group.merge(Rect2(Guests.position(s,1,s.tick+on.fraction)-Vector2(15,42),Vector2(30,44)))
	var m: Dictionary = s.mission
	if m.get("stage") not in ["out","back"] or m.has("rally"):
		return Rect2()
	var area := Rect2()
	for i in March.count(m):
		var pos := March.member(s,m,i,on.fraction).origin
		var frame := Rect2(pos-Vector2(16,42),Vector2(32,44))
		area = frame if i==0 else area.merge(frame)
	if on.tracking or (on.subject<0 and on.focus<0 and on.global_scale.x>=1.8 and on.visible_area.get_center().distance_to(area.get_center())<121):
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
	var m: Dictionary = s.mission
	if m.is_empty() or m.stage in ["packing","delivery"] or m.has("rally"):
		return
	var p := point(m,on.fraction,s)
	if m.stage == "meet":
		if not on.visible_area.has_point(p):return
		objects.append([p.y+185,"meeting",p,m])
	else:
		for i in March.count(m):
			var pose := March.member(s,m,i,on.fraction)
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

static func place(on, p: Vector2, e: Dictionary, cell: int) -> void:
	var s: Dictionary = on.model.s
	var t: float = on.elapsed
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
	Pen.mover(on,Pen.FLAGS,other,int(t*7)%8,p+HOST_MAST,1.2)
	if e.resolved >= 0:
		Pen.mover(on,Pen.FLAGS,s.culture,int(t*7+4)%8,p+ALLY_MAST,1.0)
	if not present and not Guests.away(s,cell):
		var host:=Guests.greeting(t)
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
		Watch.soldier(on,p,g,v,false,false,1.,walk)
		if index == 0:
			Pen.mover(on,Pen.FLAGS,s.culture,f,p+Vector2(-10,-15),1.4)
	elif index == 1:
		var ally := {"origin":s.landmarks[m.cell].id-Atlas.CULTURE,"xp":0}
		Watch.soldier(on,p,ally,v)
	else:
		var dir:=Pen.Face.of(v)
		var home: bool = m.stage == "back"
		var laden: bool = home or m.choice == "offer"
		var role:= (0 if m.has("porter") else 3) if m.choice=="search" else 2
		f=Way.beat(m.route,Party.distance(m,on.fraction),home,Way.cycle(s.culture,role))
		on.draw_line(p-Vector2(7,0),p+Vector2(7,0),Color("32223577"),4)
		Pen.person(on,s.culture,role,dir,Pen.Pose.LADEN if laden else Pen.Pose.WALK,f,p)
		if laden:
			Pen.cargo(on,on.model.s.culture,"chest" if home else "treaty",p,v,f,role)

	if index==0 and m.stage=="back" and Party.success(m):
		var id: int = s.landmarks[m.cell].id
		var point := p+Vector2(0,-62+sin(on.elapsed*4)*1.5)
		on.draw_circle(point,16,Color("2825448e"))
		on.draw_arc(point,15,0,TAU,32,SUN,1.0,true)
		if m.choice=="games":
			Pen.icon(on,"medal",point,23)
		else:
			Pen.relic(on,id,point,26)

# A meeting is as small as the people in it: one plane about its middle (frames.gd).
static func meeting(on, p: Vector2, m: Dictionary) -> void:
	Pen.Frames.small(on,p)
	_meeting(on,p,m)
	Pen.Frames.full(on)

static func _meeting(on, p: Vector2, m: Dictionary) -> void:
	var s: Dictionary = on.model.s
	var e: Dictionary = s.landmarks[m.cell]
	var t: float = (m.elapsed+on.fraction)*on.model.STEP
	var f := int(t*8)%8
	if m.choice=="caravan":
		Caravan.meet(on,p,m,e,t)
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
		if m.choice=="games":
			Games.draw(on,p,m,e,t)
		else:
			battle(on,p,m,e,t)
		scoreboard(on,p,m)
		return
	var reveal := smoothstep(2.4,3.8,t) if m.choice=="search" else smoothstep(3.2,4.7,t)
	if reveal>0.0:
		var y := (81 if e.id==Atlas.TRADE else 51) if m.choice=="search" else 85
		var point := p+Vector2(0,-8-y*reveal)
		sparkle(on,point+Vector2(0,26),t)
		Pen.relic(on,e.id,point,12+22*reveal,Color(Color.WHITE,reveal))

static func fire(on, hand:Vector2, dir:int, target:Vector2, phase:float) -> void:
	var draw:=smoothstep(.01,.20,phase)-smoothstep(.20,.24,phase)
	var nock:=hand+Vector2(dir*(1.+draw*8.),0)
	var tips:=PackedVector2Array([hand+Vector2(dir*4,-13),hand-Vector2(dir*2,0),hand+Vector2(dir*4,13)])
	on.draw_polyline(tips,INK,3.)
	on.draw_polyline(tips,Color("d9994e"),1.7)
	on.draw_polyline(PackedVector2Array([tips[0],nock,tips[2]]),Color("ffe7a4"),.9)
	if phase>.50:return
	var fly:=clampf((phase-.21)/.29,0.,1.)
	var tip:=nock.lerp(target,fly)-Vector2(0,44*fly*(1.-fly))
	var aim:=(target-nock-Vector2(0,44*(1.-2.*fly))).normalized()
	var tail:=tip-aim*15.
	on.draw_line(tail,tip,INK,2.4)
	on.draw_line(tail,tip,Color("f7cd77"),1.2)
	on.draw_line(tail,tail+aim*4,Color("fff0cb"),2.5)
	on.draw_line(tip,tip-aim*4,Color("dadfef"),2.5)

static func battle(on, p: Vector2, m: Dictionary, e: Dictionary, t: float) -> void:
	var round_time: float = fmod(m.elapsed+on.fraction,Party.ROUND_TICKS)/Party.ROUND_TICKS
	var clash := smoothstep(0.06,0.44,round_time)-smoothstep(0.59,0.96,round_time)
	var home: int = on.model.s.culture
	var away: int = e.id-Atlas.CULTURE
	var s:Dictionary=on.model.s
	var arrows:=[]
	for dir in [-1,1]:
		var color: int = home if dir<0 else away
		var n: int = m.crew.size() if dir<0 else clampi(ceili((e.defence-e.get("damage",0))/4.0),1,4)
		var line:=Party.ranks(s,m.crew) if dir<0 else Party.defenders(e)
		if not m.get("paired",false):line=[range(n),[]]
		# Keep each traveller in their marching slot between rounds.
		var form:=smoothstep(0.,.21,round_time)-smoothstep(.72,1.,round_time)
		for index in range(n-1,-1,-1):
			var bow:bool=index in line[1]
			var row:int=line[int(bow)].find(index)
			var place:=March.field(index,dir,clash)
			if line[1]:
				var slot:=Vector2(dir*(57 if bow else 35-23*clash),34-(row%3)*26-(5 if bow else 0))
				if row>=3:slot+=Vector2(dir*40,-8)*floori(row/3.)
				place=place.lerp(slot,form)
			var pos:=p+place+Vector2(0,sin(7*t+index)*1.5)
			var pose:=Pen.Pose.GREET if clash>0.85 or (bow and form>.45) else Pen.Pose.WALK
			on.draw_line(pos-Vector2(7,0),pos+Vector2(7,0),Color("32223577"),4)
			var id: int = m.crew[index] if dir<0 else index
			var origin: int = s.guards[id].get("origin",color) if dir<0 else color
			if dir < 0:id=Watch.Guard.identity(s,s.guards[id])
			var heading:=Pen.Face.RIGHT if dir<0 else Pen.Face.LEFT
			Pen.person(on,origin,Pen.WATCH[id%Pen.WATCH.size()],heading,pose,(int(t*13)+id)%8,pos)
			if index==n-1:
				Pen.mover(on,Pen.FLAGS,color,int(t*8)%8,pos+Vector2(dir*8,-10),1.05)
			var grip:=pos-Vector2(dir*8,15)
			if bow:
				arrows.append([grip,dir,p+Vector2(-dir*9,19-26*(row%2))])
			else:
				var blade:=grip-Vector2(dir*(6+9*clash),15-12*clash)
				on.draw_line(grip,blade,INK,4)
				on.draw_line(grip,blade,Color("f6f2e3"),2)
				on.draw_line(grip-Vector2(0,4),grip+Vector2(0,4),SUN,2)
	for shot in arrows:fire(on,shot[0],shot[1],shot[2],round_time)
	if clash>0.88:
		Work.cloud(on,p+Vector2(0,18),t,Color("ffe380"),true)
		Work.cloud(on,p+Vector2(0,34),t,Color("efd39f91"))

static func scoreboard(on, p: Vector2, m: Dictionary) -> void:
	# Three lit stones on either side decide the contest.
	for signum in [-1,1]:
		var count: int = m.rounds.count(signum<0)
		for i in 3:
			var bead := p+Vector2(signum*(9+i*9),-93)
			on.draw_circle(bead,4,INK)
			on.draw_circle(bead,2.7,(SUN if signum<0 else Color("f99772")) if i<count else Color("766156"))
