extends RefCounted

const Siege=preload("../core/catapult.gd")
const Depth=preload("depth.gd")
const Lens=preload("lens.gd")
const Pen=preload("brush.gd")
const RIM:=Color("281924")
const IRON:=Color("584d57")
const WOOD:=Color("985032")
const LIGHT:=Color("eaa157")

# Height above the deck and the place on it, in engine coordinates: x runs
# along the arm towards the target, y across it.
const RAILS:=[
	[Vector3(-17,-8,2),Vector3(17,-8,2)],[Vector3(-17,8,2),Vector3(17,8,2)],
	[Vector3(-15,-8,3),Vector3(-15,8,3)],[Vector3(15,-8,3),Vector3(15,8,3)],
	[Vector3(4,-8,3),Vector3(4,-8,19)],[Vector3(4,8,3),Vector3(4,8,19)],
	[Vector3(-9,-8,3),Vector3(3,-8,17)],[Vector3(-9,8,3),Vector3(3,8,17)],
	[Vector3(4,-9,20),Vector3(4,9,20)]
]
const AXLE:=Vector3(3,0,5)
const ARM:=23.
# The decks of the five peoples are not equally wide.
const SCALE:=[.78,.78,.66,.74,.8]

static func beam(on,a:Vector2,b:Vector2,k:float) -> void:
	on.draw_line(a,b,RIM,k*5.)
	on.draw_line(a,b,WOOD,k*3.)
	on.draw_line(a-Vector2(0,k),b-Vector2(0,k),LIGHT,k)

static func stone(on,p:Vector2,k:float) -> void:
	on.draw_circle(p,4.*k,RIM)
	on.draw_circle(p,k*3.,Color("837e85"))
	on.draw_circle(p-Vector2.ONE*k,1.8*k,Color("d9d3ba"))

# A torsion engine on a turning disc. `way` is the direction of its shot over
# the ground in radians, `lift` runs from the cocked arm to the released one.
static func engine(on,p:Vector2,k:float,way:float,lift:float,loaded:bool) -> void:
	var c:=cos(way)
	var d:=sin(way)
	var at:=func(v:Vector3) -> Vector2:return p+k*Vector2(v.x*c-v.y*d,(v.x*d+v.y*c)*.5-v.z)
	for ring in [[22.,RIM],[20.5,WOOD],[18.,Color("7c4a30")]]:
		disc(on,p,ring[0]*k,ring[1])
	var parts:=[]
	for rail in RAILS:
		var mid:Vector3=(rail[0]+rail[1])*.5
		parts.append([mid.x*d+mid.y*c+mid.z*.02,rail])
	var angle:=lerpf(-.12,PI*.56,lift)
	var tip:=AXLE+Vector3(-cos(angle),0,sin(angle))*ARM
	parts.append([(AXLE.x+tip.x)*.5*d+.3,[AXLE,tip],true])
	for part in Depth.sorted(parts):
		var a:Vector2=at.call(part[1][0])
		var b:Vector2=at.call(part[1][1])
		beam(on,a,b,k)
		if part.size()<3:continue
		on.draw_line(at.call(Vector3(-15,0,3)),b,Color("582e23"),k)
		on.draw_circle(b,5*k,RIM)
		on.draw_circle(b,3.8*k,LIGHT)
		if loaded:stone(on,b-Vector2(0,2*k),k)
	# The twisted ropes that throw the arm.
	for side in [-6,6]:
		var knot:Vector2=at.call(AXLE+Vector3(0,side,0))
		on.draw_circle(knot,2.6*k,RIM)
		on.draw_circle(knot,1.5*k,Color("d8b26a"))

static func disc(on,p:Vector2,r:float,tint:Color) -> void:
	var ring:=PackedVector2Array()
	for i in 24:ring.append(p+Vector2.from_angle(TAU*i/24.)*Vector2(r,r*.5))
	on.draw_colored_polygon(ring,tint)

# The direction over the ground, as the camera is turned now.
static func bearing(way:int) -> float:
	var v:=Lens.from_map(Siege.G.pos(Siege.G.HOME+Siege.G.FAN[way])-Siege.G.pos(Siege.G.HOME))
	return Vector2(v.x,v.y/Siege.G.SQUASH).angle()

static func swing(way:int,share:float) -> float:
	return bearing(Siege.REST)+Siege.turns(way)*share*PI/3.

