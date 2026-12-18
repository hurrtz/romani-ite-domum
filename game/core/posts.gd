extends RefCounted

const Residents = preload("residents.gd")
const FlagStore = preload("flag_store.gd")
const G = Residents.G
const Trades = Residents.Trades
const AUTO := -1
const QUIET := 175

static func rebuild(s: Dictionary, graph) -> void:
	for r in graph.flags:
		if not s.posts.has(r):
			s.posts[r]={"quota":AUTO,"crew":[],"last":s.tick,"need":0}
	for r in s.posts.keys():
		if not graph.flags.has(r):
			assert(s.posts[r].crew.is_empty())
			s.posts.erase(r)

static func quota(town, cell: int, n: int) -> String:
	if not town.s.posts.has(cell):
		return "Choose a flag"
	if n<AUTO or n>3:
		return "Choose Auto or up to three residents"
	var post: Dictionary=town.s.posts[cell]
	post.quota=n
	if n>=0:
		trim(town,post,n)
	return ""

static func waiting(s: Dictionary, post: Dictionary) -> Array:
	var result := []
	for id in post.crew:
		if s.people[id].phase=="ready":
			result.append(id)
	return result

static func depart(town, post: Dictionary, id: int) -> void:
	var people: Dictionary=town.s.people
	Residents.recall(town,people[id])
	post.crew.erase(id)

static func trim(town, post: Dictionary, n: int) -> void:
	for i in range(post.crew.size()-1,-1,-1):
		if post.crew.size()<=n:
			break
		var id: int=post.crew[i]
		var p: Dictionary=town.s.people[id]
		if p.phase in ["carry","post"]:
			continue
		depart(town,post,id)

# The receiving crew walks to the last flag for the load. A door shares the
# adjacent flag. A pack animal works both directions from its own stop.
static func base(s: Dictionary, p: Dictionary, q: Dictionary) -> int:
	if p.mule:
		return s.mules[p.pack].site
	if s.posts.has(p.line.back()) and p.line.find(q.path[q.cursor+1])>p.line.find(q.path[q.cursor]):
		return p.line.back()
	return p.line.front()

static func need(town, p: Dictionary, q: Dictionary) -> int:
	return 1 if p.mule else town.Relay.HANDS.get(q.good,1)

static func hire(town, pool, cell: int, n: int) -> bool:
	var s: Dictionary=town.s
	var post: Dictionary=s.posts[cell]
	var extra: int=n-post.crew.size()
	if extra<=0:
		return true
	if not post.has("finishing") and town.closing and (town.closing.posts.has(cell) or not town.open_trip(town.depot(cell),cell)):
		return false
	if not town.linked.has(cell):
		return false
	var jobs:=[]
	jobs.resize(extra)
	jobs.fill(Trades.CARRIER)
	var crew: Array=pool.call_up(town,cell,jobs,"flag",post.crew.size(),true)
	var places:=[0,1,2]
	for id in post.crew: places.erase(s.people[id].seat)
	for id in crew: s.people[id].seat=places.pop_front()
	post.crew.append_array(crew)
	return not crew.is_empty()

# Book whole teams in consignment order. Never leave the last three
# residents spread over three different logs. A quiet automatic flag
# lends hands back to the village. A manual quota stays until changed.
static func staff(town, pool) -> void:
	var s: Dictionary=town.s
	var queue := {}
	var demand:={}
	var stores:=FlagStore.new(s)
	for post in s.posts.values():
		post.need=0
		post.erase("finishing")
	for key in s.freight:
		var q: Dictionary=s.freight[key]
		if q.runner>=0:
			continue
		var p: Dictionary=s.carriers[town.Relay.owner(q,town.sections)]
		var dest:=FlagStore.destination(p.line,town.Relay.forward(q,p.line),q)
		if s.markers.has(dest) and not stores.open(s,dest,key): continue
		var cell:=base(s,p,q)
		var post: Dictionary=s.posts[cell]
		var required:=need(town,p,q)
		post.need=maxi(post.need,required)
		if post.quota==AUTO:
			if not demand.has(cell):demand[cell]={}
			demand[cell][p.id]=maxi(required,demand[cell].get(p.id,0))
		if town.Roadworks.affected(town.closing,q):
			post.finishing=true
		post.last=s.tick
		queue[cell]=true
	pool.hold()
	var tight: bool=pool.all.size()<5
	for cell in s.posts:
		var post: Dictionary=s.posts[cell]
		for id in post.crew.duplicate():
			var person: Dictionary=s.people[id]
			if person.phase in ["ready","out"] and (s.sites[person.home].closing or pool.recall.has(id)):
				depart(town,post,id)
		if post.quota!=AUTO:
			var target: int=maxi(post.quota,post.need if post.has("finishing") else 0)
			trim(town,post,target)
			hire(town,pool,cell,target)
		elif s.tick-post.last>=(12 if tight else QUIET):
			trim(town,post,0)
		elif tight and post.need:
			trim(town,post,post.need)
	for cell in queue:
		var post: Dictionary=s.posts[cell]
		if post.quota==AUTO:
			hire(town,pool,cell,post.need)
	# With people to spare a junction can work several different streets
	# at once. Finish filling the first shift everywhere before calling
	# helpers. A queue of goods on one lane still needs only one team.
	if pool.all.size()<6 or not demand:return
	for lane in s.carriers:
		if lane.has("staff") and demand.has(lane.post):
			var active:Dictionary=demand[lane.post]
			active[lane.id]=maxi(lane.staff.size(),active.get(lane.id,0))
	for cell in demand:
		var parallel:=0
		for hands in demand[cell].values():parallel+=hands
		var goal:=mini(3,parallel)
		if goal>s.posts[cell].crew.size() and pool.all.size()>=5+goal-s.posts[cell].crew.size():
			hire(town,pool,cell,goal)

