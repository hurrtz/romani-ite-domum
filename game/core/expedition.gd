extends RefCounted

const G = preload("grid.gd")
const Book = preload("catalog.gd")
const Atlas = preload("landmarks.gd")
const Exchange = preload("exchange.gd")
const Waytimes=preload("waytimes.gd")
const Watch = preload("garrison.gd")
const Annals = preload("annals.gd")
const Artifacts = preload("artifacts.gd")
const Cairn = Atlas.Cairn
const TILE_TICKS := G.EDGE_TICKS
const Skirmish = preload("skirmish.gd")
const Clash = Skirmish.Clash
const Mettle = Skirmish.Mettle
const Duel = Skirmish.Duel
const ROUND_TICKS := 24
const TITLES := {"search":"Carrier", "offer":"Envoy", "battle":"Expedition", "caravan":"Caravan", "games":"Games team"}
const MATCHES := ["battle","games"]
const Terrain := preload("terrain.gd")
const Research := preload("research.gd")
const STAGES := {"packing":"Gathering supplies", "out":"Outbound", "meet":"At the landmark", "enter":"Moving in", "help":"Helping a neighbour", "back":"Coming home", "delivery":"Carrying the chest to the Hall"}

# A funded party is committed. Allow its guards to come down from the
# towers and reach the gate. Older expeditions are already on the path.
static func assembly_ticks(s:Dictionary,m:Dictionary) -> int:
	var longest:=0
	for post in Watch.origins(m):
		longest=maxi(longest,gate_ticks(s.sites[post]))
	return longest

static func gate_ticks(b:Dictionary) -> int:
	var rear:bool=b.get("facing",1)<0
	if b.kind=="citadel":return 42 if rear else 23
	return 27 if rear else 15

static func status(m:Dictionary) -> String:
	return "Assembling at gate" if m.has("rally") else STAGES[m.stage]

static func travel(path:Dictionary,back:bool) -> int:
	return roundi(TILE_TICKS*Waytimes.length(path,path.route,back)*(Research.SWIFT if path.has("swift") else 1.))

static func duration(m:Dictionary) -> int:
	var longest:=0
	for path in Watch.origins(m).values():
		longest=maxi(longest,travel(path,m.stage=="back"))
	return longest

# Columns share the battle clock. On return the closest units step
# away from the battlefield last so everyone reaches home together.
static func column(m:Dictionary,post:int) -> Dictionary:
	if not m.has("columns"):return m
	var path:Dictionary=m.columns[post].duplicate()
	path.merge({"choice":m.choice,"cell":m.cell,"stage":m.stage,"elapsed":m.elapsed})
	if m.stage=="back":path.elapsed=maxi(0,m.elapsed-duration(m)+travel(path,true))
	return path

static func distance(m: Dictionary, alpha: float) -> float:
	if m.has("rally"):return 0.
	var back:bool=m.stage=="back"
	var t:=clampf((float(m.elapsed)+alpha)/travel(m,back),0.,1.)
	var part:=Waytimes.fraction(m,t,back)
	return (1.-part if back else part)*(m.route.size()-1)

static func cost(id: int, choice: String, size: int) -> Dictionary:
	if choice == "offer":
		return Atlas.GIFTS[id-Atlas.CULTURE]
	if choice == "battle":
		return {"ration":size}
	if choice == "games":
		return {"ration":size,"cider":1,"meal":1}
	return {}

# What a village asks for before it joins.
static func gifts(s:Dictionary,e:Dictionary) -> Dictionary:
	var all:=cost(e.id,"offer",0)
	if not Artifacts.has(s,Artifacts.SEAL):return all
	var half:={}
	for good in all:half[good]=ceili(all[good]*.5)
	return half

static func archer(g: Dictionary) -> bool:
	return g.get("arm","sword")=="longbow"

static func unit(g: Dictionary) -> String:
	return "Bowman" if archer(g) else "Swordsman"

