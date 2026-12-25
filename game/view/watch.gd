extends RefCounted

const Lens=preload("lens.gd")
const Depth=preload("depth.gd")

const Rounds=preload("rounds.gd")
const Doors = preload("doors.gd")
const Way = preload("walkway.gd")
const G = preload("../core/grid.gd")
const Pen = preload("brush.gd")
const Guard = preload("../core/garrison.gd")
const Book = preload("../core/catalog.gd")

static func cycle(s:Dictionary,g:Dictionary) -> float:
	var role:int=Pen.WATCH[Guard.identity(s,g)%Pen.WATCH.size()]
	return Way.cycle(role)

static func road(s: Dictionary, g: Dictionary, alpha: float) -> Vector2:
	# Guards advance G.PACE a tick (Settlers II pace): draw the same share.
	var pos:=G.walk(s,g.path,g.position,alpha*G.PACE)
	var first:int=g.path.front()
	var last:int=g.path.back()
	var start:=Doors.entry(s,first) if s.sites.has(first) else Vector2.ZERO
	var end:=Doors.entry(s,last) if s.sites.has(last) else Vector2.ZERO
	return Way.street(g.path,pos,start,end,3.8)

const Atlas=preload("../core/landmarks.gd")
const March=preload("march.gd")
const Raid=preload("../core/counterattack.gd")
const Duels=preload("duels.gd")
const Freight=preload("freight.gd")
const Embers=preload("embers.gd")

static func enemy(s:Dictionary,camp:int) -> Dictionary:
	return {"origin":s.landmarks[camp].id-Atlas.CULTURE,"rank":0}

static func raider(s:Dictionary,alpha:float) -> Array:
	var raid:Dictionary=s.raid
	var guard:=enemy(s,raid.camp)
	guard.armed=true
	# They stop at the flag. Whoever is inside comes out to them.
	var u:=maxf(1.,March.Party.distance(raid,alpha))
	var route:=March.sample(raid.route,u)
	var frame:=Way.beat(raid.route,u,true,cycle(s,guard))
	return [route.origin.y+3,"guard",route.origin,guard,-route.x,frame]

static func collect(on, objects: Array) -> void:
	var s: Dictionary = on.model.s
	if s.get("raid",{}).get("stage")=="back":
		var soldier:=raider(s,on.fraction)
		if on.visible_area.has_point(soldier[2]):objects.append(soldier)
	for g in s.guards:
		if g.has("dead") or g.path.is_empty():
			continue
		var p:=road(s,g,on.fraction)
		var v:=(road(s,g,on.fraction+.01)-p).normalized()
		if on.visible_area.has_point(p):
			objects.append([p.y+2,"guard",p,g,v,Way.beat(g.path,G.walk(s,g.path,g.position,on.fraction*G.PACE),false,cycle(s,g))])
	for cell in s.sites:
		var b: Dictionary = s.sites[cell]
		if not b.has("beds") or not b.ready or b.closing:
			continue
		var p := Lens.pos(cell)
		if on.visible_area.has_point(p):
			if b.has("captor"):
				var soldier:=enemy(s,b.captor)
				var sentry:=patrol(b.kind,0,on.elapsed,Pen.style(s,b),b.facing,cycle(s,soldier))
				var point:Vector2=p+sentry.point
				objects.append([point.y+2,"guard",point,soldier,sentry.get("toward",Vector2.ZERO) if sentry.walking else Vector2.ZERO,sentry.frame])
				continue
			var here := Guard.present(s,cell).filter(func(g):return not on.fray.outdoors(s,g))
			posts(on,objects,p,b,here)
			for i in mini(b.stock.get("cattle",0),HERD.size()):
				var spot:=beside(s,cell,HERD[i])
				objects.append([spot.y+4,"show",spot,Freight.parcel.bind(on,"cattle",spot)])
			if signalling(s,cell):
				var foot:=beside(s,cell,BASKET)
				objects.append([foot.y+1,"show",foot,basket.bind(on,foot,cell)])

# Beside the walls: the basket of the signal fire (core/research.gd) and
# what a cattle raid has brought (core/invasion.gd).
const BASKET := Vector2(-50,10)
const HERD := [Vector2(-60,26),Vector2(-40,32)]
# A fortress is so much wider.
const WIDER := Vector2(-30,26)
const IRON := [Color("1f1b20"),Color("4a4148"),Color("7d6f70")]

