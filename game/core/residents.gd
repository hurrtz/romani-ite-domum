extends RefCounted

const Trades = preload("trades.gd")
const G = preload("grid.gd")
const Withdrawal=preload("withdrawal.gd")
const Places=preload("workplaces.gd")
const Field = preload("field_walk.gd")
const Doorstep = preload("doorstep.gd")
const Berths = preload("berths.gd")
const Book = preload("catalog.gd")
const Communities = preload("communities.gd")
const PACE := G.PACE
const PICKUP := 5

# Settlers II: people live in the warehouses. The founding Hall opens
# with the 52 helpers of RttR's normal start (buildings/nobHQ.cpp:216), a
# new landing with a small party, a storehouse with nobody. Each of them
# raises one more helper every 150 to 169 game frames while it holds
# fewer than 100
# (buildings/nobBaseWarehouse.cpp:45-46, 551-581).
const START_HELPERS := 52
const HELPER_CAP := 100
const HELPER_TICKS := [25,28]

# Residents and pack animals can both live at the Harbour Hall.
static func is_mule(p: Dictionary) -> bool:
	return p.has("tack")

# Every Hall also houses its starting soldiers, who are residents.
static func capacity(s: Dictionary, b: Dictionary) -> int:
	return START_HELPERS+preload("garrison.gd").founding(s) if b.kind=="hall" else 0

# A helper is a person in a warehouse without a trade.
static func helpers(s:Dictionary,hall:int) -> int:
	var n:=0
	for p in s.people.values():
		if p.home==hall and p.phase=="idle" and p.trade=="":n+=1
	return n

static func raise(s:Dictionary) -> void:
	for hall in G.hubs(s):
		var b:Dictionary=s.sites.get(hall,{})
		if not b.get("ready",false) or b.get("closing",false):continue
		if not b.has("next_helper"):
			b.next_helper=s.tick+HELPER_TICKS[0]+posmod(hall+s.seed,HELPER_TICKS[1]-HELPER_TICKS[0]+1)
		if s.tick<b.next_helper:continue
		b.next_helper=s.tick+HELPER_TICKS[0]+posmod(s.tick*7+hall,HELPER_TICKS[1]-HELPER_TICKS[0]+1)
		if helpers(s,hall)>=HELPER_CAP:continue
		if not b.has("family"):b.family=[]
		b.family.append(create(s,hall))

static func start(s: Dictionary) -> void:
	s.people = {}
	s.next_person = 0
	s.equipment = Trades.tools()
	for cell in s.sites:
		s.sites[cell].erase("family")
		settle(s,cell)

static func watch(s: Dictionary, g: Dictionary, id: int) -> void:
	var p: Dictionary = s.people[id]
	g.resident=id
	p.erase("work_at")
	p.erase("return_step")
	p.erase("stride")
	p.erase("level_at")
	p.erase("outing")
	p.trade=Trades.BOW if g.get("arm","sword")=="longbow" else Trades.WATCH
	p.tool=Trades.KIT[p.trade]
	p.phase="watch"
	p.duty="watch"
	p.role=p.trade
	p.seat=g.id
	p.site=G.home(s)
	p.path=[]
	p.position=0.0
	p.since=s.tick

static func founders(s: Dictionary) -> void:
	for g in s.guards:
		if g.has("dead") or g.get("origin",s.culture)!=s.culture:
			continue
		var place := []
		for b in s.sites.values():
			if b.has("family") and not b.closing and b.family.size()>place.size():
				for id in b.family:
					if s.people[id].phase=="idle":
						place=b.family
						break
		for id in place:
			if s.people[id].phase=="idle":
				watch(s,g,id)
				break

static func depart(s: Dictionary, b: Dictionary) -> void:
	for id in b.get("family",[]):
		var p: Dictionary=s.people[id]
		assert(p.phase=="idle")
		if p.tool:
			s.equipment[p.tool]+=1
		s.people.erase(id)

static func settle(s: Dictionary, cell: int) -> void:
	var b: Dictionary = s.sites[cell]
	if not b.ready or capacity(s,b)==0 or b.has("family"):
		return
	b.family=[]
	for i in capacity(s,b):
		b.family.append(create(s,cell))

