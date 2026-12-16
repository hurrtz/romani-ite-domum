extends RefCounted

const Atlas = preload("../core/landmarks.gd")
const Party = preload("../core/expedition.gd")
const Watch = preload("watch.gd")
const Work = preload("workshop.gd")
const Pen = preload("brush.gd")
const G = preload("../core/grid.gd")
const SUN := Color("ffdb68")
const INK := Color("342734")

static func point(m: Dictionary, alpha: float) -> Vector2:
	if m.stage == "packing":
		return G.pos(m.post)
	if m.stage == "meet":
		return G.pos(m.cell)
	var path: Array = m.route
	var along := (float(m.elapsed)+alpha) / Party.TILE_TICKS
	if m.stage == "back":
		along = path.size()-1-along
	var i := clampi(floori(along),0,path.size()-2)
	return G.pos(path[i]).lerp(G.pos(path[i+1]),clampf(along-i,0,1))

static func collect(on, objects: Array) -> void:
	var s: Dictionary = on.model.s
	for cell in s.landmarks:
		var e: Dictionary = s.landmarks[cell]
		if e.found < 0 or not Atlas.blocks(s,cell):
			continue
		var p := G.pos(cell)
		if on.visible_area.has_point(p):
			objects.append([p.y,"landmark",p,e,cell])
	var m: Dictionary = s.mission
	if m.is_empty() or m.stage=="packing":
		return
	var p := point(m,on.fraction)
	if not on.visible_area.has_point(p):
		return
	if m.stage == "meet":
		objects.append([p.y+185,"meeting",p,m])
	else:
		var dir := (point(m,on.fraction+0.12)-p).normalized()
		objects.append([p.y+(170 if on.tracking else 17),"party",p+Vector2(0,12),m,dir])

static func sparkle(on, p: Vector2, t: float) -> void:
	for i in 5:
		var age := fmod(t*0.68+i*0.2,1.0)
		var star := p+Vector2(sin(32.0*i+t)*17,-12-age*30)
		var size := sin(PI*age)*3
		var color := Color("fff7a4",sin(age*PI))
		on.draw_rect(Rect2((star-Vector2(0,size)).round(),Vector2(1,2*size)),color)
		on.draw_rect(Rect2((star-Vector2(size,0)).round(),Vector2(2*size,1)),color)

static func place(on, p: Vector2, e: Dictionary, cell: int) -> void:
	var s: Dictionary = on.model.s
	var t: float = on.elapsed
	var present: bool = s.mission.get("cell") == cell and s.mission.get("stage") == "meet"
	if e.id < Atlas.CULTURE:
		Pen.dwelling(on,"cache",p,s.culture)
		sparkle(on,p,t)
		return
	var other: int = e.id-Atlas.CULTURE
	Pen.dwelling(on,"outpost",p,other)
	Pen.mover(on,Pen.FLAGS,other,int(t*7)%8,p+Vector2(32,12),1.2)
	if e.resolved >= 0:
		Pen.mover(on,Pen.FLAGS,s.culture,int(t*7+4)%8,p+Vector2(-40,8),1.0)
	if not present:
		var pos := p+Vector2(-13+sin(t*0.83)*17,18+cos(t*0.83)*3)
		Pen.person(on,other,1,1 if cos(t*0.83)<0 else 0,Pen.Pose.WALK,int(t*8)%8,pos)

static func party(on, p: Vector2, m: Dictionary, v: Vector2) -> void:
	var s: Dictionary = on.model.s
	var home: bool = m.stage == "back"
	var dir := (1 if v.x<0 else 0)+(2 if v.y<0 else 0)
	var f := int(on.elapsed*14)%8
	if m.choice != "battle":
		var laden: bool = home or m.choice == "offer"
		var pos := p+Vector2(0,3)
		if home and m.choice == "offer":
			var ally := {"origin":s.landmarks[m.cell].id-Atlas.CULTURE,"xp":0}
			Watch.soldier(on,pos-v*25.0,ally,v)
		on.draw_line(pos-Vector2(7,0),pos+Vector2(7,0),Color("32223577"),4)
		Pen.person(on,s.culture,3 if m.choice=="search" else 2,dir,Pen.Pose.LADEN if laden else Pen.Pose.WALK,f,pos)
		if laden:
			Pen.cargo(on,"chest" if home else "treaty",pos,v,f)
		return
	for i in m.crew.size():
		var g: Dictionary = s.guards[m.crew[i]]
		var pt: Vector2 = p-v*floorf(i/2.0)*29 + v.orthogonal()*(i%2*24-11)
		Watch.soldier(on,pt,g,v)
		if i == 0:
			Pen.mover(on,Pen.FLAGS,s.culture,f,pt+Vector2(-10,-5),0.92)

