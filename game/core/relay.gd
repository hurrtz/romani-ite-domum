extends RefCounted

const G = preload("grid.gd")
const Sections = preload("sections.gd")
const REINFORCE := 10
const SPEED := 1.65
const ASSEMBLE_TICKS := 2
const HANDS := {"log":3,"board":2,"stone":2,"ore":2,
	"furniture":2,"barrel":2,"glass":2,"clay":2,"sand":2}

# Each section has one permanent carrier. Extra hands join that carrier
# on assignment and release together at the nearest flag, even on a split.
static func hands(s: Dictionary, p: Dictionary) -> int:
	if p.mule or p.job<0:
		return 1
	return HANDS.get(s.freight[p.job].good,1)

static func helper(badge: int, index: int) -> int:
	return badge+5*index


# One persistent badge per section. The edge index is disposable. Waybills
# own cargo and retain the last fully reached cell, even during a street edit.
static func rebuild(s: Dictionary, graph: RefCounted) -> void:
	var old := {}
	for p in s.carriers:
		old[p.line] = p
	var crew := []
	for line in graph.lines:
		var key: Array = line
		var p: Dictionary = old.get(key,{})
		if p.is_empty():
			p = {"line":line, "position":(line.size()-1)*0.5, "velocity":0.0, "job":-1,
				"extra":-1, "loaded":false, "wait":0, "badge":-1, "mule":false,
				"runs":0, "forward":true}
		else:
			old.erase(key)
		p.id = crew.size()
		crew.append(p)
		if p.job >= 0:
			s.freight[p.job].runner = p.id
		if p.extra >= 0:
			s.freight[p.extra].runner = p.id
	# A merge leaves only one post. Keep a laden team first, then a worker
	# approaching a pickup, then someone at rest on a surviving edge.
	for stage in 3:
		for former in old.values():
			var priority := 0 if former.loaded else (1 if former.job >= 0 else 2)
			if priority != stage:
				continue
			var edge := mini(floori(former.position),former.line.size()-2)
			var cell: int = former.line[edge]
			var key := Sections.edge(cell,former.line[edge+1])
			if former.job >= 0:
				var q: Dictionary = s.freight[former.job]
				cell = q.path[q.cursor]
				key = Sections.edge(cell,q.path[q.cursor+1])
				q.runner = -1
				if former.extra >= 0:
					s.freight[former.extra].runner = -1
			if not graph.owner.has(key):
				continue
			var hand: Dictionary = crew[graph.owner[key]]
			if hand.badge >= 0:
				continue
			var old_i: int = former.line.find(cell)
			var new_i: int = hand.line.find(cell)
			var adjacent: int = former.line[old_i+1] if old_i+1<former.line.size() and hand.line.has(former.line[old_i+1]) else former.line[old_i-1]
			var direction: int = (hand.line.find(adjacent)-new_i)*(former.line.find(adjacent)-old_i)
			hand.position = clampf(new_i+(former.position-old_i)*direction,0.0,hand.line.size()-1)
			hand.velocity = former.velocity*direction
			for field in ["badge","runs","mule","loaded","job","extra","forward","wait"]:
				hand[field] = former[field]
			if direction<0:
				hand.forward = not hand.forward
			for field in ["receipt","called","hitched"]:
				if former.has(field):
					hand[field] = former[field]
			if former.get("harness",false):
				hand.harness = true
			for load_id in [hand.job,hand.extra]:
				if load_id >= 0:
					s.freight[load_id].runner = hand.id
	for hand in crew:
		if hand.badge < 0:
			hand.badge = s.badges
			s.badges += 1
	s.carriers = crew

static func owner(q: Dictionary, graph: RefCounted) -> int:
	return graph.owner[Sections.edge(q.path[q.cursor], q.path[q.cursor+1])]

static func forward(q: Dictionary, line: Array) -> bool:
	return line.find(q.path[q.cursor+1]) > line.find(q.path[q.cursor])

static func assign(s: Dictionary, graph: RefCounted) -> void:
	for key in s.freight:
		var q: Dictionary = s.freight[key]
		if q.runner >= 0:
			continue
		var p: Dictionary = s.carriers[owner(q,graph)]
		if p.wait > 0 or p.loaded:
			continue
		if p.job == -1:
			p.job = key
			p.called = s.tick
			p.forward = forward(q,p.line)
		elif p.mule and p.extra == -1:
			var first: Dictionary = s.freight[p.job]
			if first.good == "mule" or q.good == "mule":
				continue
			if first.path[first.cursor] != q.path[q.cursor] or p.forward != forward(q,p.line):
				continue
			p.extra = key
		else:
			continue
		q.runner = p.id

static func pickup(s: Dictionary, q: Dictionary) -> void:
	if q.aboard:
		return
	var stock: Dictionary = s.sites[q.from].stock
	assert(stock[q.good] > 0)
	stock[q.good] -= 1
	q.aboard = true

static func unload(s: Dictionary, key: int) -> void:
	var q: Dictionary = s.freight[key]
	if q.cursor + 1 == q.path.size():
		var bag: Dictionary = s.sites[q.to].stock
		bag[q.good] = bag.get(q.good,0) + 1
		s.deliveries += 1
		s.freight.erase(key)
	else:
		q.runner = -1
		s.handoffs += 1

