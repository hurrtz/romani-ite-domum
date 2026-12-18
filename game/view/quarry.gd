extends RefCounted

const G=preload("../core/grid.gd")
const Pen=preload("brush.gd")
const Way=preload("walkway.gd")
const Workshop=preload("workshop.gd")

# Fractions of the existing quarry shift. The hammer contacts the rock
# on the sixth of eight poses, four times before the return journey.
const LEAVE:=.018
const CUT:=.28
const STRIKE:=.064
const HAUL:=CUT+4*STRIKE
const YARD:=.806
const FASTEN:=.842
const RETURN:=.868
const ENTER:=.983
const LOWER:=.966
const Materials=preload("../art/materials_atlas.gd")
const INK:=Color("362633")
const TWINE:=Color("ffd079")
const STRANDS:=Color("a25b35")
# Give the last six blocks their own places on a timber platform.
# New work and road collections can coincide. Output only changes
# when the new block lands. Collections only empty the oldest places.
const STACK:=[Vector2(6,-9),Vector2(-6,9),Vector2(18,-3),Vector2(-18,3),Vector2(-6,-3),Vector2(6,3)]
const DEPTH:=[0,2,4,3,5,1]

static func head(s: Dictionary, cell:int) -> Vector2:
	var sign_x:=Pen.direction(s.culture,"quarry",s.sites[cell].facing)
	return Pen.Measurements.PULLEYS[s.culture]*sign_x

static func ground(tip: Vector2) -> Vector2:
	return Vector2(tip.x*.79,25.-absf(tip.x)*.17)

static func stack(tip: Vector2, n: int) -> Vector2:
	var axis:=-signf(tip.x)
	return centre(tip)+STACK[posmod(n,STACK.size())]*Vector2(axis,1)

static func centre(tip: Vector2) -> Vector2:
	return Vector2(tip.x*.87,12.-absf(tip.x)*.119)

static func occupied(output: int, count: int, index: int) -> bool:
	return posmod(output-1-index,STACK.size())<count

static func lift(tip: Vector2, output: int, phase: float) -> Vector2:
	var from:=ground(tip)
	var to:=stack(tip,output)
	var u:=smoothstep(FASTEN,LOWER,phase)
	# Take the strain, clear the platform, then lower from above.
	var top:=maxf(tip.y+20.,minf(-23.,to.y-9.))
	var y:=lerpf(from.y,top,smoothstep(0,.62,u))
	y=lerpf(y,to.y,smoothstep(.68,1,u))
	var x:=lerpf(from.x,tip.x,smoothstep(0,.62,u))
	return Vector2(lerpf(x,to.x,smoothstep(.55,.98,u)),y)

static func returning(s: Dictionary, cell: int, station: Vector2, path: PackedVector2Array) -> PackedVector2Array:
	var trail:=PackedVector2Array([G.pos(cell)+station])
	Way.around(trail,G.pos(cell),Way.side_of(station),G.STEPS.find(s.sites[cell].facing))
	trail.append_array(path.slice(1))
	return trail

static func direction(path: PackedVector2Array, u: float) -> Vector2:
	return (Way.along(path,u+.015)-Way.along(path,u-.015)).normalized()

static func job(town, cell: int, path: PackedVector2Array, alpha: float) -> Dictionary:
	var s:Dictionary=town.s
	var site:Dictionary=s.sites[cell]
	var working:bool=town.producing(cell)
	var extra:float=town.STEP*town.rate(site.kind)*alpha if working else 0.
	var time:float=site.progress+extra
	var phase:=clampf(time/town.work_seconds(site),0.,1.)
	var home:=G.pos(cell)
	var tip:=head(s,cell)
	var foot:=ground(tip)+Vector2(-signf(tip.x)*14,8)
	var place:=path[0]
	var facing:=Vector2.RIGHT
	var pose:=Pen.Pose.WALK
	var frame:=int(time*12)%8
	var stone:=Vector2.INF
	if phase<CUT:
		var u:=clampf((phase-LEAVE)/(CUT-LEAVE),0.,1.)
		place=Way.along(path,u)
		facing=direction(path,u)
	elif phase<HAUL:
		place=path[-1]
		var routes:Array=town.gathering_routes(cell,"quarry")
		if routes:
			facing=Vector2(signf(G.pos(routes[0][-1]).x-place.x),0)
		pose=Pen.Pose.STRIKE
		frame=floori((phase-CUT)*8./STRIKE)%8
	elif phase<YARD:
		var trail:=returning(s,cell,foot,path)
		var u:=1.-(phase-HAUL)/(YARD-HAUL)
		place=Way.along(trail,u)
		facing=-direction(trail,u)
		pose=Pen.Pose.TOW
		frame=int(time*9)%8
		# Follow the path with the sled's axle as well as the feet.
		var behind:=minf(1.,u+16./maxf(1.,Way.span(trail)))
		stone=Way.along(trail,behind)-Vector2(0,8)
		stone=stone.lerp(home+ground(tip),smoothstep(.68,1.,1.-u))
		# The last step from the seam starts beside the split stone.
		var seam:=G.pos(G.pick(path[-1]))
		var split:=path[-1]+Vector2(signf(seam.x-path[-1].x)*12,-6)
		stone=split.lerp(stone,smoothstep(0,.15,1.-u))
		var axle:=place-Vector2(0,8)
		stone=axle+(stone-axle).limit_length(16.)
	elif phase<RETURN:
		place=home+foot
		facing=Vector2(signf(tip.x),0)
		pose=Pen.Pose.STIR
	else:
		var way:=Way.yard(s,cell,foot)
		var u:=clampf((ENTER-phase)/(ENTER-RETURN),0.,1.)
		place=Way.along(way,u)
		facing=-direction(way,u)
	return {"pos":place,"facing":facing,"pose":pose,"frame":frame,"phase":phase,"stone":stone,
		"visible":phase>=LEAVE and phase<ENTER}