# On the ground before the walls, on the side away from the flag.
static func beside(s:Dictionary,cell:int,at:Vector2) -> Vector2:
	var b:Dictionary=s.sites[cell]
	if b.kind=="citadel":at+=WIDER
	if Lens.pos(cell+b.facing).x<Lens.pos(cell).x-1.:at.x*=-1.
	return Lens.lift(s,Lens.pos(cell)+at)

static func signalling(s:Dictionary,cell:int) -> bool:
	return Guard.Research.has(s,"signals") and not Guard.present(s,cell).is_empty()

# Three legs, a basket of iron straps and the logs burning in it.
static func basket(on,p:Vector2,cell:int) -> void:
	Pen.shade(on,p,1.1)
	var rim:=p+Vector2(0,-17)
	for foot in [Vector2(-6,0),Vector2(6,0),Vector2(1,3)]:
		on.draw_line(p+foot,rim+Vector2(foot.x*.35,2),IRON[0],3.)
		on.draw_line(p+foot,rim+Vector2(foot.x*.35,2),IRON[1],1.)
	var beat:int=int(on.elapsed*14.)+cell*7
	Pen.Frames.transform(on,rim+Vector2(0,1))
	Pen.Frames.draw(on,Embers.Blaze,posmod(beat,Embers.Blaze.PER_BANK),Vector2.ZERO,.2)
	Pen.Frames.transform(on,Vector2.ZERO)
	on.draw_colored_polygon(PackedVector2Array([rim+Vector2(-8,-2),rim+Vector2(8,-2),rim+Vector2(4,5),rim+Vector2(-4,5)]),IRON[0])
	for x in [-5,-1,3]:on.draw_line(rim+Vector2(x,-1),rim+Vector2(x*.6,4),Color("ff9a3a") if (beat/5+x)%3 else Color("d8552a"),1.)
	on.draw_line(rim+Vector2(-8,-2),rim+Vector2(8,-2),IRON[2],1.)

# Somebody small with all they carry: one plane about the feet (frames.gd).
static func soldier(on, p: Vector2, g: Dictionary, v: Vector2, drill := false, left := false, size := 1.0, step:=-1, stairs:=0.) -> void:
	if g.has("armed") and step>=0:
		campaigner(on,p,g.origin,Guard.identity(on.model.s,g),Guard.rank(g),Pen.Face.of(v),step)
		return
	if stairs<=0. and on.fray.alarm.has(g.get("station",-1)):
		alarmed(on,p,g,v,on.fray.alarm[g.station],size,step)
		return
	Pen.Frames.small(on,p.round())
	_soldier(on,p,g,v,drill,left,size,step,stairs)
	Pen.Frames.full(on)

static func _soldier(on, p: Vector2, g: Dictionary, v: Vector2, drill := false, left := false, size := 1.0, step:=-1, stairs:=0.) -> void:
	var moving := not v.is_zero_approx()
	var pose := Pen.Pose.WALK if moving else (Pen.Pose.GREET if drill else Pen.Pose.IDLE)
	var id := Guard.identity(on.model.s,g)
	var frame := step if step>=0 else int(on.elapsed * (14.0 if moving else 4.0) + id) % 8
	var side:=Pen.Face.of(v) if moving else int(left)
	if stairs>0.:
		# Clip the lowered person at the stairwell. The near parapet is
		# drawn over the last visible part of the figure by yard().
		var sheet=Pen.PEOPLE[g.get("origin",on.model.s.culture)]
		var index:=Pen.body(Pen.WATCH[id%Pen.WATCH.size()],side,pose,frame)
		var frame_box:=Pen.Frames.bounds(sheet,index)
		var factor:float=size*Pen.Frames.size(on,sheet)/sheet.DENSITY
		var point:Vector2=(p-sheet.PIVOT*factor+Vector2(0,stairs*38.)).round()+frame_box.position*factor
		var extent:Vector2=frame_box.size*factor
		extent.y=minf(extent.y,p.y-point.y)
		if extent.y>0.:
			var art:=Pen.Frames.texture(sheet,index,on)
			if art:on.draw_texture_rect_region(art,Rect2(point,extent),Rect2(Pen.Frames.origin(sheet,index),extent/factor))
		return
	Pen.shade(on,p,1.4)
	Pen.person(on,g.get("origin",on.model.s.culture),Pen.WATCH[id%Pen.WATCH.size()],side,pose,frame,p,size)
	Duels.beads(on,p,Guard.rank(g),size)

