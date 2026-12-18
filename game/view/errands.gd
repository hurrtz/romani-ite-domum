extends RefCounted

const Patrol=preload("../core/patrol.gd")
const Relief=preload("../core/relief.gd")
const G=preload("../core/grid.gd")
const Residents=preload("../core/residents.gd")
const Berths=Residents.Berths
const Pen=preload("brush.gd")
const Outfit=preload("outfit.gd")
const Workers=preload("workers.gd")
const Brigade=preload("brigade.gd")
const Workshop=preload("workshop.gd")
const Harvest=Workshop.Harvest
const Colleagues=Workshop.Colleagues
const Way=preload("walkway.gd")
const Doors=preload("doors.gd")
const Pack=preload("pack.gd")
const Breaks=preload("breaks.gd")
const OUTDOORS := {"farm":7,"fold":4,"lodge":6,"forester":21,"lookout":15,"hunter":15,"store":15,"quarry":10,"pier":1}
const PLACES := [Vector2(1,-6),Vector2(-40,-7),Vector2(41,-7)]
# Leave room between the hitching rails and the eight parcel places.
# A mule stands within the smaller reach of whoever tends it from PLACES.
const HITCH := [Vector2(22,-10.5),Vector2(-20,-12),Vector2(-19,-2.5),Vector2(20,-2.5)]
const HANDLER := [0,0,1,2]
const APPROACH:=Way.JOIN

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
	if p.duty in ["shop","field"]: return Workers.SHOP
	return Workers.RETURN if p.phase=="back" else Workers.BUILD

static func station(s: Dictionary,p: Dictionary) -> Vector2:
	if p.duty=="field":return Vector2.ZERO
	if p.duty=="flag":
		return PLACES[p.seat]
	if p.duty=="build":
		var index:=Brigade.seat(Residents.Trades.Plans.crew(p.kind),p.seat)
		return Brigade.post(Brigade.size_of(p.kind,s.culture),index)
	if p.phase=="ready" and Residents.Field.TASK.has(p.kind):
		var b:Dictionary=s.sites[p.site]
		var key:String=Residents.Field.TASK[p.kind]
		if b.has(key):return Residents.Field.motion(s,p.kind,b[key],b.progress).pos-G.pos(p.site)
	if p.kind in Residents.Trades.JOBS or p.kind in Workshop.Craft.YARDS:
		return Colleagues.waiting(p.kind,role(p.kind,p.seat,Workers.SHOP),p.seat,s,p.site,p.get("work_at",0.))
	if p.kind=="fold": return Vector2(-9,8)
	if p.kind=="store": return Vector2(-13,15)
	return Doors.entry(s,p.site)

static func stop(s: Dictionary, p: Dictionary, cell: int, road:=-1) -> Vector2:
	# Hand the last load in from the street side. Line up to return to
	# the post on that same street, even when delivering to one's home.
	if road>=0 and s.sites.has(cell) and (p.phase in ["carry","post"] or p.get("reversing")=="post"):
		var sill:=Doors.entry(s,cell)
		var walk:=G.pos(road)-G.pos(cell)-sill
		var distance:=walk.length()
		if G.hall(s,p.home):return sill+walk.normalized()*maxf(0.,distance-16.)
		return sill+walk.normalized()*minf(5.+11.*p.seat,distance*.88)
	if p.home==cell:
		return Doors.entry(s,cell)
	if p.site==cell:
		return HITCH[p.id%4] if G.hall(s,p.home) else station(s,p)
	if cell==G.HOME: return Doors.entry(s,cell)
	if s.sites.has(cell):
		return Doors.entry(s,cell)
	if G.hall(s,p.home): return HITCH[p.id%4]
	return PLACES[p.seat%3]

