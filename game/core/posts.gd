extends RefCounted

const PackTrains = preload("pack_trains.gd")
const Residents = preload("residents.gd")
const FlagStore = preload("flag_store.gd")
const G = Residents.G
const Trades = Residents.Trades
const AUTO := -1

# One carrier serves a working stretch. A doorstep is its own short
# route, so the adjacent carrier can keep a job in progress.
static func road(s: Dictionary, lane: Dictionary) -> bool:
	return s.markers.has(lane.line.back())

# Keep a discrete destination for the approach from home. A single
# porter waits halfway along the route, including between two flags.
static func station(lane: Dictionary) -> int:
	return lane.line[(lane.line.size()-1)/2]

static func middle(line:Array) -> float:
	var length:=0.
	for i in line.size()-1:
		length+=G.span(line[i],line[i+1])
	return G.cover(line,0.,line.size()-1,length*.5)[0]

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
	var worker: Dictionary=town.s.people[id]
	Residents.recall(town,worker)
	worker.erase("rank")
	worker.erase("stood")
	if worker.phase=="back":
		worker.road=lane.badge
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

# Settlers II: the nearest warehouse sends one of its helpers to every
# road (GamePlayer.cpp:662-694). Without a free helper the road waits.
static func helper(town, cell: int, boat:=false) -> int:
	var best:=INF
	var choice:=-1
	for p in town.s.people.values():
		if p.phase!="idle" or p.trade!="" or not town.connected(p.home):continue
		if boat and town.s.sites[p.home].stock.get("boat",0)<1:continue
		if town.closing and not town.open_trip(p.home,cell):continue
		# A warehouse without a road to this one has nobody to send.
		var trip:Dictionary=town.journey(p.home,cell)
		if trip.path.is_empty():continue
		if trip.time<best:
			best=trip.time
			choice=p.id
	return choice

static func hire(town, lane: Dictionary) -> void:
	if lane.crew:return
	var cell:=station(lane)
	if lane.has("boat"):
		# Walk from the Hall to a landing before rowing to mid-channel.
		cell=lane.line.front() if town.linked.has(lane.line.front()) else lane.line.back()
	if not town.linked.has(cell):return
	if town.closing and not lane.has("finishing"):
		var cut:Dictionary=town.closing
		if cut.lines.has(lane.id) or cut.posts.has(lane.line.front()) or cut.posts.has(lane.line.back()):
			return
	var id:=helper(town,cell,lane.has("boat"))
	if id<0:
		# A boatman takes a boat from his warehouse; the shipyard makes one.
		if lane.has("boat"):town.s.boats_wanted=true
		return
	if lane.has("boat"):
		town.s.sites[town.s.people[id].home].stock.boat-=1
		town.s.people[id].rowing=true
	town.s.people[id].hall_hand=true
	Residents.send(town,id,Trades.CARRIER,"flag",cell,0)
	lane.crew=[id]

static func warehouse(s:Dictionary,cell:int) -> bool:
	return s.sites.get(cell,{}).get("kind") in ["hall","store","harbour"]

static func staff(town) -> void:
	var s: Dictionary=town.s
	var graph=town.sections
	var calls := {}
	var stores:=FlagStore.new(s)
	for lane in s.carriers:
		lane.need=0
		lane.erase("finishing")
	for key in s.freight:
		var q: Dictionary=s.freight[key]
		# A ware whose road was just cut chooses a new one before it calls.
		if q.runner>=0 or q.get("reroute",false):
			continue
		var p: Dictionary=s.carriers[town.Relay.owner(q,graph)]
		var dest:=FlagStore.destination(p.line,town.Relay.forward(q,p.line),q,p.has("boat"))
		if s.markers.has(dest) and not stores.open(s,dest,key): continue
		var lane:=p
		lane.need=1
		if town.Roadworks.affected(town.closing,q):
			lane.finishing=true
		lane.last=s.tick
		# The oldest load decides where a free crew goes next.
		if not p.mule and not calls.has(lane.id) and not p.has("staff"):
			var spot:=base(s,p,q)
			if not p.mule and road(s,p):
				for stop in [p.line.front(),p.line.back()]:
					if not waiting(s,lane,stop).is_empty():
						spot=stop
			calls[lane.id]=[spot,1]
	for lane in s.carriers:
		if lane.has("former_team"):reduce(town,lane)
		# A lone Hall flag has no road to serve until the first connection.
		if not lane.need and warehouse(s,lane.line.back()) and graph.ends[lane.line.front()].size()==1:
			trim(town,lane,0)
			continue
		# Settlers II: a workshop's own worker sets its goods down at the
		# flag. Only warehouses keep staff at their door; any other doorway
		# calls a helper just for the odd load that must leave by it.
		if not road(s,lane) and not lane.need and not warehouse(s,lane.line.back()):
			trim(town,lane,0)
			continue
		hire(town,lane)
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
			stroll(s,lane,person,path)
			person.site=want
		if lane.has("pack") and not lane.has("staff") and not lane.need:
			for id in PackTrains.assigned(lane):
				var animal:Dictionary=s.mules[id]
				if animal.phase!="ready" or animal.site==home or not lane.line.has(animal.site):continue
				if id==lane.pack:
					lane.mule=false
					lane.erase("hitched")
					lane.erase("harness")
				stroll(s,lane,animal,way(lane,animal.site,home))
				animal.site=home

