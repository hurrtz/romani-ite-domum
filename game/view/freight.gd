extends RefCounted

const Relay = preload("../core/relay.gd")
const Haul = preload("hauling.gd")
const Pen = preload("brush.gd")
const Porters = preload("porters.gd")
const CARGO = preload("../art/freight_atlas.gd")
const LOADS := ["log","board","stone","ore","furniture","barrel","glass","clay","sand","malachite"]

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

static func parcel(on: CanvasItem, good: String, point: Vector2, axis:=Vector2.RIGHT, shared:=false) -> void:
	# Only a team already carrying a pole in a legacy save needs its
	# directional artwork. Modern carriers and packs use the flag sprite.
	if shared and good in LOADS:
		Pen.Frames.draw(on,CARGO,frame(good,axis),point)
	elif good=="mule":
		Pen.mover(on,Pen.MULES,0,8,point+Vector2(0,7),.68)
	else:
		Pen.icon(on,good,point,14)

# One pile in the middle of the flag's plot. Each of the eight places
# is a spot on the ground, so nothing hangs in the air when a neighbour
# is taken away and nothing moves when another arrives. The pile fills
# from its middle outwards in three short rows.
const PILE := Vector2(2,5)
const SPOTS := [Vector2(-7,0),Vector2(7,0),Vector2(0,8),Vector2(0,-8),
	Vector2(-14,8),Vector2(14,8),Vector2(-14,-8),Vector2(14,-8)]
# Feet of the nearest carrier stay this far from the middle of the plot.
const REACH := 24.
static func rack(slot: int) -> Vector2:
	return PILE+SPOTS[slot]

static func place(cell: int, slot: int) -> Vector2:
	return Haul.Lens.pos(cell)+rack(slot)

# Close the last part of the walk with feet on either side of the
# shelf. A passed order still names the place while its crew lets go.
static func slot(s:Dictionary,p:Dictionary,pickup:bool,index:=0) -> int:
	if p.job>=0:
		var orders:=Relay.FlagStore.manifest(p)
		var id:int=orders[index] if index<orders.size() else -1
		if id<0:return -1
		var q:Dictionary=s.freight[id]
		if pickup:return q.get("lift",q.get("slot",-1))
		return q.get("berth",-1) if p.loaded and not (p.wait and p.velocity) else -1
	if Haul.finished(s,p) and index<p.receipt.loads.size():
		var item:Dictionary=p.receipt.loads[index]
		if pickup:return item.get("lift",-1)
		return item.get("berth",s.freight.get(item.order,{}).get("slot",-1))
	return -1

# Carry the real parcel down onto the pile and back up from there.
# The transfer record never owns another unit of inventory.
static func transfer(s: Dictionary, p: Dictionary, alpha: float, second:=false, animal_index:=0) -> Vector3:
	var index:=2*animal_index+int(second)
	if p.loaded:
		var q:Dictionary=s.freight[Relay.FlagStore.manifest(p)[index]]
		if not q.has("lift") or (not p.wait and p.velocity):return Vector3.ZERO
		var point:=place(q.path[q.cursor],q.lift)
		var count:=Relay.hands(s,p)
		var delay:=0 if second else Relay.loading_gap(s,p)
		var t:=smoothstep(1.,count+1.,count+delay-p.wait+alpha)
		return Vector3(point.x,point.y,1.-t)
	if Haul.finished(s,p):
		var id:int=p.receipt.loads[index].order
		if Haul.lowering(s,p,id):
			var q:Dictionary=s.freight[id]
			var point:=place(q.path[q.cursor],q.slot)
			var delay:=Relay.unloading_gap(p.receipt) if second else 0
			var t:=smoothstep(1.,2.,s.tick-p.receipt.tick+alpha-delay)
			return Vector3(point.x,point.y,t)
	return Vector3.ZERO

# A person facing the viewer holds the bundle across their chest.
# Let it tilt with a diagonal road without standing it on end. At
# (±2,±1) the slope is exactly ±1/2, just as on the island.
static func across(v:Vector2) -> Vector2:
	var unit:=v.normalized()
	return Vector2(1.,1.25*unit.x*unit.y)

