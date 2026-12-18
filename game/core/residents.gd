extends RefCounted

const Trades = preload("trades.gd")
const G = preload("grid.gd")
const Places=preload("workplaces.gd")
const Field = preload("field_walk.gd")
const Berths = preload("berths.gd")
const Book = preload("catalog.gd")
const Communities = preload("communities.gd")
const PACE := 1.22
const PICKUP := 5

# Residents and pack animals can both live at the Harbour Hall.
static func is_mule(p: Dictionary) -> bool:
	return p.has("tack")

static func capacity(b: Dictionary) -> int:
	if b.kind=="hall" and b.get("founding",false):return Book.RESIDENTS.terrace
	return Book.RESIDENTS.get(b.kind,0)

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
	p.erase("level_at")
	p.erase("outing")
	p.trade=Trades.BOW if g.get("arm","sword")=="longbow" else Trades.WATCH
	p.tool=Trades.KIT[p.trade]
	p.phase="watch"
	p.duty="watch"
	p.role=p.trade
	p.seat=g.id
	p.site=G.HOME
	p.path=[]
	p.position=0.0
	p.since=s.tick

static func founders(s: Dictionary) -> void:
	for g in s.guards:
		if g.get("origin",s.culture)!=s.culture:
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
	if not b.ready or capacity(b)==0 or b.has("family"):
		return
	b.family=[]
	for i in capacity(b):
		var id: int = s.next_person
		s.next_person += 1
		b.family.append(id)
		s.people[id]={"id":id,"home":cell,"trade":"","tool":"","phase":"idle","duty":"",
			"site":-1,"seat":-1,"role":"","path":[],"position":0.0,"since":s.tick}

static func name_of(s: Dictionary, id: int) -> String:
	return Communities.citizen(s.culture,id)

static func home(s: Dictionary, p: Dictionary) -> void:
	p.phase="idle"
	p.erase("work_at")
	p.erase("return_step")
	p.erase("level_at")
	p.erase("outing")
	p.erase("last_lane")
	p.erase("road")
	p.erase("stood")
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

static func stores(town,good:String) -> int:
	var stock:int=town.available(G.HOME,good)
	if town.s.has("second"):stock+=town.available(town.s.second,good)
	return stock

static func material(town,kit:String) -> String:
	return "woodkit" if kit in Trades.WOODEN and stores(town,"woodkit")>0 else "tools"

static func fit(town, kit: String) -> String:
	if not Trades.LABELS.has(kit):
		return "Choose the tool to make"
	var crate:=material(town,kit)
	if stores(town,crate)<1:
		return "Supply a wooden tool or a crate" if kit in Trades.WOODEN else "Supply a tool crate from a smithy or import one"
	var s: Dictionary=town.s
	var hall:int=G.HOME if town.available(G.HOME,crate) else s.second
	s.sites[hall].stock[crate]-=1
	s.equipment[kit]+=1
	if s.has("tool_orders"):
		s.tool_orders.erase(kit)
		if not s.tool_orders:s.erase("tool_orders")
	return ""

# One outstanding instruction per tool. Book only the shortfall. Inbound
# crates remain ordinary freight even if their fitting order is cancelled.
static func toggle(town,kit:String) -> void:
	if not Trades.KIT.values().has(kit):return
	var s:Dictionary=town.s
	if not s.has("tool_orders"):s.tool_orders=[]
	if kit in s.tool_orders:
		s.tool_orders.erase(kit)
		if not s.tool_orders:s.erase("tool_orders")
	else:
		s.tool_orders.append(kit)

static func fulfil(town) -> void:
	var s:Dictionary=town.s
	var ordered:={}
	for kit in s.tool_orders.duplicate():
		if fit(town,kit)=="":
			town.notify(Trades.LABELS[kit]+" ready at the Hall","done")
			continue
		var good:="woodkit" if kit in Trades.WOODEN and town.of_kind("toolwright")>=0 else "tools"
		ordered[good]=ordered.get(good,0)+1
		var due:=0
		for hall in G.halls(s):due+=town.incoming(hall,good)
		if due<ordered[good] and s.freight.size()<town.manifest_limit():
			for hall in G.halls(s):
				var source:int=town.source_for(hall,good)
				if source>=0:
					town.request(source,hall,good)
					break

