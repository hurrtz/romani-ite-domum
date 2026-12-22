extends RefCounted

const G = preload("grid.gd")
const Book = preload("catalog.gd")
const Atlas = preload("landmarks.gd")
const Exchange = preload("exchange.gd")
const Waytimes=preload("waytimes.gd")
const Watch = preload("garrison.gd")
const Annals = preload("annals.gd")
const TILE_TICKS := G.EDGE_TICKS
const Duel = preload("duel.gd")
const ROUND_TICKS := 24
const TITLES := {"search":"Carrier", "offer":"Envoy", "battle":"Expedition", "caravan":"Caravan", "games":"Games team"}
const MATCHES := ["battle","games"]
const STAGES := {"packing":"Gathering supplies", "out":"Outbound", "meet":"At the landmark", "back":"Coming home", "delivery":"Carrying the chest to the Hall"}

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
	return roundi(TILE_TICKS*Waytimes.length(path,path.route,back))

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

static func archer(g: Dictionary) -> bool:
	return g.get("arm","sword")=="longbow"

static func unit(g: Dictionary) -> String:
	return "Bowman" if archer(g) else "Swordsman"

static func muster(s: Dictionary, site: int, recruits_first:=false) -> Array:
	var people := Watch.roster(s,site)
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

# Members are indices into the selected marching order. The first blade
# and first bow fight together, then the second of each, and so on.
static func ranks(s: Dictionary, crew: Array) -> Array:
	var blades := []
	var bows := []
	for i in crew.size():
		var g: Dictionary=s.guards[crew[i]]
		if archer(g):bows.append(i)
		else:blades.append(i)
	return [blades,bows]

static func defenders(e: Dictionary) -> Array:
	var n := clampi(ceili((e.defence-e.get("damage",0))/4.0),1,4)
	return [range(0,n,2),range(1,n,2)]

static func pairs(line: Array) -> int:
	return mini(line[0].size(),line[1].size())

static func groups(s:Dictionary,crew:Array) -> Dictionary:
	var by_post:={}
	for id in crew:
		var g:Dictionary=s.guards[id]
		if g.path:continue
		if not by_post.has(g.station):by_post[g.station]=[]
		by_post[g.station].append(id)
	return by_post

static func support(s:Dictionary,crew:Array) -> int:
	var count:=0
	for ids in groups(s,crew).values():count+=pairs(ranks(s,ids))
	return count

static func strength(s: Dictionary, crew: Array, paired := true) -> int:
	var total := 0
	for id in crew:
		total += 4 + Watch.rank(s.guards[id])*2
	if paired and crew.size()>1:total+=support(s,crew)
	return total

# Count the 25 equal roll pairs for one round, then the chance of a win
# in three, four or five rounds. No samples are drawn from the match seed.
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
static func route(s: Dictionary, site: int, cell: int) -> Array:
	var flag:int=site+s.sites[site].facing
	if not s.markers.has(flag) or G.occupied(s,cell):return []
	var links:Dictionary=s.links.duplicate()
	var meadows:={}
	var country:={}
	for n in s.land:
		if G.occupied(s,n) or Atlas.blocks(s,n):continue
		country[n]=true
		if s.land[n]=="" or s.stumps.has(n):meadows[n]=true
		for d in G.STEPS:
			if s.land.has(n+d):links[G.edge(n,n+d)]=true
	var path:=G.path(flag,cell,meadows,{},false,s.roads,links,{},[],s.get("rise",PackedByteArray()))
	if not path or path.size()>2.2*G.distance(site,cell)+2.:
		path=G.path(flag,cell,country,{},false,s.roads,links,{},[],s.get("rise",PackedByteArray()))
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

static func allowed(e: Dictionary, choice: String) -> bool:
	if not TITLES.has(choice) or e.get("found",-1)<0:
		return false
	if e.id<Atlas.CULTURE:
		return choice=="search" and e.resolved<0
	return choice in ["caravan","games"] if e.resolved>=0 else choice in ["offer","battle"]

const REACH:=21
const MAX_WALK:=40

static func force_size(s:Dictionary,site:int,target:int) -> int:
	return Watch.Command.attackers(s,Watch.roster(s,site).size(),G.hops(site,target))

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
		var trail:Array=pool.paths[post]
		columns[post]={"post":post,"route":trail,"grades":Waytimes.profile(s,trail),"crew":companies[post]}
	var lead:Dictionary=columns.values().front()
	s.mission={"cell":cell,"post":lead.post,"choice":"battle","crew":crew,"route":lead.route,
		"grades":lead.grades,"stage":"packing","elapsed":0,"rounds":[],"result":"","paired":true}
	if columns.size()>1:s.mission.columns=columns
	town.notify("Preparing for %s" % Atlas.NAMES[s.landmarks[cell].id])
	return ""

