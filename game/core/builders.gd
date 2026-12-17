extends RefCounted

const G = preload("grid.gd")
const Plans = preload("blueprints.gd")
const GAP := .54
const PACE := 1.25

static func count(b: Dictionary) -> int:
	if b.ready or b.closing:
		return 0
	if not b.has("builders"):
		return Plans.crew(b.kind) if b.progress>0 else 0
	var n := 1
	for d in b.builders.positions:
		if d>=b.builders.route.size()-1:
			n+=1
	return n

static func step(s: Dictionary, team: Dictionary, i: int, alpha: float, returning: bool) -> float:
	var pos: float = team.positions[i]
	var path: Array = team.route
	var first := ceili(pos)-1 if returning else floori(pos)
	var edge := clampi(first,0,path.size()-2)
	var pace := PACE/G.time_cost(path[edge],path[edge+1],s.paving)
	if returning:
		return maxf(0,pos-alpha*pace)
	return minf(path.size()-1,pos+alpha*pace)

static func approach(town, cell: int, b: Dictionary) -> void:
	# The surveyor has the stakes and shovel. The remaining trades
	# set out together. An earlier save past the first step is staffed.
	if b.progress==0 and not b.has("builders"):
		var road: Array = town.route(G.HOME,cell)
		assert(road.size()>=3)
		var queue := []
		for i in Plans.crew(b.kind)-1:
			queue.append(-GAP*i)
		b.builders = {"route":road,"positions":queue}
	if not b.has("builders"):
		return
	var team: Dictionary = b.builders
	for i in team.positions.size():
		team.positions[i] = step(town.s,team,i,1.0,false)
	if count(b)==Plans.crew(b.kind):
		b.erase("builders")

static func release(town, cell: int, b: Dictionary) -> void:
	if b.ready or b.progress<=0:
		return
	var s: Dictionary = town.s
	var size := Plans.crew(b.kind)
	var path: Array
	var places: Array
	if b.has("builders"):
		path=b.builders.route
		places=b.builders.positions.duplicate()
		b.erase("builders")
	else:
		path=town.route(G.HOME,cell)
		if path.is_empty():
			return
		places.resize(size-1)
		places.fill(float(path.size()-1))
	places.push_front(float(path.size()-1))
	# Anyone still in the Hall stays there. Those at the plot step
	# back onto the road in reverse order, with the surveyor leaving last.
	for i in range(size-1,-1,-1):
		places[i]=maxf(0,places[i])
		if i+1<size and places[i]>=path.size()-1:
			places[i]=maxf(places[i],places[i+1]+GAP)
	if not s.has("returning"):
		s.returning=[]
	s.returning.append({"kind":b.kind,"route":path,"positions":places})

static func home(s: Dictionary) -> void:
	if not s.has("returning"):
		return
	for team in s.returning:
		for i in team.positions.size():
			team.positions[i]=step(s,team,i,1.0,true)
	s.returning=s.returning.filter(func(team):return team.positions[0]>0)
	if s.returning.is_empty():
		s.erase("returning")

static func busy(s: Dictionary, road: int) -> bool:
	for b in s.sites.values():
		if b.has("builders") and road in b.builders.route:
			return true
	for team in s.get("returning",[]):
		var index: int = team.route.find(road)
		if index>0 and index<team.route.size()-1 and index<=ceili(team.positions[0]):
			return true
	return false

static func valid_team(s: Dictionary, team: Variant, kind: String, site: int) -> bool:
	if not team is Dictionary or not team.get("route") is Array or not team.get("positions") is Array:
		return false
	var returning := site<0
	var size := Plans.crew(kind)
	var path: Array = team.route
	if team.positions.size()!=size-int(not returning) or path.size()<3 or path.size()>s.land.size():
		return false
	if path.front()!=G.HOME or (not returning and path.back()!=site):
		return false
	var length := float(path.size()-1)
	var ahead: float = length+(GAP*(size-1)+.0001 if returning else 0)
	for i in team.positions.size():
		var p = team.positions[i]
		var start: float = 0.0 if returning else -GAP*i
		if not p is float or not is_finite(p) or p<start or p>ahead:
			return false
		ahead=p
	if returning and team.positions.front()<=0 or not returning and team.positions.back()>=length:
		return false
	var need := ceili(team.positions.front()) if returning else path.size()-1
	var seen := {}
	for i in path.size():
		var n = path[i]
		if not n is int or seen.has(n) or not s.land.has(n):
			return false
		if i>0 and n-path[i-1] not in G.STEPS:
			return false
		if i>0 and i<path.size()-1 and i<=need and not s.roads.has(n):
			return false
		seen[n]=true
	return true

static func valid(s: Dictionary) -> bool:
	for cell in s.sites:
		var b: Dictionary = s.sites[cell]
		if not b.has("builders"):
			continue
		if b.ready or b.closing or b.progress<=0 or b.progress>Plans.grade(b.kind):
			return false
		if not valid_team(s,b.builders,b.kind,cell):
			return false
	var teams = s.get("returning",[])
	if not teams is Array:
		return false
	for team in teams:
		if not team is Dictionary or not Plans.PLANS.has(team.get("kind")):
			return false
		if not valid_team(s,team,team.kind,-1):
			return false
	return true
