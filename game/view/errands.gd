extends RefCounted

const Ships=preload("../core/ships.gd")
const Lens=preload("lens.gd")

const Ferries=preload("ferries.gd")
const Patrol=preload("../core/patrol.gd")
const Relief=preload("../core/relief.gd")
const G=preload("../core/grid.gd")
const Posts=preload("../core/posts.gd")
const Residents=preload("../core/residents.gd")
const Berths=Residents.Berths
const Pen=preload("brush.gd")
const Outfit=preload("outfit.gd")
const Quarry=preload("quarry.gd")
const Workers=preload("workers.gd")
const Brigade=preload("brigade.gd")
const Workshop=preload("workshop.gd")
const Colleagues=Workshop.Colleagues
const Way=preload("walkway.gd")
const Doors=preload("doors.gd")
const Pack=preload("pack.gd")
const Breaks=preload("breaks.gd")
const Freight=preload("freight.gd")
const DIGGING=preload("../art/raising_atlas.gd")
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
const APPROACH:=1.52
# One list for each town on the map: they take turns in a picture.
static var rolls := {}

static func roll_of(s: Dictionary) -> Dictionary:
	var seat: int=s.get("seat",0)
	var last: Dictionary=rolls.get(seat,{})
	if last and last.tick==s.tick and is_same(last.state,s) and is_same(last.lanes,s.carriers):return last
	var roll:={}
	var badges:={}
	for lane in s.carriers:
		badges[lane.badge]=lane
		for id in lane.get("crew",[]):
			roll[id]=lane
		if lane.has("pack"):
			roll[-1-lane.pack]=lane
			for id in lane.get("spares",[]):roll[-1-id]=lane
	last={"state":s,"lanes":s.carriers,"tick":s.tick,"roll":roll,"badges":badges}
	rolls[seat]=last
	return last

# The road that a carrier or a pack animal belongs to. Looked up once
# for each step of the town, however many people are drawn.
static func crew(s: Dictionary, p: Dictionary) -> Dictionary:
	var list:=roll_of(s)
	# On the way home the road that was served still tells where the
	# walk began.
	return list.roll.get(-1-p.id if Residents.is_mule(p) else p.id,list.badges.get(p.get("road",-1),{}))

const NEXT:=15.
static func roadside(lane: Dictionary, cell: int, seat: int, animal:=false, s:={}) -> Vector2:
	var line: Array=lane.line
	var i: int=line.find(cell)
	if i<0:
		return Vector2.ZERO
	if lane.get("crew",[]).size()<=1 and seat==0 and cell==Posts.station(lane):
		var mid:=Posts.middle(line)
		var point:=Lens.point(line,mid)
		if s and s.sites.has(line.back()):
			point+=Doors.Approach.entry(s,line.back(),Lens.turn,true)*maxf(0.,mid-line.size()+2.)
		if animal:
			# On the road next to its carrier, not in the grass beside it.
			var along:=(Lens.point(line,mid+.05)-Lens.point(line,mid-.05)).normalized()
			point+=along*(-NEXT if along.x>0. else NEXT)
		return point-Lens.pos(cell)
	if i>0 and i<line.size()-1:
		var along:=(Lens.pos(line[i+1])-Lens.pos(line[i-1])).normalized()
		var verge:=along.orthogonal()
		if verge.y<0:
			verge=-verge
		# The animal stands at the end of the file, in reach of seat 2.
		if animal:
			if seat>0:return -verge*VERGE+along*(13. if seat==1 else -34.)
			return verge*VERGE+along*(FILE-28. if lane.crew.size()<=1 else -FILE-28.)
		return verge*VERGE+along*FILE*(1-seat)
	var next: int=line[1] if i==0 else line[-2]
	var out:=Lens.pos(next)-Lens.pos(cell)
	# The hands of a door queue on the way to its threshold.
	if s and s.sites.has(next):
		# Keep the same waiting place when a scaffold becomes a house.
		out+=Doors.Approach.entry(s,next,Lens.turn,true)
	var reach:=out.length()
	out/=reach
	var place: int=2-seat if i==0 else seat
	var far:=clampf(reach-(SILL if s and s.sites.has(next) else SHORT),QUEUE[0],QUEUE[1])
	# At a flag the animal waits across the road from the queue.
	if animal:
		if seat>0:return out*(.27 if (seat==1)==(i>0) else .78)*reach+out.orthogonal()*VERGE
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