# The ordinary road ends at the flag. On the shared last leg, walk
# through the one entrance to the jetty or a paused job in the woods.
static func last_leg(s:Dictionary,p:Dictionary,approach:float,gate:Vector2,flag:Vector2) -> Vector2:
	var path:=Residents.Field.path(s,p) if p.has("outing") else Berths.path(s,p.site,p.seat,gate)
	var first:=flag.distance_to(path[0])
	var span:=Way.span(path)
	var delay:=Way.HOLD*Way.DISTANCE_PER_TICK
	var walk:=(first+span+delay)*(1.-clampf(approach,0.,1.))
	if walk<first:return flag.lerp(path[0],walk/first)
	if span<=.00001 or walk<=first+delay:return path[0]
	return Way.along(path,(walk-first-delay)/span)

# Use the actual door and the assigned stool or post at opposite ends.
# A small lateral offset keeps departures and returning people distinct.
static func point(s: Dictionary, p: Dictionary, u: float) -> Vector2:
	var path: Array=p.path
	var remaining: float=path.size()-1-u
	var shoulder:float=3.+p.id%3
	if p.has("reversing"):shoulder=-shoulder
	# Only the first and last approach can use a door, rail or work
	# station. Do not look up either end in the middle of a street.
	if u>=APPROACH and remaining>=APPROACH:
		return Way.street(path,u,Vector2.ZERO,Vector2.ZERO,shoulder)
	var from:=stop(s,p,path.front(),path[1]) if u<APPROACH else Vector2.ZERO
	var to:=stop(s,p,path.back(),path[-2]) if remaining<APPROACH else Vector2.ZERO
	# On the last part of a shift change use the yard, starting at
	# its one street entrance and going round to the assigned station.
	var leaving:bool=u<APPROACH and path.front()==p.site
	var arriving:bool=remaining<APPROACH and path.back()==p.site
	if (leaving or arriving) and not G.hall(s,p.home) and p.duty!="flag" and s.sites.has(p.site):
		var d:=u if leaving else remaining
		var gate:=Doors.entry(s,p.site)
		if Residents.outside(p):
			if d<=1.:
				# Keep the rounded flag corner of the connecting street.
				var flag:=Way.street(path,1. if leaving else path.size()-2.,from,to,0.)
				return last_leg(s,p,d,gate,flag)
			shoulder*=smoothstep(1.,APPROACH,d)
		var spot:=from if leaving else to
		var indoor:bool=p.duty=="shop" and s.sites[p.site].ready
		if spot!=gate or indoor:
			if d<.86:
				var steps:=Way.yard(s,p.site,spot)
				var street:=G.pos(p.site)+gate.lerp(G.pos(G.HOME+s.sites[p.site].facing),.86)
				if indoor:
					# Pause at the actual sill in either direction. A rear
					# workshop needs more of the walk for its longer yard.
					var yard:=Way.span(steps)
					var outside:=.64*yard/maxf(.01,yard+street.distance_to(steps[0]))
					if d<outside:return Way.along(steps,1.-d/outside)
					if d<=outside+.22:return steps[0]
					return steps[0].lerp(street,(d-outside-.22)/(.64-outside))
				steps.insert(0,street)
				return Way.along(steps,1.-d/.86)
			if leaving:from=gate
			else:to=gate
			shoulder*=smoothstep(.86,APPROACH,d)
	var rails:=Vector2i(int(not s.sites.has(path.front())),int(not s.sites.has(path.back())))
	return Way.street(path,u,from,to,shoulder,rails)

static func locate(s: Dictionary, p: Dictionary, alpha: float) -> Vector2:
	if p.phase=="collect": return G.pos(p.get("pickup",G.HOME))+Doors.entry(s,p.get("pickup",G.HOME))
	if p.phase=="idle": return G.pos(p.home)+stop(s,p,p.home)
	if p.phase=="ready" and p.get("duty")=="field":return Patrol.motion(s,s.patrols[p.site],alpha)
	if p.path.is_empty(): return G.pos(p.site)+stop(s,p,p.site)
	var u:=Residents.distance(s,p,alpha,1.7 if G.hall(s,p.home) else Residents.PACE)
	return point(s,p,u)