static func join(town, p: Dictionary, q: Dictionary) -> bool:
	var s: Dictionary=town.s
	var n:=0 if p.mule else 1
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
	# Settlers II: a carrier on the way back to the middle takes the next
	# load from where they are (nofCarrier::addWareJob).
	var spot:=-1.
	if not p.mule and free.is_empty() and p.crew.size()==1:
		spot=underway(s,lane,s.people[p.crew[0]])
		if spot>=0.:free=[p.crew[0]]
	if free.size()<n:
		return false
	if p.mule:
		var pack: Dictionary=s.mules[p.pack]
		if pack.phase!="ready":
			spot=underway(s,lane,pack)
			if spot<0. or p.has("spares"):return false
			halt(s,pack)
		PackTrains.start_trip(s,p)
	p.forward=town.Relay.forward(q,p.line)
	p.staff=free.slice(0,n)
	p.post=base(s,p,q)
	for i in n:
		var member: Dictionary=s.people[p.staff[i]]
		if spot>=0.:halt(s,member)
		member.phase="carry"
		member.site=p.post
		member.last_lane=p.badge
		member.since=s.tick
		member.rank=i
	lane.last=s.tick
	var dest:=FlagStore.destination(p.line,p.forward,q,p.has("boat"))
	if dest!=FlagStore.target(p.line,p.forward):
		FlagStore.extend(p,dest)
	var path:=FlagStore.track(p)
	p.position=float(path.find(cell))
	if n==1 and p.crew.size()==1 and cell==p.post and not s.people[p.staff[0]].has("turn"):
		p.position=path.find(p.line.front())+middle(p.line)
	if spot>=0.:p.position=path.find(p.line.front())+spot
	p.velocity=0.0
	return true

# How far along the road somebody has come on the way back to its middle,
# counted in plots from its first flag, or -1 for anybody else. Whoever
# delivered at a door is on the road again from its flag onwards.
static func underway(s: Dictionary, lane: Dictionary, person: Dictionary) -> float:
	if person.phase!="post" or person.path.is_empty() or not road(s,lane) or person.site!=station(lane):return -1.
	var first:=0
	while first<person.path.size() and not lane.line.has(person.path[first]):first+=1
	var left:int=person.path.size()-1-first
	if left<1 or person.position<first:return -1.
	return lerpf(lane.line.find(person.path[first]),middle(lane.line),(person.position-first)/left)

# The middle of a road lies between two plots as often as on one. Whoever
# walks to it or away from it covers that half link at the same pace.
static func stroll(s: Dictionary, lane: Dictionary, person: Dictionary, path: Array) -> void:
	Residents.leave(s,person,"post",path)
	var home:=station(lane)
	if lane.crew.size()>1 or path.size()<2 or home not in [path.front(),path.back()]:return
	var here:int=lane.line.find(home)
	var beside:int=lane.line.find(path[1] if path.front()==home else path[-2])
	if beside<0:return
	var links:=path.size()-1.
	person.pace*=(links+(middle(lane.line)-here)*signf(here-beside))/links

static func halt(s: Dictionary, person: Dictionary) -> void:
	person.phase="ready"
	person.path=[]
	person.position=0.
	person.since=s.tick
	person.erase("turn")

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
		if id>=0:
			s.freight[id].runner=-1
			s.freight[id].erase("berth")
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
		var dest:=FlagStore.destination(p.line,town.Relay.forward(q,p.line),q,p.has("boat"))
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
	var goal: int=station(p) if p.mule and road(s,p) else p.post
	# While its road has more to carry the crew does not walk back to
	# the middle. It stays at the flag just reached, or steps back to
	# it from the door, and sets out again from there.
	if road(s,p) and not loads(town,p).is_empty():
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
			stroll(s,p,member,path)
		else:
			member.phase="ready"
			member.since=s.tick
	if p.has("trip"):
		p.position=float(p.line.size()-1 if p.forward else 0)
		p.erase("trip")
	var owner:=of(s,p.staff[0]) if p.staff else p
	if owner:owner.last=s.tick
	p.erase("staff")
	p.erase("post")
	if p.has("former_team"):reduce(town,p)
	if p.has("pack") and not p.line.has(s.mules[p.pack].site):
		town.PackTrains.release(town,p)