# While its road has more to carry, the one carrier of a road stands
# where the next move begins, as the town noted when the last load was
# put down: at the place on the pile of the next load, or where the
# walk to the other end sets out. So there is no step out to the queue
# and back between two loads. The note does not change while it is in
# use, which keeps every step between two frames continuous.
static func turn(p: Dictionary, lane: Dictionary, cell: int) -> Vector2:
	var note: Dictionary=p.get("turn",{})
	if note.get("flag",-1)!=cell or not lane.has("line"):
		return Vector2.INF
	var line: Array=lane.line
	var first: bool=cell==line.front()
	if not (first or cell==line.back()) or line.size()<2:
		return Vector2.INF
	if note.place<0:
		return Vector2.ZERO
	return beside(note.place,Lens.pos(line[1] if first else line[-2])-Lens.pos(cell))

# At the pile of a flag, on the road's side of one of its places.
static func beside(place: int, out: Vector2) -> Vector2:
	return Freight.rack(place)-Freight.Porters.hold(Pen.Face.of(-out),11,false)

# The walk back to the middle begins where the load was set down.
static func parting(s: Dictionary, p: Dictionary, lane: Dictionary, cell: int, road: int) -> Vector2:
	if p.phase!="post" or p.path.is_empty() or p.path.front()!=cell or not lane.has("receipt"):return Vector2.INF
	var item: Dictionary=lane.receipt.loads[0]
	if not item.has("berth") or p.since-lane.receipt.tick>Freight.Relay.RELEASE_TICKS+Freight.Relay.unloading_gap(lane.receipt):return Vector2.INF
	return beside(item.berth,Lens.pos(road)-Lens.pos(cell))

static func care(s: Dictionary, person: Dictionary, alpha: float) -> Dictionary:
	if person.phase!="ready" or person.duty!="flag": return {}
	var lane:=crew(s,person)
	if not lane.has("pack"): return {}
	var animal: Dictionary=s.mules[lane.pack]
	# Only whoever stands next to the waiting animal can reach it.
	if animal.phase!="ready" or animal.site!=person.site: return {}
	var offset:=roadside(lane,person.site,person.seat,false,s)-roadside(lane,person.site,0,true,s)
	if (lane.crew.size()>1 and person.seat!=2) or offset.length()>34.:return {}
	var act:=Pack.stroke(s,person,animal,alpha)
	if act>=0:
		return {"animal":animal,"offset":offset,"rig":Pack.tend(s,person,animal,offset,act)}
	return {}

static func role(kind: String, i: int, team: int) -> int:
	if team!=Workers.SHOP:
		return Brigade.CAST[Brigade.seat(Residents.Trades.Plans.crew(kind),i)]
	return Residents.Places.job(kind,i)

# The same resident in the dress of the trade.
static func wears(kind: String, i: int, team: int) -> int:
	return Pen.dressed(kind if team==Workers.SHOP else "builder",role(kind,i,team))

static func team(p: Dictionary) -> int:
	if p.duty in ["shop","field","recovery"]: return Workers.SHOP
	return Workers.RETURN if p.phase=="back" else Workers.BUILD

static func station(s: Dictionary,p: Dictionary) -> Vector2:
	if p.duty=="recovery":return Doors.entry(s,p.site) if s.sites.has(p.site) else Vector2.ZERO
	if p.duty=="field":return Vector2.ZERO
	if p.duty=="flag":
		var lane:=crew(s,p)
		var place:=turn(p,lane,p.site)
		return place if place.is_finite() else roadside(lane,p.site,p.seat,false,s)
	if out(s,p):return Residents.Doorstep.motion(s,p.site,0.,Lens.turn).pos-Lens.pos(p.site)
	if p.phase=="ready" and Residents.Field.TASK.has(p.kind):
		var b:Dictionary=s.sites[p.site]
		var key:String=Residents.Field.TASK[p.kind]
		if b.has(key):return Residents.Field.motion(s,p.kind,b[key],b.progress,Vector2.INF,Lens.turn).pos-Lens.pos(p.site)
	return Residents.Places.place(s,p,0.,Lens.turn)

# On the way to the flag with a finished good, or back from it.
static func out(s:Dictionary,p:Dictionary) -> bool:
	return p.phase=="ready" and p.get("duty")=="shop" and s.sites.has(p.site) and Residents.Doorstep.away(s.sites[p.site],p)