static func muster(s: Dictionary, site: int, recruits_first:=false) -> Array:
	var people := Watch.present(s,site)
	people.sort_custom(func(a,b):
		if a.rank==b.rank:return a.id<b.id
		return a.rank<b.rank if recruits_first else a.rank>b.rank)
	# Within one rank prefer the other arm for the next place.
	var ids := []
	var balance := 0
	while people:
		var pick := 0
		if balance:
			for i in people.size():
				if people[i].rank!=people[0].rank:break
				if archer(people[i])==(balance>0):
					pick=i
					break
		var g: Dictionary=people.pop_at(pick)
		ids.append(g.id)
		balance+=-1 if archer(g) else 1
	return ids

static func volunteers(s: Dictionary, site: int) -> Array:
	var people := muster(s,site)
	if not people.is_empty():
		people.pop_back()
	return people

# How many a village can still send out. A private strikes with four, which
# is what the games go by (Atlas.DEFENCE).
static func soldiers(e:Dictionary) -> int:
	return maxi(0,ceili(e.defence/4.)-e.get("losses",0))

# Those at home: one is away on each raid and one in each building they took.
static func hosts(s:Dictionary,cell:int) -> int:
	var number:=soldiers(s.landmarks[cell])-int(s.get("raid",{}).get("camp")==cell)
	for b in s.sites.values():
		if b.get("captor")==cell:number-=1
	return maxi(0,number)

static func groups(s:Dictionary,crew:Array) -> Dictionary:
	var by_post:={}
	for id in crew:
		var g:Dictionary=s.guards[id]
		if g.path:continue
		if not by_post.has(g.station):by_post[g.station]=[]
		by_post[g.station].append(id)
	return by_post

static func strength(s: Dictionary, crew: Array) -> int:
	var total := 0
	for id in crew:
		total += 4 + Watch.rank(s.guards[id])*2
	return total

# How likely these soldiers take a village as it is now.
static func chance(s:Dictionary,crew:Array,cell:int) -> float:
	var people:int=s.landmarks[cell].id-Atlas.CULTURE
	return Clash.chance(Clash.force(s,crew),Clash.HEALTH[0]*hosts(s,cell),Mettle.share(s,cell,Mettle.peoples(s,crew),[people],true))

# A village fights before its own hearths and counts as sheltered.
static func reasons(s:Dictionary,crew:Array,cell:int) -> Array:
	return Mettle.reasons(s,cell,Mettle.peoples(s,crew),[s.landmarks[cell].id-Atlas.CULTURE],true)

# Count the 25 equal roll pairs for one round, then the chance of winning a
# match in three, four or five rounds. No samples are drawn from its seed.
static func estimate(ours: int, theirs: int) -> float:
	var wins := 0
	for a in range(-2,3):
		for b in range(-2,3):
			if ours+a>=theirs+b:
				wins+=1
	var p := wins/25.0
	var q := 1.0-p
	return p*p*p*(1+3*q+6*q*q)

# Every party leaves by the staffed post's flag. Prefer existing streets
# and meadows, then a woodland route. Never use a building as a pass.
# Meadows first, then any land. Every step has dry ground on at least one
# side, as everywhere off the roads. Where a marsh leaves no such way, the
# party wades from shore to shore.
static func route(s: Dictionary, site: int, cell: int) -> Array:
	var flag:int=site+s.sites[site].facing
	if not s.markers.has(flag) or G.occupied(s,cell):return []
	var links:Dictionary=s.links.duplicate()
	var wades:={}
	var meadows:={}
	var country:={}
	for n in s.land:
		if G.occupied(s,n) or Atlas.blocks(s,n):continue
		country[n]=true
		if s.land[n]=="" or s.stumps.has(n):meadows[n]=true
		for d in G.STEPS:
			if not s.land.has(n+d):continue
			if Terrain.crossing(s,n,n+d):links[G.edge(n,n+d)]=true
			else:wades[G.edge(n,n+d)]=true
	var heights:PackedByteArray=s.get("rise",PackedByteArray())
	var path:=G.path(flag,cell,meadows,{},false,s.roads,links,{},[],heights)
	if not path or path.size()>2.2*G.distance(site,cell)+2.:
		path=G.path(flag,cell,country,{},false,s.roads,links,{},[],heights)
	if not path:
		links.merge(wades)
		path=G.path(flag,cell,country,{},false,s.roads,links,{},[],heights)
	return [site]+path if path else []