# Use the dressed block seen on the construction hoist. Road crews add
# their carrying pole only for the trip from the yard to the next flag.
static func ashlar(on: Node2D, p: Vector2) -> void:
	Pen.Frames.draw(on,Materials,0,p+Vector2(0,4),1.25)

static func cable(on: Node2D, a: Vector2, b: Vector2) -> void:
	on.draw_line(a,b,INK,2.)
	on.draw_line(a,b,TWINE,1.)

static func trestle(on: Node2D, p: Vector2, tip: Vector2) -> void:
	var axis:=-signf(tip.x)
	var a:=p+centre(tip)+Vector2(17*axis,-8.5)
	var b:=p+centre(tip)-Vector2(17*axis,-8.5)
	var left:=Vector2(-11*axis,-5.5)
	var right:=-left
	var shade:=Vector2(0,8)
	on.draw_colored_polygon(PackedVector2Array([a+left+shade,b+left+shade,b+right+shade,a+right+shade]),Color("261b2470"))
	for q in [a,b]:
		for edge in [left,right]:
			var leg:Vector2=(q+edge+Vector2(0,1)).round()
			on.draw_rect(Rect2(leg-Vector2(2,1),Vector2(5,8)),INK)
			on.draw_line(leg,leg+Vector2(0,5),STRANDS,2)
			on.draw_line(leg-Vector2(1,0),leg-Vector2(1,-5),TWINE,1)
	var lip:=Vector2(0,2.5)
	for edge in [b+left,a+right]:
		on.draw_line(b+right+lip,edge+lip,INK,5.)
		on.draw_line(b+right+lip,edge+lip,Color("824031"),3.)
	for i in 12:
		var point:=b.lerp(a,i/11.).round()
		on.draw_line(point+left,point+right,INK,4.4)
		on.draw_line(point+left,point+right,Color("a36138") if i%2 else Color("be7b42"),3.)
		on.draw_line(point+left-Vector2(0,1),point+right-Vector2(0,1),Color("e9ab5d"),1.)
		for end in [left,right]:
			on.draw_rect(Rect2(point+end*.79,Vector2.ONE),INK)

static func crane(on, cell: int, p: Vector2) -> void:
	var sim=on.model
	var tip:=head(sim.s,cell)
	var count:int=sim.amount(cell,"stone")
	var b:Dictionary=sim.s.sites[cell]
	var time:float=b.progress+(sim.STEP*sim.rate("quarry")*on.fraction if sim.producing(cell) else 0.)
	var phase:=clampf(time/sim.work_seconds(b),0.,1.)
	var held:=phase>=YARD
	var block:=p+lift(tip,b.output,phase)
	var rest:=p+tip+Vector2(0,13)
	var lower:=smoothstep(.727,YARD,phase)-smoothstep(LOWER,1.,phase)
	var hook:=rest.lerp(block-Vector2(0,12),lower).round()
	trestle(on,p,tip)
	cable(on,p+tip,hook)
	var placed:=not held
	for n in DEPTH:
		var slot:=p+stack(tip,n)
		if not placed and block.y<=slot.y:
			ashlar(on,block)
			placed=true
		if occupied(b.output,count,n):ashlar(on,slot)
	if not placed:ashlar(on,block)
	if held and phase<LOWER:
		for side in [-1,1]:
			cable(on,hook,block+Vector2(side*6,2))
		on.draw_line(block+Vector2(-6,2),block+Vector2(6,2),STRANDS,1.3)
	on.draw_rect(Rect2(hook-Vector2(2,2),Vector2(4,5)),INK)
	on.draw_line(hook+Vector2(0,-1),hook+Vector2(0,2),TWINE,1.4)
	on.draw_line(hook+Vector2(0,2),hook+Vector2(2,0),TWINE,1.)

static func draw(on, action: Dictionary) -> void:
	if not action.visible:return
	var p:Vector2=action.pos
	var v:Vector2=action.facing
	var f:int=action.frame
	var side:=-1 if v.x<0 else 1
	var angle:=int(v.x<0)+2*int(v.y<0)
	var shadow:=Color("36233563")
	on.draw_line(p-Vector2(6,0),p+Vector2(6,0),shadow,3)
	if action.pose==Pen.Pose.TOW:
		var load:Vector2=action.stone
		var palm:Vector2=p.round()+Pen.tow(on.model.s.culture,10,v.y<0,f)*Vector2(side,1)
		on.draw_line(load+Vector2(-9,8),load+Vector2(9,8),shadow,3)
		on.draw_line(load+Vector2(-9,6),load+Vector2(9,6),INK,4)
		on.draw_line(load+Vector2(-8,6),load+Vector2(8,6),STRANDS,2)
		cable(on,palm,load+Vector2(0,5))
		ashlar(on,load)
	Pen.person(on,on.model.s.culture,10,angle,action.pose,f,p)
	if action.pose==Pen.Pose.STRIKE:
		Workshop.mallet(on,p,f/8.,side)
		var age:=fposmod((action.phase-CUT)/STRIKE,1.)-.625
		if age<0.:return
		var hit:=p+Vector2(side*16,-13)
		for i in 7:
			var chip:=Vector2((i-3)*age*9.,age*(age*125.-31.-(i%3)*7.))
			on.draw_rect(Rect2((hit+chip).round(),Vector2(2,2)),Color("ebdbb3" if i%2 else "b5a090"))
