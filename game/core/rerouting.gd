extends RefCounted

# Settlers II chooses a ware's next road again at every flag it reaches
# (RttR Ware::RecalcRoute with RoadPathFinder AdditonalCosts::Carrier).
# A road costs its length in edges plus the points from noFlag::
# getPunishmentPoints: two for every ware already waiting there for that
# road, fifty while its carrier is still walking in, five hundred
# without a carrier or donkey.

const G = preload("grid.gd")

const PER_WARE := 2.0
const ARRIVING := 50.0
const NO_CARRIER := 500.0

# Wares that lie at a flag and still wait for a carrier take the cheapest
# route from there. The part already walked stays in the waybill.
static func refresh(town) -> void:
	var s: Dictionary=town.s
	var graph=town.sections
	if graph==null or not graph.complete:return
	var queues:={}
	for key in s.freight:
		var q:Dictionary=s.freight[key]
		if not q.has("slot") or q.runner>=0:continue
		var at:int=q.path[q.cursor]
		if q.cursor+1>=q.path.size():continue
		var lane:int=graph.owner.get(G.edge(at,q.path[q.cursor+1]),-1)
		if lane<0:continue
		if not queues.has(at):queues[at]={}
		queues[at][lane]=queues[at].get(lane,0)+1
	for key in s.freight:
		var q:Dictionary=s.freight[key]
		if not q.get("reroute",false):continue
		q.erase("reroute")
		if not q.has("slot") or q.runner>=0:continue
		var at:int=q.path[q.cursor]
		var rest:=route(town,at,q.to,queues) if welcome(s,q) else []
		if rest.size()<2:
			# No way to its goal any more: a warehouse takes it.
			var halls:=G.hubs(s)
			halls.sort_custom(func(x,y):return G.hops(at,x)<G.hops(at,y))
			var first:int=town.Warehouses.keep(town,at,q.good)
			if first>=0:halls.push_front(first)
			for hall in halls:
				rest=route(town,at,hall,queues)
				if rest.size()>=2:
					q.to=hall
					break
		if rest.size()<2:continue
		var old:Array=q.path.slice(q.cursor)
		if old==rest:continue
		var first_old:int=graph.owner.get(G.edge(at,q.path[q.cursor+1]),-1)
		var first_new:int=graph.owner.get(G.edge(at,rest[1]),-1)
		q.path=q.path.slice(0,q.cursor)+rest
		if first_old!=first_new and queues.has(at):
			queues[at][first_old]=queues[at].get(first_old,1)-1
			queues[at][first_new]=queues[at].get(first_new,0)+1

# Whether the building a ware is on its way to still takes it.
static func welcome(s: Dictionary, q: Dictionary) -> bool:
	if not s.sites.has(q.to):return false
	var b: Dictionary=s.sites[q.to]
	return not b.get("closing",false) and (q.good!="coin" or b.get("coins",true))

static func cost(town, flag: int, lane: int, queues: Dictionary) -> float:
	var s: Dictionary=town.s
	var line:Array=town.sections.lines[lane]
	var points:float=G.duration(line,s.paving,s.rise,s.fortified)/10.
	points+=PER_WARE*queues.get(flag,{}).get(lane,0)
	if lane>=s.carriers.size():return points
	var crew:Dictionary=s.carriers[lane]
	# A door is crossed by the carrier who brings the ware to its flag.
	if not s.markers.has(line.front()) or not s.markers.has(line.back()):return points
	if crew.get("mule",false):return points
	if crew.crew.is_empty():return points+NO_CARRIER
	var person=s.people.get(crew.crew[0])
	if person==null or person.phase in ["fetch","collect","out"]:points+=ARRIVING
	return points

# Dijkstra over flags. Only the destination's own door may end a route.
static func route(town, start: int, goal: int, queues: Dictionary) -> Array:
	var graph=town.sections
	var best:={start:0.0}
	var parent:={start:[-1,-1]}
	var open:=[start]
	var done:={}
	while open:
		var pick:=0
		for i in range(1,open.size()):
			if best[open[i]]<best[open[pick]] or (best[open[i]]==best[open[pick]] and open[i]<open[pick]):pick=i
		var here:int=open[pick]
		open.remove_at(pick)
		if done.has(here):continue
		done[here]=true
		if here==goal:break
		if here!=start and not town.s.markers.has(here):continue
		for lane in graph.ends.get(here,[]):
			var line:Array=graph.lines[lane]
			var there:int=line.back() if line.front()==here else line.front()
			if not town.s.markers.has(there) and there!=goal:continue
			var total:float=best[here]+cost(town,here,lane,queues)
			if total<best.get(there,INF):
				best[there]=total
				parent[there]=[here,lane]
				open.append(there)
	if not parent.has(goal):return []
	var cells:=[]
	var here:=goal
	while here!=start:
		var from:int=parent[here][0]
		var line:Array=graph.lines[parent[here][1]]
		var piece:Array=line.duplicate() if line.front()==from else line.duplicate()
		if line.front()!=from:piece.reverse()
		piece.pop_front()
		cells=piece+cells
		here=from
	return [start]+cells