static func passage(s: Dictionary, m: Dictionary) -> bool:
	var b:Dictionary=s.sites[m.post]
	var current:=b.has("facing")
	if current and m.route[1]!=m.post+b.facing:return false
	var lost=m.get("lost_steps",[])
	if not lost is Array or lost.size()>=m.route.size() or (m.has("lost_steps") and not lost):return false
	for i in lost:
		if not i is int or i<1 or i>=m.route.size() or lost.count(i)!=1:return false
	for i in range(1,m.route.size()):
		var cell=m.route[i]
		var last:int=m.route[i-1]
		if not cell is int or not s.land.has(cell) or not G.adjacent(last,cell):return false
		if current and G.occupied(s,cell):return false
	return true

static func arrives(m:Dictionary,trail:Array) -> bool:
	return trail.back() is int and (G.hops(trail.back(),m.cell)<=2 if m.choice=="battle" else trail.back()==m.cell)

static func allowed(e: Dictionary, choice: String) -> bool:
	if not TITLES.has(choice) or e.get("found",-1)<0:
		return false
	if Atlas.treasure(e):
		return choice=="search" and e.resolved<0
	return choice in ["caravan","games"] if e.resolved>=0 else choice in ["offer","battle"]

const REACH:=21
const MAX_WALK:=40

static func force_size(s:Dictionary,site:int,target:int) -> int:
	return Watch.Command.attackers(s,Watch.present(s,site).size(),G.hops(site,target))

# Everybody in the garrisons within reach. Each lets only a share of them
# go: those who march unless told otherwise come first, the rest after them.
# → "limit" is how many may go in all, "share" how many from each building.
static func army(town,cell:int,recruits_first:=false) -> Dictionary:
	var s:Dictionary=town.s
	var ids:=[]
	var spare:={}
	var share:={}
	var paths:={}
	var distance:={}
	var order:={}
	for site in s.sites:
		var b:Dictionary=s.sites[site]
		if not b.has("beds") or not b.ready or b.closing or b.has("captor"):continue
		var number:=force_size(s,site,cell)
		if not number or Watch.incoming(s,site) or Watch.fighting(s,site) or not town.open_trip(town.depot(site),site):continue
		var trail:=route(s,site,cell)
		if trail.is_empty() or trail.size()>MAX_WALK+1 or town.Roadworks.crosses(town.closing,trail):continue
		var ready:=muster(s,site,recruits_first)
		paths[site]=trail
		share[site]=number
		for i in ready.size():
			var id:int=ready[i]
			if i>=number:spare[id]=true
			distance[id]=G.distance_squared(site,cell)
			order[id]=ids.size()
			ids.append(id)
	ids.sort_custom(func(a,b):
		if spare.has(a)!=spare.has(b):return spare.has(b)
		var diff:=Watch.rank(s.guards[a])-Watch.rank(s.guards[b])
		if diff:return diff<0 if recruits_first else diff>0
		if distance[a]!=distance[b]:return distance[a]<distance[b]
		return order[a]<order[b])
	return {"ids":ids,"paths":paths,"share":share,"limit":ids.size()-spare.size()}

# An army halts in sight of the village, and there they fight.
static func halt(trail:Array) -> Array:
	return trail.slice(0,maxi(2,trail.size()-2))

static func campaign(town,cell:int,size:int,selected:Array) -> String:
	var s:Dictionary=town.s
	var pool:=army(town,cell)
	if size<1 or size>pool.limit:return "Choose soldiers from reachable garrisons"
	var crew:Array=selected.duplicate() if selected else pool.ids.slice(0,size)
	if crew.size()!=size:return "Check the number of soldiers"
	for id in crew:
		if not id is int or id<0 or id>=s.guards.size() or crew.count(id)!=1:return "Choose each available soldier once"
		var guard:Dictionary=s.guards[id]
		if not pool.paths.has(guard.station) or guard.path or guard.has("replacing"):return "Choose a guard at a reachable garrison"
	var columns:={}
	var companies:=groups(s,crew)
	for post in companies:
		if companies[post].size()>pool.share[post]:return "Some of the guards have to stay at their post"
		var trail:=halt(pool.paths[post])
		columns[post]=Research.hasten(s,{"post":post,"route":trail,"grades":Waytimes.profile(s,trail),"crew":companies[post]})
	var lead:Dictionary=columns.values().front()
	s.mission={"cell":cell,"post":lead.post,"choice":"battle","crew":crew,"route":lead.route,
		"grades":lead.grades,"yard":lead.route.back(),"stage":"packing","elapsed":0,"rounds":[],"result":""}
	Research.hasten(s,s.mission)
	if columns.size()>1:s.mission.columns=columns
	return ""

