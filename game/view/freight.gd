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

static func parcel(on: CanvasItem, good: String, point: Vector2, axis:=Vector2.RIGHT) -> void:
	if good in LOADS:
		Pen.Frames.draw(on,CARGO,frame(good,axis),point)
	elif good=="mule":
		Pen.mover(on,Pen.MULES,0,8,point+Vector2(0,7),.68)
	else:
		Pen.icon(on,good,point,14)

# Two stacks at the foot of the flag. Keep the bottom row fixed even
# when the person collecting the top parcel is still on the way.
static func rack(slot: int) -> Vector2:
	var tier:=floori(slot/2.)
	return Vector2(34 if slot%2 else -34,14-11*tier)

# Timber battens keep a pile of mixed goods off wet ground. Leave a
# single good loose and only show the occupied part of a rack.
static func battens(on:CanvasItem, origin:Vector2, occupied:Array) -> void:
	for side in 2:
		var high:=-1
		for i in occupied:
			if i%2==side:high=maxi(i,high)
		if high<2:continue
		var bottom:=origin+rack(side)+Vector2(1,6)
		var top:=origin+rack(high)+Vector2(-1,5)
		on.draw_line(bottom-Vector2(19,1),bottom+Vector2(21,1),Color("2d202c64"),7)
		for x in [-16,16]:
			var foot:=bottom+Vector2(x,1)
			var head:=Vector2(foot.x,top.y-3)
			on.draw_line(foot,head,Color("3c2631"),3)
			on.draw_line(foot-Vector2(0,1),head,Color("ae6340"),1)
			on.draw_line(head-Vector2(1,0),head+Vector2(1,0),Color("f4b65b"),1)
		for i in range(side,high+1,2):
			if i not in occupied:continue
			var y:=origin.y+rack(i).y+5
			var a:=Vector2(bottom.x-19,y)
			var b:=Vector2(bottom.x+19,y)
			on.draw_line(a,b,Color("492c29"),3)
			on.draw_line(a,b,Color("c08443"),1.5)
			on.draw_line(a+Vector2(1,-1),b-Vector2(2,1),Color("e7b671"),1)

static func place(cell: int, slot: int) -> Vector2:
	return Haul.G.pos(cell)+rack(slot)

# Close the last part of the walk with feet on either side of the
# shelf. A passed order still names the place while its crew lets go.
static func slot(s:Dictionary,p:Dictionary,pickup:bool,index:=0) -> int:
	if p.job>=0:
		var id:int=p.extra if index else p.job
		if id<0:return -1
		var q:Dictionary=s.freight[id]
		if pickup:return q.get("lift",q.get("slot",-1))
		return q.get("berth",-1) if p.loaded and not (p.wait and p.velocity) else -1
	if Haul.finished(s,p) and index<p.receipt.loads.size():
		var item:Dictionary=p.receipt.loads[index]
		if pickup:return item.get("lift",-1)
		return item.get("berth",s.freight.get(item.order,{}).get("slot",-1))
	return -1

# A stacked pair travels together. For two separate piles, stay by
# the first for one lift, cross the flag and stop for the other.
static func rack_walk(s:Dictionary,p:Dictionary,alpha:float) -> float:
	if not p.mule:return 0.
	var gap:=0
	var age:=0.
	if p.loaded:
		gap=Relay.loading_gap(s,p)
		age=gap+1-p.wait+alpha
	elif Haul.finished(s,p):
		gap=Relay.unloading_gap(p.receipt)
		age=s.tick-p.receipt.tick+alpha
	return clampf((age-2.)/(gap-1.),0.,1.) if gap>1 else 0.

static func landing(s:Dictionary,p:Dictionary,alpha:float,cell:int,first:int,pickup:bool) -> Vector2:
	var point:=place(cell,first)
	if not p.mule:return point
	var second:=slot(s,p,pickup,1)
	if not Relay.FlagStore.interval(first,second):return point
	var progress:=rack_walk(s,p,alpha)
	if pickup and not p.loaded:progress=1. if p.job<0 else 0.
	if not pickup and p.loaded:progress=0.
	return point.lerp(place(cell,second),progress)