static func collect(on, items: Array) -> void:
	var s: Dictionary=on.model.s
	var alpha: float=on.fraction
	var in_care:={}
	for p in s.people.values()+s.mules:
		var animal: bool=G.hall(s,p.home)
		if p.phase in ["carry","watch","idle"] or p.since>s.tick:
			continue
		if p.phase=="ready" and not animal and p.duty not in ["flag","field"]:
			# A trainee takes the third workshop seat just like the two
			# trainers. Once present the yard owns their only drawing.
			continue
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
				if not s.sites.has(end):continue
				if not animal and p.site==end and Residents.outside(p):
					var here:=G.pos(end)+Doors.entry(s,end)
					Doors.open_gate(on,end,1.-smoothstep(4.,25.,here.distance_to(loc)))
					if d<1.:
						var span:=Residents.approach_ticks(s,p)*Way.DISTANCE_PER_TICK
						beat=floori((d if i==0 else 1.-d)*span*8./38.)%8
						if p.has("outing"):continue
						var pier:Dictionary=Berths.survey(s).docks[end]
						var deck:PackedVector2Array=pier.planks
						if Geometry2D.get_closest_point_to_segment(loc,deck[1],deck[2]).distance_to(loc)<6.:
							z=maxf(z,pier.berth.y+8.)
				else:Doors.open_gate(on,end,1.0-smoothstep(.18,.8,d))
			if not animal and p.duty=="shop" and s.sites.has(p.site) and loc==G.pos(p.site)+Doors.entry(s,p.site):
				Doors.open_gate(on,p.site,1.)
				continue
		elif not animal and p.duty=="field" and p.phase=="ready":
			var trip:Dictionary=s.patrols[p.site]
			facing=Brigade.facing(Patrol.motion(s,trip,alpha+.05)-loc)
			beat=floori((s.tick+alpha)*1.25)%8
		elif p.phase=="collect":
			Doors.open_gate(on,p.get("pickup",G.HOME),1.0)
			continue
		if animal:
			items.append([z,"pack",loc,p,facing,beat])
			continue
		if p.duty not in ["flag","field"]:
			var key:=Vector3i(p.site,role(p.kind,p.seat,team(p)),team(p))
			if p.phase!="back" or p.duty=="build":
				on.staff.register(key,loc,Relief.lift(s,loc))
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
	if G.hall(s,p.home):
		Pen.mover(on,Pen.MULES,dir+4*int(p.tack),beat+8*int(not walking),loc,.84)
		return
	var model: int=Pen.PORTERS[p.id%Pen.PORTERS.size()]
	if p.duty=="field" and p.phase=="ready":walking=s.patrols[p.site].phase!="work"
	var porter: bool=p.duty=="flag"
	if not porter and (p.tool or p.role==Residents.Trades.WATER):
		model=role(p.kind,p.seat,team(p))
	on.draw_line(loc-Vector2(5,0),loc+Vector2(5,0),Color("35243370"),3)
	if porter and not walking:
		var stage:=Breaks.action(s,p,on.fraction)
		if stage>=0:
			Breaks.draw(on,s.culture,p.id,loc,dir==1,stage)
			return
	var pose:=Pen.Pose.WALK if walking else Pen.Pose.IDLE
	if p.tool and not porter and walking:
		pose=Pen.Pose.LADEN
	if p.duty=="field" and p.phase=="ready" and not walking:
		pose=Pen.Pose.STRIKE if p.role=="Geologist" else Pen.Pose.GREET
		beat=floori((s.tick+on.fraction)*.63)%8
	Pen.person(on,s.culture,model,dir,pose,beat,loc)
	if pose==Pen.Pose.LADEN:
		Outfit.carry(on,s.culture,model,dir,beat,p.tool,loc)
