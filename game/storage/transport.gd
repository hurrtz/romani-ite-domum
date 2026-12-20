extends RefCounted

const Equipment=preload("../core/equipment.gd")
const G = preload("../core/grid.gd")
const Sections = preload("../core/sections.gd")
const Relay = preload("../core/relay.gd")
const Book = preload("../core/catalog.gd")

# V1 workers walked to the supplier before carrying a good all the way to
# its destination. Drop only the empty approach and resume at the last node.
static func upgrade(s: Dictionary) -> bool:
	if not s.get("carriers") is Array or not s.get("roads") is Dictionary or not s.get("sites") is Dictionary:
		return false
	s.merge({"culture":0, "contracts":0, "feast_until":0, "regrowth":{}, "markers":{}, "freight":{}, "serial":0, "badges":0,
		"fortified":{}, "wear":{}, "handoffs":0, "team":2},true)
	for p in s.carriers:
		if not p is Dictionary or not p.has_all(["cell","path","cursor","from","to","good","aboard","pick"]):
			return false
		if not p.aboard is bool or not p.good is String:
			return false
		if p.good == "":
			if p.aboard:
				return false
			continue
		if not p.path is Array or not p.pick is int or p.pick < 0 or p.pick >= p.path.size():
			return false
		if not p.cursor is int or p.cursor < 0 or p.cursor >= p.path.size() or p.path[p.cursor] != p.cell:
			return false
		if (p.cursor>=p.pick) != p.aboard:
			return false
		var path: Array = p.path.slice(p.pick)
		var cursor: int = p.cursor - p.pick if p.aboard else 0
		s.freight[s.serial] = {
			"path":path, "cursor":cursor, "from":p.from, "to":p.to,
			"good":p.good, "aboard":p.aboard, "runner":-1
		}
		s.serial += 1
	s.carriers = []
	Sections.Streets.survey(s,true)
	Relay.rebuild(s,Sections.new(s))
	return true

static func history(s: Dictionary, p: Dictionary) -> bool:
	for stamp in ["called","hitched"]:
		if p.has(stamp) and (not p[stamp] is int or p[stamp]<0 or p[stamp]>s.tick):
			return false
	if (p.has("called") and p.job<0) or (p.has("hitched") and not p.mule):
		return false
	if not p.has("receipt"):
		return true
	if p.runs<1 or not receipt(s,p.receipt):
		return false
	return not p.receipt.mule or p.mule or s.has("people")

static func receipt(s: Dictionary, info) -> bool:
	if not info is Dictionary or not info.get("tick") is int or info.tick<0 or info.tick>s.tick:
		return false
	if not info.get("mule") is bool:
		return false
	if not info.get("loads") is Array or info.loads.size()<1 or info.loads.size()>6:
		return false
	var seen := {}
	for item in info.loads:
		if not item is Dictionary or not item.get("order") is int or item.order<0 or item.order>=s.serial:
			return false
		for mark in ["lift","berth"]:
			if item.has(mark) and (not item[mark] is int or item[mark]<0 or item[mark]>=Relay.FlagStore.CAPACITY):return false
		if seen.has(item.order):return false
		if not Book.GOODS.has(item.get("good")) and not Equipment.valid_delivery(item.get("good"),item.get("from"),item.get("to")):
			return false
		if not Book.NAMES.has(item.get("from")) or not Book.NAMES.has(item.get("to")):
			return false
		if info.loads.size()>1 and (not info.mule or item.good=="mule"):
			return false
		seen[item.order] = true
	return true

# A through delivery adds exactly the last door to an existing lane.
# No other team can claim this cargo, even while the crew is beyond
# the flag and the adjoining door lane is collecting something else.
static func through(s: Dictionary, graph, p: Dictionary) -> bool:
	if not p.has("trip"):return true
	if not p.trip is Array or not p.has("staff") or p.trip.size()!=p.line.size()+1:return false
	var door:int=-1
	var index:int=p.trip.size()-1 if p.forward else 0
	if not p.trip[index] is int:return false
	door=p.trip[index]
	var flag:=Relay.FlagStore.target(p.line,p.forward)
	if not s.markers.has(flag) or not s.sites.has(door) or door in p.line:return false
	if not graph.owner.has(G.edge(flag,door)):return false
	return p.trip==(p.line+[door] if p.forward else [door]+p.line)

