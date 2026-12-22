extends RefCounted

const G = preload("grid.gd")
const Sections = preload("sections.gd")
const Streets = Sections.Streets
const Withdrawal=preload("withdrawal.gd")

# Compute the exact view after one or more cuts, with no side effects.
# A neighbour's flag survives even when it loses its last connection.
static func plan(town, targets: Dictionary, always:=false) -> Dictionary:
	if not targets and not always:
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
	if s.has("options"):
		copy.seed=s.seed
		copy.options=s.options
		if s.has("original_coast"):copy.original_coast=true
	Streets.clear(copy,result)
	var next:=Sections.new(copy)
	assert(next.complete)
	var connected:=G.connected(copy.roads,next.walking,G.hubs(s))
	for site in s.sites:
		if G.hub(s,site) or not town.connected(site): continue
		if not Streets.Entrances.connected(copy,connected,site):
			result.disconnected[site]=true
	for flag in graph.flags:
		if result.cells.has(flag) or (town.linked.has(flag) and not connected.has(flag)):
			result.posts[flag]=true
		elif graph.ends.has(flag) and not next.ends.has(flag):
			result.posts[flag]=true
	return result

# A storehouse that kept a part of the town going on its own is closing.
# Whatever hangs on it alone is cut off like behind a removed road.
static func unhook(town) -> void:
	var lost:=plan(town,{},true)
	if not lost.disconnected and not lost.posts:return
	# No road leads out: what lies in there is lost, as behind any cut road.
	for site in lost.disconnected:
		if town.s.sites[site].closing:town.s.sites[site].stock.clear()
	town.closing=lost
	finish(town)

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

# A previously booked walk to a landmark may cross a road. Keep just
# the indices of removed steps on that walk, including any diagonals.
static func remember_steps(trip:Dictionary,path:Array,cut:Dictionary) -> void:
	for i in range(1,path.size()):
		if not cut.links.has(G.edge(path[i-1],path[i])):continue
		if not trip.has("lost_steps"):trip.lost_steps=[]
		if i not in trip.lost_steps:trip.lost_steps.append(i)

static func release(town,cut:Dictionary) -> void:
	var s:Dictionary=town.s
	if s.mission:
		remember_steps(s.mission,s.mission.route,cut)
		for trip in s.mission.get("columns",{}).values():remember_steps(trip,trip.route,cut)
	if s.has("raid"):remember_steps(s.raid,s.raid.route,cut)
	if s.has("fair"):remember_steps(s.fair,s.fair.path,cut)
	# A recovery worker still collecting equipment can be called again.
	# Once underway the expedition owns its itinerary to the gate.
	for entry in [[s.mission,"scout"],[s.get("salvage",{}),"person"]]:
		var task:Dictionary=entry[0]
		var p:Dictionary=s.people.get(task.get(entry[1],-1),{})
		if p and p.phase in ["out","fetch","collect"] and (cut.posts.has(p.site) or cut.disconnected.has(p.site) or crosses(cut,p.path)):
			town.Residents.recall(town,p)
			task[entry[1]]=-1
	for flag in s.get("patrols",{}).keys():
		var person:Dictionary=s.people.get(s.patrols[flag].person,{})
		if cut.posts.has(flag) or (person and (cut.disconnected.has(person.home) or crosses(cut,person.path) or away(town,person,cut))):
			town.Patrol.recall(town,flag)
	for cell in s.sites:
		if town.Fair.locked(s,cell):continue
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

static func release_loads(town,lane:Dictionary,gone:=false) -> void:
	var s:Dictionary=town.s
	var team:=[]
	if lane.has("staff"):
		for id in lane.staff:team.append(s.people[id])
		for id in town.PackTrains.travelling(lane):team.append(s.mules[id])
	var slot:=0
	for key in town.Relay.FlagStore.manifest(lane):
		var q:Dictionary=s.freight[key]
		# Settlers II: a ware carried on a road that disappears is lost.
		if q.aboard and lane.loaded and gone:
			s.freight.erase(key)
		elif q.aboard and lane.loaded and team:
			var p:Dictionary=team[mini(slot/2,team.size()-1)]
			if not p.has("rescued"):p.rescued=[]
			p.rescued.append(q.good)
			s.freight.erase(key)
			slot+=1
		else:
			# It stays where it lies, and no place is kept for it any more.
			q.runner=-1
			q.erase("berth")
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
		release_loads(town,lane,cut.lines.has(lane.id) or cut.posts.has(lane.line.front()) or cut.posts.has(lane.line.back()))
	for key in s.freight.keys():
		var q:Dictionary=s.freight[key]
		if not affected(cut,q):continue
		var at:int=q.path[q.cursor]
		# A ware lying at a flag that stays looks for a new way from there
		# (RttR Ware::RecalcRoute); one at a removed flag is lost with it.
		if q.aboard and q.runner<0 and q.has("slot") and s.markers.has(at) and not cut.posts.has(at):
			q.reroute=true
			continue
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
	# Now, not on the next tick: the player may pause and save right here.
	town.Relay.Rerouting.refresh(town)
	for pair in walking:Withdrawal.send_home(town,pair[0],pair[1])
	for p in s.people.values()+s.mules:
		if p.phase=="back" and crosses(cut,p.path):Withdrawal.remember(p,town.sections.owner)
	town.notify("Road cleared  ·  Crews returning home","road")
