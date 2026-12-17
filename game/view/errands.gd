extends RefCounted

const G=preload("../core/grid.gd")
const Residents=preload("../core/residents.gd")
const Pen=preload("brush.gd")
const Outfit=preload("outfit.gd")
const Workers=preload("workers.gd")
const Brigade=preload("brigade.gd")
const Workshop=preload("workshop.gd")
const Harvest=Workshop.Harvest
const Colleagues=Workshop.Colleagues
const March=preload("march.gd")
const Doors=preload("doors.gd")
const Pack=preload("pack.gd")
const Breaks=preload("breaks.gd")
const OUTDOORS := {"farm":7,"fold":4,"lodge":6,"forester":21,"hunter":15,"store":15,"quarry":10,"pier":1}
const PLACES := [Vector2(9,-8),Vector2(-33,-9),Vector2(33,-9)]
# Leave room between the hitching rails and the eight parcel places.
const HITCH := [Vector2(37,-14),Vector2(-19,-16),Vector2(-8,2),Vector2(1,7)]
const HANDLER := [0,0,1,2]

static func care(s: Dictionary, person: Dictionary, alpha: float) -> Dictionary:
	if person.phase!="ready" or person.duty!="flag": return {}
	for animal in s.mules:
		var j: int=animal.id%HITCH.size()
		if HANDLER[j]!=person.seat: continue
		var act:=Pack.stroke(s,person,animal,alpha)
		if act>=0:
			var offset: Vector2=PLACES[person.seat]-HITCH[j]
			return {"animal":animal,"offset":offset,"rig":Pack.tend(s,person,animal,offset,act)}
	return {}

static func role(kind: String, i: int, team: int) -> int:
	if team!=Workers.SHOP:
		return Brigade.CAST[Brigade.seat(Residents.Trades.Plans.crew(kind),i)]
	if i:
		return Colleagues.ROLES[kind][i-1]
	if kind in Harvest.JOBS:
		return Harvest.ROLES[Harvest.JOBS.find(kind)]
	return Workshop.ROLE.get(kind,OUTDOORS.get(kind,-1))

static func team(p: Dictionary) -> int:
	if p.duty=="shop": return Workers.SHOP
	return Workers.RETURN if p.phase=="back" else Workers.BUILD

static func station(s: Dictionary,p: Dictionary) -> Vector2:
	if p.duty=="flag":
		return PLACES[p.seat]
	if p.duty=="build":
		var index:=Brigade.seat(Residents.Trades.Plans.crew(p.kind),p.seat)
		return Brigade.post(Brigade.size_of(p.kind,s.culture),index)
	if p.kind in Residents.Trades.JOBS:
		return Colleagues.waiting(p.kind,role(p.kind,p.seat,Workers.SHOP),p.seat)
	if p.kind=="farm": return Vector2(0,14)
	if p.kind=="fold": return Vector2(-9,8)
	if p.kind=="store": return Vector2(-13,15)
	return gate(s,p.site)

static func gate(s: Dictionary, cell: int, seat:=0) -> Vector2:
	var b: Dictionary=s.sites.get(cell,{})
	if b.is_empty() or not b.ready or not Doors.list(s.culture,b.kind):
		return Vector2(2,17)
	return Doors.threshold(s.culture,b.kind,seat)

static func stop(s: Dictionary, p: Dictionary, cell: int, road:=-1) -> Vector2:
	# Hand the last load in from the street side. Line up to return to
	# the post on that same street, even when delivering to one's home.
	if road>=0 and s.sites.has(cell) and (p.phase in ["carry","post"] or p.get("reversing")=="post"):
		var direction:=(G.pos(road)-G.pos(cell)).normalized()
		var back:float=52. if p.home==G.HOME else (23.+14.*p.seat)
		return direction*back
	if p.home==cell:
		return gate(s,cell,p.id%2)
	if p.site==cell:
		return HITCH[p.id%4] if p.home==G.HOME else station(s,p)
	if cell==G.HOME: return gate(s,cell)
	if s.sites.has(cell):
		return gate(s,cell)
	if p.home==G.HOME: return HITCH[p.id%4]
	return PLACES[p.seat%3]

# Use the actual door and the assigned stool or post at opposite ends.
# A small lateral offset keeps departures and returning people distinct.
static func point(s: Dictionary, p: Dictionary, u: float) -> Vector2:
	var path: Array=p.path
	var turn:=March.sample(path,u)
	var from:=stop(s,p,path.front(),path[1])
	var to:=stop(s,p,path.back(),path[-2])
	var remaining: float=path.size()-1-u
	var reach:=minf(.82,(path.size()-1)*.5)
	var w:=smoothstep(0,reach,u)
	var end:=smoothstep(0,reach,remaining)
	var side: float=-6.5+(p.id%4)*4.5
	if p.phase=="post" or p.get("reversing")=="post":
		side=5.0+p.id%3*3.0
	if p.has("reversing"): side=-side
	var offset:=turn.y*side
	return turn.origin+offset.lerp(from,1.0-w).lerp(to,1.0-end)