# While they fight before the gate the watch has taken up shield and sword:
# they go their round like that and look where the others fight.
static func alarmed(on,p:Vector2,g:Dictionary,v:Vector2,fight:Vector2,size:float,step:int) -> void:
	var face:=Guard.identity(on.model.s,g)
	var origin:int=g.get("origin",on.model.s.culture)
	Pen.Frames.small(on,p.round())
	Pen.shade(on,p,1.4)
	if v.is_zero_approx():
		Duels.figure(on,origin,face,int(p.x>fight.x),"wait",Duels.along("wait",on.model.s.tick+on.fraction+face*7)%Duels.SHEET.COUNT.wait,p,size)
	else:Duels.marcher(on,origin,face,Pen.Face.of(v),posmod(step,8),p,size)
	Duels.beads(on,p,Guard.rank(g),size)
	Pen.Frames.full(on)

# A soldier on the way to a fight or home from it, the shield on the arm.
static func campaigner(on,p:Vector2,origin:int,face:int,rank:int,direction:int,frame:int) -> void:
	Pen.Frames.small(on,p.round())
	Pen.shade(on,p,1.4)
	Duels.marcher(on,origin,face,direction,posmod(frame,8),p)
	Duels.beads(on,p,rank)
	Pen.Frames.full(on)

# Upper sentries stand on the wall platforms. Keep a space at the gate
# for arriving guards. Settlers II soldiers wait inside: show as many as
# the walls have beats for (2/3/6/9 beds) and keep the rest indoors.
const SHOWN := {"picket":1,"post":2,"fort":2,"citadel":7}
const WALLS = Pen.Measurements.WALLS
const RAMPARTS = preload("../art/ramparts_atlas.gd")
const LEVELS := [2,3,6]

# Follow the two faces of the bastion. Leave a gap between adjacent
# beats and keep the sally port clear, including on the reflected slope.
static func front(x:float) -> Vector2:
	return Vector2(x,47.-.48*absf(x+11.))

# On the equilateral lattice the flag of a lower diagonal stands only
# 42 pixels out, against the front walls. Keep both turns of a patrol out
# of the flag's column, on the longer side, or step past it outward.
const FLAG_CLEARANCE:=10.5
static func clear(a:Vector2,b:Vector2,flag:Vector2) -> Array:
	if flag.y<=0.:return [a,b]
	var near:=flag.x-FLAG_CLEARANCE
	var far:=flag.x+FLAG_CLEARANCE
	var low:=minf(a.x,b.x)
	var high:=maxf(a.x,b.x)
	if high<near or low>far:return [a,b]
	if low<near and near-low>=high-far:
		return [Vector2(minf(a.x,near),a.y),Vector2(minf(b.x,near),b.y)]
	if high>far:
		return [Vector2(maxf(a.x,far),a.y),Vector2(maxf(b.x,far),b.y)]
	var shift:=Vector2(far-low if flag.x>0. else near-high,0.)
	return [a+shift,b+shift]

static func patrol(kind:String,seat:int,t:float,n:=0,facing:=1,stride:=0.) -> Dictionary:
	if not stride:stride=Way.cycle(Pen.WATCH[seat%Pen.WATCH.size()])
	var rest:=1.25+.17*seat
	var toward:=G.pos(G.HOME+facing,Lens.turn)-G.pos(G.HOME,Lens.turn)
	var central:=toward.y>0. and absf(toward.x)<toward.y
	facing=Lens.side(facing)
	if kind=="picket":
		var walk:=clear(Vector2(-24,17),Vector2(23,18),toward)
		return Rounds.between(walk[0],walk[1],t,rest,3. if central else 8.,stride)
	if kind in ["post","fort"]:
		var side:=1 if seat else -1
		var walk:=clear(Vector2(13*side,26),Vector2(32*side,17),toward)
		return Rounds.between(walk[0],walk[1],t,rest,0.,stride)
	var axis:=Pen.direction(n,kind,facing)
	if seat in LEVELS:
		var mount: Vector3=WALLS[kind][n][LEVELS.find(seat)]
		var centre:=Vector2(mount.x,mount.y)*axis
		return {"point":centre,"walking":false,"left":(centre.x>0)!=(fposmod(t,7.3)>5.9),
			"frame":floori(t*4.)%8,"lip":int(mount.z)}
	# Turn onto the apron before reaching the near-side flag.
	if seat==5 and facing==1:
		var apron:=clear(Vector2(32,34),Vector2(39,21),toward)
		return Rounds.between(apron[0],apron[1],t,rest,0.,stride)
	var x:float={0:-23,1:20 if central else 7,4:-45,5:45}[seat]
	var span:=8. if seat>3 else 7.
	var beat:=clear(front(x-span)*axis,front(x+span)*axis,toward)
	return Rounds.between(beat[0],beat[1],t,rest,0.,stride)