static func stop(s: Dictionary, p: Dictionary, cell: int, road:=-1) -> Vector2:
	# Start the empty return exactly where delivery ended. Old team
	# saves can still have a second or third person behind the first.
	if road>=0 and s.sites.has(cell) and (p.phase in ["carry","post"] or p.get("reversing")=="post"):
		var sill:=Doors.entry(s,cell)
		if Residents.is_mule(p) or p.get("seat",0)==0:return sill
		var walk:=Lens.pos(road)-Lens.pos(cell)-sill
		return sill+walk.normalized()*minf(5.+11.*p.seat,walk.length()*.88)
	if p.home==cell:
		return Doors.entry(s,cell)
	if not s.sites.has(cell) and (Residents.is_mule(p) or p.get("duty")=="flag"):
		var lane:=crew(s,p)
		# Lent to another road: the walk over begins where they stood.
		if p.has("stood") and lane and not lane.line.has(cell):
			var left: Dictionary=roll_of(s).badges.get(p.road,{})
			return roadside(left,cell,p.stood,false,s) if left else Vector2.ZERO
		if not lane:return Vector2.ZERO
		var animal:=Residents.is_mule(p)
		var last:=parting(s,p,lane,cell,road)
		if last.is_finite():return last
		var seat:int=1+lane.get("spares",[]).find(p.id) if animal else p.get("seat",0)
		var place:=Vector2.INF if animal else turn(p,lane,cell)
		return place if place.is_finite() else roadside(lane,cell,seat,animal,s)
	if p.site==cell:
		return station(s,p)
	if cell==G.home(s): return Doors.entry(s,cell)
	if s.sites.has(cell):
		return Doors.entry(s,cell)
	return FIELD

# The ordinary road ends at the flag. On the shared last leg, walk
# through the one entrance to the jetty or a paused job in the woods.
static func last_leg(s:Dictionary,p:Dictionary,approach:float,flag:Vector2) -> Vector2:
	var path:=Residents.approach_path(s,p,Lens.turn)
	var first:=flag.distance_to(path[0])
	var span:=Way.span(path)
	var delay:=Way.HOLD*Way.DISTANCE_PER_TICK if p.duty=="shop" else 0.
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
	if Residents.is_mule(p) or p.get("duty")=="flag":
		return Way.steady(path,u,stop(s,p,path.front(),path[1]),stop(s,p,path.back(),path[-2]),shoulder,Way.rooms(s,path))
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
	if (leaving or arriving) and p.get("duty") in ["build","shop"] and s.sites.has(p.site):
		var d:=u if leaving else remaining
		if d<=1.:
			var flag:=Way.street(path,1. if leaving else path.size()-2.,from,to,0.)
			return last_leg(s,p,d,flag)
		shoulder*=smoothstep(1.,APPROACH,d)
	var rails:=Vector2i(int(not s.sites.has(path.front())),int(not s.sites.has(path.back())))
	return Way.street(path,u,from,to,shoulder,rails)

static func locate(s: Dictionary, p: Dictionary, alpha: float) -> Vector2:
	if p.phase=="collect": return Lens.pos(p.get("pickup",G.home(s)))+Doors.entry(s,p.get("pickup",G.home(s)))
	if p.phase=="idle": return Lens.pos(p.home)+stop(s,p,p.home)
	if out(s,p):return Residents.Doorstep.motion(s,p.site,alpha,Lens.turn).pos
	if p.phase=="ready" and p.has("return_step"):return Lens.pos(p.site)+Residents.Places.place(s,p,alpha,Lens.turn)
	if p.phase=="ready" and p.get("duty")=="build" and p.seat==0:
		var b:Dictionary=s.sites[p.site]
		if Residents.Trades.Plans.grading(b):
			var time:float=b.progress+(0. if b.paused or b.closing else alpha/preload("../core/calendar.gd").HZ)
			return Lens.pos(p.site)+Relief.surveyor(time,b.facing,Lens.turn).foot
	if p.phase=="ready" and p.get("duty")=="voyage":
		var ship:=Ships.carrier(s,p.id)
		return Lens.pos(Ships.whereabouts(ship) if ship else p.site)
	if p.phase=="ready" and p.get("duty")=="field":return Lens.from_map(Patrol.motion(s,s.patrols[p.site],alpha))
	if p.path.is_empty(): return Lens.pos(p.site)+stop(s,p,p.site)
	var u:=Residents.distance(s,p,alpha,Residents.PACE)
	return point(s,p,u)

static func pace_of(s: Dictionary, p: Dictionary, alpha: float) -> float:
	if p.path.size()<2:return 0.
	var here:=Residents.distance(s,p,alpha,Residents.PACE)
	return absf(Residents.distance(s,p,1.,Residents.PACE)-p.position)*Way.link(p.path,clampi(floori(here),0,p.path.size()-2))*1.12

