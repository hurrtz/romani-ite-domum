extends RefCounted

const G = preload("grid.gd")
const FlagStore = preload("flag_store.gd")
const Posts = preload("posts.gd")
const PackTrains = preload("pack_trains.gd")
const Sections = preload("sections.gd")
const REINFORCE := 10
const PAVE := 32
const SPEED := 1.35
const ASSEMBLE_TICKS := 4
const RELEASE_TICKS := 4
const PREVIOUS_HANDS := {"log":3,"board":2,"stone":2,"ore":2,
	"furniture":2,"barrel":2,"glass":2,"clay":2,"sand":2,"malachite":2}

# Only pre-upgrade loads can still have multiple people on the pole.
static func hands(_s: Dictionary, p: Dictionary) -> int:
	return p.staff.size() if p.has("staff") else 1


# One persistent badge per section. The edge index is disposable. Waybills
# own cargo and retain the last fully reached cell, even during a street edit.
static func rebuild(s: Dictionary, graph: RefCounted) -> void:
	var old := {}
	for p in s.carriers:
		old[p.line] = p
	var crew := []
	var born := []
	for line in graph.lines:
		var key: Array = line
		var p: Dictionary = old.get(key,{})
		if p.is_empty():
			p = {"line":line, "position":0.0, "velocity":0.0, "job":-1,
				"extra":-1, "loaded":false, "wait":0, "badge":-1, "mule":false,
				"runs":0, "forward":true}
			born.append(p)
		else:
			old.erase(key)
		Posts.enlist(p,s.tick)
		p.id = crew.size()
		crew.append(p)
		for id in FlagStore.manifest(p):s.freight[id].runner=p.id
	for former in old.values():
		# An inserted flag changes the destination of this stretch.
		for id in FlagStore.manifest(former):
			if id>=0:s.freight[id].erase("berth")
		if former.job>=0 and not former.loaded and former.has("staff"):
			Posts.turn_back(s,former)
			PackTrains.hitch(s,former)
		# An idle animal belongs on the part that retains its hitch.
		if former.has("pack") and not former.has("staff"):
			former.position=float(former.line.find(s.mules[former.pack].site))
	# A merge leaves only one post. Keep a laden team first, then a worker
	# approaching a pickup, then someone at rest on a surviving edge.
	for stage in 3:
		for former in old.values():
			var priority := 0 if former.loaded else (1 if former.job >= 0 else 2)
			if priority != stage:
				continue
			var old_path:=FlagStore.track(former)
			var last:int=former.line.size()-1
			var edge:=clampi(floori(former.position),0,last-1)
			if former.has("trip"):edge=last-1 if former.forward else 0
			var cell:int=former.line[edge]
			var key:=Sections.edge(cell,former.line[edge+1])
			if former.job>=0:
				var q:Dictionary=s.freight[former.job]
				# During the doorstep step the team is still owned by the
				# street it just crossed. Keep this identity across a split.
				var cursor:int=q.cursor
				if former.has("trip") and cursor==q.path.size()-2:cursor-=1
				cell=q.path[cursor]
				key=Sections.edge(cell,q.path[cursor+1])
				for id in FlagStore.manifest(former):s.freight[id].runner=-1
			if not graph.owner.has(key):
				continue
			var hand: Dictionary = crew[graph.owner[key]]
			if hand.badge >= 0:
				continue
			var old_i: int = former.line.find(cell)
			var new_i: int = hand.line.find(cell)
			var adjacent: int = former.line[old_i+1] if old_i+1<former.line.size() and hand.line.has(former.line[old_i+1]) else former.line[old_i-1]
			var direction: int = (hand.line.find(adjacent)-new_i)*(former.line.find(adjacent)-old_i)
			hand.velocity = former.velocity*direction
			for field in ["badge","runs","mule","loaded","job","extra","forward","wait"]:
				hand[field] = former[field]
			if direction<0:
				hand.forward = not hand.forward
			if former.has("trip") and FlagStore.target(hand.line,hand.forward)==FlagStore.target(former.line,former.forward):
				FlagStore.extend(hand,FlagStore.target(old_path,former.forward))
			var track:=FlagStore.track(hand)
			hand.position=clampf(track.find(cell)+(former.position-old_path.find(cell))*direction,0.,track.size()-1)
			for field in ["receipt","called","hitched","post","staff","pack","spares","train","bales","former_team"]:
				if former.has(field):
					hand[field] = former[field]
			if former.get("harness",false):
				hand.harness = true
			for load_id in FlagStore.manifest(hand):
				if load_id >= 0:
					s.freight[load_id].runner = hand.id
			repost(s,hand)
	inherit(s,crew,born,old.values())
	for hand in crew:
		if hand.badge < 0:
			hand.badge = s.badges
			s.badges += 1
	s.carriers = crew
	if s.freight:FlagStore.new(s).reconcile(s)