static func locate(s: Dictionary, p: Dictionary, alpha: float) -> Vector2:
	if p.phase=="collect": return G.pos(G.HOME)+gate(s,G.HOME)
	if p.phase=="idle": return G.pos(p.home)+stop(s,p,p.home)
	if p.path.is_empty(): return G.pos(p.site)+stop(s,p,p.site)
	var u:=Residents.distance(s,p,alpha,1.7 if p.home==G.HOME else Residents.PACE)
	return point(s,p,u)

static func open_gate(on, cell: int, seat: int, level: float) -> void:
	if level<=0.:return
	var s: Dictionary=on.model.s
	var b: Dictionary=s.sites.get(cell,{})
	if b.is_empty() or not b.ready or not Doors.list(s.culture,b.kind): return
	var key:=Vector2i(cell,Doors.place(s.culture,b.kind,seat).z)
	on.arrivals[key]=maxf(level,on.arrivals.get(key,0.0))

static func collect(on, items: Array) -> void:
	var s: Dictionary=on.model.s
	var alpha: float=on.fraction
	var in_care:={}
	for p in s.people.values()+s.mules:
		var animal: bool=p.home==G.HOME
		if p.phase in ["carry","watch","idle"] or p.since>s.tick:
			continue
		if p.phase=="ready" and not animal and p.duty!="flag":
			if p.role!=Residents.Trades.WATCH: continue
		if animal and in_care.has(p.id): continue
		var loc:=locate(s,p,alpha)
		if not on.visible_area.has_point(loc): continue
		var facing: int=p.id%2
		var beat:=floori((s.tick+alpha)*.32+p.id)%8
		var walking: bool=not p.path.is_empty()
		var z:=loc.y+3.
		if walking:
			var u:=Residents.distance(s,p,alpha,1.7 if animal else Residents.PACE)
			var remaining: float=p.path.size()-1-u
			var stride:=point(s,p,u+.02)-point(s,p,u-.02)
			facing=Brigade.facing(stride)
			beat=floori(u*(8 if animal else 12))%8
			for i in [0,-1]:
				var end: int=p.path[i]
				var d:=u if i==0 else remaining
				if d>=1.05: continue
				if end==p.home or end==G.HOME:
					open_gate(on,end,p.id%2 if end==p.home else 0,1.0-smoothstep(.35,1.04,d))
				if s.sites.has(end):
					z=maxf(z,G.pos(end).y+23)
		elif p.phase=="collect":
			open_gate(on,G.HOME,0,1.0)
			facing=1
			z=maxf(z,G.pos(G.HOME).y+23)
		if animal:
			items.append([z,"pack",loc,p,facing,beat])
			continue
		if p.duty!="flag":
			var key:=Vector3i(p.site,role(p.kind,p.seat,team(p)),team(p))
			if p.phase!="back" or p.duty=="build":
				on.staff.feet[key]=loc
				if key==on.staff.selected: z=10000.
			if on.focus==p.site and loc.distance_to(G.pos(p.site))<136: z+=138.
		on.walkers[p.id]=loc
		var touch:=care(s,p,alpha)
		if touch:
			in_care[touch.animal.id]=true
			items.append([z,"tend",loc,p,touch])
		else:
			items.append([z,"resident",loc,p,facing,beat])

static func draw(on, item: Array) -> void:
	var s: Dictionary=on.model.s
	var loc: Vector2=item[2]
	var p: Dictionary=item[3]
	if item[1]=="tend":
		var touch: Dictionary=item[4]
		var foot: Vector2=loc-touch.offset
		var rig: Dictionary=touch.rig
		Pen.mover(on,Pen.MULES,rig.row,rig.frame,foot,rig.scale)
		Pack.draw_driver(on,loc,rig)
		Pack.tether(on,loc,foot,rig)
		return
	var dir: int=item[4]
	var beat: int=item[5]
	var walking: bool=not p.path.is_empty()
	if p.home==G.HOME:
		Pen.mover(on,Pen.MULES,dir+4*int(p.tack),beat+8*int(not walking),loc,.84)
		return
	var model: int=Pen.PORTERS[p.id%Pen.PORTERS.size()]
	var porter: bool=p.duty=="flag"
	if not porter and (p.tool or p.role==Residents.Trades.WATER):
		model=role(p.kind,p.seat,team(p))
	on.draw_line(loc-Vector2(7,0),loc+Vector2(7,0),Color("35243370"),4)
	if porter and not walking:
		var stage:=Breaks.action(s,p,on.fraction)
		if stage>=0:
			Breaks.draw(on,s.culture,p.id,loc,dir==1,stage)
			return
	var pose:=Pen.Pose.WALK if walking else (Pen.Pose.STIR if p.phase=="collect" else Pen.Pose.IDLE)
	if p.tool and not porter and walking:
		pose=Pen.Pose.LADEN
	Pen.person(on,s.culture,model,dir,pose,beat,loc)
	if pose==Pen.Pose.LADEN:
		Outfit.carry(on,s.culture,model,dir,beat,p.tool,loc)