static func create(s:Dictionary, cell:int) -> int:
	var id:int=s.next_person
	s.next_person+=1
	s.people[id]={"id":id,"home":cell,"trade":"","tool":"","phase":"idle","duty":"",
		"site":-1,"seat":-1,"role":"","path":[],"position":0.0,"since":s.tick}
	return id

static func name_of(s: Dictionary, id: int) -> String:
	return Communities.citizen(s.culture,id)

static func home(s: Dictionary, p: Dictionary) -> void:
	# A boatman brings his boat back into the Hall (RttR nobBaseWarehouse).
	if p.has("rowing"):
		var hall:Dictionary=s.sites.get(p.home,{})
		if hall.has("stock"):hall.stock.boat=hall.stock.get("boat",0)+1
		p.erase("rowing")
	p.erase("hall_hand")
	p.phase="idle"
	p.erase("work_at")
	p.erase("return_step")
	p.erase("stride")
	p.erase("level_at")
	p.erase("outing")
	p.erase("last_lane")
	p.erase("road")
	p.erase("stood")
	p.erase("turn")
	p.erase("reversing")
	p.erase("pickup")
	p.erase("kind")
	p.duty=""
	p.site=-1
	p.seat=-1
	p.role=""
	p.path=[]
	p.position=0.0
	p.since=s.tick

static func held(p: Dictionary) -> String:
	return Trades.KIT[p.role] if p.phase in ["fetch","collect"] else ""

static func unclaimed(s: Dictionary, kit: String) -> int:
	var n: int = s.equipment.get(kit,0)
	for p in s.people.values():
		if held(p)==kit:
			n-=1
	return n

# One optional advance order per tool. Hiring also requests missing tools.
static func toggle(town,kit:String) -> void:
	if not Trades.KIT.values().has(kit):return
	var s:Dictionary=town.s
	if not s.has("tool_orders"):s.tool_orders=[]
	if kit in s.tool_orders:
		s.tool_orders.erase(kit)
		if not s.tool_orders:s.erase("tool_orders")
	else:
		s.tool_orders.append(kit)

static func leave(s: Dictionary, p: Dictionary, stage: String, path: Array, position := 0.0) -> void:
	assert(not path.is_empty())
	p.phase=stage
	if stage=="back" and (path.front()!=p.site or position>=Field.Way.JOIN):
		p.erase("outing")
		p.erase("stride")
	p.path=path
	p.position=position
	p.since=s.tick
	p.pace=G.tempo(s,path)
	# Stagger calls out of one doorway. All residents remain accounted
	# for while those at the back wait their turn to step outside.
	if stage in ["fetch","out"] and not is_mule(p):
		var step: int=s.tick
		for other in s.people.values():
			if other.id!=p.id and other.phase in ["out","fetch"] and other.path.front()==path.front():
				step=maxi(step,other.since+2)
		p.since=step

static func remember(town,p:Dictionary,b:Dictionary) -> void:
	if p.duty!="shop" or b.progress<=0.:return
	p.work_at=clampf(b.progress/town.work_seconds(b),0.,1.)
	Field.remember(p,b)

static func remember_level(p:Dictionary,b:Dictionary) -> void:
	if p.seat==0 and b.progress>0 and Trades.Plans.grading(b):
		p.level_at=b.progress

static func send(town, id: int, role: String, duty: String, cell: int, seat: int) -> void:
	var s: Dictionary=town.s
	var p: Dictionary=s.people[id]
	assert(p.phase=="idle")
	p.site=cell
	p.seat=seat
	p.role=role
	p.duty=duty
	if duty in ["field","recovery"]:p.kind="hunter" if role=="Scout" else "quarry"
	elif duty!="flag": p.kind=s.sites[cell].kind
	if duty=="shop":remember(town,p,s.sites[cell])
	if duty=="build":remember_level(p,s.sites[cell])
	if role in Trades.KIT and p.trade!=role:
		# A helper takes the tool from the stock of the warehouse they live in.
		assert(p.trade=="" and unclaimed(s,Trades.KIT[role])>0)
		if p.home!=G.home(s):p.pickup=p.home
		p.phase="collect"
		p.since=s.tick
	else:
		leave(s,p,"out",town.route(p.home,cell))