# A team at work on a divided road returns to the middle of its part.
static func repost(s: Dictionary, hand: Dictionary) -> void:
	if not hand.has("staff"):
		return
	var track:=FlagStore.track(hand)
	if hand.mule:
		var animal: Dictionary=s.mules[hand.pack]
		if not hand.line.has(animal.site):
			animal.site=Posts.station(hand)
		hand.post=animal.site
		for id in hand.get("train",[]):s.mules[id].site=hand.post
	elif Posts.road(s,hand):
		hand.post=Posts.station(hand)
	elif not track.has(hand.post):
		hand.post=hand.line.front()
	for id in hand.staff:
		s.people[id].site=hand.post

# The carrier of a divided road stays with the part they stand on.
static func inherit(s: Dictionary, lanes: Array, born: Array, gone: Array) -> void:
	var before := {}
	for former in gone:
		for i in range(1,former.line.size()):
			before[Sections.edge(former.line[i-1],former.line[i])]=former
	for p in born:
		var former: Dictionary=before.get(Sections.edge(p.line[0],p.line[1]),{})
		if former.has("quota") and Posts.road(s,p):
			p.quota=former.quota
	for former in gone:
		for id in former.get("crew",[]):
			var member: Dictionary=s.people[id]
			var home := {}
			for p in lanes:
				if id in p.get("staff",[]):
					home=p
					break
			for group in [born,lanes]:
				if home:
					break
				for p in group:
					if p.line.has(member.site) and not p.crew:
						home=p
						break
			if home.is_empty():
				# Nowhere to stand, as for the hands of a door that is
				# gone. The village sends this resident home as soon as
				# the new network stands.
				home=lanes.front()
			var seats:=[0,1,2]
			for other in home.crew:
				seats.erase(s.people[other].seat)
			if member.seat not in seats and seats:
				member.seat=seats.front()
			home.crew.append(id)
			if home.crew.size()>1:home.former_team=true

static func owner(q: Dictionary, graph: RefCounted) -> int:
	return graph.owner[Sections.edge(q.path[q.cursor], q.path[q.cursor+1])]

static func forward(q: Dictionary, line: Array) -> bool:
	return line.find(q.path[q.cursor+1]) > line.find(q.path[q.cursor])

static func loading_gap(s:Dictionary,p:Dictionary) -> int:
	if not p.mule or p.extra<0 or not p.loaded:return 0
	var a:Dictionary=s.freight[p.job]
	var b:Dictionary=s.freight[p.extra]
	var first=a.get("lift",-1)
	var second=b.get("slot",b.get("lift",-1))
	if not first is int or not second is int:return 0
	return FlagStore.interval(first,second)

static func unloading_gap(info:Dictionary) -> int:
	if info.loads.size()<2:return 0
	return FlagStore.interval(info.loads[0].get("berth",-1),info.loads[1].get("berth",-1))

# Never pre-empt the people already going to collect an order. At a
# free section, alternate priority lifts with original arrival order.
static func waiting(s:Dictionary,graph) -> Array:
	var first:=[]
	var ordinary:=[]
	for key in s.freight:
		var q:Dictionary=s.freight[key]
		if q.runner>=0:continue
		var p:Dictionary=s.carriers[owner(q,graph)]
		if q.good==s.priority_good and not p.has("ordinary_next"):first.append(key)
		else:ordinary.append(key)
	return first+ordinary

