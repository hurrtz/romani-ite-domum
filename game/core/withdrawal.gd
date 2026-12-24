extends RefCounted

const G=preload("grid.gd")

# Settlers II: somebody cut off from the roads looks for a flag within
# ten steps that still leads to a warehouse; otherwise they wander
# twenty to forty steps and look again, three times, then die
# (RttR noFigure::StartWandering, WANDER_TRYINGS, WANDER_RADIUS).
const REACH := 10
const WANDER := Vector2i(20,40)
const TRIES := 3

# Resolve a one-off walk, never an edge in the road or freight graph.
# Search from the person's current end of the broken link to the nearest
# point connected to the destination. Use the street from that point on.
# known keeps the ground and the streets for several people sent at once.
static func route(town,start:int,dest:int,reach:=-1,known:={}) -> Array:
	if start==dest:return [dest]
	var s:Dictionary=town.s
	var streets:Dictionary=town.sections.walking
	if not known.has(dest):
		known[dest]=G.connected(s.roads,streets,[dest])
		known[dest].erase(dest)
		known[dest][town.front(dest)]=true
	var goals:Dictionary=known[dest]
	var door:int=town.front(dest)
	var head:=[start]
	if s.sites.has(start):
		start=town.front(start)
		head.append(start)
	if not goals.has(start):
		if not known.has("ground"):
			var free:={}
			for n in s.land:
				if s.land[n]=="" and not G.occupied(s,n) and not town.footprints.has(n) and not town.Landmarks.blocks(s,n):
					free[n]=true
			known.ground=free
		var ground:Dictionary=known.ground
		var field:=G.path(start,-1,ground,goals,false,{},null,s)
		if not field:
			# Some older towns have closed-in entrances. The original
			# walk can still use the former road outside the claim.
			ground=ground.duplicate()
			for n in s.land:
				if not s.sites.has(n):ground[n]=true
			field=G.path(start,-1,ground,goals,false,{},null,s)
		if not field:return []
		if reach>=0 and field.size()-1>reach:return []
		head.append_array(field.slice(1))
	var junction:int=head.back()
	if junction==door:head.append(dest)
	else:
		var tail:=G.path(junction,dest,goals,{},true,s.paving,streets,{},[],s.rise,s.fortified)
		if not tail:return []
		head.append_array(tail.slice(1))
	return head

# Missing links belong to a particular walk only. A second edit can
# refresh this list, and a restored street can cover a former gap.
static func remember(p:Dictionary,edges:Dictionary) -> void:
	var gaps:=[]
	for i in range(1,p.path.size()):
		var link:=G.edge(p.path[i-1],p.path[i])
		if not edges.has(link):gaps.append(link)
	if gaps:p.detour=gaps
	else:p.erase("detour")

# The first step of a walk is done and its place no longer matters.
static func shorten(p:Dictionary) -> void:
	if p.has("detour") and p.detour.front()==G.edge(p.path[0],p.path[1]):
		p.detour=p.detour.slice(1)
		if not p.detour:p.erase("detour")
	p.path=p.path.slice(1)
	p.position-=1.
	# So does the rest of a walk that began in the yard.
	p.erase("outing")
	p.erase("stride")

static func valid(p:Dictionary,edges:Dictionary) -> bool:
	if not p.has("detour"):return true
	if p.phase!="back" or not p.detour is Array or p.detour.is_empty() or p.detour.size()>=p.path.size():return false
	var seen:=0
	for i in range(1,p.path.size()):
		if not p.path[i-1] is int or not p.path[i] is int:return false
		var edge:=G.edge(p.path[i-1],p.path[i])
		if seen<p.detour.size() and p.detour[seen]==edge:seen+=1
		elif not edges.has(edge):return false
	return seen==p.detour.size()

static func credit(s:Dictionary,hall:int,good:String,amount:=1) -> void:
	if good.begins_with("kit/"):s.equipment[good.trim_prefix("kit/")]+=amount
	else:
		var stock:Dictionary=s.sites[hall].stock
		stock[good]=stock.get(good,0)+amount
	s.deliveries+=amount

static func arrive(s:Dictionary,p:Dictionary) -> void:
	p.erase("detour")
	p.erase("row_to")
	for good in p.get("rescued",[]):credit(s,p.home,good)
	p.erase("rescued")

# Before a lane disappears take a snapshot of the walk, including its
# fractional position. Ready carriers wait at the geometric midpoint.
static func origin(town,lane:Dictionary,p:Dictionary) -> Array:
	if lane.has("boat") and p.phase in ["carry","post","ready"]:
		var x:float=lane.position
		if p.phase=="post":
			var first:int=lane.line.find(p.path.front())
			x=first+signi(lane.line.find(p.path.back())-first)*p.position
		elif p.phase=="ready":
			x=town.Posts.middle(lane.line) if p.site==town.Posts.station(lane) else lane.line.find(p.site)
		return [lane.line,x,true]
	if p.phase=="carry":return [town.Relay.FlagStore.track(lane),lane.position]
	if p.path:return [p.path,p.position]
	if p.phase=="ready" and not town.Residents.is_mule(p) and not p.has("turn") and town.Posts.road(town.s,lane) and p.site==town.Posts.station(lane):
		return [lane.line,town.Posts.middle(lane.line)]
	return [[p.site],0.]

