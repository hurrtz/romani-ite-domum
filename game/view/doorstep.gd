extends RefCounted

# Whoever made a good carries it to the building's flag and sets it down
# there like a carrier: walk, bend, let go, straighten up, walk back.
const Lens=preload("lens.gd")
const Step=preload("../core/doorstep.gd")
const Pen=preload("brush.gd")
const Way=preload("walkway.gd")
const Freight=preload("freight.gd")
const Pack=preload("pack.gd")
const Allies=preload("../core/allies.gd")
# A donkey follows its handler at this distance.
const LEAD:=26.

# The share of the setting down at which the good leaves the hands.
const RELEASE:=.62

static func role(kind:String) -> int:
	return Step.Places.job(kind,Step.seat(kind))

# Inside the house, behind the closed door: waiting there for room at
# the flag, or not yet through the door.
static func indoors(s:Dictionary,b:Dictionary,motion:Dictionary) -> bool:
	return Step.from_door(s,b.kind) and motion.walk<=0.

static func job(town,cell:int,alpha:float) -> Dictionary:
	var b:Dictionary=town.s.sites[cell]
	# A paused workshop still brings out what it has finished.
	var motion:=Step.motion(town.s,cell,alpha,Lens.turn)
	motion.role=role(b.kind)
	motion.visible=not indoors(town.s,b,motion)
	return motion

static func collect(on,objects:Array,cell:int) -> void:
	var b:Dictionary=on.model.s.sites[cell]
	if not b.has("errand") or not on.model.Assignments.ready(b):return
	var motion:=job(on.model,cell,on.fraction)
	if motion.visible:objects.append([motion.pos.y+2.,"doorstep",motion.pos,motion,cell])

# The people of an allied village bring their goods to its flag the same way.
static func visit(on,objects:Array,cell:int,e:Dictionary) -> void:
	var motion:=Allies.motion(cell,e,on.fraction,Lens.turn)
	if not motion.visible:return
	motion.culture=Allies.people(e)
	motion.role=role(Allies.MAKERS[e.errand.good if e.errand.good else on.model.s.freight.get(motion.order,{}).get("good",Allies.last_good(e))])
	var front:=Lens.pos(cell).y+1. if motion.yard else -INF
	objects.append([maxf(motion.pos.y+2.,front),"doorstep",motion.pos,motion,cell])

# The parcel that is still in someone's hands is not yet on the pile.
static func lowering(town,alpha:float) -> Dictionary:
	var held:={}
	for cell in town.s.sites:
		var e:Dictionary=town.s.sites[cell].get("errand",{})
		if e.has("order") and (Step.SET-e.lay+alpha)/Step.SET<RELEASE:held[e.order]=true
	for place in town.s.landmarks.values():
		var e:Dictionary=place.get("errand",{})
		if e.has("order") and (Allies.SET-e.lay+alpha)/Allies.SET<RELEASE:held[e.order]=true
	return held

static func draw(on,motion:Dictionary,cell:int) -> void:
	var s:Dictionary=on.model.s
	var n:int=motion.get("culture",s.culture)
	var id:int=motion.role
	var p:Vector2=motion.pos
	var v:Vector2=motion.toward
	var dir:=Pen.Face.of(v)
	if s.sites.has(cell):on.staff.mark(cell,id,p)
	if motion.good=="mule" or motion.down>0. and s.freight.get(motion.order,{}).get("good")=="mule":
		lead(on,motion)
		return
	on.draw_line(p-Vector2(4,0),p+Vector2(5,0),Color("36233563"),3)
	if motion.down>0.:
		lay_down(on,motion,cell,dir)
		return
	var length:float=Way.span(motion.path)*motion.walk
	var frame:=posmod(floori((length if motion.heading>0 else -length)*8./Way.cycle(n,id)),8) if motion.walking else 0
	if not motion.good:
		Pen.person(on,n,id,dir,Pen.Pose.WALK if motion.walking else Pen.Pose.IDLE,frame,p)
		return
	Pen.person(on,n,id,dir,Pen.Pose.LADEN,frame,p)
	Pen.cargo(on,n,motion.good,p,v,frame,id)

static func lay_down(on,motion:Dictionary,cell:int,dir:int) -> void:
	var s:Dictionary=on.model.s
	var n:int=motion.get("culture",s.culture)
	var id:int=motion.role
	var p:Vector2=motion.pos
	var t:float=motion.down
	# The four low poses of the working sheet: down, let go and up again.
	var held:bool=t<RELEASE and s.freight.has(motion.order)
	var bend:=clampi(floori(t*5.),0,4)
	var standing:=bend==0
	var pose:int=Pen.Pose.LADEN if standing else Pen.Pose.STRIKE
	var frame:int=[0,4,5,5,6][bend]
	Pen.person(on,n,id,dir,pose,frame,p)
	if not held:return
	var q:Dictionary=s.freight[motion.order]
	if not q.has("slot"):return
	var spot:=Freight.resting(on,lift(Freight.place(q.path[q.cursor],q.slot)))
	var from:=Pen.in_hands(on,n,p,motion.toward,0,id)
	var u:=smoothstep(0.,1.,t/RELEASE)
	Pen.parcel(on,q.good,from.lerp(spot,u))

static func lift(p:Vector2) -> Vector3:
	return Vector3(p.x,p.y,1.)

# A donkey walks on a rein behind the person who trained it and goes to
# stand in its place at the flag.
static func lead(on,motion:Dictionary) -> void:
	var s:Dictionary=on.model.s
	var p:Vector2=motion.pos
	var v:Vector2=motion.toward
	var span:=Way.span(motion.path)
	var behind:float=span*motion.walk-LEAD
	var foot:Vector2=Way.along(motion.path,behind/span) if behind>0. else motion.path[0]+v.normalized()*behind
	var beat:=posmod(floori(span*motion.walk*8./Pack.cycle(true)),8) if motion.walking else 0
	if motion.down>0.:
		var q:Dictionary=s.freight[motion.order]
		if q.has("slot"):
			var spot:=Freight.resting(on,lift(Freight.place(q.path[q.cursor],q.slot)))+Vector2(0,7)
			foot=foot.lerp(spot,smoothstep(0.,1.,motion.down/RELEASE))
			beat=posmod(floori(motion.down*16.),8)
	var dir:=Pen.Face.of(v)
	var step:=posmod(floori(span*motion.walk*8./Way.cycle(s.culture,motion.role)),8) if motion.walking else 0
	var rig:=Pack.rig(s,0,Pack.turn(v),0,beat if motion.walking or motion.down>0. else 8,1,true,false)
	rig.sheet=Pen.PEOPLE[s.culture]
	rig.id=Pen.body(motion.role,dir,Pen.Pose.LADEN,step)
	rig.hand=Pen.palm(s.culture,motion.role,dir,step)
	var held:bool=motion.down<RELEASE
	if held and foot.y<=p.y:Pen.mover(on,Pen.MULES,rig.row,rig.frame,foot,rig.scale)
	Pack.draw_driver(on,p,rig)
	if held:
		if foot.y>p.y:Pen.mover(on,Pen.MULES,rig.row,rig.frame,foot,rig.scale)
		Pack.tether(on,p,foot,rig)
