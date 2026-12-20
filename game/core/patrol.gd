extends RefCounted

const G=preload("grid.gd")
const Lands=preload("geology.gd")
const ROLES:={"scout":"Scout","survey":"Geologist"}
const PACE:=.97
const TEST_TICKS:=42
const SAMPLES:=4
const REACH:=2.5

static func available(town,cell:int) -> bool:
	var s:Dictionary=town.s
	return town.veins.has(cell) and s.land.get(cell)=="" and not G.occupied(s,cell) and not s.roads.has(cell) and not s.plots.has(cell) and not town.Landmarks.blocks(s,cell)

static func reserved(s:Dictionary,cell:int) -> bool:
	for trip in s.get("patrols",{}).values():
		if trip.job=="survey" and trip.phase!="back" and trip.target==cell:return true
	return false

static func issue(town,flag:int,job:String,cell:int) -> String:
	var s:Dictionary=town.s
	if not s.markers.has(flag) or not town.linked.has(flag) or not town.open_trip(town.depot(flag),flag) or town.closing.get("posts",{}).has(flag):
		return "Choose a flag connected to the Hall"
	if job not in ROLES:return "Choose a scout or geologist"
	if s.get("patrols",{}).has(flag):return "A party has already left this flag"
	if not s.land.has(cell) or G.occupied(s,cell) or cell==flag:return "Choose a destination on land"
	if job=="survey":
		if not town.sees(cell):return "Scout this ground before testing it"
		if not available(town,cell):
			return "Choose a clear striped plot in the mountains"
		if s.get("assays",{}).has(cell):return "Already surveyed"
		if reserved(s,cell):return "Survey already requested"
	return ""

# Follow roads from the resident's home and the Hall to a departure
# flag. From that flag a field trip may cross woods and the border.
static func route(s:Dictionary,flag:int,cell:int) -> Array:
	var passable:Dictionary=s.land.duplicate()
	for site in s.sites:passable.erase(site)
	for n in s.land:
		if s.land[n]=="rock":passable.erase(n)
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
	var trail:=route(s,flag,cell)
	if trail.size()<2:return "No field trail from this flag"
	if not s.has("patrols"):s.patrols={}
	s.patrols[flag]={"job":job,"target":cell,"trail":trail,"person":-1,"pos":0.,"phase":"waiting","delay":0,"problem":""}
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
		"work":return "Testing plot %d of %d"%[trip.get("probes",[trip.target]).size(),SAMPLES] if trip.job=="survey" else "On the lookout"
		"back":return "Returning to the flag"
	return "Crossing the hills" if trip.job=="survey" else "Scouting"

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
	if not trip.has("at") or trip.pos<=0.:
		finish(town,flag)
	else:
		turn(trip)

static func motion(s:Dictionary,trip:Dictionary,partial:float) -> Vector2:
	var pos:float=trip.pos
	if trip.phase in ["out","back"]:pos=G.walk(s,trip.trail,pos,PACE*partial)
	return G.point(trip.trail,pos)

# Choose the least costly next walk within a small area around the
# requested point. Sample only after arrival. Reusing the whole trail
# makes a reversal midway through any leg follow the exact outward walk.
static func extend(town,trip:Dictionary) -> bool:
	var probes:Array=trip.get("probes",[trip.target])
	if probes.size()>=SAMPLES:return false
	var s:Dictionary=town.s
	var ground:={}
	var goals:={}
	for cell in G.near(probes[0],REACH):
		if not s.land.has(cell) or s.land[cell]=="rock" or G.occupied(s,cell):continue
		ground[cell]=true
		if s.assays.has(cell) or not town.sees(cell) or reserved(s,cell):continue
		if available(town,cell):goals[cell]=true
	var leg:=G.path(trip.target,-1,ground,goals,false,s.paving,null,{},[],s.rise,s.fortified)
	if leg.size()<2:return false
	trip.trail.append_array(leg.slice(1))
	trip.target=leg.back()
	probes.append(trip.target)
	trip.probes=probes
	trip.phase="out"
	return true

static func advance(town) -> void:
	var s:Dictionary=town.s
	for flag in s.patrols.keys():
		var trip:Dictionary=s.patrols[flag]
		if trip.person<0 or s.people[trip.person].phase!="ready":continue
		if trip.phase=="road":
			trip.phase="out"
			trip.at=flag
			town.update_sight()
		elif trip.phase=="work":
			trip.delay-=1
			if trip.delay>0:continue
			if trip.job=="survey":
				if not available(town,trip.target):
					turn(trip)
					continue
				if not s.has("assays"):s.assays={}
				var kind:String=town.veins[trip.target]
				s.assays[trip.target]=kind
				town.revision+=1
				town.notice("Land",trip.target,"Geologist found %d %s ore"%[Lands.left(s,trip.target),Lands.LABEL[kind].to_lower()],"discovery")
				if extend(town,trip):continue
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
				trip.delay=TEST_TICKS if trip.job=="survey" else 60

static func valid(s:Dictionary,assigned:Dictionary) -> bool:
	if not s.get("patrols",{}) is Dictionary:return false
	for flag in s.get("patrols",{}):
		var trip=s.patrols[flag]
		if not trip is Dictionary or trip.get("job") not in ROLES or (not s.markers.has(flag) and trip.get("phase")!="back"):return false
		if not trip.get("target") is int or not s.land.has(trip.target) or not trip.get("trail") is Array:return false
		if not trip.get("delay") is int or trip.delay<0 or trip.delay>60 or not trip.get("problem") is String:return false
		if trip.get("phase") not in ["waiting","road","out","work","back"]:return false
		if not trip.get("pos") is float or not is_finite(trip.pos) or trip.pos<0 or trip.pos>trip.trail.size()-1:return false
		if trip.trail.size()<2 or trip.trail.size()>G.COUNT or not trip.get("person") is int:return false
		var path:Array=trip.trail
		if path[-1 if trip.phase=="back" else 0]!=flag:return false
		var end=path[0 if trip.phase=="back" else -1]
		if not end is int or (end!=trip.target and (trip.job!="scout" or end-trip.target not in G.STEPS)):return false
		for i in path.size():
			if not path[i] is int or not s.land.has(path[i]) or G.occupied(s,path[i]):return false
			if i and path[i]-path[i-1] not in G.STEPS:return false
		if trip.job=="survey" and not Lands.formations(s).has(trip.target):return false
		if trip.has("probes"):
			if trip.job!="survey" or trip.phase in ["waiting","road"] or not trip.probes is Array:return false
			if trip.probes.size()<2 or trip.probes.size()>SAMPLES or trip.probes.back()!=trip.target:return false
			if not s.get("assays") is Dictionary:return false
			var outward:=path.duplicate()
			if trip.phase=="back":outward.reverse()
			var last:=0
			for i in trip.probes.size():
				var plot=trip.probes[i]
				if not plot is int or trip.probes.find(plot)!=i or not s.land.has(plot):return false
				if G.offset(plot).distance_to(G.offset(trip.probes[0]))>REACH:return false
				last=outward.find(plot,last+1)
				if last<0:return false
				if plot!=trip.target and not s.assays.has(plot):return false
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