# The look of a trade away from any workplace, on the way between two
# warehouses.
static func figure(p:Dictionary) -> int:
	var Trades:=Residents.Trades
	var seat:int=Trades.BUILD.find(p.trade)
	if seat>=0:return Pen.dressed("builder",Brigade.CAST[seat])
	if p.trade=="Geologist":return Pen.dressed("geologist",10)
	for kind in Trades.SINGLE:
		if Trades.SINGLE[kind]==p.trade:return wears(kind,0,Workers.SHOP)
	for kind in Trades.JOBS:
		seat=Trades.JOBS[kind].find(p.trade)
		if seat>=0:return wears(kind,seat,Workers.SHOP)
	return Pen.PORTERS[p.id%Pen.PORTERS.size()]

static func character(p:Dictionary) -> int:
	if p.duty in ["move","voyage"] or p.duty=="field" and p.role=="Surveyor":return figure(p)
	if p.duty!="flag" and (p.tool or p.role in Residents.Trades.HELPERS):
		return wears(p.kind,p.seat,team(p))
	return Pen.PORTERS[p.id%Pen.PORTERS.size()]

static func collect(on, items: Array) -> void:
	var s: Dictionary=on.model.s
	var alpha: float=on.fraction
	var in_care:={}
	for p in s.people.values()+s.mules:
		var animal: bool=Residents.is_mule(p)
		if p.phase in ["carry","watch","idle"] or p.since>s.tick:
			continue
		if p.phase=="ready" and not animal and p.duty not in ["flag","field"]:
			# A trainee takes the third workshop seat just like the two
			# trainers. Once present the yard owns their only drawing.
			continue
		if animal and in_care.has(p.id): continue
		if p.has("hall_hand") and (p.has("row_to") or (on.model.sections.ferries and p.phase!="back")):
			if Ferries.worker(on,items,p,crew(s,p)):continue
		var loc:=locate(s,p,alpha)
		if not on.visible_area.has_point(loc): continue
		var cycle:=Pack.cycle(false) if animal else Way.cycle(character(p))
		var facing: int=p.id%2
		var beat:=floori((s.tick+alpha)*.32+p.id)%8
		var walking: bool=not p.path.is_empty()
		# Whoever is on road duty walks from where they stood, at the
		# pace of the road, whatever they were doing a moment ago.
		var drift:=Vector2.ZERO
		var key_id:int=-1-p.id if animal else p.id
		if animal or p.get("duty")=="flag":
			var drawn: Vector2=on.follow(key_id,loc,pace_of(s,p,alpha))
			drift=loc-drawn
			loc=drawn
		var z:=loc.y+3.
		if walking:
			var u:=Residents.distance(s,p,alpha,Residents.PACE)
			var remaining: float=p.path.size()-1-u
			var stride:=point(s,p,u+.02)-point(s,p,u-.02)
			if stride.length_squared()<.0001:
				# Waiting at one end of a steady walk: stand, facing the way.
				stride=point(s,p,minf(u+1.,p.path.size()-1.))-point(s,p,maxf(u-1.,0.))
				beat=-1
			else:
				beat=Way.beat(p.path,u,false,cycle)
			var behind:bool=(animal or p.get("duty")=="flag") and Way.inside(p.path,u,Way.rooms(s,p.path))
			facing=Pack.view(stride) if animal else Brigade.facing(stride)
			for i in [0,-1]:
				var end: int=p.path[i]
				var d:=u if i==0 else remaining
				if d>=1.05: continue
				if not s.sites.has(end):continue
				if not animal and p.site==end and p.duty in ["shop","build"]:
					var here:=Lens.pos(end)+Doors.entry(s,end)
					Doors.open_gate(on,end,1.-smoothstep(4.,25.,here.distance_to(loc)))
					if d<1.:
						var span:=Residents.approach_ticks(s,p)*Way.DISTANCE_PER_TICK
						beat=floori((d if i==0 else 1.-d)*span*8./cycle)%8
						if p.duty!="shop" or p.kind not in Berths.JOBS:continue
						var pier:Dictionary=Berths.survey(s,Lens.turn).docks[end]
						var deck:PackedVector2Array=pier.planks
						if Geometry2D.get_closest_point_to_segment(loc,deck[1],deck[2]).distance_to(loc)<6.:
							z=maxf(z,pier.berth.y+8.)
				else:Doors.open_gate(on,end,1.0-smoothstep(.18,.8,d))
			if behind:continue
			if not animal and p.duty=="shop" and s.sites.has(p.site) and loc==Lens.pos(p.site)+Doors.entry(s,p.site):
				Doors.open_gate(on,p.site,1.)
				continue
		elif not animal and p.duty=="field" and p.phase=="ready":
			var trip:Dictionary=s.patrols[p.site]
			facing=Brigade.facing(Lens.from_map(Patrol.motion(s,trip,alpha+.05))-loc)
			if trip.job=="pave" and trip.phase=="work":facing=Brigade.facing(Lens.pos(trip.line[trip.laid/2+1])-loc)
			beat=Way.beat(trip.trail,Patrol.ahead(s,trip,alpha),false,cycle)
		elif p.phase=="collect":
			Doors.open_gate(on,p.get("pickup",G.home(s)),1.0)
			continue
		var stepping:=drift.length_squared()>1.
		if stepping:
			facing=Pack.view(drift) if animal else Brigade.facing(drift)
			beat=floori((s.tick+alpha)*2.)%8
		if animal or p.get("duty")=="flag":
			var delta:Vector2=on.motion.get(key_id,Vector2.ZERO)
			if delta.length_squared()>.000001:
				facing=Pack.view(delta) if animal else Brigade.facing(delta)
				if not walking and not stepping:
					stepping=true
					beat=floori((s.tick+alpha)*2.)%8
		if animal:
			items.append([z,"pack",loc,p,facing,beat,stepping])
			continue
		if p.duty not in ["flag","field","recovery","move"]:
			var key:=Vector3i(p.site,role(p.kind,p.seat,team(p)),team(p))
			if p.phase!="back" or p.duty=="build":
				on.staff.register(key,loc,Lens.lift(s,loc))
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
	if Residents.is_mule(p):
		var row:=dir+4*int(p.tack)
		var gait:=beat if walking else Pack.rest(s.tick+on.fraction+p.id)
		Pen.mover(on,Pen.MULES,row,gait,loc,Pack.GROWN)
		var saddle:Vector2=Pack.anchor(loc,{"scale":Pack.GROWN},Pack.KNOT.SADDLE[24*row+gait],on)
		for i in p.get("rescued",[]).size():
			Pen.parcel(on,p.rescued[i],saddle+Vector2(-3+6*i,-3))
		return
	var model:=character(p)
	if p.duty=="field" and p.phase=="ready":walking=s.patrols[p.site].phase!="work"
	var porter: bool=p.duty=="flag"
	Pen.shade(on,loc)
	if porter and not walking:
		var stage:=Breaks.action(s,p,on.fraction)
		if stage>=0:
			Breaks.draw(on,s.culture,p.id,loc,dir==1,stage)
			return
	var low:=Freight.Haul.rising(s,p,on.fraction) if porter else 0
	if low:
		Freight.Porters.laden(on,s.culture,p.id%Pen.PORTERS.size(),dir,low,false,loc,Color.WHITE)
		return
	var pose:=Pen.Pose.WALK if walking else Pen.Pose.IDLE
	if p.has("rescued") or (p.tool and not porter and walking):
		pose=Pen.Pose.LADEN
	# The stone out to the road, the spade home again.
	var slab:bool=walking and p.role=="Surveyor" and p.duty=="field" and s.get("patrols",{}).get(p.site,{}).get("person")==p.id and s.patrols[p.site].phase!="back"
	if p.duty=="field" and p.phase=="ready" and not walking and p.role=="Geologist":
		var tap:=floori((s.tick+on.fraction)*1.2)%16
		Quarry.scene(on,loc,-1 if dir%2 else 1,s.culture,Quarry.Fieldwork.HAMMER+tap)
		return
	if p.duty=="field" and p.phase=="ready" and not walking and p.role=="Surveyor":
		var dig:=floori((Patrol.LAY_TICKS-s.patrols[p.site].delay+on.fraction)*1.6)%16
		Pen.Frames.draw(on,DIGGING,s.culture*DIGGING.PER_BANK+dig+16*(dir%2),loc)
		return
	if p.duty=="field" and p.phase=="ready" and not walking:
		pose=Pen.Pose.GREET
		beat=floori((s.tick+on.fraction)*.63)%8
	Pen.person(on,s.culture,model,dir,pose,beat,loc)
	if p.duty=="recovery" and ((s.mission.get("scout")==p.id and s.mission.stage=="delivery") or (s.get("salvage",{}).get("person")==p.id and s.salvage.stage=="deposit")):
		Pen.cargo(on,s.culture,"chest",loc,Pen.Face.vector(dir),beat,model)
	elif p.has("rescued"):
		Pen.cargo(on,s.culture,p.rescued.front(),loc,Pen.Face.vector(dir),beat,model)
	elif slab:Pen.cargo(on,s.culture,"stone",loc,Pen.Face.vector(dir),beat,model)
	elif pose==Pen.Pose.LADEN:
		Outfit.carry(on,s.culture,model,dir,beat,p.tool,loc)
