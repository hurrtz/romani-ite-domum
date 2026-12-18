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
# A crew waits in a file on the verge of its own road. Along the road
# the file keeps one order, which is also the order of a team at work,
# so nobody has to walk round anybody else: seat 0 stands nearest the
# far flag. Beside the middle of the road the three stand 15 apart. At
# either flag they queue outwards from the pile, clear of the lanes:
# the first stands 22 from the pole and the last 54, or as far as the
# road reaches before the next plot or a door's sill. Where a door is
# too near for three in a file, the middle one stands across the step.
const VERGE := 10.
const FILE := 15.
const QUEUE := [22.,54.]
const SHORT := 22.
const SILL := 9.
const NEAR := 12.
const FIELD := Vector2(1,-6)
const APPROACH:=Way.JOIN
static var roll_state: Dictionary
static var roll_lanes: Array
static var roll_tick := -1
static var roll := {}
static var roll_badges := {}

# The road that a carrier or a pack animal belongs to. Looked up once
# for each step of the town, however many people are drawn.
static func crew(s: Dictionary, p: Dictionary) -> Dictionary:
	if roll_tick!=s.tick or not is_same(roll_state,s) or not is_same(roll_lanes,s.carriers):
		roll_state=s
		roll_lanes=s.carriers
		roll_tick=s.tick
		roll={}
		roll_badges={}
		for lane in s.carriers:
			roll_badges[lane.badge]=lane
			for id in lane.get("crew",[]):
				roll[id]=lane
			if lane.has("pack"):
				roll[-1-lane.pack]=lane
	# On the way home the road that was served still tells where the
	# walk began.
	return roll.get(-1-p.id if G.hall(s,p.home) else p.id,roll_badges.get(p.get("road",-1),{}))

static func roadside(lane: Dictionary, cell: int, seat: int, animal:=false, s:={}) -> Vector2:
	var line: Array=lane.line
	var i: int=line.find(cell)
	if i<0:
		return Vector2.ZERO
	if i>0 and i<line.size()-1:
		var along:=(G.pos(line[i+1])-G.pos(line[i-1])).normalized()
		var verge:=along.orthogonal()
		if verge.y<0:
			verge=-verge
		# The animal stands at the end of the file, in reach of seat 2.
		return verge*VERGE+along*(-FILE-28. if animal else FILE*(1-seat))
	var next: int=line[1] if i==0 else line[-2]
	var out:=G.pos(next)-G.pos(cell)
	# The hands of a door queue on the way to its threshold.
	if s and s.sites.has(next):
		out+=Doors.entry(s,next)
	var reach:=out.length()
	out/=reach
	var place: int=2-seat if i==0 else seat
	var far:=clampf(reach-(SILL if s and s.sites.has(next) else SHORT),QUEUE[0],QUEUE[1])
	# At a flag the animal waits across the road from the queue.
	if animal:
		return out*lerpf(QUEUE[0],far,.5)+out.orthogonal()*(-VERGE-6.)
	if place==1 and far-QUEUE[0]<2.*NEAR:
		# Across the step, level with whichever of the three places
		# leaves them farthest to one side of the other two on screen.
		var side:=-out.orthogonal()*2.*VERGE
		var best:=QUEUE[0]
		var clear:=-1.
		for a in [QUEUE[0],lerpf(QUEUE[0],far,.5),far]:
			var gap:=minf(absf(((a-QUEUE[0])*out+side).x),absf(((a-far)*out+side).x))
			if gap>clear:
				clear=gap
				best=a
		return out*best-out.orthogonal()*VERGE
	return out*lerpf(QUEUE[0],far,place*.5)+out.orthogonal()*VERGE

static func care(s: Dictionary, person: Dictionary, alpha: float) -> Dictionary:
	if person.phase!="ready" or person.duty!="flag": return {}
	var lane:=crew(s,person)
	if not lane.has("pack"): return {}
	var animal: Dictionary=s.mules[lane.pack]
	# Only whoever stands next to the waiting animal can reach it.
	if animal.phase!="ready" or animal.site!=person.site: return {}
	var offset:=roadside(lane,person.site,person.seat,false,s)-roadside(lane,person.site,0,true,s)
	if person.seat!=2 or offset.length()>34.: return {}
	var act:=Pack.stroke(s,person,animal,alpha)
	if act>=0:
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
		return roadside(crew(s,p),p.site,p.seat,false,s)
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
	if not s.sites.has(cell) and (G.hall(s,p.home) or p.get("duty")=="flag"):
		var lane:=crew(s,p)
		# Lent to another road: the walk over begins where they stood.
		if p.has("stood") and lane and not lane.line.has(cell):
			var left: Dictionary=roll_badges.get(p.road,{})
			return roadside(left,cell,p.stood,false,s) if left else Vector2.ZERO
		return roadside(lane,cell,p.get("seat",0),G.hall(s,p.home),s) if lane else Vector2.ZERO
	if p.site==cell:
		return station(s,p)
	if cell==G.HOME: return Doors.entry(s,cell)
	if s.sites.has(cell):
		return Doors.entry(s,cell)
	return FIELD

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
	# A carrier or a pack animal keeps the pace of the road all the way
	# between a door, the file beside its road and a flag.
	if G.hall(s,p.home) or p.get("duty")=="flag":
		return Way.steady(path,u,stop(s,p,path.front(),path[1]),stop(s,p,path.back(),path[-2]),shoulder)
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
		# Whoever is on road duty walks from where they stood, at the
		# pace of the road, whatever they were doing a moment ago.
		var drift:=Vector2.ZERO
		if animal or p.get("duty")=="flag":
			var pace:=0.
			if walking:
				var rate:=1.7 if animal else Residents.PACE
				var here:=Residents.distance(s,p,alpha,rate)
				var link:=Way.link(p.path,clampi(floori(here),0,p.path.size()-2))
				pace=absf(Residents.distance(s,p,1.,rate)-p.position)*link*1.12
			var drawn: Vector2=on.follow(-1-p.id if animal else p.id,loc,pace)
			drift=loc-drawn
			loc=drawn
		var z:=loc.y+3.
		if walking:
			var u:=Residents.distance(s,p,alpha,1.7 if animal else Residents.PACE)
			var remaining: float=p.path.size()-1-u
			var stride:=point(s,p,u+.02)-point(s,p,u-.02)
			if stride.length_squared()<.0001:
				# Waiting at one end of a steady walk: stand, facing the way.
				stride=point(s,p,minf(u+1.,p.path.size()-1.))-point(s,p,maxf(u-1.,0.))
				beat=-1
			else:
				beat=floori(u*(8 if animal else 12))%8
			facing=Brigade.facing(stride)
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
		var stepping:=drift.length_squared()>1.
		if stepping:
			facing=Brigade.facing(drift)
			beat=floori((s.tick+alpha)*2.)%8
		if animal:
			items.append([z,"pack",loc,p,facing,beat,stepping])
			continue
		if p.duty not in ["flag","field"]:
			var key:=Vector3i(p.site,role(p.kind,p.seat,team(p)),team(p))
			if p.phase!="back" or p.duty=="build":
				on.staff.register(key,loc,Relief.lift(s,loc))
		on.walkers[p.id]=loc
		var touch:=care(s,p,alpha) if not stepping else {}
		if touch:
			in_care[touch.animal.id]=true
			items.append([z,"tend",loc,p,touch])
		else:
			items.append([z,"resident",loc,p,facing,beat,stepping])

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
	var walking: bool=(not p.path.is_empty() and beat>=0) or item[6]
	if beat<0:
		beat=floori((s.tick+on.fraction)*.32+p.id)%8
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