static func meeting(on, p: Vector2, m: Dictionary) -> void:
	var s: Dictionary = on.model.s
	var e: Dictionary = s.landmarks[m.cell]
	var t: float = (m.elapsed+on.fraction)*on.model.STEP
	var f := int(t*8)%8
	if m.choice=="search":
		var dig := p+Vector2(-20,11)
		Pen.person(on,s.culture,3,0,Pen.Pose.STRIKE,f,dig)
		Work.mallet(on,dig,t,1)
		if f>=4:
			Work.cloud(on,dig+Vector2(12,-5),t,SUN,true)
	elif m.choice=="offer":
		var step := 37-21*smoothstep(0,2,t)+12*smoothstep(4,6,t)
		Pen.person(on,s.culture,2,0,Pen.Pose.GREET,f,p+Vector2(-step,26))
		Pen.person(on,e.id-Atlas.CULTURE,1,1,Pen.Pose.GREET,(f+2)%8,p+Vector2(step,26))
		Pen.icon(on,"treaty",p+Vector2(0,3-sin(PI*t/6)*13),20)
		if t>3:
			sparkle(on,p,t)
	else:
		battle(on,p,m,e,t)

static func battle(on, p: Vector2, m: Dictionary, e: Dictionary, t: float) -> void:
	var round_time: float = fmod(m.elapsed+on.fraction,Party.ROUND_TICKS)/Party.ROUND_TICKS
	var clash := smoothstep(0.06,0.44,round_time)-smoothstep(0.59,0.96,round_time)
	var home: int = on.model.s.culture
	var away: int = e.id-Atlas.CULTURE
	for dir in [-1,1]:
		var color: int = home if dir<0 else away
		var n: int = m.crew.size() if dir<0 else clampi(ceili(e.defence/4.0),1,4)
		for index in range(n-1,-1,-1):
			var row := floori(index/3.0)
			var x: float = dir*(35.0+(index%3)*17.0 + row*8.0-23*clash)
			var y := 34.0-(index%3)*6.0-row*21.0+sin(7*t+index)*1.5
			var pos := p+Vector2(x,y)
			var pose := Pen.Pose.GREET if clash>0.85 else Pen.Pose.WALK
			on.draw_line(pos-Vector2(7,0),pos+Vector2(7,0),Color("32223577"),4)
			var id: int = m.crew[index] if dir<0 else index
			var origin: int = on.model.s.guards[id].get("origin",color) if dir<0 else color
			if dir < 0:
				id = Watch.Guard.identity(on.model.s,on.model.s.guards[id])
			Pen.person(on,origin,Pen.WATCH[id%Pen.WATCH.size()],0 if dir<0 else 1,pose,(int(t*13)+id)%8,pos)
			if index == n-1:
				Pen.mover(on,Pen.FLAGS,color,int(t*8)%8,pos+Vector2(dir*8,-10),1.05)
	if clash>0.88:
		Work.cloud(on,p+Vector2(0,18),t,Color("ffe380"),true)
		Work.cloud(on,p+Vector2(0,34),t,Color("efd39f91"))
	# Three lit stones on either side decide the contest.
	for signum in [-1,1]:
		var count: int = m.rounds.count(signum<0)
		for i in 3:
			var bead := p+Vector2(signum*(9+i*9),-93)
			on.draw_circle(bead,4,INK)
			on.draw_circle(bead,2.7,(SUN if signum<0 else Color("f99772")) if i<count else Color("766156"))
