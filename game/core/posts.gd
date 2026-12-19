extends RefCounted

const PackTrains = preload("pack_trains.gd")
const Residents = preload("residents.gd")
const FlagStore = preload("flag_store.gd")
const G = Residents.G
const Trades = Residents.Trades
const AUTO := -1
const QUIET := 175
const REST := 60

# One carrier serves a working stretch. A doorstep is its own short
# route, so the adjacent carrier can keep a job in progress.
static func road(s: Dictionary, lane: Dictionary) -> bool:
	return s.markers.has(lane.line.back())

# The crew waits beside the middle of its own road. Two adjacent flags
# have no plot between them: there the first flag stands for the middle.
static func station(lane: Dictionary) -> int:
	return lane.line[(lane.line.size()-1)/2]

static func enlist(lane: Dictionary, tick: int) -> void:
	if lane.has("crew"):
		return
	lane.quota=AUTO
	lane.crew=[]
	lane.last=tick
	lane.need=0

# The stretch that a plain road plot belongs to. A flag joins several.
static func at(town, cell: int) -> int:
	var s: Dictionary=town.s
	if not s.roads.has(cell) or s.markers.has(cell):
		return -1
	var next: int=town.Streets.neighbours(s,cell).front()
	return town.sections.owner[G.edge(cell,next)]

static func of(s: Dictionary, id: int) -> Dictionary:
	for lane in s.carriers:
		if id in lane.crew:
			return lane
	return {}

# Before single-carrier roads an outgoing load could already have
# several people carrying it. Let them finish without dropping cargo.
static func reduce(town,lane:Dictionary) -> void:
	if lane.crew.size()>1:trim(town,lane,1)
	if lane.crew.size()<=1 and lane.get("staff",[]).size()<=1:
		lane.erase("former_team")

static func waiting(s: Dictionary, lane: Dictionary, cell := -1) -> Array:
	var result := []
	for id in lane.crew:
		if s.people[id].phase=="ready" and (cell<0 or s.people[id].site==cell):
			result.append(id)
	return result

static func depart(town, lane: Dictionary, id: int) -> void:
	var people: Dictionary=town.s.people
	Residents.recall(town,people[id])
	people[id].erase("rank")
	people[id].erase("stood")
	# Until home, remember the road whose verge the walk began on.
	if people[id].phase=="back":
		people[id].road=lane.badge
	lane.crew.erase(id)

# After the roads change, whoever was left without a place on the
# road they were handed to walks home at once.
static func stray(town) -> void:
	var s: Dictionary=town.s
	for lane in s.carriers:
		reduce(town,lane)
		if lane.has("spares"):PackTrains.displaced(town,lane)
		for id in lane.crew.duplicate():
			var person: Dictionary=s.people[id]
			if person.phase in ["ready","post","out"] and not lane.line.has(person.site):
				depart(town,lane,id)

static func trim(town, lane: Dictionary, n: int) -> void:
	for i in range(lane.crew.size()-1,-1,-1):
		if lane.crew.size()<=n:
			break
		var id: int=lane.crew[i]
		var p: Dictionary=town.s.people[id]
		if p.phase in ["carry","post"]:
			continue
		depart(town,lane,id)

# Where the hands for this load gather. A crew starts from the middle
# of its road in either direction, a pack animal from its hitch, and
# a doorstep is served from its flag.
static func base(s: Dictionary, p: Dictionary, _q: Dictionary) -> int:
	if p.mule:
		return s.mules[p.pack].site
	return station(p) if road(s,p) else p.line.front()

static func hire(town, pool, lane: Dictionary) -> void:
	var s: Dictionary=town.s
	if lane.crew:return
	var cell:=station(lane)
	if not lane.has("finishing") and town.closing and (town.Roadworks.crosses(town.closing,lane.line) or not town.open_trip(town.depot(cell),cell)):
		return
	if not town.linked.has(cell):return
	pool.finishing=lane.has("finishing")
	lane.crew=pool.call_up(town,cell,[Trades.CARRIER],"flag")
	pool.finishing=false

# Hands that stand idle on an automatic road move on to the road that
# needs them, the nearest first: walking home and being called out
# again cost a growing town a fifth of its carrying. They rest beside
# their own road first, because a workshop's next load is soon there.
# Door hands go home instead, and nobody changes roads without a walk:
# whoever already stands on the other road stays with their own.
static func lend(town, lane: Dictionary) -> void:
	var s: Dictionary=town.s
	var cell:=station(lane)
	if not town.linked.has(cell):
		return
	if not lane.has("finishing") and town.closing and (town.Roadworks.crosses(town.closing,lane.line) or not town.open_trip(town.depot(cell),cell)):
		return
	if not lane.crew:
		var from := {}
		var pick := -1
		var gap := 0
		for other in s.carriers:
			if other.id==lane.id or other.need>0 or other.has("staff") or s.tick-other.last<REST or not road(s,other):
				continue
			for id in other.crew:
				var person: Dictionary=s.people[id]
				if person.phase!="ready" or lane.line.has(person.site):
					continue
				var steps: int=town.route(person.site,cell).size()
				if steps<2 or (pick>=0 and steps>=gap):
					continue
				from=other
				pick=id
				gap=steps
		if pick<0:
			return
		from.crew.erase(pick)
		var mover: Dictionary=s.people[pick]
		# The walk over begins where they stood beside the road they leave.
		mover.road=from.badge
		mover.stood=mover.seat
		mover.seat=0
		mover.erase("rank")
		lane.crew.append(pick)

