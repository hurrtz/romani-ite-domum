extends RefCounted

const G = preload("grid.gd")
const Sea=preload("waterways.gd")
const Entrances = preload("entrances.gd")

static func flag_issue(town,cell:int) -> String:
	if Sea.channel(town.s,cell):return "Only a shore can take a flag"
	if not town.territory.has(cell):return "Place the flag inside your border"
	if not town.open_land.has(cell) and not town.s.roads.has(cell):return "Choose open ground or a road"
	if not Entrances.Lots.spacing(town.s,cell):return "Leave one point between flags"
	return ""

static func end_issue(town,path:Array) -> String:
	if path.size()<2:return "Add at least one section"
	if Entrances.Lots.wilderness(town.s) and path.size()<3:return "Add a second section before planting a flag"
	return flag_issue(town,path.back())

# A pencil line has no effect on travel. Recheck the whole route at
# commit because a new sapling, road or border may have appeared.
static func warning(town, path:Array,finish:=true) -> String:
	if path.size()<2:return "Add at least one section"
	var s:Dictionary=town.s
	if Entrances.Lots.wilderness(s) and not s.markers.has(path.front()):return "Start at one of your flags"
	if finish or s.roads.has(path.back()):
		var problem:=end_issue(town,path)
		if problem:return problem
	var seen:={}
	var edges:Dictionary=s.links.duplicate()
	for i in path.size():
		var cell:int=path[i]
		if seen.has(cell):return "Undo a section before turning back"
		seen[cell]=true
		if not town.territory.has(cell):return "Stay inside your border"
		if not (town.open_land.has(cell) or s.roads.has(cell)):return "The route needs clear ground"
		if i>0 and i<path.size()-1 and (s.roads.has(cell) or town.entrances.has(cell)):
			return "End the road at the junction"
		if not i:continue
		var prev:int=path[i-1]
		var key:=G.edge(prev,cell)
		if edges.has(key):return "This link is already open"
		if not G.road_edge(s.land,edges,prev,cell):return "Choose a clear crossing"
		edges[key]=true
	if town.Roadworks.crosses(town.closing,path):return "Wait for the road to clear"
	return ""

# The draft occupies its own plots and diagonals during route finding.
# A building is shorthand for its real front, as on automatic spurs.
static func extend(town, draft:Array, target:int) -> Array:
	if not draft or not town.road_point(target):return []
	var s:Dictionary=town.s
	var end:=Entrances.front(s,target) if s.sites.has(target) else target
	if end==draft.back():return draft.duplicate()
	if draft.has(end):return []
	var clear:=Entrances.ground(town)
	var edges:Dictionary=s.links.duplicate()
	for i in draft.size():
		clear.erase(draft[i])
		if i:edges[G.edge(draft[i-1],draft[i])]=true
	var map:={"sites":s.sites,"land":s.land,"links":edges,"rise":s.rise}
	var leg:=G.path(draft.back(),end,clear,{},false,{},null,map)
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

# Used only to lay out authored opening districts and to convert old maps.
# Older streets joined any touching tiles. Preserve all those junctions
# and even the former automatic changes of carrier when loading a game.
static func survey(s: Dictionary, legacy := false) -> void:
	s.links = {}
	var cells: Array = s.roads.keys()
	cells.sort()
	for r in cells:
		var steps := []
		for d in G.STEPS:
			if s.roads.has(r+d):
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
			for d in [1,G.SIDE]:
				for i in range(1,5):
					var cell: int = r+i*d
					if not s.roads.has(cell) or s.markers.has(cell):
						break
					if i==4:
						s.markers[cell]=true

static func neighbours(s: Dictionary, r: int) -> Array:
	var result := []
	for d in G.ROADS:
		if s.links.has(G.edge(r,r+d)):
			result.append(r+d)
	return result

# At the midpoint of a screen-horizontal or vertical stretch, rounding
# the unprojected pointer can select either neighbouring plot. Test the
# one crossing in that square against the visible width of the street.
static func pick(s: Dictionary, point: Vector2) -> int:
	var cell:=G.pick(point)
	if cell<0: return cell
	var p:=G.unproject(point)
	var corner:=G.at(floori(p.x),floori(p.y))
	if corner<0:return cell
	for a in [corner,corner+1]:
		var b: int=2*corner+G.SIDE+1-a
		if not s.links.has(G.edge(a,b)): continue
		var from:=G.pos(a)
		var to:=G.pos(b)
		var t:=clampf((point-from).dot(to-from)/from.distance_squared_to(to),0.,1.)
		if point.distance_squared_to(from.lerp(to,t))>81:continue
		return a if t<=.5 else b
	return cell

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
			if not s.has("options") or not Sea.edge(s,s.links,a,b):return false
		elif not G.road_edge(s.get("land",{}),s.links,a,b):return false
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
	for r in plan.cells:
		for field in ["roads","markers","traffic","paving"]:
			s[field].erase(r)
