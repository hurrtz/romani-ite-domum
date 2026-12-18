extends RefCounted

const Residents = preload("residents.gd")
const FlagStore = preload("flag_store.gd")
const G = Residents.G
const Trades = Residents.Trades
const AUTO := -1
const QUIET := 175
const REST := 60

# A road is the stretch between two flags. The player staffs roads.
# The step from a flag to a door borrows the crew of a road there.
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

# A doorstep borrows hands. Ask the road that this load leaves on or
# arrived by, then another road at the flag that has enough of them
# free or still to call. When every road there is busy the door calls
# its own hands from the homes, so the door and the road work at the
# same time. Once it has them it keeps to them: they are one step away
# and leave again when the door falls quiet. The same holds where no
# road at the flag has carriers, so a workshop still brings its goods
# as far as the flag.
static func host(s: Dictionary, graph, lane: Dictionary, q := {}, hands := 0) -> Dictionary:
	if road(s,lane):
		return lane
	var flag: int=lane.line.front()
	var roads:=[]
	for index in graph.ends.get(flag,[]):
		if road(s,s.carriers[index]) and s.carriers[index].quota!=0:
			roads.append(s.carriers[index])
	if roads.is_empty() or (hands and lane.crew.size()>=hands):
		return lane
	if q:
		var i: int=q.cursor
		var key:=-1
		if q.path[i]==flag and i>0:
			key=G.edge(q.path[i-1],flag)
		elif q.path[i]!=flag and i+2<q.path.size():
			key=G.edge(flag,q.path[i+2])
		var index: int=graph.owner.get(key,-1)
		if index>=0 and s.carriers[index] in roads:
			roads.erase(s.carriers[index])
			roads.push_front(s.carriers[index])
	if not hands:
		return roads.front()
	# A road that the player has set too low for this load is not busy:
	# the load waits at its door until the road is staffed.
	var able:=false
	for other in roads:
		if spare(s,other)>=hands:
			return other
		able=able or other.quota==AUTO or other.quota>=hands
	return lane if able else roads.front()

# Hands that a road could give now: its people who are not carrying
# and the places it may still fill.
static func spare(s: Dictionary, lane: Dictionary) -> int:
	var n: int=(3 if lane.quota==AUTO else lane.quota)-lane.crew.size()
	for id in lane.crew:
		if s.people[id].phase in ["ready","post","out"]:
			n+=1
	return n

static func quota(town, index: int, n: int) -> String:
	var s: Dictionary=town.s
	if index<0 or index>=s.carriers.size() or not road(s,s.carriers[index]):
		return "Choose a road between two flags"
	if n<AUTO or n>3:
		return "Choose Auto or up to three residents"
	var lane: Dictionary=s.carriers[index]
	lane.quota=n
	if n>=0:
		trim(town,lane,n)
	return ""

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

static func need(town, p: Dictionary, q: Dictionary) -> int:
	return 1 if p.mule else town.Relay.HANDS.get(q.good,1)

static func hire(town, pool, lane: Dictionary, n: int) -> bool:
	var s: Dictionary=town.s
	var extra: int=n-lane.crew.size()
	if extra<=0:
		return true
	var cell:=station(lane)
	if not lane.has("finishing") and town.closing and (town.Roadworks.crosses(town.closing,lane.line) or not town.open_trip(town.depot(cell),cell)):
		return false
	if not town.linked.has(cell):
		return false
	var jobs:=[]
	jobs.resize(extra)
	jobs.fill(Trades.CARRIER)
	pool.finishing=lane.has("finishing")
	var crew: Array=pool.call_up(town,cell,jobs,"flag",lane.crew.size(),true)
	pool.finishing=false
	var places:=[0,1,2]
	for id in lane.crew: places.erase(s.people[id].seat)
	for id in crew: s.people[id].seat=places.pop_front()
	lane.crew.append_array(crew)
	return not crew.is_empty()

# Hands that stand idle on an automatic road move on to the road that
# needs them, the nearest first: walking home and being called out
# again cost a growing town a fifth of its carrying. They rest beside
# their own road first, because a workshop's next load is soon there.
# Door hands go home instead, and nobody changes roads without a walk:
# whoever already stands on the other road stays with their own.
static func lend(town, lane: Dictionary, n: int) -> void:
	var s: Dictionary=town.s
	var cell:=station(lane)
	if not town.linked.has(cell):
		return
	if not lane.has("finishing") and town.closing and (town.Roadworks.crosses(town.closing,lane.line) or not town.open_trip(town.depot(cell),cell)):
		return
	while lane.crew.size()<n:
		var from := {}
		var pick := -1
		var gap := 0
		for other in s.carriers:
			if other.id==lane.id or other.quota!=AUTO or other.need>0 or other.has("staff") or s.tick-other.last<REST or not road(s,other):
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
		var places:=[0,1,2]
		for id in lane.crew: places.erase(s.people[id].seat)
		mover.seat=places.front()
		mover.erase("rank")
		lane.crew.append(pick)