# On the way round a large keep, clear the gatehouse and go around
# the corner before taking up duty. A guard arriving from a back lane
# first follows the wall on that side.
static func approach(s:Dictionary,cell:int,station:Vector2) -> PackedVector2Array:
	var b:Dictionary=s.sites[cell]
	if not WALLS.has(b.kind):return Way.yard(s,cell,station)
	var gate:=Doors.entry(s,cell)
	var p:=Lens.pos(cell)
	var axis:=Pen.direction(Pen.style(s,b),b.kind,Lens.side(b.facing))
	var path:=PackedVector2Array([p+gate])
	var x:=station.x*axis.x
	if Lens.side(b.facing)<0:
		# The rear entrance is to the left of the central keep.
		path.append(p+Vector2(-83,-9)*axis)
		path.append(p+Vector2(-83,11)*axis)
		if x>=-40.:path.append(p+front(-40)*axis)
		if x>=0: path.append(p+front(-9)*axis)
	else:
		path.append(p+Vector2(37,21)*axis)
		if x<16:path.append(p+front(18)*axis)
		if x< -11:path.append(p+front(-9)*axis)
	return path+PackedVector2Array([p+station])

# A guard counts for the border on arrival, ducks inside, then comes
# out on the correct side to join the round. The upper watch uses the
# stairs inside the tower. Older saves already have everyone on duty.
static func shown(kind:String,seat:int) -> bool:
	return seat<SHOWN.get(kind,0)

static func duty(town,g:Dictionary,seat:int,alpha:float) -> Dictionary:
	var s: Dictionary=town.s
	var kind:String=s.sites[g.station].kind
	var facing:int=s.sites[g.station].facing
	var walls:int=Pen.style(s,s.sites[g.station])
	if not shown(kind,seat):return {}
	if not g.has("arrived"):
		return patrol(kind,seat,(s.tick+alpha)*town.STEP+g.id*.93+g.station*.17,walls,facing,cycle(s,g))
	var age:float=s.tick+alpha-g.arrived
	if seat in LEVELS:
		if age<6.:return {}
		var upstairs:=patrol(kind,seat,(age-6.)*town.STEP,walls,facing)
		upstairs.stairs=1.-smoothstep(6.,12.,age)
		return upstairs
	if age<3.:return {}
	var steps:=approach(s,g.station,patrol(kind,seat,0.,walls,facing).point)
	var distance:=Way.span(steps)
	var walked:float=Rounds.PACE*(age-3.)*town.STEP
	if walked>=distance:return patrol(kind,seat,(walked-distance)/Rounds.PACE,walls,facing,cycle(s,g))
	var point:=Way.along(steps,walked/distance)
	var toward:=Way.along(steps,(walked+1.)/distance)-point
	return {"point":point-Lens.pos(g.station),"walking":true,"left":toward.x<0,
		"via_gate":true,"toward":toward,"frame":floori(walked*8./cycle(s,g))%8}

# Follow the guard back from their exact position when the order was
# funded, even if they had only just come through the gate at that time.
static func gather(town,g:Dictionary,seat:int,alpha:float) -> Dictionary:
	var s:Dictionary=town.s
	var ticks:float=s.mission.rally+alpha
	var start:=duty(town,g,seat,-float(s.mission.rally))
	if start.is_empty():return {}
	if seat in LEVELS:
		if ticks>=6.:return {}
		start.stairs=lerpf(start.get("stairs",0.),1.,smoothstep(0.,6.,ticks))
		return start
	var path:=approach(s,g.station,start.point)
	var length:=Way.span(path)
	if start.get("via_gate",false):
		var b:Dictionary=s.sites[g.station]
		var station:=patrol(b.kind,seat,0.,Pen.style(s,b),b.facing)
		path=approach(s,g.station,station.point)
		length=Rounds.PACE*(s.tick-s.mission.rally-g.arrived-3.)*town.STEP
	var left:float=length-ticks*Rounds.PACE*town.STEP
	if left<=0.:return {}
	var route_length:=Way.span(path)
	var p:=Way.along(path,left/route_length)
	var direction:=Way.along(path,(left-1.)/route_length)-p
	return {"point":p-Lens.pos(g.station),"via_gate":true,"toward":direction,
		"frame":floori((length-left)*8./cycle(s,g))%8,"gate":1.-smoothstep(0.,20.,left)}

