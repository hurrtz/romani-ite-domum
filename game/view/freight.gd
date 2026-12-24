extends RefCounted

const Relay = preload("../core/relay.gd")
const Haul = preload("hauling.gd")
const Pen = preload("brush.gd")
const Porters = preload("porters.gd")
const CARGO = preload("../art/freight_atlas.gd")
const LOADS := ["log","board","stone","ore","furniture","glass","clay","sand"]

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

static func parcel(on: CanvasItem, good: String, point: Vector2, axis:=Vector2.RIGHT, shared:=false, step_y:=0.) -> void:
	# Only a team already carrying a pole in a legacy save needs its
	# directional artwork. Modern carriers and packs use the flag sprite.
	if shared and good in LOADS:
		Pen.Frames.draw(on,CARGO,frame(good,axis),point)
	elif good=="mule":
		Pen.mover(on,Pen.MULES,0,8,point+Vector2(0,7),.68)
	else:
		Pen.parcel(on,good,point,-INF,step_y)

# One pile in the middle of the flag's plot. Each of the eight places
# is a spot on the ground, so nothing hangs in the air when a neighbour
# is taken away and nothing moves when another arrives. The pile fills
# from its middle outwards in three short rows.
const PILE := Vector2(2,5)
const SPOTS := [Vector2(-7,0),Vector2(7,0),Vector2(0,8),Vector2(0,-8),
	Vector2(-14,8),Vector2(14,8),Vector2(-14,-8),Vector2(14,-8),
	Vector2(0,-15)]
# Stand here when no parcel is booked at this end.
const REACH := 24.
# So far behind the place of its load a donkey stops.
const FLANK := 5.
static func rack(slot: int) -> Vector2:
	return PILE+SPOTS[slot]

static func place(cell: int, slot: int) -> Vector2:
	return Haul.Lens.pos(cell)+rack(slot)

# Close the last part of the walk with feet on either side of the
# shelf. A passed order still names the place while its crew lets go.
static func slot(s:Dictionary,p:Dictionary,pickup:bool,index:=0) -> int:
	if p.job>=0:
		var id:int=p.job
		if index:
			var orders:=Relay.FlagStore.manifest(p)
			id=orders[index] if index<orders.size() else -1
		if id<0:return -1
		var q:Dictionary=s.freight[id]
		if pickup:return q.get("lift",q.get("slot",-1))
		return q.get("berth",-1)
	if Haul.finished(s,p) and index<p.receipt.loads.size():
		var item:Dictionary=p.receipt.loads[index]
		if pickup:return item.get("lift",-1)
		return item.get("berth",s.freight.get(item.order,{}).get("slot",-1))
	return -1

# Stand on the road's side of the pile, where the hands in the low pose
# meet the assigned spot, to lift a load as well as to set one down.
static func footing(s:Dictionary,p:Dictionary,cell:int,road:int,shared:bool) -> Vector2:
	var pickup:bool=(Haul.track(p).front()==cell)==p.forward
	var i:=slot(s,p,pickup)
	if i<0:return Vector2.INF
	var axis:=Haul.Lens.pos(road)-Haul.Lens.pos(cell)
	if not Haul.hands(s,p):
		# A donkey on its own stops beside the place, or between the two
		# places of a double load, with the packs straight above them.
		var other:=slot(s,p,pickup,1)
		var spot:=rack(i) if other<0 else rack(i).lerp(rack(other),.5)
		return spot+axis.normalized()*FLANK+Vector2(0,-3)
	var grip:=Porters.hold(Pen.Face.of(-axis),11,shared)
	return rack(i)-Vector2(0. if shared else grip.x,grip.y)