static func begin(town, cell: int, site: int, choice: String, size := 0, selected := []) -> String:
	var s: Dictionary = town.s
	if not s.mission.is_empty():
		return "Wait for the current party to return"
	var e: Dictionary = Atlas.place(s,cell)
	if e.get("found",-1)<0:
		return "Choose a discovered place with an open invitation"
	if not allowed(e,choice):
		return "Choose how to approach this place"
	if e.id==Cairn.ID and not town.territory.has(cell):return "Bring the cairn inside your border first"
	if choice=="battle":return campaign(town,cell,size,selected)
	if choice=="search":
		site=G.HOME
		if s.sites[site].get("ruined",false):return "The Hall is in ruins"
	elif not Watch.incoming(s,site).is_empty():
		return "Wait for the change of watch"
	elif Watch.fighting(s,site):return "They are fighting at the gate"
	elif site not in Atlas.posts(town,cell):
		return "Bring this place within reach of a staffed post"
	if choice!="search" and not town.open_trip(town.depot(site),site):
		return "Wait for the road to clear or reconnect the post"
	var crew := []
	if choice in MATCHES:
		var ready := muster(s,site)
		if size < 1 or size >= ready.size():
			return "Leave one guard at the post"
		if selected.is_empty():
			crew = ready.slice(0,size)
		else:
			if selected.size()!=size:
				return "Choose the party from this garrison"
			for id in selected:
				if not id is int or id not in ready or id in crew:
					return "Choose each guard once from this garrison"
				crew.append(id)
	elif not selected.is_empty():
		return "Only battles and games need guards"
	var trail := route(s,site,cell)
	if town.Roadworks.crosses(town.closing,trail):
		return "Wait for the road to clear"
	if trail.is_empty():
		return "No land route to this place"
	s.mission = {"cell":cell,"post":site,"choice":choice,"crew":crew,"route":trail,
		"stage":"packing","elapsed":0,"rounds":[],"result":"","grades":Waytimes.profile(s,trail)}
	if choice=="search":s.mission.porter=true
	return ""

# The party renderer takes over from the resident at the garrison
# gate. The same worker collects the bow and brings it back.
static func offer_scout(town,pool) -> void:
	var m:Dictionary=town.s.mission
	if m.get("scout")!=-1 or not town.connected(m.post):return
	var crew:Array=pool.call_up(town,m.post,["Scout"],"recovery")
	if crew:m.scout=crew[0]

static func progress(s:Dictionary) -> String:
	var m:Dictionary=s.mission
	if m.has("porter") or m.has("former_scout"):return status(m)
	if m.get("scout",-1)<0:
		return "Waiting for a bow" if preload("residents.gd").unclaimed(s,"bow")<=0 else "Waiting for a free resident"
	var p:Dictionary=s.people[m.scout]
	match p.phase:
		"fetch":return "Walking from home to the Hall"
		"collect":return "Collecting a bow"
		"out":return "Walking to the garrison"
		"back":return "Returning the chest and bow"
	return status(m)

static func cancel(town) -> String:
	if town.s.mission.get("stage") != "packing":
		return "The party has already left"
	var m:Dictionary=town.s.mission
	if m.get("scout",-1)>=0:town.Residents.recall(town,town.s.people[m.scout])
	town.s.mission = {}
	return ""

