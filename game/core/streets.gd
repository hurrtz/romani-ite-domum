extends RefCounted

const G = preload("grid.gd")
const Sea=preload("waterways.gd")
const Entrances = preload("entrances.gd")

static func flag_issue(town,cell:int) -> String:
	if Sea.channel(town.s,cell):return "Only a shore can take a flag"
	if not town.territory.has(cell) or town.border.has(cell):return "Place the flag inside your border"
	# RttR GameWorldBase.cpp:154-166: no danger beside it, one walkable triangle.
	var ground:=Entrances.Lots.Ground.flag_reason(town.s,cell)
	if ground:return ground
	if not town.open_land.has(cell) and not town.s.roads.has(cell):return "Choose open ground or a road"
	if not Entrances.Lots.spacing(town.s,cell):return "Leave one point between flags"
	return ""

static func end_issue(town,path:Array) -> String:
	if path.size()<2:return "Add at least one section"
	if path.size()<3:return "Add a second section before planting a flag"
	return flag_issue(town,path.back())

# A pencil line has no effect on travel. Recheck the whole route at
# commit because a new sapling, road or border may have appeared.
static func warning(town, path:Array,finish:=true) -> String:
	if path.size()<2:return "Add at least one section"
	var s:Dictionary=town.s
	if not s.markers.has(path.front()):return "Start at one of your flags"
	if finish or s.roads.has(path.back()):
		var problem:=end_issue(town,path)
		if problem:return problem
	var seen:={}
	var edges:Dictionary=s.links.duplicate()
	for i in path.size():
		var cell:int=path[i]
		if seen.has(cell):return "Undo a section before turning back"
		seen[cell]=true
		if not town.territory.has(cell) or town.border.has(cell):return "Stay inside your border"
		if not s.roads.has(cell) and not Sea.channel(s,cell):
			var ground:=Entrances.Lots.Ground.flag_reason(s,cell)
			if ground:return ground.replace("takes no flag","takes no road").replace("Only a shore can take a flag","The road cannot cross water")
		if not (town.open_land.has(cell) or s.roads.has(cell)):return "The route needs clear ground"
		if i>0 and i<path.size()-1 and (s.roads.has(cell) or town.entrances.has(cell)):
			return "End the road at the junction"
		if not i:continue
		var prev:int=path[i-1]
		var key:=G.edge(prev,cell)
		if edges.has(key):return "This link is already open"
		if not G.adjacent(prev,cell):return "Follow a triangle edge"
		if not Sea.channel(s,prev) and not Sea.channel(s,cell) and G.awash(s,prev,cell):
			return "The road cannot cross water"
		edges[key]=true
	if town.Roadworks.crosses(town.closing,path):return "Wait for the road to clear"
	return ""

# The draft occupies its own points during route finding.
# A building is shorthand for its real front, as on automatic spurs.
static func extend(town, draft:Array, target:int) -> Array:
	if not draft or not town.road_point(target):return []
	var s:Dictionary=town.s
	var end:=Entrances.front(s,target) if s.sites.has(target) else target
	if end==draft.back():return draft.duplicate()
	if draft.has(end):return []
	var clear:=Entrances.ground(town)
	for n in draft:clear.erase(n)
	var leg:=G.path(draft.back(),end,clear,{},false,{},null,s)
	if leg.size()<2:return []
	var path:=draft+leg.slice(1)
	return [] if warning(town,path,false) else path

# Install a plan selected by the player. A door uses the first flag outside
# it. The road in between may turn any number of times without a stop.
static func lay(s: Dictionary, path: Array) -> void:
	var road := []
	for cell in path:
		if not s.sites.has(cell):
			if not road.is_empty():
				s.links[G.edge(road.back(),cell)] = true
			s.roads[cell] = true
			road.append(cell)
	if not road.is_empty():
		s.markers[road.front()] = true
		s.markers[road.back()] = true

# A chart can prescribe which of the six bearings the designer drew.
# Adjacent streets are only joined along those strokes. Doors may face
# any edge. Player commands always supply their individual links.
static func survey(s: Dictionary, legacy := false, strokes:=G.STEPS) -> void:
	s.links = {}
	var cells: Array = s.roads.keys()
	cells.sort()
	for r in cells:
		var steps := []
		for d in G.STEPS:
			if d in strokes and s.roads.has(r+d):
				steps.append(d)
				s.links[G.edge(r,r+d)] = true
			elif Entrances.opens(s,r+d,r):
				s.markers[r] = true
		if steps.size()!=2 or (legacy and steps[0]!=-steps[1]):
			s.markers[r] = true
	if legacy:
		for r in cells:
			if not s.markers.has(r):
				continue
			for d in G.FORWARD:
				for i in range(1,5):
					var cell: int = r+i*d
					if not s.roads.has(cell) or s.markers.has(cell):
						break
					if i==4:
						s.markers[cell]=true

static func neighbours(s: Dictionary, r: int) -> Array:
	var result := []
	for d in G.STEPS:
		if s.links.has(G.edge(r,r+d)):
			result.append(r+d)
	return result

static func valid(s: Dictionary) -> bool:
	if not s.get("links") is Dictionary or not s.get("markers") is Dictionary:
		return false
	for key in s.links:
		if not key is int or key<0 or key>=G.COUNT*G.COUNT or not is_same(s.links[key],true):
			return false
		var a := floori(key/float(G.COUNT))
		var b: int = key%G.COUNT
		if not s.roads.has(a) or not s.roads.has(b) or a>=b:return false
		if Sea.channel(s,a) or Sea.channel(s,b):
			if not s.has("options") or not Sea.edge(s,a,b):return false
		elif not G.adjacent(a,b):return false
	for r in s.markers:
		if not s.roads.has(r) or Sea.channel(s,r) or not is_same(s.markers[r],true):
			return false
	for r in s.roads:
		if s.markers.has(r):continue
		var adjacent:=neighbours(s,r)
		if adjacent.size()!=2:return false
		for other in adjacent:
			if not s.markers.has(other) and Sea.channel(s,r)!=Sea.channel(s,other):return false
	return true

# Remove complete streets. Both flags survive a cut in the middle.
# A flag clears every incident street and only that flag.
static func clearance(s: Dictionary, graph, cell: int) -> Dictionary:
	if not s.roads.has(cell):
		return {}
	var cells := {cell:true}
	var links := {}
	var lines: Array = graph.ends.get(cell,[])
	if not s.markers.has(cell):
		var next: int = neighbours(s,cell).front()
		lines = [graph.owner[G.edge(cell,next)]]
	for index in lines:
		var line: Array = graph.lines[index]
		for i in range(1,line.size()):
			links[G.edge(line[i-1],line[i])] = true
			if i+1<line.size():
				cells[line[i]] = true
	return {"cells":cells,"links":links,"lines":lines.duplicate()}

static func clear(s: Dictionary, plan: Dictionary) -> void:
	for key in plan.links:
		s.links.erase(key)
		s.paving.erase(key)
	for r in plan.cells:
		for field in ["roads","markers","traffic"]:
			s[field].erase(r)
