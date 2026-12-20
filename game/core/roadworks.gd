extends RefCounted

const G = preload("grid.gd")
const Sections = preload("sections.gd")
const Streets = Sections.Streets
const Withdrawal=preload("withdrawal.gd")

# Compute the exact view after one or more cuts, with no side effects.
# A neighbour's flag survives even when it loses its last connection.
static func plan(town, targets: Dictionary) -> Dictionary:
	if not targets:
		return {}
	var s: Dictionary=town.s
	var result:={"links":{},"cells":{},"lines":{},"disconnected":{},"posts":{}}
	var graph=town.sections
	for cell in targets:
		var cut:=Streets.clearance(s,graph,cell)
		if cut.is_empty(): continue
		result.links.merge(cut.links)
		result.cells.merge(cut.cells)
		for index in cut.lines:
			result.lines[index]=true
	var copy:={"land":s.land,"roads":s.roads.duplicate(),"markers":s.markers.duplicate(),"links":s.links.duplicate(),"sites":s.sites,"paving":{},"traffic":{}}
	Streets.clear(copy,result)
	var next:=Sections.new(copy)
	assert(next.complete)
	var connected:=G.connected(copy.roads,next.owner,G.halls(s))
	for site in s.sites:
		if G.hall(s,site) or not town.connected(site): continue
		if not Streets.Entrances.connected(copy,connected,site):
			result.disconnected[site]=true
	for flag in graph.flags:
		if result.cells.has(flag) or (town.linked.has(flag) and not connected.has(flag)):
			result.posts[flag]=true
		elif graph.ends.has(flag) and not next.ends.has(flag):
			result.posts[flag]=true
	return result

static func crosses(plan_data: Dictionary, path: Array, start:=0) -> bool:
	if not plan_data:
		return false
	for i in range(start,path.size()):
		if plan_data.cells.has(path[i]) or (i>start and plan_data.links.has(G.edge(path[i-1],path[i]))):
			return true
	return false

static func affected(plan_data: Dictionary,q: Dictionary) -> bool:
	return not plan_data.is_empty() and (plan_data.disconnected.has(q.to) or plan_data.disconnected.has(q.from) or crosses(plan_data,q.path,q.cursor))

static func pending(town, preview: Dictionary) -> int:
	var n:=0
	var s: Dictionary=town.s
	for q in s.freight.values():
		if affected(preview,q):
			n+=1
	return n

static func doors(s:Dictionary,flag:int) -> Array:
	var result:=[]
	if not s.markers.has(flag):return result
	for side in G.STEPS:
		var site:int=flag-side
		if Streets.Entrances.opens(s,site,flag) and not G.hall(s,site):
			result.append(site)
	return result

static func order(town, cell: int, destroy:=false) -> String:
	var s: Dictionary=town.s
	if not s.roads.has(cell):
		return "Choose a flag or stretch of road"
	if town.closing and town.closing.cells.has(cell):
		return "This road is already closing"
	var targets: Dictionary=s.get("cuts",{}).duplicate()
	targets[cell]=true
	var preview:=plan(town,targets)
	if s.has("raid") and (preview.disconnected.has(s.raid.post) or crosses(preview,s.raid.route)):
		return "Wait for the raider to reach the gate"
	for path in town.Garrison.origins(s.mission).values():
		if preview.disconnected.has(path.post) or crosses(preview,path.route):
			return "Wait for the expedition or reconnect its garrison first"
	if s.mission.get("scout",-1)>=0:
		var scout:Dictionary=s.people[s.mission.scout]
		if preview.disconnected.has(scout.home) or crosses(preview,scout.path) or crosses(preview,town.route(town.depot(scout.site),scout.site)):
			return "Wait for the scout to return"
	if s.get("salvage",{}).get("person",-1)>=0:
		var salvor:Dictionary=s.people[s.salvage.person]
		if preview.disconnected.has(salvor.home) or crosses(preview,salvor.path) or crosses(preview,[G.HOME,salvor.site]):
			return "Wait for the recovery ship"
	if s.has("fair") and town.Fair.locked(s,s.fair.site):
		var site: int=s.fair.site
		if preview.disconnected.has(site) or crosses(preview,s.fair.path) or crosses(preview,town.route(town.depot(site),site)):
			return "Wait for the fair to finish"
		for id in s.sites[site].get("crew",[]):
			if preview.disconnected.has(s.people[id].home) or crosses(preview,s.people[id].path):
				return "Wait for the fair hosts to go home"
	# Check all homes and garrisons before changing even one shared
	# entrance. Keep the network intact while its buildings are emptied.
	var attached:=doors(s,cell) if destroy else []
	for site in attached:
		var b:Dictionary=s.sites[site]
		if b.closing:continue
		var why:String=town.retirement_problem(site,attached)
		if why:return why
	for site in attached:
		if s.sites.has(site) and not s.sites[site].closing:
			var why:String=town.retire(site,false)
			if why:return why
	if attached:preview=plan(town,targets)
	town.closing=preview
	finish(town)
	return ""