static func supplies(s: Dictionary,post:=-1) -> Dictionary:
	var m: Dictionary = s.mission
	if m.get("stage") != "packing":
		return {}
	var e: Dictionary = Atlas.place(s,m.cell)
	if m.choice=="caravan":
		return Exchange.packs(e,false)
	if m.choice=="offer":return gifts(s,e)
	if m.has("columns") and post>=0:return {"ration":m.columns[post].crew.size()}
	return cost(e.id,m.choice,m.crew.size())

static func missing(town) -> Dictionary:
	var result:={}
	for post in Watch.origins(town.s.mission):
		var still:Dictionary=town.missing(post)
		for good in still:result[good]=result.get(good,0)+still[good]
	return result

static func next(m: Dictionary, stage: String) -> void:
	m.elapsed = 0
	m.stage = stage

static func score(m: Dictionary) -> int:
	return m.rounds.count(true)

static func success(m: Dictionary) -> bool:
	return m.choice!="games" or score(m)==3

# Three stronger teams accept the challenge as the visitors win medals.
static func opponent(e: Dictionary) -> int:
	return e.defence+2*mini(3,e.get("medals",0))

static func result(m: Dictionary) -> String:
	if m.choice=="games":return "medal" if success(m) else "rematch"
	return m.choice

static func round_won(s: Dictionary, m: Dictionary, e: Dictionary, index: int) -> bool:
	# Neither waiting nor reloading changes an unfinished contest.
	var rng := RandomNumberGenerator.new()
	rng.seed = s.seed*7187 + G.seed_key(m.cell)*2131 + (e.get("games",0)+7003)*31 + index
	return strength(s,m.crew)+rng.randi_range(-2,2)>=opponent(e)+rng.randi_range(-2,2)

# How many pairs the ground before a village has room for.
const PAIRS:=2

static func sides(town,m:Dictionary,e:Dictionary) -> Array:
	var up:Array=m.hosts.filter(func(g):return not g.has("dead")).map(func(g):return g.id)
	return [Skirmish.side(town,m.crew),{"guards":m.hosts,"crew":up,"s":{"culture":e.id-Atlas.CULTURE,"seed":town.s.seed}}]

# Everybody in the village comes out, two at a time, until one side has
# nobody left. The village keeps its losses, and so do we.
static func storm(town,m:Dictionary,e:Dictionary) -> void:
	var s:Dictionary=town.s
	if not m.has("fight"):
		m.fight=Skirmish.fresh()
		m.fallen=0
		m.hosts=range(hosts(s,m.cell)).map(func(i):return {"id":i,"rank":0,"wins":0,"outside":true})
		for column in m.get("columns",{0:m}).values():Skirmish.gather(town,m.yard,m.fight,-1,column.crew,column.route[-2])
		Skirmish.gather(town,m.yard,m.fight,1,m.hosts.map(func(g):return g.id),m.cell)
		for id in m.crew:s.guards[id].outside=true
	var both:=sides(town,m,e)
	var before:=[both[0].crew.size(),both[1].crew.size()]
	var state:=Skirmish.step(town,m.yard,m.fight,both[0],both[1],PAIRS,s.tick,m.cell,true)
	m.fallen+=before[0]-both[0].crew.size()
	e.losses=e.get("losses",0)+before[1]-both[1].crew.size()
	if not e.losses:e.erase("losses")
	regroup(s,m)
	if not state:return
	Skirmish.over(m.fight,both,s.tick)
	for key in ["fight","hosts"]:m.erase(key)
	if state<0:
		m.result=result(m)
		next(m,"back")
		return
	e.attempts+=1
	var label:="The attack on %s has failed. Nobody is coming back."%Atlas.NAMES[e.id]
	s.report={"cell":m.cell,"tick":s.tick,"result":"defeat","label":label}
	s.mission={}
	town.notice("Council",m.cell,label,"defeat")

# The columns close up. The first one left leads.
static func regroup(s:Dictionary,m:Dictionary) -> void:
	if not m.has("columns") or not m.crew:return
	var members:=groups(s,m.crew)
	for post in m.columns.keys():
		if members.has(post):m.columns[post].crew=members[post]
		else:m.columns.erase(post)
	var lead:Dictionary=m.columns[members.keys().front()]
	for key in ["post","route","grades"]:m[key]=lead[key]
	if lead.has("lost_steps"):m.lost_steps=lead.lost_steps
	else:m.erase("lost_steps")
	if m.columns.size()==1:m.erase("columns")