static func assign(town,occupied:Dictionary) -> void:
	var s: Dictionary=town.s
	var graph=town.sections
	var stores:=FlagStore.new(s)
	var lowering:={}
	for group in s.carriers:
		if group.job<0 and group.wait>0 and group.has("receipt") and unloading_gap(group.receipt):
			for i in range(1,group.receipt.loads.size(),2):lowering[group.receipt.loads[i].order]=true
	var order: Array=waiting(s,graph) if s.has("priority_good") else s.freight.keys()
	# A carrier who stands at a flag of their road takes what lies
	# there before walking to the other end for an older load.
	var stood:={}
	for p in s.carriers:
		if p.job>=0 or p.wait>0 or p.mule or p.has("staff") or not Posts.road(s,p):continue
		for stop in [p.line.front(),p.line.back()]:
			if not Posts.waiting(s,p,stop).is_empty():stood[p.id]=stop
	var handy:={}
	for key in (order if stood else []):
		var q: Dictionary = s.freight[key]
		if q.runner>=0 or lowering.has(key):continue
		var id:=owner(q,graph)
		if handy.has(id) or stood.get(id,-1)!=q.path[q.cursor]:continue
		var p: Dictionary = s.carriers[id]
		var dest:=FlagStore.destination(p.line,forward(q,p.line),q)
		if s.markers.has(dest) and not stores.open(s,dest,key):continue
		handy[id]=true
	for key in order:
		if lowering.has(key):continue
		var q: Dictionary = s.freight[key]
		if q.runner >= 0:
			continue
		var p: Dictionary = s.carriers[owner(q,graph)]
		if p.wait > 0 or p.loaded:
			continue
		var direction:=forward(q,p.line)
		var dest:=FlagStore.destination(p.line,direction,q)
		if s.markers.has(dest) and not stores.open(s,dest,key): continue
		if p.job == -1:
			var start:int=q.path[q.cursor]
			if handy.has(p.id) and start!=stood[p.id]:continue
			if occupied.has(start):continue
			if p.has("staff") or not Posts.join(town,p,q):
				continue
			p.job = key
			if s.has("priority_good"):
				if p.has("ordinary_next"):p.erase("ordinary_next")
				elif q.good==s.priority_good:p.ordinary_next=true
			p.called = s.tick
			if q.has("slot") and p.position==FlagStore.track(p).find(start):
				occupied[start]=p.id
		elif p.mule and FlagStore.manifest(p).size()<2*(1+p.get("train",[]).size()):
			var first: Dictionary = s.freight[p.job]
			# An animal already partway to its pickup must not take
			# something another crew is still putting down. Pair loads
			# at a flag on dispatch so the full approach precedes pickup.
			if q.has("slot") and p.called<s.tick:continue
			# Both baskets must unload at the same stop. A through load
			# cannot be set down just to make room for a different order.
			if dest!=FlagStore.target(FlagStore.track(p),p.forward):continue
			if first.good == "mule" or q.good == "mule":
				continue
			if first.path[first.cursor] != q.path[q.cursor] or p.forward != direction:
				continue
			if p.extra<0:p.extra=key
			else:
				if not p.has("bales"):p.bales=[]
				p.bales.append(key)
		else:
			continue
		q.runner = p.id
		if s.markers.has(dest):
			stores.reserve(dest,key)
			stores.book(s,dest,key)

static func pickup(s: Dictionary, q: Dictionary) -> void:
	if q.has("slot"):
		q.lift=q.slot
		q.erase("slot")
	if q.aboard:
		return
	var stock: Dictionary = s.sites[q.from].stock
	assert(stock[q.good] > 0)
	stock[q.good] -= 1
	q.aboard = true

