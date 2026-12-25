extends RefCounted

const G=preload("grid.gd")
const Lands=preload("geology.gd")
const Ground=Lands.Terrain
const Vision=preload("vision.gd")
const Research:=preload("research.gd")
const ROLES:={"scout":"Scout","survey":"Geologist","pave":"Surveyor"}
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
# The scout follows RttR figures/nofScout_Free.cpp. They roam for 80 to 99
# steps (:40) between hidden points within 16 of the flag (:117), each within
# 32 steps of where they stand and 20 of the flag (:143-144).
const PACES:=80
const SPREAD:=20
const RANGE:=16
# A road paved to order (research.gd, "paving"). Somebody with a spade brings
# the stone from the warehouse, lays it half a link at a time and goes on
# over the new stretch. One stone is enough for two links.
const LAY_TICKS:=20
const LINKS:=2

static func reserved(s:Dictionary,cell:int) -> bool:
	for trip in s.get("patrols",{}).values():
		if trip.job=="survey" and trip.phase in ["out","work"] and trip.target==cell:return true
	return false

# The player sends either of them to a flag. They choose their own ways.
static func issue(town,flag:int,job:String) -> String:
	var s:Dictionary=town.s
	if not s.markers.has(flag) or not town.linked.has(flag) or not town.open_trip(town.depot(flag),flag) or town.closing.get("posts",{}).has(flag):
		return "Choose a flag connected to the Hall"
	if job not in ["scout","survey"]:return "Choose a scout or geologist"
	if s.get("patrols",{}).has(flag):return "A party has already left this flag"
	return ""

# Ground a figure may cross off the roads: buildings, granite and fire
# block, and so does terrain no one may walk (PathConditionHuman.h:19-27).
static func ground(s:Dictionary) -> Dictionary:
	var passable:={}
	for n in s.land:
		if s.land[n] in ["rock","gate","cairn"] or s.sites.has(n) or s.get("burns",{}).has(n):continue
		if Ground.passable(s,n):passable[n]=true
	return passable

static func order(town,flag:int,job:String) -> String:
	var why:=issue(town,flag,job)
	if why:return why
	var s:Dictionary=town.s
	if not s.has("patrols"):s.patrols={}
	var trip:={"job":job,"target":flag,"trail":[flag],"person":-1,"pos":0.,"phase":"waiting","delay":0,"problem":""}
	if job=="survey":
		trip.signs=SIGNS
		trip.nodes=[]
		trip.found=[]
	else:trip.paces=PACES+posmod(hash([s.seed,s.tick,flag]),SPREAD)
	s.patrols[flag]=trip
	offer(town,town.Hiring.new(s),flag)
	return ""

# The stretch between two flags on which this point lies.
static func stretch(town,cell:int) -> Array:
	for d in G.STEPS:
		var key:=G.edge(cell,cell+d)
		if town.sections.owner.has(key):return town.sections.lines[town.sections.owner[key]]
	return []

# The links of a road that have no stone yet.
static func bare(s:Dictionary,line:Array) -> int:
	return range(1,line.size()).filter(func(i):
		var key:=G.edge(line[i-1],line[i])
		return s.links.has(key) and not s.paving.has(key)).size()

static func slabs(s:Dictionary,line:Array) -> int:
	return ceili(bare(s,line)/float(LINKS))

static func paver(s:Dictionary,line:Array) -> Dictionary:
	for trip in s.get("patrols",{}).values():
		if trip.job=="pave" and trip.phase!="back" and trip.line.has(line[0]) and trip.line.has(line.back()):return trip
	return {}

static func paving_issue(town,cell:int) -> String:
	var s:Dictionary=town.s
	if not Research.has(s,"paving"):return "Nobody here knows how to pave a road to order"
	var line:=stretch(town,cell)
	if not line or town.sections.ferries.has(town.sections.owner[G.edge(line[0],line[1])]):return "Choose a road"
	if not bare(s,line):return "This road is paved already"
	if paver(s,line):return "Somebody is at work on this road already"
	if not ends(town,line):return "Choose a road connected to the Hall"
	var stones:=slabs(s,line)
	if town.reserve("stone",ends(town,line)[0])<stones:return "Paving this road takes %d stone"%stones
	return ""

