extends RefCounted

const G = preload("grid.gd")
const Sections = preload("sections.gd")
const Streets = Sections.Streets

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

static func order(town, cell: int, dismantle:=false) -> String:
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
	var attached:=doors(s,cell) if dismantle else []
	for site in attached:
		var b:Dictionary=s.sites[site]
		if not town.connected(site):
			var refund:bool=b.ready and not b.closing and town.Book.COST[b.kind].values().any(func(n):return n>=2)
			if refund or b.stock.values().any(func(n):return n>0):
				return "Reconnect the entrance to return its supplies first"
		if b.closing:continue
		var why:String=town.retirement_problem(site,attached)
		if why:return why
	for site in attached:
		if s.sites.has(site) and not s.sites[site].closing:
			var why:String=town.retire(site)
			if why:return why
	if attached:preview=plan(town,targets)
	s.cuts=targets
	town.closing=preview
	town.revision+=1
	# Cancel reservations still on the shelf. Once a person has started
	# a trip, its physical goods stay booked through the final delivery.
	for key in s.freight.keys():
		var q: Dictionary=s.freight[key]
		if not q.aboard and q.runner<0 and affected(preview,q) and s.sites[q.to].kind!="stall" and not s.sites[q.from].closing:
			s.freight.erase(key)
	finish(town)
	return ""

# Both sides of a severed bridge can still reach a Hall. Recall a
# resident from across the cut before the route home disappears.
static func away(town, p:Dictionary, cut:Dictionary) -> bool:
	return town.s.has("landings") and crosses(cut,town.route(p.site,p.home))

static func finish(town) -> void:
	var cut: Dictionary=town.closing
	if not cut: return
	var s: Dictionary=town.s
	for flag in s.get("patrols",{}).keys():
		var trip:Dictionary=s.patrols[flag]
		var person:Dictionary=s.people.get(trip.person,{})
		if cut.posts.has(flag) or (person and (cut.disconnected.has(person.home) or crosses(cut,person.path) or away(town,person,cut))):
			town.Patrol.recall(town,flag)
			if s.get("patrols",{}).has(flag):return
	# A workshop may still be receiving its last materials or waiting
	# for a free delivery slot. It owns this doorway until it is gone.
	for site in cut.disconnected:
		if s.sites[site].closing:return
	if pending(town,cut): return
	for g in s.guards:
		if crosses(cut,g.path): return
	var gone:={}
	for p in s.carriers:
		for id in p.get("staff",[]):
			if cut.disconnected.has(s.people[id].home): return
		if cut.lines.has(p.id) or cut.posts.has(p.line.front()) or cut.posts.has(p.line.back()) or cut.posts.has(p.get("post")):
			if p.has("staff"): return
			gone[p.badge]=true
	# Release crews on the original network. The last traveler has
	# the right of way. A save in this interval still has every link.
	for cell in s.sites:
		var b: Dictionary=s.sites[cell]
		if not b.has("crew"): continue
		for id in b.crew:
			var p: Dictionary=s.people[id]
			if cut.disconnected.has(cell) or cut.disconnected.has(p.home) or crosses(cut,p.path) or away(town,p,cut):
				town.Assignments.release(town,b)
				break
	for lane in s.carriers:
		for id in lane.crew.duplicate():
			var p: Dictionary=s.people[id]
			if p.phase=="carry": continue
			if gone.has(lane.badge) or cut.disconnected.has(p.home) or gone.has(p.get("last_lane")) or crosses(cut,p.path) or away(town,p,cut):
				# Finish walking away from the last doorstep before
				# changing destinations. Never reverse through the building.
				if p.phase=="post":return
				town.Posts.depart(town,lane,id)
	for p in s.carriers:
		if not p.has("pack"):continue
		var retire:bool=gone.has(p.badge)
		for id in town.PackTrains.assigned(p):
			var animal:Dictionary=s.mules[id]
			if (crosses(cut,animal.path) and animal.phase=="out") or away(town,animal,cut):retire=true
		if retire:
			if town.PackTrains.returning(s,p):return
			town.PackTrains.release(town,p)
	for person in s.people.values():
		if crosses(cut,person.path):return
		# A worker walking to the Hall still needs a second leg home.
		if person.has("return_hall") and crosses(cut,town.route(person.return_hall,person.home)):return
	for animal in s.mules:
		if crosses(cut,animal.path):return
	Streets.clear(s,cut)
	s.erase("cuts")
	town.closing={}
	town.reindex()
	town.notify("Road cleared  ·  Last crossing complete","road")