# Settlers II: the engine rests, turns towards its target, throws, rocks for a
# moment and turns back (nofCatapultMan.cpp, draw).
static func deck(on,cell:int,p:Vector2) -> void:
	var s:Dictionary=on.model.s
	var b:Dictionary=s.sites[cell]
	var walls:int=Pen.style(s,b)
	var axis:Vector2=Pen.direction(walls,b.kind,Lens.side(b.facing))
	var at:Vector2=p+Pen.Measurements.DECKS[walls]*axis
	var e:Dictionary=b.get("engine",{})
	var stones:int=on.model.amount(cell,"stone")
	var way:=bearing(Siege.REST)
	var lift:=0.
	var loaded:bool=stones>0
	var working:bool=e.get("phase","wait")!="wait"
	if working:
		var steps:=absi(Siege.turns(e.way))
		var still:bool=not on.model.connected(cell) or b.paused
		var left:float=maxf(0.,e.left-(0. if still else on.fraction))*6./Siege.TURN
		if e.phase=="aim":
			way=swing(e.way,1.-clampf((left-1.)/maxf(1.,steps),0.,1.))
			loaded=true
		else:
			# Three beats of rocking, then the way back.
			var beat:float=steps+3-left
			way=swing(e.way,clampf(left/maxf(1.,steps),0.,1.))
			lift=1.+.08*sin(beat*9.)*maxf(0.,1.-beat*.5) if beat<2. else 1.-smoothstep(2.,3.,beat)
			loaded=false
	for i in mini(3,stones-int(loaded and not working)):
		stone(on,at+Vector2(-20+i*5,5+i%2*2),.75)
	var manned:bool=on.model.Assignments.ready(b) and not b.closing
	var foot:=at+Vector2(21*axis.x,4)
	engine(on,at,SCALE[walls],way,lift,loaded)
	if manned:
		on.staff.cell=cell
		on.staff.place(10,foot)
		on.staff.cell=-1
		Pen.person(on,s.culture,Pen.dressed(b.kind,10),0,Pen.Pose.STIR if working else Pen.Pose.IDLE,int(on.elapsed*(7. if working else 4.)+cell)%8,foot)

static func yard(on,cell:int,p:Vector2) -> void:
	var s:Dictionary=on.model.s
	var mount:Dictionary=s.landmarks[cell].battery
	var way:=Siege.heading(cell,Siege.G.HOME)
	for shot in s.get("shots",[]):
		if shot.source==cell:way=Siege.heading(cell,shot.target)
	var beat:float=(Siege.RELOAD-(mount.ready-s.tick-on.fraction))*6./Siege.TURN
	var lift:=0.
	if beat<2.:lift=1.+.08*sin(beat*9.)*maxf(0.,1.-beat*.5)
	elif beat<3.:lift=1.-smoothstep(2.,3.,beat)
	engine(on,p+Vector2(46,8),.93,bearing(way),lift,mount.stone>0 and beat>=3.)

# Where the stone leaves the cup.
static func muzzle(s:Dictionary,shot:Dictionary) -> Vector2:
	var p:=Lens.ground(s,shot.source)
	if shot.enemy:return p+Vector2(46,-20)
	var b:Dictionary=s.sites.get(shot.source,{})
	if not b:return p-Vector2(0,45)
	var walls:=Pen.style(s,b)
	return p+Pen.Measurements.DECKS[walls]*Pen.direction(walls,"catapult",Lens.side(b.facing))-Vector2(0,24)

static func position(s:Dictionary,shot:Dictionary,t:float) -> Vector2:
	var a:=muzzle(s,shot)
	var b:=Lens.ground(s,shot.impact)-Vector2(0,21 if shot.impact==shot.target else 0)
	return a.lerp(b,t)-Vector2(0,4.*t*(1.-t)*clampf(a.distance_to(b)*.31,55,165))

static func shots(on,viewer) -> void:
	var s:Dictionary=on.model.s
	for shot in s.get("shots",[]):
		var age:float=s.tick-shot.start+on.fraction
		if not viewer.sees(shot.source) and not viewer.sees(shot.impact):continue
		var t:=minf(age/Siege.FLIGHT,1.)
		var p:=position(s,shot,t)
		if age<Siege.FLIGHT:
			for i in range(1,5):on.draw_circle(position(s,shot,maxf(0,t-i*.01)),3.-i*.5,Color("ffeac67c"))
			stone(on,p,1.38)
		else:
			var hit:float=(age-Siege.FLIGHT)/Siege.IMPACT
			for i in 11:
				var v:=Vector2.from_angle(PI*(1.+i*.1))*hit*(22.+i%3*9.)
				var dust:=Color("ba9b7e") if i%2 else Color("f5d399")
				on.draw_circle(p+v+Vector2(0,16.*hit*hit),3.+hit*6.,Color(dust,1.-hit))