# The flags from which the work can begin, the one near a warehouse first.
static func ends(town,line:Array) -> Array:
	var s:Dictionary=town.s
	var list:=[line[0],line.back()].filter(func(n):
		return s.markers.has(n) and town.linked.has(n) and town.open_trip(town.depot(n),n) and not town.closing.get("posts",{}).has(n) and not s.get("patrols",{}).has(n))
	list.sort_custom(func(a,b):return town.journey(town.depot(a),a).time<town.journey(town.depot(b),b).time)
	return list

static func pave(town,cell:int) -> String:
	var why:=paving_issue(town,cell)
	if why:return why
	var s:Dictionary=town.s
	var line:=stretch(town,cell).duplicate()
	var flag:int=ends(town,line)[0]
	if line[0]!=flag:line.reverse()
	if not s.has("patrols"):s.patrols={}
	s.patrols[flag]={"job":"pave","target":flag,"trail":[flag],"person":-1,"pos":0.,"phase":"waiting","delay":0,"problem":"","line":line,"laid":0}
	offer(town,town.Hiring.new(s),flag)
	return ""

static func offer(town,pool,flag:int) -> void:
	var trip:Dictionary=town.s.patrols[flag]
	if trip.person>=0:return
	var hub:int=town.depot(flag)
	var stones:=slabs(town.s,trip.line) if trip.job=="pave" else 0
	if stones and town.available(hub,"stone")<stones:
		trip.problem="Waiting for stone"
		return
	var jobs:=[ROLES[trip.job]]
	var crew:Array=pool.call_up(town,flag,jobs,"field")
	if not crew:
		trip.problem=pool.problem
		return
	trip.problem=""
	trip.person=crew[0]
	trip.phase="road"
	if stones:town.s.sites[hub].stock.stone-=stones

static func status(trip:Dictionary) -> String:
	if trip.job=="pave" and trip.phase in ["out","work"]:return "Paving, %d%% done"%floori(50.*trip.laid/(trip.line.size()-1))
	match trip.phase:
		"waiting":return trip.problem
		"road":return "Heading to the flag"
		"work":
			return "Found ore" if trip.get("cheer",false) else "Digging for ore"
		"back":return "Returning to the flag"
	if trip.job=="survey":return "Looking for ore, %d signs left"%trip.signs
	return "Scouting, %d steps left"%trip.paces

static func finish(town,flag:int) -> void:
	var s:Dictionary=town.s
	var trip:Dictionary=s.patrols[flag]
	if trip.person>=0:
		# The stone that was not needed goes back.
		if trip.job=="pave":
			var stock:Dictionary=s.sites[town.depot(flag)].stock
			var left:=slabs(s,trip.line)
			if left:stock.stone=stock.get("stone",0)+left
		town.Residents.recall(town,s.people[trip.person])
	s.patrols.erase(flag)
	if not s.patrols:s.erase("patrols")
	if trip.has("at"):town.update_sight()

static func recall(town,flag:int) -> void:
	var trip:Dictionary=town.s.get("patrols",{}).get(flag,{})
	if not trip or trip.phase=="back":return
	if not trip.has("at"):finish(town,flag)
	else:home(town.s,trip,flag)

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
	return stride(s,trip.trail,trip.pos,partial)

static func motion(s:Dictionary,trip:Dictionary,partial:float) -> Vector2:
	return G.point(trip.trail,ahead(s,trip,partial))

# Geologist ------------------------------------------------------------

static func signs(s:Dictionary) -> Dictionary:
	var standing:={}
	var stays:=Research.has(s,"marks")
	for cell in s.get("signs",{}):
		if (stays or s.signs[cell].until>s.tick) and s.land.get(cell)=="" and not s.markers.has(cell) and not G.occupied(s,cell):standing[cell]=s.signs[cell]
	return standing

# RttR nofGeologist::isNodeGood: walkable, no sign, flag or tree on it.
static func good(s:Dictionary,cell:int) -> bool:
	if not s.land.has(cell) or s.land[cell]!="" or s.markers.has(cell) or G.occupied(s,cell):return false
	if s.get("signs",{}).has(cell) and (Research.has(s,"marks") or s.signs[cell].until>s.tick):return false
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
	if trip.has("nodes"):trip.nodes=[]