static func unload(s: Dictionary, key: int) -> void:
	var q: Dictionary = s.freight[key]
	q.erase("lift")
	if q.cursor + 1 == q.path.size():
		if q.good.begins_with("kit/"):
			s.equipment[q.good.trim_prefix("kit/")]+=1
		else:
			var bag: Dictionary = s.sites[q.to].stock
			bag[q.good] = bag.get(q.good,0) + 1
		s.deliveries += 1
		s.freight.erase(key)
	else:
		q.runner = -1
		FlagStore.put_down(s,q)
		s.handoffs += 1

static func pass_edge(town, q: Dictionary) -> void:
	var s: Dictionary = town.s
	var start: int = q.path[q.cursor]
	q.cursor += 1
	var finish: int = q.path[q.cursor]
	if s.roads.has(finish):
		s.traffic[finish] = s.traffic.get(finish,0.0) + 1.0
	var key := Sections.edge(start,finish)
	if not s.roads.has(start) or not s.roads.has(finish):return
	var busy:bool=s.fortified.has(key)
	if busy and s.paving.has(start) and s.paving.has(finish):
		s.wear.erase(key)
		return
	s.wear[key]=s.wear.get(key,0.0)+1.0
	if not busy and s.wear[key]>=REINFORCE:
		s.fortified[key]=true
		town.revision+=1
		if s.fortified.size()==1:town.notify("Busy trail widened  ·  Mules can join","mule")
	if s.wear[key]>=PAVE:
		s.wear.erase(key)
		for cell in [start,finish]:s.paving[cell]=true
		town.paths.clear()
		town.revision+=1

static func harness(town) -> void:
	PackTrains.assign(town)

static func fit_teams(town) -> void:
	PackTrains.fit(town)

# Keep just the last handoff, even when the rest of the route changes or
# either workshop later closes. This note never counts as stock.
static func receipt(s: Dictionary, p: Dictionary) -> Dictionary:
	var loads := []
	for key in FlagStore.manifest(p):
		if key>=0:
			var q: Dictionary = s.freight[key]
			var item:={"order":key,"good":q.good,"from":s.sites[q.from].kind,"to":s.sites[q.to].kind}
			if q.has("lift"):item.lift=q.lift
			if q.has("berth"):item.berth=q.berth
			loads.append(item)
	return {"tick":s.tick,"mule":p.mule,"loads":loads}

# Leave room for a full stride at a stop or corner. A mule with
# provisions, paving and a harness can otherwise slip nearly half a
# plot downhill in one step. Each bonus still helps at a fast trot.
# The tempo is the time for one plot at the even pace of the stretch.
static func stride(step:float,tempo:float) -> float:
	var progress:=step*10./tempo
	if progress>.26:
		var surplus:=progress-.26
		progress=.26+surplus/(1.+7.*surplus)
	return progress

# Only one worker bends over a flag's pile at once. A reservation
# protects storage, while this short queue protects the hands using it.
# Reconstruct it from existing journeys, including on the first tick
# after loading a game. Nobody holds two places on adjacent flags.
const APPROACH:=.42
static func in_use(s:Dictionary) -> Dictionary:
	var occupied:={}
	for p in s.carriers:
		if not p.has("staff"):continue
		var line:=FlagStore.track(p)
		var last:=float(line.size()-1)
		var left:float=last-p.position if p.forward else p.position
		if p.job<0:
			if p.wait>=2 and p.has("receipt") and (p.has("trip") or p.receipt.loads[0].has("berth")):
				occupied[FlagStore.target(line,p.forward)]=p.id
			continue
		var q:Dictionary=s.freight[p.job]
		if last-left<APPROACH and (q.has("lift") or q.has("slot")):
			occupied[FlagStore.target(line,not p.forward)]=p.id
		# A direct delivery also uses the last doorstep. Give it time
		# to get inside before sending a collector out the same door.
		elif p.loaded and p.has("trip") and left<1.+APPROACH:
			occupied[FlagStore.target(line,p.forward)]=p.id
		elif p.loaded and left<APPROACH and q.has("berth"):
			occupied[FlagStore.target(line,p.forward)]=p.id
	return occupied