# Carry the real parcel down onto the rack and back up from there.
# The transfer record never owns another unit of inventory.
static func transfer(s: Dictionary, p: Dictionary, alpha: float, second:=false) -> Vector3:
	if p.loaded:
		var q:Dictionary=s.freight[p.extra if second else p.job]
		if not q.has("lift") or (not p.wait and p.velocity):return Vector3.ZERO
		var point:=place(q.path[q.cursor],q.lift)
		var count:=Relay.hands(s,p)
		var delay:=0 if second else Relay.loading_gap(s,p)
		var t:=smoothstep(1.,count+1.,count+delay-p.wait+alpha)
		return Vector3(point.x,point.y,1.-t)
	if Haul.finished(s,p):
		var id:int=p.receipt.loads[int(second)].order
		if Haul.lowering(s,p,id):
			var q:Dictionary=s.freight[id]
			var point:=place(q.path[q.cursor],q.slot)
			var delay:=Relay.unloading_gap(p.receipt) if second else 0
			var t:=smoothstep(1.,2.,s.tick-p.receipt.tick+alpha-delay)
			return Vector3(point.x,point.y,t)
	return Vector3.ZERO

static func travel(on: CanvasItem, good: String, point: Vector2, axis: Vector2, shift:Vector3) -> void:
	if shift.z:
		point=point.lerp(Vector2(shift.x,shift.y),shift.z)
		var tilt:=fposmod(axis.angle()+PI*.5,PI)-PI*.5
		axis=Vector2.from_angle(tilt*(1.-shift.z))
	parcel(on,good,point,axis)

# The pack sits behind the animal’s neck and bridle.
static func bridle(on: CanvasItem, foot: Vector2, rig: Dictionary) -> void:
	var size:=Vector2(128,112)
	var offset:=Vector2(76 if rig.row%2==0 else 0,0)
	var crop:=Vector2(52,65)
	var unit:float=.5*rig.scale*Pen.Frames.scale(on)
	var point:Vector2=(foot-Vector2(64,90)*unit).round()+offset*unit
	var cell:=Vector2(rig.frame,rig.row)
	on.draw_texture_rect_region(Pen.MULES,Rect2(point,crop*unit),Rect2(cell*size+offset,crop))

static func panniers(on: CanvasItem, s: Dictionary, point: Vector2, person: Dictionary, v: Vector2, step: int, alpha:=-1.) -> void:
	var saddle:=point+Vector2(-9*signf(v.x),-18-roundf(sin(step*PI*.5)))*Pen.Frames.scale(on)
	var load:=Haul.outside(s,person)
	var extra:=Haul.outside(s,person,true)
	if extra:
		var shift:=transfer(s,person,alpha,true) if alpha>=0 else Vector3.ZERO
		travel(on,extra,saddle+Vector2(0,-11),Vector2.RIGHT,shift)
	if load:travel(on,load,saddle,Vector2.RIGHT,transfer(s,person,alpha) if alpha>=0 else Vector3.ZERO)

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
			var walking: bool = person.velocity!=0 or gather<1
			var pose := Pen.Pose.WALK if walking else Pen.Pose.IDLE
			var phase := step if person.velocity else roundi(4*gather)
			var body := Pen.body(Pen.PORTERS[slot],dir,pose,(phase+2*i)%8)
			Pen.Frames.draw(on,Pen.PEOPLE[n],body,foot,1.0,tint)
			continue
		Porters.laden(on,n,slot,dir,f,shared,foot,tint)
		wrists.append([slot,foot,tint])
	if load:
		var shift:=Vector3.ZERO if portrait else transfer(s,person,alpha)
		# The fingers grip a shared load at y=-7 in their lowest pose.
		# Keep it in the fingers until then. Only the grounded one is
		# drawn while the next team finishes its empty approach.
		if shift.z>=1.:parcel(on,load,Vector2(shift.x,shift.y))
		else:parcel(on,load,p+(Vector2(0,grip.y) if shared else grip),v)
		# Draw just the near arm over the bark or carrying pole.
		for pair in wrists:
			Porters.arm(on,n,pair[0],dir,f,shared,pair[1],pair[2])