static func place(town,flag:int,trip:Dictionary) -> void:
	var s:Dictionary=town.s
	var cell:int=trip.target
	if not s.has("signs"):s.signs={}
	if not Research.has(s,"marks"):
		for n in s.signs.keys():
			if s.signs[n].until<=s.tick:s.signs.erase(n)
	var ore:=Lands.ore(s,cell)
	var units:=Lands.units(s,cell) if ore else 0
	s.signs[cell]={"ore":ore,"units":units,"until":s.tick+SIGN_TICKS}
	town.revision+=1
	if ore and ore not in trip.found:
		trip.found.append(ore)
		town.notice("Land",cell,"The geologist found %s."%Lands.LABEL[ore].to_lower(),"discovery")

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

# Scout ----------------------------------------------------------------

# A random hidden point nearby. False once everything around is in sight.
static func roam(town,flag:int,trip:Dictionary) -> bool:
	var s:Dictionary=town.s
	var from:int=trip.at
	var near:=reach(s,flag,RANGE+RANGE/4)
	var tree:=reach(s,from,RANGE*2)
	var goals:=near.keys().filter(func(n):return n!=from and n!=flag and tree.has(n) and G.hops(n,flag)<=RANGE and s.sight.get(n)!=Vision.HERE)
	if goals.is_empty():return false
	goals.sort()
	var goal:int=goals[posmod(hash([s.seed,s.tick,flag,trip.paces]),goals.size())]
	trip.trail=path_to(tree,goal)
	trip.pos=0.
	trip.target=goal
	trip.phase="out"
	return true

static func scout(town,flag:int,trip:Dictionary) -> void:
	var s:Dictionary=town.s
	if trip.phase=="road":
		trip.at=flag
		town.update_sight()
		if not roam(town,flag,trip):home(s,trip,flag)
		return
	var before:=floori(trip.pos)
	trip.pos=stride(s,trip.trail,trip.pos,1.)
	var at:int=trip.trail[roundi(trip.pos)]
	if trip.at!=at:
		trip.at=at
		town.update_sight()
	if trip.phase=="out":trip.paces=maxi(0,trip.paces-floori(trip.pos)+before)
	var there:bool=trip.pos>=trip.trail.size()-1
	if trip.phase=="back":
		if there:finish(town,flag)
	elif not trip.paces or (there and not roam(town,flag,trip)):home(s,trip,flag)

# Paving ---------------------------------------------------------------

# On to the next half of a link without stone, or home along the road.
static func onward(s:Dictionary,flag:int,trip:Dictionary) -> void:
	var line:Array=trip.line
	while trip.laid<(line.size()-1)*2 and s.paving.has(G.edge(line[trip.laid/2],line[trip.laid/2+1])):trip.laid+=2-trip.laid%2
	trip.delay=0
	trip.phase="out"
	trip.trail=line.duplicate()
	trip.target=line.back()
	if trip.laid<(line.size()-1)*2:return
	trip.phase="back"
	trip.trail.reverse()
	trip.pos=line.size()-1-trip.pos
	trip.target=flag

static func lay(town,flag:int,trip:Dictionary) -> void:
	var s:Dictionary=town.s
	var line:Array=trip.line
	if trip.phase=="road":
		trip.at=flag
		onward(s,flag,trip)
		return
	if trip.phase=="back":
		trip.pos=stride(s,trip.trail,trip.pos,1.)
		trip.at=trip.trail[roundi(trip.pos)]
		if trip.pos>=trip.trail.size()-1:finish(town,flag)
		return
	var i:int=trip.laid/2
	var key:=G.edge(line[i],line[i+1])
	if not s.links.has(key):
		home(s,trip,flag)
		return
	if trip.phase=="out":
		trip.pos=minf(trip.laid*.5,stride(s,line,trip.pos,1.))
		trip.at=line[roundi(trip.pos)]
		if trip.pos>=trip.laid*.5:
			trip.phase="work"
			trip.delay=LAY_TICKS
		return
	trip.delay-=1
	if trip.delay>0:return
	trip.laid+=1
	if trip.laid%2==0:
		s.paving[key]=true
		s.fortified[key]=true
		s.wear.erase(key)
		town.paths.clear()
	town.revision+=1
	onward(s,flag,trip)

