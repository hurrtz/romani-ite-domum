extends RefCounted

const Lens=preload("lens.gd")

const G=preload("../core/grid.gd")
const Pen=preload("brush.gd")
const Way=preload("walkway.gd")

const Granite=preload("../core/granite.gd")
const LEAVE:=Granite.LEAVE
const CUT:=Granite.CUT
const STRIKE:=Granite.STRIKE
const HAUL:=Granite.HAUL
const YARD:=Granite.YARD
const FASTEN:=Granite.FASTEN
const RETURN:=Granite.RETURN
const ENTER:=Granite.ENTER
const LOWER:=Granite.LOWER
const Yard=preload("../art/stoneyard_atlas.gd")
# The lower bank of the yard sheet is its winter view.
const STAGE:=0
const SLAB:=Vector2(0,-4)
const TACKLE:=3
const WINTER:=4
const INK:=Color("362633")
const TWINE:=Color("ffd079")
const STRANDS:=Color("a25b35")
# Give the last six blocks their own places on a timber platform.
# New work and road collections can coincide. Output only changes
# when the new block lands. Collections only empty the oldest places.
const STACK:=[Vector2(6,-9),Vector2(-6,9),Vector2(18,-3),Vector2(-18,3),Vector2(-6,-3),Vector2(6,3)]
const DEPTH:=[0,2,4,3,5,1]

static func head(s: Dictionary, cell:int) -> Vector2:
	return Granite.head(s,cell,Lens.turn)

static func ground(tip:Vector2) -> Vector2:
	return Granite.ground(tip)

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

static func direction(path: PackedVector2Array, u: float) -> Vector2:
	return (Way.along(path,u+.015)-Way.along(path,u-.015)).normalized()

static func job(town, cell: int, path: PackedVector2Array, alpha: float) -> Dictionary:
	var s:Dictionary=town.s
	var site:Dictionary=s.sites[cell]
	var working:bool=town.producing(cell)
	var extra:float=town.STEP*town.rate(site.kind)*alpha if working else 0.
	var time:float=site.progress+extra
	var shift:Dictionary=site.get("cutting",{})
	var phase:=Granite.phase(shift,time)
	var motion:=Granite.motion(s,cell,shift,phase,path,Lens.turn)
	var home:=Lens.pos(cell)
	var tip:=head(s,cell)
	var place:Vector2=motion.pos
	var u:float=motion.walk
	var facing:=Vector2.RIGHT
	var pose:=Pen.Pose.WALK
	var frame:=int(time*12)%8
	var handoff:=Vector3.ZERO
	if phase<CUT:
		facing=direction(path,u)
	elif phase<HAUL:
		facing=Vector2(signf(Lens.pos(Lens.pick(path[-1])).x-place.x),0)
		pose=Pen.Pose.STRIKE
		frame=floori((phase-CUT)*8./STRIKE)%8
	elif phase<YARD:
		var trail:PackedVector2Array=motion.route
		facing=-direction(trail,u)
		pose=Pen.Pose.LADEN
		frame=floori((1.-u)*Way.span(trail)*8./Way.cycle(s.culture,10))%8
	elif phase<FASTEN:
		# Put the slab into the waiting sling before operating the winch.
		facing=Vector2(signf(tip.x),0)
		pose=Pen.Pose.LADEN
		frame=0
		var place_at:=home+ground(tip)+SLAB
		handoff=Vector3(place_at.x,place_at.y,smoothstep(YARD,FASTEN,phase))
	elif phase<RETURN:
		facing=Vector2(signf(tip.x),0)
		pose=Pen.Pose.STIR
	else:
		facing=-direction(motion.route,u)
	return {"pos":place,"facing":facing,"pose":pose,"frame":frame,"phase":phase,"handoff":handoff,
		"visible":phase>=LEAVE and phase<ENTER}

# Draw a piece of the yard in the season of the canvas it is on.
static func piece(on: Node2D, index: int, p: Vector2) -> void:
	var frost:float=on.frost if "frost" in on else 0.
	if frost<1.:Pen.Frames.draw(on,Yard,index,p)
	if frost>0.:Pen.Frames.draw(on,Yard,index+WINTER,p,1.,Color(1,1,1,frost))

static func ashlar(on: Node2D, p: Vector2) -> void:
	Pen.parcel(on,"stone",p+SLAB)