static func leave(s: Dictionary, p: Dictionary, stage: String, path: Array, position := 0.0) -> void:
	assert(not path.is_empty())
	p.phase=stage
	if stage=="back" and (path.front()!=p.site or position>=Field.Way.JOIN):p.erase("outing")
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
	if role in Trades.KIT:
		assert(p.trade=="" and unclaimed(s,Trades.KIT[role])>0)
		var hall:int=town.depot(cell)
		if hall!=G.HOME:p.pickup=hall
		if p.home==hall:
			p.phase="collect"
			p.since=s.tick
		else:
			leave(s,p,"fetch",town.route(p.home,hall))
	else:
		leave(s,p,"out",town.route(p.home,cell))

# A returned tool is available at the Hall even while its last user
# is still inside, or walking home. Keep the two road legs separate.
static func check_in(town,p:Dictionary) -> void:
	var s:Dictionary=town.s
	var hall:int=p.return_hall
	assert(p.tool!="" and p.trade==p.role)
	s.equipment[p.tool]+=1
	p.tool=""
	p.trade=""
	p.erase("return_hall")
	p.erase("reversing")
	p.erase("work_at")
	p.erase("return_step")
	p.erase("level_at")
	p.erase("outing")
	if hall==p.home:
		home(s,p)
		return
	leave(s,p,"back",town.route(hall,p.home))
	p.since+=PICKUP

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
	if p.get("tool","") and p.get("duty") in ["shop","build","field","recovery"]:
		goal=p.path.front() if p.phase=="out" and G.hall(s,p.path.front()) else town.depot(p.site)
		p.return_hall=goal
	var reverse: String=p.phase if p.position>0.0 else ""
	if p.phase in ["fetch","out","post"]:
		path=p.path.duplicate() if reverse else [p.path.front()]
		path.reverse()
		pos=path.size()-1-p.position
		from=path.back()
		# Older saves could start an equipped trip directly at home.
		# Turn at the shared entrance flag instead of crossing the house.
		if from==p.home and p.has("return_hall"):
			if p.position<1.:
				path=[]
				pos=p.position
				reverse=""
			else:
				path.pop_back()
				from=path.back()
	elif p.phase=="collect":
		from=p.get("pickup",G.HOME)
	p.erase("pickup")
	if from!=goal:
		var rest:Array=town.route(from,goal)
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
		if reverse: p.reversing=reverse

# Measure the walk through the entrance up to the actual work position.
# The same leg runs in reverse on the way home, even during a recall.
static func approach_path(s:Dictionary,p:Dictionary,turn:=0) -> PackedVector2Array:
	if p.has("outing"):return Field.path(s,p,turn)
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

static func next_batch(s:Dictionary,b:Dictionary) -> void:
	for id in b.crew:
		var p:Dictionary=s.people[id]
		p.erase("work_at")
		if b.kind in Places.YARDS and Places.reset_ticks(s,p)>0:
			p.return_step=0

static func advance(town) -> void:
	var s: Dictionary=town.s
	for p in s.people.values():
		if p.phase=="ready" and p.has("return_step") and not s.sites[p.site].paused:
			p.return_step+=1
			if p.return_step>=Places.reset_ticks(s,p):p.erase("return_step")
		if p.phase=="collect":
			if s.tick-p.since>=PICKUP:
				var kit: String=Trades.KIT[p.role]
				assert(s.equipment[kit]>0)
				s.equipment[kit]-=1
				p.tool=kit
				p.trade=p.role
				leave(s,p,"out",town.route(p.get("pickup",G.HOME),p.site))
				p.erase("pickup")
			continue
		if p.path.is_empty() or s.tick<=p.since:
			continue
		p.position=distance(s,p,1.0)
		if p.phase=="back" and p.position>=Field.Way.JOIN:p.erase("outing")
		if p.position<p.path.size()-1:
			continue
		p.path=[]
		p.position=0.0
		p.since=s.tick
		match p.phase:
			"back":
				if p.has("return_hall"):check_in(town,p)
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
				if p.duty in ["shop","build"]:
					s.sites[p.site].present |= 1<<p.seat
					if s.sites[p.site].ready and s.sites[p.site].kind=="lookout":town.update_sight()