static func paving_valid(s:Dictionary,flag:int,trip:Dictionary) -> bool:
	var line=trip.get("line")
	if not line is Array or line.size()<2 or line.size()>G.COUNT or line[0]!=flag:return false
	for i in line.size():
		if not line[i] is int or not s.land.has(line[i]) or i and line[i]-line[i-1] not in G.STEPS:return false
	if not trip.get("laid") is int or trip.laid<0 or trip.laid>(line.size()-1)*2 or trip.delay>LAY_TICKS:return false
	match trip.phase:
		"waiting","road":return trip.trail==[flag] and trip.target==flag and not trip.laid
		"back":return trip.trail.back()==flag and trip.target==flag
	if trip.trail!=line or trip.target!=line.back() or trip.laid>=(line.size()-1)*2:return false
	return trip.pos==trip.laid*.5 if trip.phase=="work" else trip.pos<=trip.laid*.5

# The links of which only the first half has stone: link → the end where it
# begins.
static func halves(s:Dictionary) -> Dictionary:
	var list:={}
	for trip in s.get("patrols",{}).values():
		if trip.job=="pave" and trip.phase in ["out","work"] and trip.laid%2:
			var i:int=trip.laid/2
			list[G.edge(trip.line[i],trip.line[i+1])]=trip.line[i]
	return list

static func advance(town) -> void:
	var s:Dictionary=town.s
	for flag in s.patrols.keys():
		var trip:Dictionary=s.patrols[flag]
		if trip.person<0 or s.people[trip.person].phase!="ready":continue
		if trip.job=="survey":survey(town,flag,trip)
		elif trip.job=="pave":lay(town,flag,trip)
		else:scout(town,flag,trip)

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
		if not trip.get("delay") is int or trip.delay<0 or trip.delay>maxi(DIG_TICKS,LAY_TICKS) or not trip.get("problem") is String:return false
		if trip.get("phase") not in ["waiting","road","out","work","back"]:return false
		if not trip.get("pos") is float or not is_finite(trip.pos) or trip.pos<0 or trip.pos>trip.trail.size()-1:return false
		var path:Array=trip.trail
		if path.is_empty() or path.size()>G.COUNT or not trip.get("person") is int:return false
		# Somebody cut off from the flag goes home straight across a
		# building, see home().
		for i in path.size():
			if not path[i] is int or not s.land.has(path[i]):return false
			if i and path[i]-path[i-1] not in G.STEPS:return false
		if trip.job=="survey":
			if trip.delay>DIG_TICKS or not survey_valid(s,flag,trip):return false
		elif trip.job=="pave":
			if not paving_valid(s,flag,trip):return false
		else:
			if trip.has("signs") or trip.has("nodes") or trip.phase=="work":return false
			if not trip.get("paces") is int or trip.paces<0 or trip.paces>=PACES+SPREAD or path.back()!=trip.target:return false
			if trip.phase=="out" and not trip.paces:return false
			if (trip.phase=="out")==(trip.target==flag):return false
			if trip.phase in ["waiting","road"] and path.size()>1:return false
		if (trip.phase=="work")!=(trip.delay>0):return false
		if trip.phase in ["waiting","road"]:
			if trip.has("at") or trip.pos!=0.:return false
		elif not trip.has("at") or not trip.at is int:return false
		elif trip.at!=path[floori(trip.pos)] and trip.at!=path[ceili(trip.pos)]:return false
		elif trip.at!=path[roundi(trip.pos)] and absf(trip.pos-floorf(trip.pos)-.5)>.001:return false
		if trip.phase=="work" and trip.job!="pave" and trip.pos!=path.size()-1:return false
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
	var path:Array=trip.trail
	match trip.phase:
		"waiting","road":
			return path==[flag] and trip.target==flag and trip.signs==SIGNS and not trip.found
		"back":
			return path.back()==flag and trip.target==flag
	return path.back()==trip.target and trip.target!=flag and trip.signs<SIGNS