static func posts(on,objects:Array,p:Vector2,b:Dictionary,guards:Array) -> void:
	var layer:=p.y+(130 if guards and on.focus==guards[0].station else 17)
	var posted:=[]
	objects.append([layer,"watch",p,b,posted,guards.size()])
	if guards.is_empty():return
	var depth:=51 if b.kind=="citadel" else 30
	var cell: int = guards.front().station
	var placard:=p+Vector2(0,depth)
	objects.append([maxf(layer,placard.y+4),"roster",placard,b.kind,guards.size(),cell])
	var teaching: bool = b.has("promotion")
	var pupils:=Guard.pupils(on.model.s,cell) if teaching and not b.paused and on.model.connected(cell) else []
	# Keep every position reserved during a mission or a training session.
	var mission:Dictionary=on.model.s.mission
	var remaining:=Guard.roster(on.model.s,cell) if Guard.committed(on.model.s,cell) else guards
	var positions:=Guard.positions(remaining)
	for i in range(guards.size()-1,-1,-1):
		var seat:int=positions[guards[i].id]
		var studying:bool=guards[i].id in pupils
		var departing:bool=mission.has("rally") and guards[i].id in mission.crew
		var stance:=gather(on.model,guards[i],seat,on.fraction) if departing else duty(on.model,guards[i],seat,on.fraction)
		if stance.has("gate"):Doors.open_gate(on,cell,stance.gate)
		if stance.is_empty():continue
		# Draw the walk round a rear wall at street depth. Only a
		# sentry already on the battlements can stand above a roof.
		if stance.get("via_gate",false):
			var foot:Vector2=p+stance.point
			objects.append([foot.y+.01,"guard",foot,guards[i],stance.toward,stance.frame])
		else:
			posted.append([guards[i],seat,studying,stance])

static func yard(on,p:Vector2,b:Dictionary,posted:Array,count:int) -> void:
	if count==0:
		Pen.icon(on,"shield",p+Vector2(0,-46),18)
		return
	var depths:=PackedFloat64Array(posted.map(func(post):return post[3].point.y))
	for i in Depth.order(depths):
		var post:Array=posted[i]
		var seat:int=post[1]
		var stance:Dictionary=post[3]
		var pos:Vector2=p+stance.point
		var walk:=Vector2.ZERO
		if stance.walking:walk=stance.toward
		soldier(on,pos,post[0],walk,post[2],stance.left,.81 if seat in LEVELS else 1.0,stance.frame,stance.get("stairs",0.))
		if stance.has("lip"):
			# Restore the crenellations in front of the boots. Both seasons
			# came from this wall. Reflect the stone but keep the guard's face.
			var flip:=Pen.reflected(Pen.style(on.model.s,b),b.kind,Lens.side(b.facing))
			if flip:Pen.reflect(on,pos)
			if on.frost<1.:Pen.Frames.draw(on,RAMPARTS,stance.lip*2,pos)
			if on.frost>0.:Pen.Frames.draw(on,RAMPARTS,stance.lip*2+1,pos,1.,Color(1,1,1,on.frost))
			if flip:Pen.Frames.transform(on,Vector2.ZERO)

# The tally sits in front of the patrol, just clear of the last beat.
static func roster(on,placard:Vector2,kind:String,count:int) -> void:
	var capacity:int=on.model.Research.quarters(on.model.s,kind)
	var half:int=capacity*3+2
	on.draw_rect(Rect2(placard-Vector2(half,3),Vector2(2*half,7)),Color("35202d"))
	on.draw_rect(Rect2(placard-Vector2(half-1,2),Vector2(2*half-2,5)),Color("86422a"))
	on.draw_line(placard+Vector2(1-half,-2),placard+Vector2(half-1,-2),Color("cc8640"),1.)
	for i in capacity:
		var spot:=placard+Vector2(6*i+3-3*capacity,0)
		on.draw_rect(Rect2(spot-Vector2(2,2),Vector2(4,4)),Color("381f28"))
		if i<count:
			on.draw_rect(Rect2(spot-Vector2(1,1),Vector2(2,2)),Color("f3bb4e"))
			on.draw_rect(Rect2(spot-Vector2(1,1),Vector2.ONE),Color("fff2ac"))
