extends RefCounted

const G=preload("grid.gd")
const Lands=preload("geology.gd")
const Ground=Lands.Terrain
const ROLES:={"scout":"Scout","survey":"Geologist"}
const PACE:=.97
# The geologist follows RttR figures/nofGeologist.cpp and nodeObjs/noSign.cpp.
# He places 15 signs (nofGeologist.cpp:220) at points within 15 of his flag,
# narrowing to two rings past the first usable point and at most 10
# (:287-305). Each point must be reachable in 20 steps (:296). Digging
# takes 100 game frames (:249) and a find 15 more for the cheer (:270).
# A sign stands for 8,500 game frames (noSign.cpp:16-19). Ticks are 6 GF.
const SIGNS:=15
const SEARCH:=15
const NARROW:=10
const STEPS:=20
const DIG_TICKS:=17
const CHEER_TICKS:=3
const SIGN_TICKS:=1417

static func reserved(s:Dictionary,cell:int) -> bool:
	for trip in s.get("patrols",{}).values():
		if trip.job=="survey" and trip.phase in ["out","work"] and trip.target==cell:return true
	return false

# The player sends a geologist to a flag; a scout needs a destination.
static func issue(town,flag:int,job:String,cell:int) -> String:
	var s:Dictionary=town.s
	if not s.markers.has(flag) or not town.linked.has(flag) or not town.open_trip(town.depot(flag),flag) or town.closing.get("posts",{}).has(flag):
		return "Choose a flag connected to the Hall"
	if job not in ROLES:return "Choose a scout or geologist"
	if s.get("patrols",{}).has(flag):return "A party has already left this flag"
	if job=="survey":return ""
	if not s.land.has(cell) or G.occupied(s,cell) or cell==flag:return "Choose a destination on land"
	return ""

# Ground a figure may cross off the roads: buildings, granite and fire
# block, and so does terrain no one may walk (PathConditionHuman.h:19-27).
static func ground(s:Dictionary) -> Dictionary:
	var passable:={}
	for n in s.land:
		if s.land[n] in ["rock","gate"] or s.sites.has(n) or s.get("burns",{}).has(n):continue
		if Ground.passable(s,n):passable[n]=true
	return passable

# Follow roads from the resident's home and the Hall to a departure
# flag. From that flag a field trip may cross woods and the border.
static func route(s:Dictionary,flag:int,cell:int) -> Array:
	var passable:=ground(s)
	if not passable.has(cell):
		# A scout can look at an outcrop from a neighbouring plot.
		var adjacent:={}
		for d in G.STEPS:
			if passable.has(cell+d):adjacent[cell+d]=true
		return G.path(flag,-1,passable,adjacent,false,s.paving,null,{},[],s.rise,s.fortified)
	return G.path(flag,cell,passable,{},false,s.paving,null,{},[],s.rise,s.fortified)

static func order(town,flag:int,job:String,cell:int) -> String:
	var why:=issue(town,flag,job,cell)
	if why:return why
	var s:Dictionary=town.s
	var trail:=[flag]
	if job=="scout":
		trail=route(s,flag,cell)
		if trail.size()<2:return "No field trail from this flag"
	if not s.has("patrols"):s.patrols={}
	var trip:={"job":job,"target":cell if job=="scout" else flag,"trail":trail,"person":-1,"pos":0.,"phase":"waiting","delay":0,"problem":""}
	if job=="survey":
		trip.signs=SIGNS
		trip.nodes=[]
		trip.found=[]
	s.patrols[flag]=trip
	offer(town,town.Hiring.new(s),flag)
	return ""

static func offer(town,pool,flag:int) -> void:
	var trip:Dictionary=town.s.patrols[flag]
	if trip.person>=0:return
	var jobs:=[ROLES[trip.job]]
	var crew:Array=pool.call_up(town,flag,jobs,"field")
	if not crew:
		trip.problem=pool.problem
		return
	trip.problem=""
	trip.person=crew[0]
	trip.phase="road"

static func status(trip:Dictionary) -> String:
	match trip.phase:
		"waiting":return trip.problem
		"road":return "Heading to the flag"
		"work":
			if trip.job=="survey":return "Found ore" if trip.get("cheer",false) else "Digging for ore"
			return "On the lookout"
		"back":return "Returning to the flag"
	if trip.job=="survey":return "Looking for ore · %d signs left"%trip.signs
	return "Scouting"