static func cable(on: Node2D, a: Vector2, b: Vector2) -> void:
	on.draw_line(a,b,INK,2.)
	on.draw_line(a,b,TWINE,1.)

# A timber stage on posts, drawn for the side of the hut it stands on.
static func trestle(on: Node2D, p: Vector2, tip: Vector2) -> void:
	piece(on,STAGE+int(tip.x>0.),p+centre(tip))

static func crane(on, cell: int, p: Vector2) -> void:
	var sim=on.model
	var tip:=head(sim.s,cell)
	var count:int=sim.amount(cell,"stone")
	var b:Dictionary=sim.s.sites[cell]
	var time:float=b.progress+(sim.STEP*sim.rate("quarry")*on.fraction if sim.producing(cell) else 0.)
	var phase:=Granite.phase(b.get("cutting",{}),time)
	var held:=phase>=FASTEN
	var block:=p+lift(tip,b.output,phase)
	var rest:=p+tip+Vector2(0,13)
	var lower:=smoothstep(.727,YARD,phase)-smoothstep(LOWER,1.,phase)
	var hook:=rest.lerp(block-Vector2(0,11),lower).round()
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
		# The sling runs from the hook over both upper corners and under the block.
		for side in [-1,1]:
			var corner:=block+Vector2(side*5.5,-6.)
			cable(on,hook,corner)
			on.draw_line(corner,corner+Vector2(0,4.5),INK,2.)
			on.draw_line(corner,corner+Vector2(0,4.),STRANDS,1.)
	piece(on,TACKLE,hook)

# The shaft and two iron points rotate together around the posed hand.
# At contact the near point, not the eye, must meet the granite.
const SWING:=[-1.42,-1.96,-2.36,-1.91,-1.42,-1.05,-1.17,-1.34]
static func pick_points(p:Vector2,f:int,side:int,scale:float) -> PackedVector2Array:
	var flip:=Vector2(side,1)
	var grip:Vector2=p.round()+Pen.Hands.STRIKE[f]*flip*scale
	var u:=Vector2.from_angle(SWING[f])
	var across:=-u.orthogonal()*flip*scale
	var shaft:=u*flip*scale
	var eye:=grip+shaft*20.
	return PackedVector2Array([grip-shaft*4.,eye,eye-across*8.-shaft*2.,eye+across*8.-shaft*2.])

static func pickaxe(on,p:Vector2,f:int,side:int) -> void:
	var tool:=pick_points(p,f,side,Pen.Frames.scale(on))
	var eye:=tool[1]
	var shaft:=(eye-tool[0]).normalized()
	on.draw_line(tool[0],eye,INK,2.7)
	on.draw_line(tool[0],eye,Color("d49651"),1.2)
	for tip in [tool[2],tool[3]]:
		var cheek:=eye.lerp(tip,.5)+shaft*.6
		on.draw_line(eye,cheek,INK,3.)
		on.draw_line(cheek,tip,INK,1.8)
		on.draw_line(eye,cheek,Color("a4b9c9"),1.8)
		on.draw_line(cheek,tip,Color("e5f1ee"),.9)
	on.draw_rect(Rect2(eye-Vector2.ONE,Vector2(2,2)),Color("6b655d"))

static func draw(on, action: Dictionary) -> void:
	if not action.visible:return
	var p:Vector2=action.pos
	var v:Vector2=action.facing
	var f:int=action.frame
	var side:=-1 if v.x<0 else 1
	var angle:=int(v.x<0) if action.pose==Pen.Pose.STRIKE else Pen.Face.of(v)
	var shadow:=Color("36233563")
	on.draw_line(p-Vector2(4,0),p+Vector2(5,0),shadow,3)
	Pen.person(on,on.model.s.culture,10,angle,action.pose,f,p)
	if action.pose==Pen.Pose.LADEN:
		Pen.cargo(on,on.model.s.culture,"stone",p,v,f,10,action.handoff)
	if action.pose==Pen.Pose.STRIKE:
		pickaxe(on,p,f,side)
		var age:=fposmod((action.phase-CUT)/STRIKE,1.)-.625
		if age<0.:return
		var hit:=pick_points(p,5,side,Pen.Frames.scale(on))[3]
		for i in 7:
			var chip:=Vector2((i-3)*age*9.,age*(age*125.-31.-(i%3)*7.))
			on.draw_rect(Rect2((hit+chip).round(),Vector2(2,2)),Color("ebdbb3" if i%2 else "b5a090"))