# How long somebody stays: to open a chest, to dig up a find, or with a village.
const DIGGING:=70
static func stay(m: Dictionary, e: Dictionary) -> int:
	return 60 if m.choice!="search" else DIGGING if e.id==Cairn.ID else 46

static func visit(s: Dictionary, m: Dictionary, e: Dictionary) -> void:
	if m.choice!="games":
		if m.elapsed >= stay(m,e):
			m.result = m.choice
			if m.choice=="caravan":
				m.pack = Exchange.packs(e,true,s)
			next(m,"back")
		return
	if m.elapsed % ROUND_TICKS != 0:
		return
	m.rounds.append(round_won(s,m,e,m.rounds.size()))
	if score(m) >= 3 or m.rounds.size()-score(m) >= 3:
		m.result = result(m)
		next(m,"back")

static func report(m: Dictionary, e: Dictionary, town) -> String:
	if e.id==Cairn.ID:return "Dug up and brought home: %s. It is in the treasury now."%Artifacts.NAMES[Artifacts.find(town.s.campaign.port)].to_lower()
	var name: String = Atlas.NAMES[e.id]
	match m.result:
		"caravan": return "%s traded with you: %s."%[name,Book.label(Exchange.brings(town.s,e)).to_lower()]
		"medal": return "Games at %s won by 3 to %d. A medal for each of the team." % [name,m.rounds.size()-3]
		"rematch": return "Games at %s lost by %d to 3." % [name,score(m)]
		"offer": return "%s has joined you and sends a soldier." % name
		"battle": return "%s is yours."%name+(" %s fell."%Book.numbered(m.fallen,"soldier") if m.fallen else " Nobody fell.")
	return "%s has come home." % Atlas.RELICS[e.id]

static func arrive(town, m: Dictionary, e: Dictionary) -> void:
	var s: Dictionary = town.s
	var label := report(m,e,town)
	if m.choice == "battle":
		e.attempts += 1
	s.report = {"cell":m.cell,"tick":s.tick,"result":m.result,"label":label}
	s.mission = {}
	for id in m.crew:s.guards[id].arrived=s.tick
	town.Counterattack.homecoming(town,m)
	var news := {"offer":"treaty","battle":"victory","caravan":"exchange","medal":"medal","rematch":"rematch"}
	town.notice("Council",m.cell,label,news.get(m.result,"recovered"))
	if m.choice=="games":
		e.games = e.get("games",0)+1
		if success(m):
			e.medals = e.get("medals",0)+1
			for id in m.crew:
				var guard: Dictionary = s.guards[id]
				guard.medals = guard.get("medals",0)+1
		return
	if not success(m):
		return
	var depot:int=m.get("hall",town.nearest_hall(m.post))
	var stock: Dictionary = s.sites[depot if m.choice=="search" else m.post].stock
	if m.choice=="caravan":
		for good in m.pack:
			stock[good] = stock.get(good,0)+m.pack[good]
		e.trades = e.get("trades",0)+1
		return
	e.resolved = s.tick
	e.hall=depot
	e.choice = m.choice
	if e.id==Cairn.ID:
		Cairn.clear(town)
		return
	if m.choice == "offer":
		var road:Array=town.route(m.post,depot)
		if not road:road=town.Residents.Withdrawal.route(town,m.post,depot)
		var ally:=Watch.recruit(s,depot,road,e.id-Atlas.CULTURE)
		if road and not town.connected(m.post):ally.footpath=true
	for good in Atlas.REWARDS[e.id]:
		stock[good] = stock.get(good,0)+Atlas.REWARDS[e.id][good]
	if Atlas.joined(s) == 3 and not s.has("united_tick"):
		s.united_tick = s.tick
		town.notice("Council",G.HOME,"The four shores are united.","united")
	town.reindex()