static func join(town, p: Dictionary, q: Dictionary) -> bool:
	var s: Dictionary=town.s
	var cell:=base(s,p,q)
	var post: Dictionary=s.posts[cell]
	var n:=need(town,p,q)
	if post.quota!=AUTO and n>post.quota and not town.Roadworks.affected(town.closing,q):
		return false
	var free:=waiting(s,post)
	if free.size()<n:
		return false
	if p.mule:
		var pack: Dictionary=s.mules[p.pack]
		if pack.phase!="ready":
			return false
		pack.phase="carry"
		pack.since=s.tick
	p.staff=free.slice(0,n)
	p.post=cell
	for id in p.staff:
		s.people[id].phase="carry"
		s.people[id].last_lane=p.badge
		s.people[id].since=s.tick
	post.last=s.tick
	p.forward=town.Relay.forward(q,p.line)
	var dest:=FlagStore.destination(p.line,p.forward,q)
	if dest!=FlagStore.target(p.line,p.forward):
		FlagStore.extend(p,dest)
	p.position=float(FlagStore.track(p).find(cell))
	p.velocity=0.0
	return true

# A newly planted flag may cut an empty approach in half. Leave the
# consignment in its place and reverse the actual steps back to base.
static func turn_back(s: Dictionary, lane: Dictionary) -> void:
	var people: Array=[]
	for id in lane.staff: people.append(s.people[id])
	if lane.mule: people.append(s.mules[lane.pack])
	if lane.has("trip"):
		# The empty approach never travelled the final door step.
		if not lane.forward:lane.position-=1.
		lane.erase("trip")
	var toward_end: bool=lane.post==lane.line.back()
	var pos: float=lane.position if toward_end else lane.line.size()-1-lane.position
	var route: Array=lane.line.duplicate()
	if not toward_end: route.reverse()
	route=route.slice(floori(pos))
	for member in people:
		if route.size()==1:
			member.phase="ready"
			member.since=s.tick
		else:
			Residents.leave(s,member,"post",route,pos-floorf(pos))
	for id in [lane.job,lane.extra]:
		if id>=0: s.freight[id].runner=-1
	lane.job=-1
	lane.extra=-1
	lane.wait=0
	lane.velocity=0.0
	for field in ["called","staff","post"]: lane.erase(field)

# Everyone walks back after putting down the load. A section is free for
# another trip once its last people have released the goods.
static func stand_down(town, p: Dictionary) -> void:
	var s: Dictionary=town.s
	var track:=FlagStore.track(p)
	var at: int=track[roundi(p.position)]
	var path: Array=[at]
	if at!=p.post:
		if track.has(p.post):
			path=track.duplicate()
			if path.front()!=at:
				path.reverse()
			path.resize(path.find(p.post)+1)
		else:
			path=town.route(at,p.post)
	var team: Array=[]
	for id in p.staff:
		team.append(s.people[id])
	if p.mule:
		team.append(s.mules[p.pack])
	for member in team:
		if path.size()>1:
			Residents.leave(s,member,"post",path)
		else:
			member.phase="ready"
			member.since=s.tick
	if p.has("trip"):
		p.position=float(p.line.size()-1 if p.forward else 0)
		p.erase("trip")
	s.posts[p.post].last=s.tick
	p.erase("staff")
	p.erase("post")
	if p.has("pack") and not p.line.has(s.mules[p.pack].site):
		town.PackTrains.release(town,p)