# A returned tool is available at the Hall even while its last user
# is still inside, or walking home. Keep the two road legs separate.
# Settlers II uses the tool up: a worker keeps it and the trade for good
# and simply moves into the warehouse reached on the way back.
static func check_in(town,p:Dictionary) -> void:
	var s:Dictionary=town.s
	var hall:int=p.return_hall
	p.erase("return_hall")
	p.erase("reversing")
	p.erase("work_at")
	p.erase("return_step")
	p.erase("stride")
	p.erase("level_at")
	p.erase("outing")
	move_in(s,p,hall)
	home(s,p)

static func move_in(s:Dictionary,p:Dictionary,hall:int) -> void:
	if p.home==hall:return
	var before:Dictionary=s.sites.get(p.home,{})
	if before.has("family"):before.family.erase(p.id)
	p.home=hall
	var after:Dictionary=s.sites[hall]
	if not after.has("family"):after.family=[]
	if p.id not in after.family:after.family.append(p.id)

# A cancelled assignment reverses at the exact point reached. Before
# collection the destination is home. After collection it is the Hall.
static func recall(town, p: Dictionary) -> void:
	var s: Dictionary=town.s
	if p.phase in ["idle","back"]:
		return
	var path := []
	var pos := 0.0
	var from: int = p.site
	var goal:int=p.home
	var Warehouses=town.Warehouses
	if p.get("tool","") and p.get("duty") in ["shop","build","field","recovery","voyage"]:
		if p.phase=="out" and G.hub(s,p.path.front()):goal=p.path.front()
		elif p.duty=="recovery" and p.phase=="ready":goal=town.nearest_hall(p.site)
		else:goal=Warehouses.lodge(town,p.site,Warehouses.key_of(p))
		p.return_hall=goal
	elif p.phase in ["ready","carry","post"]:
		# Settlers II: whoever is no longer needed walks to the nearest
		# warehouse and lives there from now on.
		goal=Warehouses.lodge(town,p.site,Warehouses.key_of(p))
		if is_mule(p):p.home=goal
		else:move_in(s,p,goal)
	var reverse: String=p.phase if p.position>0.0 else ""
	if p.phase in ["fetch","out","post"]:
		path=p.path.duplicate() if reverse else [p.path.front()]
		path.reverse()
		pos=path.size()-1-p.position
		from=path.back()
		# Older saves could start an equipped trip directly at home.
		# Turn at the shared entrance flag instead of crossing the house.
		# A worker who set out from the Hall he returns to simply walks back.
		if from==p.home and p.has("return_hall") and from!=goal:
			if p.position<1.:
				path=[]
				pos=p.position
				reverse=""
			else:
				path.pop_back()
				from=path.back()
	elif p.phase=="collect":
		from=p.get("pickup",G.home(s))
	p.erase("pickup")
	if from!=goal:
		var rest:Array=town.route(from,goal)
		if not rest:rest=Withdrawal.route(town,from,goal)
		assert(not rest.is_empty())
		path.append_array(rest.slice(1 if path else 0))
	if path.size()<2:
		if p.has("return_hall"):
			check_in(town,p)
		elif is_mule(p):
			p.phase="idle"
			p.path=[]
			p.position=0.0
		else:
			home(s,p)
	else:
		leave(s,p,"back",path,pos)
		Withdrawal.remember(p,town.sections.owner)
		if reverse: p.reversing=reverse

# Measure the walk through the entrance up to the actual work position.
# The same leg runs in reverse on the way home, even during a recall.
static func approach_path(s:Dictionary,p:Dictionary,turn:=0) -> PackedVector2Array:
	if p.has("outing"):return Field.path(s,p,turn)
	if p.has("stride"):return Doorstep.rest_of_way(s,p,turn)
	var gate:=Field.Way.entry(s,p.site,turn)
	if p.duty=="shop" and p.kind in Berths.JOBS:
		return Berths.path(s,p.site,p.seat,gate,turn)
	return Field.Way.through(G.pos(p.site,turn),G.side(s.sites[p.site].facing,turn),gate,Places.place(s,p,0.,turn))