static func advance(town) -> void:
	var s: Dictionary = town.s
	var m: Dictionary = s.mission
	if m.is_empty():
		return
	var e: Dictionary = Atlas.place(s,m.cell)
	if m.has("rally"):
		m.rally+=1
		if m.rally>=assembly_ticks(s,m):m.erase("rally")
		return
	m.elapsed += 1
	match m.stage:
		"packing":
			if m.has("scout") and (m.scout<0 or s.people[m.scout].phase!="ready"):return
			if missing(town):return
			for post in Watch.origins(m):
				var goods:=supplies(s,post)
				town.consume(s.sites[post],goods)
				if m.choice=="caravan":m.pack=goods
			next(m,"out")
			if m.choice in MATCHES:m.rally=0
		"out":
			if m.elapsed >= duration(m):
				next(m,"meet")
		"meet":
			if m.choice=="battle":storm(town,m,e)
			else:visit(s,m,e)
		"back":
			if m.elapsed >= duration(m):
				if m.has("scout"):
					var p:Dictionary=s.people[m.scout]
					town.Residents.recall(town,p)
					m.hall=p.return_hall
					next(m,"delivery")
				else:arrive(town,m,e)
		"delivery":
			# Check-in at the Hall returns the bow before the resident
			# starts the final, unequipped leg home.
			if not s.people[m.scout].has("return_hall"):arrive(town,m,e)

static func valid_columns(s:Dictionary,m:Dictionary) -> bool:
	if not m.get("columns") is Dictionary or m.choice!="battle":return false
	var members:=groups(s,m.crew)
	if members.size()<2 or m.columns.size()!=members.size() or m.post!=members.keys().front():return false
	for post in members:
		var b:Dictionary=s.sites[post]
		if not b.has("beds") or not b.ready or b.closing or Watch.incoming(s,post):return false
		var path=m.columns.get(post)
		if not path is Dictionary or path.get("post")!=post or path.get("crew")!=members[post]:return false
		if not path.get("route") is Array or path.route.size()<2 or path.route.size()>MAX_WALK+1:return false
		if path.route.front()!=post or not arrives(m,path.route) or not path.has("grades"):return false
		if m.stage=="packing" and members[post].size()>force_size(s,post,m.cell):return false
		if not passage(s,path) or not Waytimes.valid(s,path,path.route) or path.has("swift")!=m.has("swift") or not Research.hastened(s,path):return false
		if post==m.post and (path.route!=m.get("route") or path.grades!=m.get("grades")):return false
	return true