static func valid(s: Dictionary) -> bool:
	for field in ["markers","freight","wear","fortified"]:
		if not s.get(field) is Dictionary:
			return false
	for field in ["serial","badges","team","handoffs"]:
		if not s.get(field) is int or s[field] < 0:
			return false
	for cell in s.markers:
		if not s.roads.has(cell):
			return false
	var graph := Sections.new(s)
	if not graph.complete:
		return false
	if graph.lines.size() != s.carriers.size():
		return false
	for index in [s.wear,s.fortified]:
		for edge in index:
			if not graph.walking.has(edge):
				return false
	# Pre-productivity saves measured wear per edge.
	for edge in s.wear:
		var value=s.wear[edge]
		if value is float and value>=10 and not s.fortified.has(edge):return false
		if not value is float or not is_finite(value) or value<0 or value>=32:
			return false
	var reserved := {}
	for key in s.freight:
		var q = s.freight[key]
		if not key is int or key < 0 or key >= s.serial or not q is Dictionary:
			return false
		if not q.has_all(["path","cursor","from","to","good","aboard","runner"]):
			return false
		if not s.sites.has(q.from) or not s.sites.has(q.to):return false
		if not Book.GOODS.has(q.good) and not Equipment.valid_delivery(q.good,s.sites[q.from].kind,s.sites[q.to].kind):
			return false
		if not q.path is Array or not q.cursor is int or q.cursor < 0 or q.cursor+1 >= q.path.size():
			return false
		if q.path[0] != q.from or q.path[-1] != q.to or not q.aboard is bool:
			return false
		for i in range(q.cursor+1,q.path.size()):
			if not q.path[i-1] is int or not q.path[i] is int:
				return false
			if not graph.owner.has(Sections.edge(q.path[i-1],q.path[i])):
				return false
			if i+1 < q.path.size() and not (s.roads.has(q.path[i]) or q.path[i] == G.HOME):
				return false
		if not q.aboard:
			if q.cursor != 0:
				return false
			var pair := [q.from,q.good]
			reserved[pair] = reserved.get(pair,0) + 1
			if reserved[pair] > s.sites[q.from].stock.get(q.good,0):
				return false
		if not q.runner is int or q.runner < -1:
			return false
		if q.runner != -1:
			if q.runner >= s.carriers.size():
				return false
			var hand = s.carriers[q.runner]
			if not hand is Dictionary or not hand.get("bales",[]) is Array:return false
			if key not in [hand.get("job"),hand.get("extra")] and key not in hand.get("bales",[]):
				return false
	var teams := 0
	var issued = s.get("rigged",0)
	if not issued is int or issued<0 or issued>s.team:
		return false
	var seen := {}
	for i in s.carriers.size():
		var p = s.carriers[i]
		if not p is Dictionary or not p.has_all(["id","line","position","velocity","job","extra","loaded","wait","badge","mule","runs","forward"]):
			return false
		for field in ["id","badge","runs","wait"]:
			if not p[field] is int or p[field]<0:
				return false
		for field in ["loaded","mule","forward"]:
			if not p[field] is bool:
				return false
		if not p.job is int or not p.extra is int or p.job< -1 or p.extra< -1 or not p.velocity is float or not is_finite(p.velocity):
			return false
		if p.has("ordinary_next") and (not s.has("priority_good") or not is_same(p.ordinary_next,true)):return false
		if p.id != i or p.line != graph.lines[i] or p.badge>=s.badges or seen.has(p.badge):
			return false
		if not is_same(p.get("boat",false),graph.ferries.has(i)):return false
		if p.has("boat") and (not p.boat or p.mule or p.has("pack") or p.has("use") or p.has("trip")):return false
		if p.has("use") and (not Relay.Posts.road(s,p) or not Relay.Use.valid(p.use)):return false
		seen[p.badge] = true
		if not through(s,graph,p):return false
		var track:=Relay.FlagStore.track(p)
		if not p.position is float or not is_finite(p.position) or p.position < 0 or p.position > track.size()-1:
			return false
		if not history(s,p):
			return false
		if p.mule:
			teams += 1
		if p.has("harness"):
			if not p.harness is bool or not p.harness or not p.mule:
				return false
			issued -= 1
		if p.job < 0 and (p.loaded or p.extra != -1):
			return false
		if not p.get("bales",[]) is Array or not p.get("train",[]) is Array:return false
		if p.has("bales") and (p.extra<0 or p.bales.is_empty() or p.bales.size()>4 or p.bales.size()>2*p.get("train",[]).size()):return false
		var loaded:={}
		for key in Relay.FlagStore.manifest(p):
			if not key is int or loaded.has(key):return false
			loaded[key]=true
			if not s.freight.has(key):
				return false
			var q: Dictionary = s.freight[key]
			var cursor:int=q.cursor
			if p.has("trip"):
				if q.to!=Relay.FlagStore.target(track,p.forward) or q.path[-2]!=Relay.FlagStore.target(p.line,p.forward):return false
				if cursor==q.path.size()-2:
					if not p.loaded or cursor==0 or not q.path[cursor-1] is int:return false
					cursor-=1
			if graph.owner.get(G.edge(q.path[cursor],q.path[cursor+1]))!=i:return false
			if q.runner != i or (p.loaded and not q.aboard) or p.forward != Relay.forward(q,track):
				return false
			if p.extra>=0:
				if not p.mule or q.good=="mule":return false
				var a:Dictionary=s.freight[p.job]
				if a.path[a.cursor]!=q.path[q.cursor]:return false
				if Relay.FlagStore.destination(p.line,p.forward,q,p.has("boat"))!=Relay.FlagStore.target(track,p.forward):return false
	return teams <= s.team and issued>=0