# Only an unshared terminal is the approach to a single building.
static func private_approach(town,site:int) -> int:
	var s:Dictionary=town.s
	var flag:int=town.front(site)
	if not s.markers.has(flag):return -1
	var branches:=0
	for i in town.sections.ends.get(flag,[]):
		var other:int=town.sections.lines[i].back()
		if s.sites.has(other):
			if other!=site:return -1
		else:branches+=1
	return flag if branches<=1 else -1

# A broken bridge can separate the two halves of one shift even if
# each shore still has a Hall.
static func away(town,p:Dictionary,cut:Dictionary) -> bool:
	return town.s.has("landings") and crosses(cut,town.route(p.site,p.home))

static func release(town,cut:Dictionary) -> void:
	var s:Dictionary=town.s
	for flag in s.get("patrols",{}).keys():
		var person:Dictionary=s.people.get(s.patrols[flag].person,{})
		if cut.posts.has(flag) or (person and (cut.disconnected.has(person.home) or crosses(cut,person.path) or away(town,person,cut))):
			town.Patrol.recall(town,flag)
	for cell in s.sites:
		var b:Dictionary=s.sites[cell]
		for id in b.get("crew",[]):
			var p:Dictionary=s.people[id]
			if cut.disconnected.has(cell) or cut.disconnected.has(p.home) or crosses(cut,p.path) or away(town,p,cut):
				town.Assignments.release(town,b)
				break

# A mule can share its job with other animals. Transfer an entire
# manifest together, including the second basket on a partial pickup.
static func interrupted(town,cut:Dictionary,lane:Dictionary) -> bool:
	var s:Dictionary=town.s
	if cut.lines.has(lane.id) or cut.posts.has(lane.line.front()) or cut.posts.has(lane.line.back()):return true
	if crosses(cut,lane.get("trip",[])):return true
	for key in town.Relay.FlagStore.manifest(lane):
		if affected(cut,s.freight[key]):return true
	for id in lane.crew:
		var p:Dictionary=s.people[id]
		if crosses(cut,p.path) or cut.disconnected.has(p.home) or away(town,p,cut):return true
	for id in town.PackTrains.assigned(lane):
		var p:Dictionary=s.mules[id]
		if crosses(cut,p.path) or away(town,p,cut):return true
	return false

static func release_loads(town,lane:Dictionary) -> void:
	var s:Dictionary=town.s
	var team:=[]
	if lane.has("staff"):
		for id in lane.staff:team.append(s.people[id])
		for id in town.PackTrains.travelling(lane):team.append(s.mules[id])
	var slot:=0
	for key in town.Relay.FlagStore.manifest(lane):
		var q:Dictionary=s.freight[key]
		if q.aboard and lane.loaded and team:
			var p:Dictionary=team[mini(slot/2,team.size()-1)]
			if not p.has("rescued"):p.rescued=[]
			p.rescued.append(q.good)
			s.freight.erase(key)
			slot+=1
		else:q.runner=-1
	for field in ["trip","pack","spares","train","bales","called","post","staff","harness","hitched"]:lane.erase(field)
	lane.crew=[]
	lane.job=-1
	lane.extra=-1
	lane.mule=false
	lane.loaded=false
	lane.wait=0
	lane.velocity=0.
	lane.position=0.

static func finish(town) -> void:
	var cut:Dictionary=town.closing
	if not cut:return
	var s:Dictionary=town.s
	release(town,cut)
	var walking:=[]
	for lane in s.carriers:
		if not interrupted(town,cut,lane):continue
		for id in lane.crew:
			var worker:Dictionary=s.people[id]
			walking.append([worker,Withdrawal.origin(town,lane,worker)])
		for id in town.PackTrains.assigned(lane):
			var mule:Dictionary=s.mules[id]
			walking.append([mule,Withdrawal.origin(town,lane,mule)])
		release_loads(town,lane)
	for key in s.freight.keys():
		var q:Dictionary=s.freight[key]
		if not affected(cut,q):continue
		# A reservation costs nothing. Only a physical parcel is recovered.
		if q.aboard:Withdrawal.credit(s,town.depot(q.path[q.cursor]),q.good)
		var dest:Dictionary=s.sites[q.to]
		if dest.kind=="stall":dest.sale.pair=false
		s.freight.erase(key)
	for site in cut.disconnected:
		var b:Dictionary=s.sites[site]
		if not b.closing:continue
		for good in b.stock:
			if b.stock[good]>0:Withdrawal.credit(s,town.depot(site),good,b.stock[good])
		b.stock.clear()
	for g in s.guards:
		if crosses(cut,g.path):g.footpath=true
	Streets.clear(s,cut)
	s.erase("cuts")
	town.closing={}
	town.reindex()
	for pair in walking:Withdrawal.send_home(town,pair[0],pair[1])
	for p in s.people.values()+s.mules:
		if p.phase=="back" and crosses(cut,p.path):Withdrawal.remember(p,town.sections.owner)
	town.notify("Road cleared  ·  Crews returning home","road")