# Choose the oldest consignment that can reserve space at its next stop.
# Calls to the same road share a single resident, regardless of load.
static func staff(town, pool) -> void:
	var s: Dictionary=town.s
	var graph=town.sections
	var queue := {}
	var calls := {}
	var stores:=FlagStore.new(s)
	for lane in s.carriers:
		lane.need=0
		lane.erase("finishing")
	for key in s.freight:
		var q: Dictionary=s.freight[key]
		if q.runner>=0:
			continue
		var p: Dictionary=s.carriers[town.Relay.owner(q,graph)]
		var dest:=FlagStore.destination(p.line,town.Relay.forward(q,p.line),q)
		if s.markers.has(dest) and not stores.open(s,dest,key): continue
		var lane:=p
		lane.need=1
		if town.Roadworks.affected(town.closing,q):
			lane.finishing=true
		lane.last=s.tick
		queue[lane.id]=true
		# The oldest load decides where a free crew goes next.
		if not calls.has(lane.id) and not p.has("staff"):
			var spot:=base(s,p,q)
			if not p.mule and road(s,p):
				for stop in [p.line.front(),p.line.back()]:
					if not waiting(s,lane,stop).is_empty():
						spot=stop
			calls[lane.id]=[spot,1]
	for index in queue:
		var lane: Dictionary=s.carriers[index]
		if not lane.crew:lend(town,lane)
	pool.hold()
	var tight: bool=pool.all.size()<5
	for lane in s.carriers:
		for id in lane.crew.duplicate():
			var person: Dictionary=s.people[id]
			if person.phase in ["ready","out"] and (s.sites[person.home].closing or pool.recall.has(id)):
				depart(town,lane,id)
		if lane.has("former_team"):reduce(town,lane)
		if not lane.need and s.tick-lane.last>=(12 if tight else QUIET):trim(town,lane,0)
	for index in queue:
		hire(town,pool,s.carriers[index])
	settle(town,calls)

# Along its own road a crew always has a way to walk.
static func way(lane: Dictionary, from: int, to: int) -> Array:
	var a: int=lane.line.find(from)
	var b: int=lane.line.find(to)
	if a<0 or b<0:
		return []
	if a<=b:
		return lane.line.slice(a,b+1)
	var path: Array=lane.line.slice(b,a+1)
	path.reverse()
	return path

# Between calls everybody waits beside the middle of the road. A door
# or an animal that needs hands brings just enough of them over.
static func settle(town, calls: Dictionary) -> void:
	var s: Dictionary=town.s
	for lane in s.carriers:
		var home:=station(lane)
		var call: Array=calls.get(lane.id,[home,0])
		var there:=waiting(s,lane,call[0]).size()
		for id in lane.crew.duplicate():
			var person: Dictionary=s.people[id]
			if person.phase!="ready" or person.site==call[0]:
				continue
			var want:=home
			if there<call[1]:
				want=call[0]
				there+=1
			if person.site==want:
				continue
			var path:=way(lane,person.site,want)
			if path.size()<2:
				path=town.route(person.site,want)
			if path.size()<2:
				depart(town,lane,id)
				continue
			Residents.leave(s,person,"post",path)
			person.site=want
		if lane.has("pack") and not lane.has("staff"):
			for id in PackTrains.assigned(lane):
				var animal:Dictionary=s.mules[id]
				if animal.phase!="ready" or animal.site==home or not lane.line.has(animal.site):continue
				if id==lane.pack:
					lane.mule=false
					lane.erase("hitched")
					lane.erase("harness")
				Residents.leave(s,animal,"post",way(lane,animal.site,home))
				animal.site=home

static func join(town, p: Dictionary, q: Dictionary) -> bool:
	var s: Dictionary=town.s
	var n:=1
	var lane:=p
	var cell:=base(s,p,q)
	var free:=waiting(s,lane,cell)
	if free.size()<n and not p.mule and road(s,p):
		# A crew that has just put something down sets out from that flag.
		for stop in [p.line.front(),p.line.back()]:
			var near:=waiting(s,lane,stop)
			if near.size()>=n:
				free=near
				cell=stop
				break
	if free.size()<n:
		return false
	if p.mule:
		var pack: Dictionary=s.mules[p.pack]
		if pack.phase!="ready":
			return false
		PackTrains.start_trip(s,p)
	p.forward=town.Relay.forward(q,p.line)
	p.staff=[free.front()]
	p.post=base(s,p,q)
	for i in n:
		var member: Dictionary=s.people[p.staff[i]]
		member.phase="carry"
		member.site=p.post
		member.last_lane=p.badge
		member.since=s.tick
		member.rank=i
	lane.last=s.tick
	var dest:=FlagStore.destination(p.line,p.forward,q)
	if dest!=FlagStore.target(p.line,p.forward):
		FlagStore.extend(p,dest)
	p.position=float(FlagStore.track(p).find(cell))
	p.velocity=0.0
	return true