# Carry the real parcel down onto the pile and back up from there.
# The transfer record never owns another unit of inventory. z says how far
# the load has got to its place: nobody lets go of it before, so for people
# it is either in their hands or lying there (set_down), and a pack drops
# down the donkey's flank or is heaved up in a sixth of a second.
static func transfer(s: Dictionary, p: Dictionary, alpha: float, second:=false, animal_index:=0) -> Vector3:
	var index:=2*animal_index+int(second)
	if p.loaded:
		var q:Dictionary=s.freight[Relay.FlagStore.manifest(p)[index]]
		if not q.has("lift") or not Haul.at_pickup(p):return Vector3.ZERO
		var point:=place(q.path[q.cursor],q.lift)
		var count:=maxi(1,Relay.hands(s,p))
		var delay:=0 if second else Relay.loading_gap(s,p)
		var since:float=count+delay-p.wait+alpha
		if not Haul.hands(s,p):
			var left:=1.-clampf((since-.3)/.5,0.,1.)
			return Vector3(point.x,point.y,left*left)
		var t:=smoothstep(0.,count,since)
		return Vector3(point.x,point.y,1.-t)
	if Haul.finished(s,p):
		var id:int=p.receipt.loads[index].order
		if Haul.lowering(s,p,id):
			var q:Dictionary=s.freight[id]
			var point:=place(q.path[q.cursor],q.slot)
			var delay:=Relay.unloading_gap(p.receipt) if second else 0
			var since:float=s.tick-p.receipt.tick+alpha-delay
			if not Haul.hands(s,p):
				var fall:=clampf((since-.3)/.5,0.,1.)
				return Vector3(point.x,point.y,fall*fall)
			return Vector3(point.x,point.y,smoothstep(.5,1.,since))
	return Vector3.ZERO

# A person facing the viewer holds the bundle across their chest.
# Let it tilt with a diagonal road without standing it on end. At
# (±2,±1) the slope is exactly ±1/2, just as on the island.
static func across(v:Vector2) -> Vector2:
	var unit:=v.normalized()
	return Vector2(1.,1.25*unit.x*unit.y)

# On a hillside the resting place is projected from the flag. The
# hands or saddle may be slightly higher or lower on the same plot.
static func resting(on:CanvasItem,shift:Vector3) -> Vector2:
	var spot:=Vector2(shift.x,shift.y)
	var cell:=Haul.Lens.pick(spot)
	return spot+Haul.Lens.ground(on.model.s,cell)-Haul.Lens.pos(cell)-Pen.Frames.offset(on)

# Goods never float (owner, 2026-12-23): they are in somebody's hands until
# these touch the ground in the lowest pose, and from then on in their place.
static func set_down(on:CanvasItem,held:Vector2,shift:Vector3,f:int) -> Vector2:
	return resting(on,shift) if f>=11 and shift.z>0. else held

# A pack drops off the saddle to its place right beside the animal. One that
# belongs farther away lies there at once.
static func basket(on: CanvasItem, good: String, saddle: Vector2, shift:Vector3) -> void:
	var point:=saddle
	if shift.z:
		var end:=resting(on,shift)
		if absf(end.x-saddle.x)>FALL:point=end if shift.z>.5 else saddle
		else:point=saddle.lerp(end,shift.z)
	parcel(on,good,point)

# No pack drops farther to the side than this.
const FALL := 13.
# How far below the top of the saddle a load is held by its slings.
const LOAD := 7.
# Two of them lie side by side on it, this far from the middle.
const SPREAD := 2.5
# The pack sits behind the animal’s neck and bridle. Coming towards the
# viewer it is behind the whole head, going away it hides the neck.
static func bridle(on: CanvasItem, foot: Vector2, rig: Dictionary) -> void:
	var size:=Vector2(128,112)
	var offset:=Vector2(76 if rig.row%2==0 else 0,0)
	var crop:=Vector2(52,65)
	if rig.row in [11,15]:return
	if rig.row in [10,14]:
		offset.x=48
		crop=Vector2(32,58)
	var unit:float=.5*rig.scale*Pen.Frames.scale(on)
	var point:Vector2=(foot-Vector2(64,90)*unit).round()+offset*unit
	var cell:=Vector2(rig.frame,rig.row)
	on.draw_texture_rect_region(Pen.MULES,Rect2(point,crop*unit),Rect2(cell*size+offset,crop))