static func begin(town, cell: int, site: int, choice: String, size := 0, selected := []) -> String:
	var s: Dictionary = town.s
	if not s.mission.is_empty():
		return "Wait for the current party to return"
	var e: Dictionary = s.landmarks.get(cell,{})
	if e.get("found",-1)<0:
		return "Choose a discovered place with an open invitation"
	if not allowed(e,choice):
		return "Choose how to approach this place"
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
	town.notify("Preparing for %s" % Atlas.NAMES[e.id])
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
	var e: Dictionary = s.landmarks[m.cell]
	if m.choice=="caravan":
		return Exchange.packs(e,false)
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
	return m.choice not in MATCHES or score(m) == 3

static func opponent(e: Dictionary, choice: String, paired := true) -> int:
	if choice=="battle" and paired:return e.defence-e.get("damage",0)+pairs(defenders(e))
	# Three stronger teams accept the challenge as the visitors win medals.
	return e.defence + (2*mini(3,e.get("medals",0)) if choice=="games" else 0)

static func result(m: Dictionary) -> String:
	if m.choice=="games":
		return "medal" if success(m) else "rematch"
	return m.choice if success(m) else "defeat"

# A battle is fought duel by duel, a match of games pull by pull.
static func round_ticks(m: Dictionary) -> int:
	return Duel.TICKS if m.choice=="battle" else ROUND_TICKS

static func duel(s: Dictionary, m: Dictionary, e: Dictionary, index: int) -> Dictionary:
	return Duel.plan(s.seed*7187+G.seed_key(m.cell)*2131+e.attempts*31+index,round_won(s,m,e,index))

static func round_won(s: Dictionary, m: Dictionary, e: Dictionary, index: int) -> bool:
	# Neither waiting nor reloading changes an unfinished contest. Keep
	# the two attempt counters separate and preserve the original battle seed.
	var rng := RandomNumberGenerator.new()
	var attempt: int = e.get("games",0)+7003 if m.choice=="games" else e.attempts
	rng.seed = s.seed*7187 + G.seed_key(m.cell)*2131 + attempt*31 + index
	var paired:bool=m.get("paired",false)
	var ours := strength(s,m.crew,paired) + rng.randi_range(-2,2)
	var theirs := opponent(e,m.choice,paired) + rng.randi_range(-2,2)
	return ours>=theirs

static func visit(s: Dictionary, m: Dictionary, e: Dictionary) -> void:
	if m.choice not in MATCHES:
		if m.elapsed >= (46 if m.choice == "search" else 60):
			m.result = m.choice
			if m.choice=="caravan":
				m.pack = Exchange.packs(e,true)
			next(m,"back")
		return
	if m.elapsed % round_ticks(m) != 0:
		return
	m.rounds.append(round_won(s,m,e,m.rounds.size()))
	if m.choice=="battle" and m.rounds.back():Annals.count(s,"beaten")
	if score(m) >= 3 or m.rounds.size()-score(m) >= 3:
		m.result = result(m)
		next(m,"back")

static func report(m: Dictionary, e: Dictionary, town) -> String:
	var name: String = Atlas.NAMES[e.id]
	match m.result:
		"caravan": return name+"  ·  "+Book.label(Exchange.deal(e).bring)
		"medal": return "%s games, 3–%d  ·  A medal each" % [name,m.rounds.size()-3]
		"rematch": return "%s games  ·  Hosts won %d–3" % [name,score(m)]
		"defeat": return "%s  ·  Defeat, %d–3" % [name,score(m)]
		"offer": return "%s joined  ·  A new guard arrived" % name
		"battle": return "Victory at %s, 3–%d" % [name,m.rounds.size()-3]
	return "%s recovered" % Atlas.RELICS[e.id]