# A newly planted flag may cut an empty approach in half. Leave the
# consignment in its place and walk the actual steps back to the post.
static func turn_back(s: Dictionary, lane: Dictionary) -> void:
	var people: Array=[]
	for id in lane.staff: people.append(s.people[id])
	for id in PackTrains.travelling(lane):people.append(s.mules[id])
	lane.erase("train")
	var track:=FlagStore.track(lane)
	var home: int=track.find(lane.post)
	var pos: float=lane.position
	var route: Array
	var start: float
	if pos>=home:
		var top:=mini(ceili(pos),track.size()-1)
		route=track.slice(home,top+1)
		route.reverse()
		start=top-pos
	else:
		var low:=floori(pos)
		route=track.slice(low,home+1)
		start=pos-low
	# Without its doorstep the lane counts along the road again.
	lane.position=clampf(pos-track.find(lane.line.front()),0.,lane.line.size()-1.)
	lane.erase("trip")
	for member in people:
		if route.size()==1:
			member.phase="ready"
			member.since=s.tick
		else:
			Residents.leave(s,member,"post",route,start)
	for id in FlagStore.manifest(lane):
		if id>=0: s.freight[id].runner=-1
	lane.job=-1
	lane.extra=-1
	lane.erase("bales")
	lane.wait=0
	lane.velocity=0.0
	for field in ["called","staff","post"]: lane.erase(field)

# The first load at each flag of this road that it can carry on now.
static func loads(town, p: Dictionary) -> Dictionary:
	var s: Dictionary=town.s
	var stores:=FlagStore.new(s)
	var found := {}
	for key in s.freight:
		var q: Dictionary=s.freight[key]
		if q.runner>=0 or not q.aboard or q.cursor+1>=q.path.size():
			continue
		var cell: int=q.path[q.cursor]
		if found.has(cell) or town.sections.owner.get(G.edge(cell,q.path[q.cursor+1]),-1)!=p.id:
			continue
		var dest:=FlagStore.destination(p.line,town.Relay.forward(q,p.line),q)
		if s.markers.has(dest) and not stores.open(s,dest,key):
			continue
		found[cell]=key
	return found

# Note where the one carrier of a road turns after a load, while the
# road has more to carry: at the place on the pile of the next load at
# the flag just reached. With loads at the other end only, it is where
# the walk over sets out: the place on the pile that the next of them
# will get here, or the flag itself when that load goes on to a door.
# The note stays until the next load is put down, so that whoever
# draws the carrier finds one place from the first step to the lift.
static func turn(town, p: Dictionary) -> void:
	var s: Dictionary=town.s
	for id in p.staff: s.people[id].erase("turn")
	if p.mule or p.staff.size()!=1 or not road(s,p):
		return
	var found:=loads(town,p)
	if found.is_empty():
		return
	var flag:=FlagStore.target(p.line,p.forward)
	var note:={"flag":flag,"place":-1,"lift":found.has(flag)}
	if note.lift:
		note.place=s.freight[found[flag]].get("slot",-1)
	elif s.freight[found.values()[0]].path[-2]!=flag:
		note.place=FlagStore.new(s).room(s,flag)
	if note.lift and note.place<0:
		return
	s.people[p.staff[0]].turn=note

# Everyone walks back after putting down the load. A section is free for
# another trip once its last people have released the goods.
static func stand_down(town, p: Dictionary) -> void:
	var s: Dictionary=town.s
	var track:=FlagStore.track(p)
	var at: int=track[roundi(p.position)]
	var goal: int=p.post
	# While its road has more to carry the crew does not walk back to
	# the middle. It stays at the flag just reached, or steps back to
	# it from the door, and sets out again from there.
	if not p.mule and road(s,p) and not loads(town,p).is_empty():
		goal=FlagStore.target(p.line,p.forward)
		# Coming back from a door, the place to stand is chosen now.
		if not p.line.has(at): turn(town,p)
	var path: Array=[at]
	if at!=goal:
		if track.has(goal):
			path=track.duplicate()
			if path.find(at)>path.find(goal):
				path.reverse()
			path=path.slice(path.find(at),path.find(goal)+1)
		else:
			path=town.route(at,goal)
	var team: Array=[]
	for id in p.staff:
		team.append(s.people[id])
	for id in PackTrains.travelling(p):team.append(s.mules[id])
	p.erase("train")
	for member in team:
		member.site=goal
		if path.size()>1:
			Residents.leave(s,member,"post",path)
		else:
			member.phase="ready"
			member.since=s.tick
	if p.has("trip"):
		p.position=float(p.line.size()-1 if p.forward else 0)
		p.erase("trip")
	var owner:=of(s,p.staff[0])
	if owner:owner.last=s.tick
	p.erase("staff")
	p.erase("post")
	if p.has("former_team"):reduce(town,p)
	if p.has("pack") and not p.line.has(s.mules[p.pack].site):
		town.PackTrains.release(town,p)