# Book whole teams in consignment order. Never leave the last three
# residents spread over three different logs. A quiet automatic road
# lends hands back to the village. A manual quota stays until changed.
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
		var hands:=need(town,p,q)
		var lane:=host(s,graph,p,q,hands)
		lane.need=maxi(lane.need,hands)
		if town.Roadworks.affected(town.closing,q):
			lane.finishing=true
		lane.last=s.tick
		queue[lane.id]=true
		# The oldest load decides where a free crew goes next.
		if not calls.has(lane.id) and not p.has("staff"):
			var spot:=base(s,p,q)
			if not p.mule and road(s,p):
				for stop in [p.line.front(),p.line.back()]:
					if waiting(s,lane,stop).size()>=hands:
						spot=stop
			calls[lane.id]=[spot,hands]
	for index in queue:
		var lane: Dictionary=s.carriers[index]
		if lane.quota==AUTO and lane.crew.size()<lane.need:
			lend(town,lane,lane.need)
	pool.hold()
	var tight: bool=pool.all.size()<5
	for lane in s.carriers:
		for id in lane.crew.duplicate():
			var person: Dictionary=s.people[id]
			if person.phase in ["ready","out"] and (s.sites[person.home].closing or pool.recall.has(id)):
				depart(town,lane,id)
		if lane.quota!=AUTO:
			var target: int=maxi(lane.quota,lane.need if lane.has("finishing") else 0)
			trim(town,lane,target)
			hire(town,pool,lane,target)
		elif s.tick-lane.last>=(12 if tight else QUIET):
			trim(town,lane,0)
		elif tight and lane.need:
			trim(town,lane,lane.need)
	for index in queue:
		var lane: Dictionary=s.carriers[index]
		if lane.quota==AUTO:
			hire(town,pool,lane,lane.need)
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
		if lane.has("pack") and lane.mule and not lane.has("staff"):
			var animal: Dictionary=s.mules[lane.pack]
			if animal.phase=="ready" and animal.site!=home and lane.line.has(animal.site):
				lane.mule=false
				lane.erase("hitched")
				lane.erase("harness")
				Residents.leave(s,animal,"post",way(lane,animal.site,home))
				animal.site=home

static func join(town, p: Dictionary, q: Dictionary) -> bool:
	var s: Dictionary=town.s
	var n:=need(town,p,q)
	var lane:=host(s,town.sections,p,q,n)
	if lane.quota!=AUTO and n>lane.quota and not town.Roadworks.affected(town.closing,q):
		return false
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
		pack.phase="carry"
		pack.since=s.tick
	# Along the road the crew keeps one order: the lowest seat walks
	# nearest the far flag. Whoever leads the loaded walk goes first,
	# so nobody has to change places on the way.
	p.forward=town.Relay.forward(q,p.line)
	var team: Array=free.slice(0,n)
	team.sort_custom(func(a,b):return (s.people[a].seat<s.people[b].seat)==p.forward)
	p.staff=team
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
	if lane.mule: people.append(s.mules[lane.pack])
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
	for id in [lane.job,lane.extra]:
		if id>=0: s.freight[id].runner=-1
	lane.job=-1
	lane.extra=-1
	lane.wait=0
	lane.velocity=0.0
	for field in ["called","staff","post"]: lane.erase(field)

# Something else for this road already lies at the flag just reached.
static func more(s: Dictionary, graph, p: Dictionary, cell: int) -> bool:
	for q in s.freight.values():
		if q.runner<0 and q.aboard and q.path[q.cursor]==cell and q.cursor+1<q.path.size():
			if graph.owner.get(G.edge(cell,q.path[q.cursor+1]),-1)==p.id:
				return true
	return false

# Everyone walks back after putting down the load. A section is free for
# another trip once its last people have released the goods.
static func stand_down(town, p: Dictionary) -> void:
	var s: Dictionary=town.s
	var track:=FlagStore.track(p)
	var at: int=track[roundi(p.position)]
	var goal: int=p.post
	# With the next load at their feet the crew stays for it.
	if not p.mule and road(s,p) and p.line.has(at) and more(s,town.sections,p,at):
		goal=at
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
	if p.mule:
		team.append(s.mules[p.pack])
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
	if owner:
		owner.last=s.tick
	p.erase("staff")
	p.erase("post")
	if p.has("pack") and not p.line.has(s.mules[p.pack].site):
		town.PackTrains.release(town,p)