# One pace from stop to stop. Paving, slopes, a mule and a good meal
# set it for the whole stretch. A crew crosses each plot boundary
# without losing the rest of the step.
static func move_hand(town, p: Dictionary, step: float, occupied:={}) -> void:
	p.velocity = 0.0
	if p.wait > 0:
		p.wait -= 1
		if not p.wait and p.loaded and p.extra>=0:
			var orders:=FlagStore.manifest(p)
			for i in range(1,orders.size(),2):
				var second:Dictionary=town.s.freight[orders[i]]
				if second.has("slot"):pickup(town.s,second)
		if p.wait==0 and p.job<0 and p.has("staff"):
			Posts.stand_down(town,p)
			PackTrains.hitch(town.s,p)
		return
	if p.job < 0:
		return
	var s: Dictionary = town.s
	var q: Dictionary = s.freight[p.job]
	if not p.loaded and s.tick-p.called<ASSEMBLE_TICKS:
		return
	var line:=FlagStore.track(p)
	var end:=line.size()-1
	var index: int = line.find(q.path[q.cursor])
	assert(index>=0)
	var pace: float = step * (1.0 + 0.018 * (p.badge % 4)) * (1.24 if p.mule else 1.0)
	if p.get("harness",false):
		pace *= 1.15
	if p.loaded:
		pace *= 1.0-.05*(hands(s,p)-1)
	var backward: bool=not p.forward if p.loaded else index<p.position
	var reach:=stride(pace,G.tempo(s,line,backward))
	var start: float=p.position
	if q.has("berth" if p.loaded else "slot"):
		var to_end:bool=p.forward if p.loaded else not p.forward
		var left:=end-start if to_end else start
		if left<APPROACH+reach:
			var flag:=FlagStore.target(line,to_end)
			if occupied.has(flag) and occupied[flag]!=p.id:return
			occupied[flag]=p.id
	if not p.loaded:
		p.position=G.cover(line,p.position,index,reach)[0]
		p.velocity=p.position-start
		# Keep the distance actually travelled, even on the last fractional
		# step. A renderer can interpolate a full tick up to every stop.
		if p.position!=index:
			return
		pickup(s,q)
		p.loaded = true
		var gap:=loading_gap(s,p)
		if p.extra>=0:
			var orders:=FlagStore.manifest(p)
			for i in range(1,orders.size()):
				if not gap or i%2==0:pickup(s,s.freight[orders[i]])
		p.wait = hands(s,p)+gap
		return
	var target:=index
	while reach>0.:
		target=index+(1 if p.forward else -1)
		var moved:=G.cover(line,p.position,target,reach)
		p.position=moved[0]
		reach=moved[1]
		if p.position!=target:
			break
		for key in FlagStore.manifest(p):pass_edge(town,s.freight[key])
		index=target
		if target==0 or target==end:
			break
	p.velocity=p.position-start
	if p.position!=target or (target != 0 and target != end):
		return
	p.receipt = receipt(s,p)
	for id in p.staff:
		var resident: Dictionary=s.people[id]
		resident.last_trip=p.receipt
		resident.trips=resident.get("trips",0)+1
	p.erase("called")
	for key in FlagStore.manifest(p):unload(s,key)
	p.erase("bales")
	p.runs += 1
	p.job = -1
	p.extra = -1
	p.loaded = false
	p.wait = RELEASE_TICKS+unloading_gap(p.receipt)
	Posts.turn(town,p)

static func walk(town, speed: float) -> void:
	var s: Dictionary = town.s
	if s.tick % 10 == 0:
		for key in s.wear:
			s.wear[key] *= 0.992
		harness(town)
	var occupied:=in_use(s)
	assign(town,occupied)
	var released := false
	for p in s.carriers:
		move_hand(town,p,SPEED * speed * town.STEP,occupied)
		if p.wait==RELEASE_TICKS and not p.loaded and not p.mule:
			released = true
	if released and not s.fortified.is_empty():
		harness(town)