static func travel(on: CanvasItem, good: String, point: Vector2, axis: Vector2, shift:Vector3, shared:=false) -> void:
	if shift.z:
		point=point.lerp(Vector2(shift.x,shift.y),shift.z)
		var tilt:=fposmod(axis.angle()+PI*.5,PI)-PI*.5
		axis=Vector2.from_angle(tilt*(1.-shift.z))
	parcel(on,good,point,axis,shared)

# The pack sits behind the animal’s neck and bridle.
static func bridle(on: CanvasItem, foot: Vector2, rig: Dictionary) -> void:
	var size:=Vector2(128,112)
	var offset:=Vector2(76 if rig.row%2==0 else 0,0)
	var crop:=Vector2(52,65)
	var unit:float=.5*rig.scale*Pen.Frames.scale(on)
	var point:Vector2=(foot-Vector2(64,90)*unit).round()+offset*unit
	var cell:=Vector2(rig.frame,rig.row)
	on.draw_texture_rect_region(Pen.MULES,Rect2(point,crop*unit),Rect2(cell*size+offset,crop))

static func panniers(on: CanvasItem, s: Dictionary, point: Vector2, person: Dictionary, v: Vector2, step: int, alpha:=-1., animal_index:=0) -> void:
	var saddle:=point+Vector2(-9*signf(v.x),-18-roundf(sin(step*PI*.5)))*Pen.Frames.scale(on)
	var load:=Haul.outside(s,person,false,animal_index)
	var extra:=Haul.outside(s,person,true,animal_index)
	if extra:
		var shift:=transfer(s,person,alpha,true,animal_index) if alpha>=0 else Vector3.ZERO
		travel(on,extra,saddle+Vector2(0,-11),Vector2.RIGHT,shift)
	if load:travel(on,load,saddle,Vector2.RIGHT,transfer(s,person,alpha,false,animal_index) if alpha>=0 else Vector3.ZERO)

static func team(on: CanvasItem, s: Dictionary, alpha: float, person: Dictionary, p: Vector2,
		v: Vector2, dir: int, step: int, positions: Array, portrait:=false) -> void:
	var n: int = s.culture
	var f := Haul.lift(s,person,alpha,positions.size(),step)
	var gather := Haul.gather(s,person,alpha)
	var load := Haul.goods(s,person) if portrait else Haul.outside(s,person)
	# One carrier holds a parcel in both arms. A crew holds its pole
	# beside the body: stand each of them so that the near hand meets
	# the line of the load.
	var shared := positions.size()>1
	var grip := Porters.hold(dir,f,shared,on)
	var wrists := []
	var order:=range(positions.size())
	order.sort_custom(func(a,b):return positions[a].y<positions[b].y)
	for i in order:
		if not positions[i].is_finite(): continue
		var foot: Vector2 = positions[i].round()
		var slot: int = person.staff[i]%Pen.PORTERS.size()
		var tint := Color.WHITE
		if shared:
			foot.x-=grip.x
		on.draw_line(foot-Vector2(5,0),foot+Vector2(5,0),Color("35253269")*tint,3)
		if not load and f<8:
			var late: bool = not portrait and on.lagging.has(person.id)
			var walking: bool = person.velocity!=0 or gather<1 or late
			var pose := Pen.Pose.WALK if walking else Pen.Pose.IDLE
			var phase := step if person.velocity else (floori((s.tick+alpha)*2.) if late else roundi(4*gather))
			var body := Pen.body(Pen.PORTERS[slot],dir,pose,(phase+2*i)%8)
			Pen.Frames.draw(on,Pen.PEOPLE[n],body,foot,1.0,tint)
			continue
		Porters.laden(on,n,slot,dir,f,shared,foot,tint)
		wrists.append([slot,foot,tint])
	if load:
		var shift:=Vector3.ZERO if portrait else transfer(s,person,alpha)
		# The fingers grip a shared load at y=-7 in their lowest pose.
		# From there it goes down onto its place in the pile, or comes
		# up from it, while the feet stay where they are on the road.
		travel(on,load,p+(Vector2(0,grip.y) if shared else grip),v if shared else across(v),shift,shared)
		# Draw just the near arm over the bark or carrying pole.
		for pair in wrists:
			Porters.arm(on,n,pair[0],dir,f,shared,pair[1],pair[2])
