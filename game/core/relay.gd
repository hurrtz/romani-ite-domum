extends RefCounted

const Haulage=preload("haulage.gd")
const G = preload("grid.gd")
const Book = preload("catalog.gd")
const FlagStore = preload("flag_store.gd")
const Posts = preload("posts.gd")
const PackTrains = preload("pack_trains.gd")
const Sections = preload("sections.gd")
const Use=preload("road_use.gd")
const Rerouting=preload("rerouting.gd")
const Atlas=preload("landmarks.gd")
const Climate=preload("climate.gd")
const Research=preload("research.gd")
const SPEED := G.PACE
# Settlers II (nofCarrier::walked): whoever reaches a flag sets the good
# down, takes the next one and turns round on the spot. The last step
# in ends with the good on the pile; the tick after it belongs to the
# next errand.
const RELEASE_TICKS := 1
const SPELL := 32
const TURNS := 8
const PREVIOUS_HANDS := {"log":3,"board":2,"stone":2,"ore":2,
	"furniture":2,"glass":2,"clay":2,"sand":2}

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
		if graph.ferries.has(p.id):p.boat=true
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

# As in Settlers II (noFlag::selectWare) carriers lift the most urgent
# good of the transport order first, the oldest load within a class.
# A warehouse hands its goods out in the order they were asked for
# (nobBaseWarehouse.cpp:653). Our carriers fetch from inside, so each
# road's queue at the door keeps its urgent places but fills them by age.
# Otherwise a compass never gets out while water and stone are called for.
static func ranked(s:Dictionary) -> Array:
	var places:=Haulage.places(s)
	var rank:={}
	var doors:={}
	for key in s.freight:
		var q:Dictionary=s.freight[key]
		rank[key]=places[Haulage.group(q.good)]
		if not queued(s,q):continue
		var road:=[q.path[1],q.path[2] if q.path.size()>2 else -1]
		if not doors.has(road):doors[road]=[]
		doors[road].append(key)
	for road in doors:
		var ranks:Array=doors[road].map(func(key):return rank[key])
		ranks.sort()
		for i in ranks.size():rank[doors[road][i]]=ranks[i]
	var piles:=[]
	for i in Book.TRANSPORT.size():piles.append([])
	for key in rank:piles[rank[key]].append(key)
	var order:=[]
	for pile in piles:order.append_array(pile)
	return order

# Still inside a warehouse. A led donkey and the good the player prefers
# do not queue.
static func queued(s:Dictionary,q:Dictionary) -> bool:
	return q.cursor==0 and not q.aboard and q.runner<0 and q.good!="mule" and q.good!=s.get("priority_good") and G.hub(s,q.from)

# Strict urgency can leave a compass at a busy flag for good. We have far
# more kinds of goods than Settlers II, and something more urgent always
# comes along. So for one spell in TURNS each road serves its oldest load.
static func turns(town,graph,order:Array) -> Array:
	var s:Dictionary=town.s
	var now:int=s.tick/SPELL%TURNS
	var first:=[]
	var seen:={}
	for key in s.freight:
		var q:Dictionary=s.freight[key]
		if q.runner>=0:continue
		var id:=owner(q,graph)
		if id%TURNS!=now or seen.has(id) or town.by_hand(q):continue
		seen[id]=true
		first.append(key)
	return first+order

# Never pre-empt the people already going to collect an order. At a
# free section, alternate priority lifts with the usual transport order.
static func waiting(s:Dictionary,graph,order:Array) -> Array:
	var first:=[]
	var ordinary:=[]
	for key in order:
		var q:Dictionary=s.freight[key]
		if q.runner>=0:continue
		var p:Dictionary=s.carriers[owner(q,graph)]
		if q.good==s.priority_good and not p.has("ordinary_next"):first.append(key)
		else:ordinary.append(key)
	return first+ordinary

static func assign(town) -> void:
	var s: Dictionary=town.s
	var graph=town.sections
	var stores:=FlagStore.new(s)
	var lowering:={}
	for group in s.carriers:
		if group.job<0 and group.wait>0 and group.has("receipt") and unloading_gap(group.receipt):
			for i in range(1,group.receipt.loads.size(),2):lowering[group.receipt.loads[i].order]=true
	var order:=turns(town,graph,ranked(s))
	if s.has("priority_good"):order=waiting(s,graph,order)
	# A carrier who stands at a flag of their road takes what lies
	# there before walking to the other end for an older load.
	var stood:={}
	for p in s.carriers:
		if p.job>=0 or p.wait>0 or p.has("staff") or not Posts.road(s,p):continue
		for stop in [p.line.front(),p.line.back()]:
			if p.mule:
				if s.mules[p.pack].site==stop:stood[p.id]=stop
			elif not Posts.waiting(s,p,stop).is_empty():stood[p.id]=stop
	var handy:={}
	for key in (order if stood else []):
		var q: Dictionary = s.freight[key]
		if q.runner>=0 or lowering.has(key) or town.by_hand(q):continue
		var id:=owner(q,graph)
		if handy.has(id) or stood.get(id,-1)!=q.path[q.cursor]:continue
		var p: Dictionary = s.carriers[id]
		var dest:=FlagStore.destination(p.line,forward(q,p.line),q,p.has("boat"))
		if s.markers.has(dest) and not stores.open(s,dest,key) and not stores.swap_open(dest,returning(s,stores,graph,dest,id)):continue
		handy[id]=true
	for key in order:
		if lowering.has(key):continue
		var q: Dictionary = s.freight[key]
		if q.runner >= 0 or town.by_hand(q):
			continue
		var p: Dictionary = s.carriers[owner(q,graph)]
		if p.wait > 0 or p.loaded:
			continue
		var direction:=forward(q,p.line)
		var dest:=FlagStore.destination(p.line,direction,q,p.has("boat"))
		var swap:=false
		if s.markers.has(dest) and not stores.open(s,dest,key):
			# Only a lone carrier swaps; a donkey's second basket must fit.
			if p.job!=-1 or not stores.swap_open(dest,returning(s,stores,graph,dest,p.id)):continue
			swap=true
		if p.job == -1:
			var start:int=q.path[q.cursor]
			if handy.has(p.id) and start!=stood[p.id]:continue
			if p.has("staff") or not Posts.join(town,p,q):
				continue
			p.job = key
			if s.has("priority_good"):
				if p.has("ordinary_next"):p.erase("ordinary_next")
				elif q.good==s.priority_good:p.ordinary_next=true
			p.called = s.tick
		elif p.mule and FlagStore.manifest(p).size()<baskets(s,p):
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
			stores.book(s,dest,key,swap)