static func send_home(town,p:Dictionary,snapshot:Array,known:={}) -> void:
	var s:Dictionary=town.s
	var track:Array=snapshot[0]
	var pos:float=snapshot[1]
	var lo:=floori(pos)
	var hi:=ceili(pos)
	var afloat:=snapshot.size()==3 and pos>0. and pos<track.size()-1
	var endpoints:=[lo] if lo==hi else [lo,hi]
	if afloat:endpoints=[0,track.size()-1]
	var from:=G.unproject(G.point(track,pos))
	# Settlers II: anybody cut off walks to whichever warehouse is nearest.
	var halls:=G.hubs(s)
	halls.sort_custom(func(a,b):return G.squared(from-G.offset(a))<G.squared(from-G.offset(b)))
	var home:int=p.home
	var best:=[]
	var cursor:=0.
	var cost:=INF
	for hall in halls:
		for i in endpoints:
			var line:=route(town,track[i],hall,-1 if afloat or town.Residents.is_mule(p) else REACH,known)
			if not line:continue
			var distance:=G.duration(line,s.paving,s.rise,s.fortified)
			if not afloat and lo!=hi and line.size()>1 and line[1]==track[hi if i==lo else lo]:continue
			distance+=10.*absf(pos-i)
			if distance>=cost:continue
			cost=distance
			home=hall
			cursor=0.
			if afloat:
				var crossing:=track.duplicate()
				if i==0:crossing.reverse()
				line=crossing+line.slice(1)
				p.row_to=track.size()-1
				p.site=track[i]
				cursor=pos if i else track.size()-1-pos
			elif lo!=hi:
				line.push_front(track[hi if i==lo else lo])
				cursor=1.-absf(pos-i)
			best=line
		if best:break
	if town.Residents.is_mule(p):p.home=home
	else:town.Residents.move_in(s,p,home)
	for field in ["rank","stood","turn","reversing","last_lane","road"]:p.erase(field)
	if snapshot.size()==3 and not afloat:p.site=track[lo]
	if best.size()<2 and not afloat and not town.Residents.is_mule(p):
		for field in ["rank","stood","turn","reversing","last_lane","road"]:p.erase(field)
		wander(town,p,track[lo])
		return
	if best.size()<2:
		arrive(s,p)
		if town.Residents.is_mule(p):
			p.phase="idle"
			p.site=-1
			p.path=[]
			p.position=0.
		else:town.Residents.home(s,p)
		return
	town.Residents.leave(s,p,"back",best,cursor)
	remember(p,town.sections.owner)

static func ground(town) -> Dictionary:
	var s:Dictionary=town.s
	var free:={}
	for n in s.land:
		if s.land[n]=="" and not G.occupied(s,n) and not town.footprints.has(n) and not town.Landmarks.blocks(s,n):
			free[n]=true
	return free

# One wander leg: a random free point twenty to forty steps away.
static func leg(free:Dictionary,start:int,rng:RandomNumberGenerator) -> Array:
	var parent:={start:-1}
	var depth:={start:0}
	var queue:=[start]
	var far:=[]
	var i:=0
	while i<queue.size():
		var here:int=queue[i]
		i+=1
		if depth[here]>=WANDER.x:far.append(here)
		if depth[here]>=WANDER.y:continue
		for step in G.STEPS:
			var n:int=here+step
			if parent.has(n) or not free.has(n) or absi(n%G.SIDE-here%G.SIDE)>1:continue
			parent[n]=here
			depth[n]=depth[here]+1
			queue.append(n)
	if far.is_empty():return []
	var here:int=far[rng.randi_range(0,far.size()-1)]
	var path:=[]
	while here!=-1:
		path.push_front(here)
		here=parent[here]
	return path

static func wander(town,p:Dictionary,start:int) -> void:
	var s:Dictionary=town.s
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([s.tick,p.id,start])
	var free:=ground(town)
	free[start]=true
	var walk:=[start]
	for attempt in TRIES:
		var step:=leg(free,walk.back(),rng)
		if step.size()<2:break
		walk.append_array(step.slice(1))
		var halls:=G.hubs(s)
		halls.sort_custom(func(a,b):return G.hops(walk.back(),a)<G.hops(walk.back(),b))
		for hall in halls:
			var line:=route(town,walk.back(),hall,REACH)
			if line:
				town.Residents.move_in(s,p,hall)
				town.Residents.leave(s,p,"back",walk+line.slice(1))
				remember(p,town.sections.owner)
				return
	p.perish=true
	if walk.size()<2:walk.append(walk[0])
	town.Residents.leave(s,p,"back",walk)
	remember(p,town.sections.owner)