static func arrive(town, m: Dictionary, e: Dictionary) -> void:
	var s: Dictionary = town.s
	var label := report(m,e,town)
	if m.choice == "battle":
		e.attempts += 1
	s.report = {"cell":m.cell,"tick":s.tick,"result":m.result,"label":label}
	s.mission = {}
	for id in m.crew:s.guards[id].arrived=s.tick
	town.Counterattack.homecoming(town,m)
	var news := {"offer":"treaty","battle":"victory","defeat":"defeat","caravan":"exchange","medal":"medal","rematch":"rematch"}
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
	if m.choice == "offer":
		var road:Array=town.route(m.post,depot)
		if not road:road=town.Residents.Withdrawal.route(town,m.post,depot)
		Watch.recruit(s,depot,road,e.id-Atlas.CULTURE)
		if road and not town.connected(m.post):s.guards.back().footpath=true
	for id in m.crew:
		var g: Dictionary = s.guards[id]
		g.wins += 1
	for good in Atlas.REWARDS[e.id]:
		stock[good] = stock.get(good,0)+Atlas.REWARDS[e.id][good]
	if Atlas.joined(s) == 3 and not s.has("united_tick"):
		s.united_tick = s.tick
		town.notify("The four shores are united","united")
	town.reindex()

static func advance(town) -> void:
	var s: Dictionary = town.s
	var m: Dictionary = s.mission
	if m.is_empty():
		return
	var e: Dictionary = s.landmarks[m.cell]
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
			town.notify("%s departing for %s" % [TITLES[m.choice],Atlas.NAMES[e.id]],m.choice)
		"out":
			if m.elapsed >= duration(m):
				next(m,"meet")
		"meet":
			visit(s,m,e)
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
	if not m.get("columns") is Dictionary or m.choice!="battle" or not m.get("paired",false):return false
	var members:=groups(s,m.crew)
	if members.size()<2 or m.columns.size()!=members.size() or m.post!=members.keys().front():return false
	for post in members:
		var b:Dictionary=s.sites[post]
		if not b.has("beds") or not b.ready or b.closing or Watch.incoming(s,post):return false
		var path=m.columns.get(post)
		if not path is Dictionary or path.get("post")!=post or path.get("crew")!=members[post]:return false
		if not path.get("route") is Array or path.route.size()<2 or path.route.size()>MAX_WALK+1:return false
		if path.route.front()!=post or path.route.back()!=m.cell or not path.has("grades"):return false
		if m.stage=="packing" and members[post].size()>force_size(s,post,m.cell):return false
		if not passage(s,path) or not Waytimes.valid(s,path,path.route):return false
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
	if issued<victories or issued>victories*(Book.GARRISONS.citadel.capacity-1):
		return false
	if s.has("report"):
		if not s.report is Dictionary or not s.landmarks.has(s.report.get("cell")) or not s.report.get("label") is String:
			return false
		if not s.report.get("tick") is int or s.report.tick > s.tick or s.report.get("result") not in ["defeat","offer","battle","search","caravan","medal","rematch"]:
			return false
	var m: Dictionary = s.mission
	if m.is_empty():
		return true
	if not s.landmarks.has(m.get("cell")) or not s.sites.has(m.get("post")):
		return false
	var b: Dictionary = s.sites[m.post]
	var e: Dictionary = s.landmarks[m.cell]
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
	if m.has("paired") and (m.choice!="battle" or not m.paired is bool or not m.paired):return false
	if m.choice=="caravan" and m.stage!="packing":
		if not m.get("pack") is Dictionary or m.pack!=Exchange.packs(e,m.stage=="back"):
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
	if not m.get("route") is Array or m.route.size()<2 or m.route.front()!=m.post or m.route.back()!=m.cell:
		return false
	if not passage(s,m) or not Waytimes.valid(s,m,m.route):return false
	if m.stage in ["out","back"] and m.elapsed >= duration(m):
		return false
	if not m.get("rounds") is Array or m.rounds.size()>5 or m.rounds.any(func(r): return not r is bool):
		return false
	if m.choice not in MATCHES or m.stage in ["packing","out"]:
		if not m.rounds.is_empty():
			return false
	elif m.stage == "meet" and (m.rounds.size() != floori(float(m.elapsed)/round_ticks(m)) or maxi(score(m),m.rounds.count(false)) >= 3):
		return false
	elif m.stage == "back" and maxi(score(m),m.rounds.count(false)) != 3:
		return false
	if m.stage=="meet" and m.choice not in MATCHES and m.elapsed >= (46 if m.choice=="search" else 60):
		return false
	for i in m.rounds.size():
		if m.rounds[i]!=round_won(s,m,e,i):
			return false
		if i<m.rounds.size()-1 and m.rounds.slice(0,i+1).count(m.rounds[i])>=3:
			return false
	return m.get("result") == (result(m) if m.stage in ["back","delivery"] else "")