static func finish(town,flag:int) -> void:
	var s:Dictionary=town.s
	var trip:Dictionary=s.patrols[flag]
	if trip.person>=0:town.Residents.recall(town,s.people[trip.person])
	s.patrols.erase(flag)
	if not s.patrols:s.erase("patrols")
	if trip.has("at"):town.update_sight()

static func turn(trip:Dictionary) -> void:
	trip.trail.reverse()
	trip.pos=trip.trail.size()-1.-trip.pos
	trip.phase="back"
	trip.delay=0

static func recall(town,flag:int) -> void:
	var trip:Dictionary=town.s.get("patrols",{}).get(flag,{})
	if not trip or trip.phase=="back":return
	if not trip.has("at") or (trip.job=="scout" and trip.pos<=0.):
		finish(town,flag)
	elif trip.job=="survey":
		home(town.s,trip,flag)
	else:
		turn(trip)

# Walk time per edge: one flat edge in EDGE_TICKS, slower uphill as in
# RttR noMovable.cpp:73-97.
static func stride(s:Dictionary,trail:Array,pos:float,budget:float) -> float:
	var end:=trail.size()-1
	while pos<end and budget>0.:
		var i:=floori(pos)
		var ticks:=G.EDGE_TICKS*G.climb(s.rise[trail[i+1]]-s.rise[trail[i]])
		var needed:=(i+1.-pos)*ticks
		if budget+.000001<needed:return pos+budget/ticks
		budget-=needed
		pos=i+1.
	return pos

static func ahead(s:Dictionary,trip:Dictionary,partial:float) -> float:
	if trip.phase not in ["out","back"]:return trip.pos
	if trip.job=="survey":return stride(s,trip.trail,trip.pos,partial)
	return G.walk(s,trip.trail,trip.pos,PACE*partial)

static func motion(s:Dictionary,trip:Dictionary,partial:float) -> Vector2:
	return G.point(trip.trail,ahead(s,trip,partial))

# Geologist ------------------------------------------------------------

static func signs(s:Dictionary) -> Dictionary:
	var standing:={}
	for cell in s.get("signs",{}):
		if s.signs[cell].until>s.tick:standing[cell]=s.signs[cell]
	return standing

# RttR nofGeologist::isNodeGood: walkable, no sign, flag or tree on it.
static func good(s:Dictionary,cell:int) -> bool:
	if not s.land.has(cell) or s.land[cell]!="" or s.markers.has(cell) or G.occupied(s,cell):return false
	if s.get("signs",{}).has(cell) and s.signs[cell].until>s.tick:return false
	return Ground.passable(s,cell)

# Breadth-first walk off the roads, at most `limit` edges.
static func reach(s:Dictionary,start:int,limit:int) -> Dictionary:
	var walk:=ground(s)
	var parent:={start:-1}
	var depth:={start:0}
	var queue:=[start]
	var cursor:=0
	while cursor<queue.size():
		var here:int=queue[cursor]
		cursor+=1
		if depth[here]>=limit:continue
		for d in G.STEPS:
			var n:int=here+d
			if parent.has(n) or not walk.has(n) or not Ground.crossing(s,here,n):continue
			parent[n]=here
			depth[n]=depth[here]+1
			queue.append(n)
	return parent

static func path_to(parent:Dictionary,cell:int) -> Array:
	var result:=[]
	while cell!=-1:
		result.append(cell)
		cell=parent[cell]
	result.reverse()
	return result

# RttR nofGeologist::lookForNewNodes: rings around the flag up to 15,
# narrowing to two rings past the first usable point and at most 10.
static func look(s:Dictionary,flag:int,from:int) -> Array:
	var tree:=reach(s,from,STEPS)
	var rings:=[]
	for n in tree:
		var r:=G.hops(n,flag)
		if r>=1 and r<=SEARCH:rings.append(n)
	rings.sort_custom(func(a,b):
		var ra:=G.hops(a,flag)
		var rb:=G.hops(b,flag)
		return ra<rb or (ra==rb and a<b))
	var nodes:=[]
	var limit:=SEARCH
	for n in rings:
		var r:=G.hops(n,flag)
		if r>limit:break
		if not good(s,n) or reserved(s,n):continue
		if not nodes:limit=mini(NARROW,r+2)
		nodes.append(n)
	return nodes