static func valid(s: Dictionary) -> bool:
	if not s.get("mission") is Dictionary:
		return false
	if s.has("united_tick") != (Atlas.joined(s)==3):
		return false
	if s.has("united_tick") and (not s.united_tick is int or s.united_tick < 0 or s.united_tick > s.tick):
		return false
	var victories := 0
	for place in s.landmarks.values():
		victories += int(place.get("medals",0))
	var issued := 0
	for g in s.guards:
		var medals: int = g.get("medals",0)
		if medals>victories:
			return false
		issued+=medals
	if issued>victories*(Book.GARRISONS.citadel.capacity-1):
		return false
	if s.has("report"):
		if not s.report is Dictionary or not s.report.get("cell") is int or not Atlas.place(s,s.report.cell) or not s.report.get("label") is String:
			return false
		if not s.report.get("tick") is int or s.report.tick > s.tick or s.report.get("result") not in ["defeat","offer","battle","search","caravan","medal","rematch"]:
			return false
	var m: Dictionary = s.mission
	if m.is_empty():
		return true
	if not m.get("cell") is int or not Atlas.place(s,m.cell) or not s.sites.has(m.get("post")):
		return false
	var b: Dictionary = s.sites[m.post]
	var e: Dictionary = Atlas.place(s,m.cell)
	if not Watch.incoming(s,m.post).is_empty():
		return false
	if m.has("porter"):
		if not is_same(m.porter,true) or m.post!=G.HOME or m.get("choice")!="search" or m.has("former_scout"):return false
	elif not b.has("beds"):return false
	if b.closing or not b.ready or e.found < 0:
		return false
	if not m.get("choice") is String or not allowed(e,m.choice):
		return false
	if not m.get("stage") in STAGES or not m.get("elapsed") is int or m.elapsed < 0:
		return false
	if m.has("former_scout") and (m.choice!="search" or m.has("scout") or m.stage=="packing" or not is_same(m.former_scout,true)):return false
	if m.has("scout")!=(m.choice=="search" and not m.has("former_scout") and not m.has("porter")):return false
	if m.has("hall")!=(m.stage=="delivery"):return false
	if m.stage=="delivery" and (not m.has("scout") or not m.hall is int or not G.hall(s,m.hall)):return false
	var fighting:bool=m.choice=="battle" and m.stage=="meet"
	if m.has("fight")!=m.has("hosts") or m.has("fight") and not fighting:return false
	if m.has("yard")!=(m.choice=="battle") or m.has("yard") and (not m.yard is int or not s.land.has(m.yard) or G.hops(m.yard,m.cell)>4):return false
	if m.has("fallen")!=(m.has("fight") or m.choice=="battle" and m.stage=="back") or not m.get("fallen",0) is int or m.get("fallen",0)<0:return false
	if m.choice=="caravan" and m.stage!="packing":
		if not m.get("pack") is Dictionary or m.pack not in [Exchange.packs(e,m.stage=="back"),Exchange.packs(e,m.stage=="back",s)]:
			return false
	elif m.has("pack"):
		return false
	if not m.get("crew") is Array or (m.choice in MATCHES) == m.crew.is_empty():
		return false
	if not m.has("porter") and m.choice!="battle" and Watch.roster(s,m.post).size() <= m.crew.size():
		return false
	for id in m.crew:
		if not id is int or id < 0 or id >= s.guards.size() or m.crew.count(id) != 1:
			return false
		if not m.has("columns") and s.guards[id].station!=m.post:return false
		if not s.guards[id].path.is_empty():return false
	if m.has("columns") and not valid_columns(s,m):return false
	if m.has("rally"):
		if m.choice not in MATCHES or m.stage!="out" or m.elapsed!=0:return false
		if not m.rally is int or m.rally<0 or m.rally>=assembly_ticks(s,m) or m.rally>s.tick:return false
	if not m.get("route") is Array or m.route.size()<2 or m.route.front()!=m.post or not arrives(m,m.route):
		return false
	if not passage(s,m) or not Waytimes.valid(s,m,m.route) or not Research.hastened(s,m):return false
	if m.stage in ["out","back"] and m.elapsed >= duration(m):
		return false
	if not m.get("rounds") is Array or m.rounds.size()>5 or m.rounds.any(func(r): return not r is bool):
		return false
	if m.has("fight"):
		if not m.hosts is Array or not m.hosts:return false
		for i in m.hosts.size():
			var host=m.hosts[i]
			if not host is Dictionary or host.get("id")!=i or host.get("rank")!=0 or not host.get("wins") is int or host.wins<0 or not Clash.sound(s,host):return false
			if host.has("dead") and not is_same(host.dead,true):return false
		var up:Array=m.hosts.filter(func(g):return not g.has("dead")).map(func(g):return g.id)
		if up.size()!=hosts(s,m.cell) or not Skirmish.valid(m.fight,{"guards":s.guards,"crew":m.crew},{"guards":m.hosts,"crew":up},PAIRS,s.tick):return false
	if m.choice!="games" or m.stage in ["packing","out"]:
		if not m.rounds.is_empty():
			return false
	elif m.stage == "meet" and (m.rounds.size() != floori(float(m.elapsed)/ROUND_TICKS) or maxi(score(m),m.rounds.count(false)) >= 3):
		return false
	elif m.stage == "back" and maxi(score(m),m.rounds.count(false)) != 3:
		return false
	if m.stage=="meet" and m.choice not in MATCHES and m.elapsed >= stay(m,e):
		return false
	for i in m.rounds.size():
		if m.rounds[i]!=round_won(s,m,e,i):
			return false
		if i<m.rounds.size()-1 and m.rounds.slice(0,i+1).count(m.rounds[i])>=3:
			return false
	return m.get("result") == (result(m) if m.stage in ["back","delivery"] else "")