static func panniers(on: CanvasItem, s: Dictionary, point: Vector2, person: Dictionary, rig: Dictionary, alpha:=-1., animal_index:=0) -> void:
	var saddle:Vector2=point+Vector2(0,LOAD)*rig.scale*Pen.Frames.scale(on)
	var load:=Haul.outside(s,person,false,animal_index)
	var extra:=Haul.outside(s,person,true,animal_index)
	if extra:
		var shift:=transfer(s,person,alpha,true,animal_index) if alpha>=0 else Vector3.ZERO
		basket(on,extra,saddle+Vector2(-SPREAD,-7),shift)
	if load:basket(on,load,saddle+Vector2(SPREAD,-5),transfer(s,person,alpha,false,animal_index) if alpha>=0 else Vector3.ZERO)
	# With pack saddles one more lies across the two (core/research.gd).
	if animal_index or person.get("train",[]):return
	var top:=Haul.outside(s,person,false,1)
	if top:basket(on,top,saddle+Vector2(0,-12),transfer(s,person,alpha,false,1) if alpha>=0 else Vector3.ZERO)

# Somebody in the dress of a trade brings a good to the flag in both arms,
# as a carrier does. Steps 8 to 11 set it down on its place: x and y, and how
# far it has got there.
static func bring(on:CanvasItem,culture:int,role:int,good:String,p:Vector2,dir:int,f:int,place:=Vector3.ZERO) -> void:
	var foot:=p.round()
	var correction:=Porters.road_offset(on,f,foot)
	if correction:Pen.Frames.transform(on,correction)
	Pen.Frames.draw(on,Pen.sheet(culture,role),Pen.bearer(role,dir,f),foot)
	var point:=Porters.parcel_at(on,culture,0,dir,f,p)
	if f>=11 and place.z>0.:point=Vector2(place.x,place.y)
	parcel(on,good,point,across(Pen.Face.vector(dir)),false,Porters.step_y(on,f))
	Pen.Frames.draw(on,Pen.SLEEVES,(culture*Pen.Dress.BASE.size()+role-Pen.RESIDENTS)*96+dir*12+f,foot)
	if correction:Pen.Frames.transform(on,Vector2.ZERO)

static func team(on: CanvasItem, s: Dictionary, alpha: float, person: Dictionary, p: Vector2,
		v: Vector2, dir: int, step: int, positions: Array, portrait:=false) -> void:
	var n: int = s.culture
	var f := Haul.lift(s,person,alpha,positions.size(),step)
	var load := Haul.goods(s,person) if portrait else Haul.outside(s,person)
	# One carrier holds a parcel in both arms. A crew holds its pole
	# beside the body: stand each of them so that the near hand meets
	# the line of the load.
	var shared := positions.size()>1
	var grip := Porters.hold(dir,f,true,on) if shared else Vector2.ZERO
	var wrists := []
	var correction:=Vector2.ZERO
	var order:=range(positions.size())
	order.sort_custom(func(a,b):return positions[a].y<positions[b].y)
	for i in order:
		if not positions[i].is_finite(): continue
		var foot: Vector2 = positions[i].round()
		var slot: int = person.staff[i]%Pen.PORTERS.size()
		var tint := Color.WHITE
		if shared:
			foot.x-=grip.x
		Pen.shade(on,foot,1.,tint)
		if not load and f<8:
			var late: bool = not portrait and on.lagging.has(person.id)
			var walking: bool = person.velocity!=0 or late
			var pose := Pen.Pose.WALK if walking else Pen.Pose.IDLE
			var phase := step if person.velocity else (floori((s.tick+alpha)*2.) if late else 0)
			Pen.person(on,n,Pen.PORTERS[slot],dir,pose,(phase+2*i)%8,foot)
			continue
		if not shared and not portrait:
			correction=Porters.road_offset(on,f,foot)
			if correction:Pen.Frames.transform(on,correction)
		Porters.laden(on,n,slot,dir,f,shared,foot,tint)
		wrists.append([slot,foot,tint])
	if load:
		var shift:=Vector3.ZERO if portrait else transfer(s,person,alpha)
		# Follow the hands all the way down. There is no separate
		# horizontal tween from an arbitrary point on the road.
		var lead:int=person.staff[0]%Pen.PORTERS.size()
		var point:=p+Vector2(0,grip.y) if shared else Porters.parcel_at(on,n,lead,dir,f,p)
		var step_y:=0. if shared else Porters.step_y(on,f)
		if shift.z:point=set_down(on,point,shift,f)
		parcel(on,load,point,v if shared else across(v),shared,step_y)
		# Draw just the near arm over the bark or carrying pole.
		for pair in wrists:
			Porters.arm(on,n,pair[0],dir,f,shared,pair[1],pair[2])
	if correction:Pen.Frames.transform(on,Vector2.ZERO)