static func approach_ticks(s:Dictionary,p:Dictionary) -> float:
	return Field.Way.ticks(s,p.site,approach_path(s,p),p.duty=="shop")

static func distance(s: Dictionary, p: Dictionary, fraction: float, pace := PACE) -> float:
	var path: Array=p.path
	var pos: float=p.position
	if s.tick<p.since or path.size()<=1 or pos>=path.size()-1:
		return pos
	var i:=floori(pos)
	var next:=G.walk(s,path,pos,fraction*pace,-1,p.get("pace",0.))
	if p.get("duty") in ["build","shop"] and s.sites.has(p.site):
		if (i==0 and path.front()==p.site) or (i==path.size()-2 and path.back()==p.site):
			next=pos+fraction/approach_ticks(s,p)
			if path.front()==p.site:next=minf(next,1.)
		elif i==path.size()-3 and path.back()==p.site:
			# Start the longer approach exactly at the flag.
			next=minf(next,i+1.)
	return minf(path.size()-1,next)

# The helper has the tool now and sets out as a tradesman.
static func equip(town,p:Dictionary) -> void:
	var s:Dictionary=town.s
	var kit: String=Trades.KIT[p.role]
	assert(s.equipment[kit]>0)
	s.equipment[kit]-=1
	p.tool=kit
	p.trade=p.role
	leave(s,p,"out",town.route(p.get("pickup",G.home(s)),p.site))
	p.erase("pickup")

static func next_batch(s:Dictionary,b:Dictionary) -> void:
	for id in b.crew:
		var p:Dictionary=s.people[id]
		p.erase("work_at")
		# Whoever carries the good out comes back to the right place.
		if b.has("errand") and p.seat==Doorstep.seat(b.kind):continue
		if b.kind in Places.YARDS and Places.reset_ticks(s,p)>0:
			p.return_step=0

static func advance(town) -> void:
	var s: Dictionary=town.s
	raise(s)
	var lost:=[]
	for p in s.people.values():
		if p.phase=="ready" and p.has("return_step") and not s.sites[p.site].paused:
			p.return_step+=1
			if p.return_step>=Places.reset_ticks(s,p):p.erase("return_step")
		if p.phase=="collect":
			if s.tick-p.since>=PICKUP:equip(town,p)
			continue
		if p.path.is_empty() or s.tick<=p.since:
			continue
		p.position=distance(s,p,1.0)
		if p.has("perish") and p.position>=p.path.size()-1:town.Clash.drop(s,p.path,s.culture,p.id,p.trade)
		if p.phase=="back" and p.position>=Field.Way.JOIN:
			p.erase("outing")
			p.erase("stride")
		if p.position<p.path.size()-1:
			continue
		p.path=[]
		p.position=0.0
		p.since=s.tick
		match p.phase:
			"back":
				Withdrawal.arrive(s,p)
				if p.has("perish"):lost.append(p.id)
				elif p.has("return_hall"):check_in(town,p)
				else:home(s,p)
			"fetch": p.phase="collect"
			"out","post":
				p.phase="ready"
				p.erase("level_at")
				p.erase("outing")
				# Lent to another road and now beside it.
				if p.has("stood"):
					p.erase("stood")
					p.erase("road")
				# The place taken at a flag ends with arriving elsewhere.
				if p.has("turn") and p.turn.flag!=p.site:p.erase("turn")
				if p.duty in ["shop","build"]:
					s.sites[p.site].present |= 1<<p.seat
					if s.sites[p.site].ready and s.sites[p.site].kind=="lookout":
						town.update_sight()
						town.notice("Land",p.site,"A scout has moved into the lookout tower.")
	for id in lost:bury(town,id)

# Settlers II: a lost figure that finds no road dies where it stands.
static func bury(town, id: int) -> void:
	var s: Dictionary=town.s
	var p: Dictionary=s.people[id]
	var hall: Dictionary=s.sites.get(p.home,{})
	if hall.has("family"):hall.family.erase(id)
	s.people.erase(id)