static func pass_edge(town, q: Dictionary) -> void:
	var s: Dictionary = town.s
	var start: int = q.path[q.cursor]
	q.cursor += 1
	var finish: int = q.path[q.cursor]
	if s.roads.has(finish):
		s.traffic[finish] = s.traffic.get(finish,0.0) + 1.0
	var key := Sections.edge(start,finish)
	if s.fortified.has(key):
		return
	s.wear[key] = s.wear.get(key,0.0) + 1.0
	if s.wear[key] >= REINFORCE:
		s.fortified[key] = true
		s.wear.erase(key)
		for cell in [start,finish]:
			if s.roads.has(cell):
				s.paving[cell] = true
		town.paths.clear()
		town.revision += 1
		if s.fortified.size() == 1:
			town.notify("Busy road reinforced  ·  First mule assigned","mule")

static func harness(town) -> void:
	var s: Dictionary = town.s
	var spare: int = s.team
	var needed := 0
	if s.mission.get("choice")=="caravan" and s.mission.stage=="packing":
		needed = town.missing(s.mission.post,true).get("mule",0)
	var waiting := []
	for p in s.carriers:
		if p.mule:
			spare -= 1
			continue
		for i in range(1,p.line.size()):
			if s.fortified.has(Sections.edge(p.line[i-1],p.line[i])):
				waiting.append(p)
				break
	# Longer paved routes gain the most from paired loads. Reserve a
	# place in line when the selected team is already carrying a weight.
	waiting.sort_custom(func(a,b):
		if a.line.size()==b.line.size():
			return a.id<b.id
		return a.line.size()>b.line.size())
	for p in waiting:
		if hands(s,p)>1:
			spare = maxi(spare-1,0)
			continue
		if spare <= 0:
			if town.available(G.HOME,"mule") <= needed:
				break
			s.sites[G.HOME].stock.mule -= 1
			s.team += 1
			spare += 1
		p.mule = true
		p.hitched = s.tick
		spare -= 1
	fit_teams(town)

static func fit_teams(town) -> void:
	var s: Dictionary = town.s
	var spare: int = s.get("rigged",0)
	if spare==0 and not town.amount(G.HOME,"harness"):
		return
	var teams := []
	for p in s.carriers:
		if p.get("harness",false):
			spare -= 1
		elif p.mule:
			teams.append(p)
	# Issued tack belongs to the island, even when a section is cleared.
	teams.sort_custom(func(a,b):
		if a.line.size()==b.line.size():
			return a.id<b.id
		return a.line.size()>b.line.size())
	for p in teams:
		if not spare:
			if town.available(G.HOME,"harness")<=0:
				break
			s.sites[G.HOME].stock.harness -= 1
			s.rigged = s.get("rigged",0)+1
			spare += 1
		p.harness = true
		spare -= 1

# Keep just the last handoff, even when the rest of the route changes or
# either workshop later closes. This note never counts as stock.
static func receipt(s: Dictionary, p: Dictionary) -> Dictionary:
	var loads := []
	for key in [p.job,p.extra]:
		if key>=0:
			var q: Dictionary = s.freight[key]
			loads.append({"order":key,"good":q.good,"from":s.sites[q.from].kind,"to":s.sites[q.to].kind})
	return {"tick":s.tick,"mule":p.mule,"loads":loads}

static func move_hand(town, p: Dictionary, step: float) -> void:
	p.velocity = 0.0
	if p.wait > 0:
		p.wait -= 1
		return
	var end: int = p.line.size()-1
	if p.job < 0:
		var rest := end * 0.5
		p.velocity = move_toward(p.position,rest,step*0.68) - p.position
		p.position += p.velocity
		return
	var s: Dictionary = town.s
	var q: Dictionary = s.freight[p.job]
	var index: int = p.line.find(q.path[q.cursor])
	var target: int = index
	if p.loaded:
		target += 1 if p.forward else -1
	var i := clampi(floori(p.position) if target > p.position else ceili(p.position)-1,0,end-1)
	var cost := G.time_cost(p.line[i],p.line[i+1],s.paving)
	var pace: float = step * (1.0 + 0.018 * (p.badge % 4)) * (1.24 if p.mule else 1.0)
	if p.get("harness",false):
		pace *= 1.15
	if p.loaded:
		pace *= 1.0-.05*(hands(s,p)-1)
	var next := move_toward(p.position,target,pace * 10 / cost)
	p.velocity = next - p.position
	p.position = next
	# Keep the distance actually travelled, even on the last fractional
	# step. A renderer can interpolate a full tick up to every stop.
	if next != target:
		return
	if not p.loaded:
		# A crew already at the pickup still needs a moment to assemble.
		# The approach counts, so a walk across a section needs no delay.
		if hands(s,p)>1 and s.tick-p.get("called",s.tick-ASSEMBLE_TICKS)<ASSEMBLE_TICKS:
			return
		pickup(s,q)
		if p.extra >= 0:
			pickup(s,s.freight[p.extra])
		p.loaded = true
		p.wait = hands(s,p)
		return
	pass_edge(town,q)
	if p.extra >= 0:
		pass_edge(town,s.freight[p.extra])
	if target != 0 and target != end:
		return
	p.receipt = receipt(s,p)
	p.erase("called")
	unload(s,p.job)
	if p.extra >= 0:
		unload(s,p.extra)
	p.runs += 1
	p.job = -1
	p.extra = -1
	p.loaded = false
	p.wait = 2

static func walk(town, speed: float) -> void:
	var s: Dictionary = town.s
	if s.tick % 10 == 0:
		for key in s.wear:
			s.wear[key] *= 0.992
		harness(town)
	assign(s,town.sections)
	var released := false
	for p in s.carriers:
		move_hand(town,p,SPEED * speed * town.STEP)
		if p.wait==2 and not p.loaded and not p.mule:
			released = true
	if released and not s.fortified.is_empty():
		harness(town)