# RttR nofGeologist::getNextNode: a random point from the list that is
# still good and within 20 steps; look again when the list runs out.
static func next(town,flag:int,trip:Dictionary) -> bool:
	var s:Dictionary=town.s
	if trip.signs<=0:return false
	var from:int=trip.at
	for attempt in 2:
		if not trip.nodes:trip.nodes=look(s,flag,from)
		if not trip.nodes:return false
		var tree:=reach(s,from,STEPS)
		while trip.nodes:
			var i:=posmod(hash([s.seed,s.tick,flag,trip.signs,trip.nodes.size()]),trip.nodes.size())
			var node:int=trip.nodes.pop_at(i)
			if not good(s,node) or reserved(s,node) or not tree.has(node):continue
			trip.trail=path_to(tree,node)
			trip.pos=0.
			trip.target=node
			trip.phase="out"
			trip.delay=0
			trip.erase("cheer")
			trip.signs-=1
			return true
	return false

# Walk back to the flag from wherever the geologist stands, finishing the
# edge under way first.
static func home(s:Dictionary,trip:Dictionary,flag:int) -> void:
	var leg:Array=trip.trail
	var pos:float=trip.pos
	var start:=[]
	var from:int=leg[floori(pos)]
	if pos>floorf(pos):
		start=[leg[ceili(pos)]]
		pos=ceilf(pos)-pos
	else:pos=0.
	var walk:=ground(s)
	walk[flag]=true
	var way:=G.path(from,flag,walk)
	if way.is_empty():way=G.path(from,flag,s.land)
	if way.is_empty():way=[from]
	trip.trail=start+way
	trip.pos=pos
	trip.target=flag
	trip.phase="back"
	trip.delay=0
	trip.erase("cheer")
	trip.nodes=[]

static func place(town,flag:int,trip:Dictionary) -> void:
	var s:Dictionary=town.s
	var cell:int=trip.target
	if not s.has("signs"):s.signs={}
	for n in s.signs.keys():
		if s.signs[n].until<=s.tick:s.signs.erase(n)
	var ore:=Lands.ore(s,cell)
	var units:=Lands.units(s,cell) if ore else 0
	s.signs[cell]={"ore":ore,"units":units,"until":s.tick+SIGN_TICKS}
	town.revision+=1
	if ore and ore not in trip.found:
		trip.found.append(ore)
		town.notice("Land",cell,"Geologist found %s ore"%Lands.LABEL[ore].to_lower(),"discovery")

static func survey(town,flag:int,trip:Dictionary) -> void:
	var s:Dictionary=town.s
	match trip.phase:
		"road":
			trip.at=flag
			trip.trail=[flag]
			trip.pos=0.
			town.update_sight()
			if not next(town,flag,trip):home(s,trip,flag)
		"work":
			trip.delay-=1
			if trip.delay>0:return
			if not trip.get("cheer",false) and Lands.ore(s,trip.target):
				trip.cheer=true
				trip.delay=CHEER_TICKS
				return
			place(town,flag,trip)
			if not next(town,flag,trip):home(s,trip,flag)
		_:
			trip.pos=stride(s,trip.trail,trip.pos,1.)
			var at:int=trip.trail[roundi(trip.pos)]
			if trip.at!=at:
				trip.at=at
				town.update_sight()
			if trip.pos<trip.trail.size()-1:return
			if trip.phase=="back":
				finish(town,flag)
			elif not good(s,trip.target):
				if not next(town,flag,trip):home(s,trip,flag)
			else:
				trip.phase="work"
				trip.delay=DIG_TICKS

static func advance(town) -> void:
	var s:Dictionary=town.s
	for flag in s.patrols.keys():
		var trip:Dictionary=s.patrols[flag]
		if trip.person<0 or s.people[trip.person].phase!="ready":continue
		if trip.job=="survey":
			survey(town,flag,trip)
		elif trip.phase=="road":
			trip.phase="out"
			trip.at=flag
			town.update_sight()
		elif trip.phase=="work":
			trip.delay-=1
			if trip.delay>0:continue
			turn(trip)
		else:
			trip.pos=G.walk(s,trip.trail,trip.pos,PACE)
			var at:int=trip.trail[roundi(trip.pos)]
			if trip.at!=at:
				trip.at=at
				town.update_sight()
			if trip.pos<trip.trail.size()-1:continue
			if trip.phase=="back":
				finish(town,flag)
			else:
				trip.phase="work"
				trip.delay=60