# How much a donkey team carries: a basket on each side of every animal, and
# with pack saddles one more on top of the first (research.gd).
static func baskets(s:Dictionary,p:Dictionary) -> int:
	return 2*(1+p.get("train",[]).size())+int(Research.has(s,"saddles"))

# Wares lying at a flag that wait for this road to take them back.
static func returning(s:Dictionary,stores,graph,cell:int,lane:int) -> Array:
	var found:=[]
	for key in stores.waiting.get(cell,[]):
		var q:Dictionary=s.freight[key]
		if q.runner<0 and q.cursor+1<q.path.size() and owner(q,graph)==lane:found.append(key)
	return found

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
			var bag: Dictionary = s.sites[q.to].get("seized",s.sites[q.to].stock)
			bag[q.good] = bag.get(q.good,0) + 1
		s.deliveries += 1
		s.freight.erase(key)
	else:
		q.runner = -1
		FlagStore.put_down(s,q)
		if s.markers.has(q.path[q.cursor]):q.reroute=true
		s.handoffs += 1

static func pass_edge(town, q: Dictionary) -> void:
	var s: Dictionary = town.s
	q.cursor += 1
	var finish: int = q.path[q.cursor]
	if s.roads.has(finish):
		s.traffic[finish] = s.traffic.get(finish,0.0) + 1.0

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
			var item:={"order":key,"good":q.good,"from":Atlas.origin(s,q.from),"to":s.sites[q.to].kind}
			if q.has("lift"):item.lift=q.lift
			if q.has("berth"):item.berth=q.berth
			loads.append(item)
	return {"tick":s.tick,"mule":p.mule,"loads":loads}

# Cover carries any remainder over the next link. Retain the whole
# benefit of the road even on a descent with a fitted pack.
static func stride(step:float,tempo:float) -> float:
	return step*10./tempo

# One pace from stop to stop. Paving, slopes, a mule and a good meal
# set it for the whole stretch. A crew crosses each plot boundary
# without losing the rest of the step.
static func move_hand(town, p: Dictionary, step: float) -> void:
	p.velocity = 0.0
	if p.job < 0:
		return
	if p.wait > 0:
		p.wait -= 1
		if p.wait==1 and p.extra>=0:
			# The other basket of an animal takes one more beat.
			var orders:=FlagStore.manifest(p)
			for i in range(1,orders.size(),2):
				var second:Dictionary=town.s.freight[orders[i]]
				if second.has("slot"):pickup(town.s,second)
		if p.wait:return
	var s: Dictionary = town.s
	var q: Dictionary = s.freight[p.job]
	var line:=FlagStore.track(p)
	var end:=line.size()-1
	var index: int = line.find(q.path[q.cursor])
	assert(index>=0)
	# Settlers II: carriers and donkeys walk at the common pace, laden or not.
	var pace: float = step
	var backward: bool=not p.forward if p.loaded else index<p.position
	var reach:=stride(pace,G.tempo(s,line,backward,Research.has(s,"switchbacks")))
	var start: float=p.position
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
		# The tick after the last step in lifts the good. Whoever already
		# stands at the pile lifts it now.
		p.wait = maxi(1,hands(s,p))+int(p.velocity!=0.)+gap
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

# Let go of what arrived with the last step, before the next loads are
# handed out.
static func release(town) -> void:
	for p in town.s.carriers:
		if p.job>=0 or p.wait<1:continue
		p.wait-=1
		if p.wait or not p.has("staff"):continue
		Posts.stand_down(town,p)
		PackTrains.hitch(town.s,p)

static func walk(town, speed: float, donkeys:=1.) -> void:
	var s: Dictionary = town.s
	if s.tick % 10 == 0:
		harness(town)
	release(town)
	Rerouting.refresh(town)
	assign(town)
	var released := false
	for p in s.carriers:
		if Posts.road(s,p) and not p.has("boat"):Use.observe(town,p)
		var step:float=SPEED * speed * town.STEP
		if town.air:step*=Climate.comfort(town,p.line[clampi(roundi(p.position),0,p.line.size()-1)])
		move_hand(town,p,step*donkeys if p.mule else step)
		if p.wait==RELEASE_TICKS and not p.loaded and not p.mule:
			released = true
	if released and not s.fortified.is_empty():
		harness(town)