static func valid_signs(s:Dictionary) -> bool:
	if not s.get("signs",{}) is Dictionary:return false
	for cell in s.get("signs",{}):
		var sign=s.signs[cell]
		if not cell is int or not s.land.has(cell) or not sign is Dictionary or sign.size()!=3:return false
		if not sign.get("ore") is String or sign.ore not in Lands.ORES:return false
		if not sign.get("units") is int or sign.units<0 or sign.units>Lands.UNITS or (sign.ore=="")!=(sign.units==0):return false
		if not sign.get("until") is int or sign.until>s.tick+SIGN_TICKS:return false
	return true

static func valid(s:Dictionary,assigned:Dictionary) -> bool:
	if not s.get("patrols",{}) is Dictionary or not valid_signs(s):return false
	for flag in s.get("patrols",{}):
		var trip=s.patrols[flag]
		if not trip is Dictionary or trip.get("job") not in ROLES or (not s.markers.has(flag) and trip.get("phase")!="back"):return false
		if not trip.get("target") is int or not s.land.has(trip.target) or not trip.get("trail") is Array:return false
		if not trip.get("delay") is int or trip.delay<0 or trip.delay>60 or not trip.get("problem") is String:return false
		if trip.get("phase") not in ["waiting","road","out","work","back"]:return false
		if not trip.get("pos") is float or not is_finite(trip.pos) or trip.pos<0 or trip.pos>trip.trail.size()-1:return false
		var path:Array=trip.trail
		var least:=1 if trip.job=="survey" else 2
		if path.size()<least or path.size()>G.COUNT or not trip.get("person") is int:return false
		for i in path.size():
			if not path[i] is int or not s.land.has(path[i]) or (G.occupied(s,path[i]) and path[i]!=flag):return false
			if i and path[i]-path[i-1] not in G.STEPS:return false
		if trip.job=="survey":
			if not survey_valid(s,flag,trip):return false
		else:
			if trip.has("signs") or trip.has("nodes"):return false
			if path[-1 if trip.phase=="back" else 0]!=flag:return false
			var end=path[0 if trip.phase=="back" else -1]
			if end!=trip.target and end-trip.target not in G.STEPS:return false
		if (trip.phase=="work")!=(trip.delay>0):return false
		if trip.phase in ["waiting","road"]:
			if trip.has("at") or trip.pos!=0.:return false
		elif not trip.has("at") or not trip.at is int:return false
		elif trip.at!=path[floori(trip.pos)] and trip.at!=path[ceili(trip.pos)]:return false
		elif trip.at!=path[roundi(trip.pos)] and absf(trip.pos-floorf(trip.pos)-.5)>.001:return false
		if trip.phase=="work" and trip.pos!=path.size()-1:return false
		if trip.phase=="waiting":
			if trip.person!=-1:return false
			continue
		var id:int=trip.person
		if assigned.has(id) or not s.people.has(id):return false
		var p:Dictionary=s.people[id]
		if p.duty!="field" or p.site!=flag or p.role!=ROLES[trip.job] or p.phase=="back":return false
		if trip.phase!="road" and p.phase!="ready":return false
		assigned[id]=true
	return true

static func survey_valid(s:Dictionary,flag:int,trip:Dictionary) -> bool:
	if not trip.get("signs") is int or trip.signs<0 or trip.signs>SIGNS:return false
	if not trip.get("nodes") is Array or not trip.get("found") is Array:return false
	for n in trip.nodes:
		if not n is int or not s.land.has(n):return false
	for ore in trip.found:
		if ore not in Lands.MINES or trip.found.count(ore)>1:return false
	if not trip.get("cheer",false) is bool or (trip.has("cheer") and trip.phase!="work"):return false
	if trip.delay>DIG_TICKS:return false
	var path:Array=trip.trail
	match trip.phase:
		"waiting","road":
			return path==[flag] and trip.target==flag and trip.signs==SIGNS and not trip.found
		"back":
			return path.back()==flag and trip.target==flag
	return path.back()==trip.target and trip.target!=flag and trip.signs<SIGNS
