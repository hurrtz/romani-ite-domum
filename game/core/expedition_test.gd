extends SceneTree

const Town = preload("voyage.gd")
const Atlas = Town.Landmarks
const Party = Town.Expedition
const Watch = Town.Garrison
const G = Town.G
const Disk = preload("../storage/saves.gd")
const Modest = preload("../tests/modest.gd")
var town
var post: int
var cell: int

func _init() -> void:
	passage()
	explore()
	diplomacy()
	selection()
	battles()
	support()
	print("PASS cache, supply recall, prestige, diplomacy, losses, victory and mid-round resumption")
	quit()

func passage() -> void:
	var gate:=G.at(0,1)
	var path:=[G.HOME,gate,G.at(0,2),G.at(1,2),G.at(2,2),G.at(2,1)]
	var wall:=G.at(1,1)
	var land:={wall:""}
	for tile in path:land[tile]=""
	var s:={"sites":{G.HOME:{"facing":G.SIDE},wall:{}},"land":land,"landmarks":{},
		"roads":{gate:true},"markers":{gate:true},"links":{},"stumps":{}}
	# The shared face edge is available on foot even without a street.
	var direct:=path.duplicate()
	direct.remove_at(2)
	assert(Party.route(s,G.HOME,path[-1])==direct)
	var party:={"post":G.HOME,"cell":path[-1],"route":direct}
	assert(Party.passage(s,party))
	party.route=[G.HOME,gate,path[2],path[3],path[4],path[-1]]
	assert(Party.passage(s,party))
	party.route=[G.HOME,gate,path[2],wall,path[-1]]
	assert(not Party.passage(s,party))
	# Even an injected road cannot license the opposite diagonal.
	s.sites.erase(wall)
	s.links[G.edge(path[2],wall)]=true
	assert(not Party.passage(s,party))
	s.sites[wall]={}
	party.route=[G.HOME,gate,wall,path[-1]]
	assert(not Party.passage(s,party))
	s.sites[path[3]]={}
	assert(Party.route(s,G.HOME,path[-1]).is_empty())

# Under Settlers II rules a prepared village has only one or two large
# plots that take a fort. Use a village whose fort plot reaches each site.
const SEEDS := {0:144,1:20,2:144,4:24,5:17,6:144}

# Isolate each expedition with a finished fort and only the four starting people.
func prepare(id: int) -> void:
	town = Town.new()
	town.begin(SEEDS[id],"village")
	Modest.shrink(town)
	for n in town.s.landmarks:
		if town.s.landmarks[n].id == id:
			cell = n
			break
	var best := INF
	for n in town.open_land:
		var d := G.hops(cell,n)
		if d < best and town.can_build(n,"fort") == "":
			best = d
			post = n
	assert(best <= Watch.radius("fort",1))
	assert(Party.begin(town,cell,post,"search") != "")
	assert(town.build(post,"fort") == "")
	town.s.sites[post].ready = true
	for i in 200:
		town.advance()
	assert(Watch.roster(town.s,post).size() == 4)
	assert(town.s.landmarks[cell].found >= 0)
	assert(Atlas.posts(town,cell).has(post))
	# Exercise roster and combat in isolation from counter-battery fire.
	if id>=Atlas.CULTURE:town.s.landmarks[cell].battery={"ready":0,"stone":0}
	assert(town.can_build(cell,"well") != "")

func copied():
	var data := {"version":Disk.VERSION,"state":town.s.duplicate(true),"center":Vector2.ZERO,"zoom":1.0}
	var disk := Disk.new()
	assert(disk.valid(data))
	if data.state.mission.get("stage") == "meet":
		var bad := data.duplicate(true)
		bad.state.mission.route[0] = -1
		assert(not disk.valid(bad))
	var copy := Town.new()
	copy.restore(data.state)
	return copy

# No blow in return meanwhile: occupation_test follows that.
func quiet() -> void:
	town.s.lull=town.s.tick+town.Counterattack.LULL

func complete() -> void:
	var s:Dictionary=town.s
	var trip:Dictionary=s.mission
	assert(trip.route[1]==town.front(trip.post) and Party.passage(s,trip))
	if trip.has("porter"):
		var isolated=copied()
		assert(isolated.remove_road(trip.route[1])=="")
		assert(not isolated.s.markers.has(trip.route[1]) and Party.passage(isolated.s,isolated.s.mission))
		var save:={"version":Disk.VERSION,"state":isolated.s,"center":Vector2.ZERO,"zoom":1.0}
		assert(Disk.new().valid(save))
		for tick in 1400:
			isolated.advance()
			if not isolated.s.mission:break
		assert(isolated.s.report.result=="search" and Disk.new().valid(save))
	else:
		assert(town.remove_road(trip.route[1])!="")
	for site in trip.route.slice(1,-1):
		assert(not s.sites.has(site))
		if town.site_issue(site,"well",false)=="":assert(town.can_build(site,"well",false)=="Wait for the party to return")
	var phases := {}
	var copy = copied()
	for i in 1400:
		town.advance()
		copy.advance()
		var m: Dictionary = town.s.mission
		if m.is_empty():
			break
		if not phases.has(m.stage) or (m.stage == "meet" and m.elapsed == 31):
			assert(town.s == copy.s)
			copy = copied()
			phases[m.stage] = true
			if m.stage != "packing":
				assert(Party.cancel(town) != "")
	assert(town.s == copy.s and town.s.mission.is_empty())
	assert(phases.has_all(["out","meet","back"]))
	assert(Party.valid(town.s))
	for i in 18:
		town.advance()
	assert(town.s.report.cell == cell)

func explore() -> void:
	for id in 3:
		prepare(id)
		var count_before: int = town.manifest_limit()
		var order: int = town.order().bring.log
		assert(Party.begin(town,cell,post,"offer") != "")
		# A road closure after the post must not invalidate an expedition
		# that starts before the last carrier on that road has gone home.
		var path:=Party.route(town.s,G.HOME,cell)
		# A longer spur can share the first edge of the approach.
		# Use the departure beyond the last shared link.
		town.closing={"links":{G.edge(path[-2],path[-1]):true},"cells":{},"disconnected":{}}
		assert(town.open_trip(G.HOME,post))
		assert(Party.begin(town,cell,post,"search")=="Wait for the road to clear")
		town.closing={}
		assert(Party.begin(town,cell,post,"search") == "")
		assert(town.s.mission.post==G.HOME and town.s.mission.porter)
		assert(Party.begin(town,cell,post,"search") != "")
		complete()
		assert(town.relics.has(id) and town.s.report.result == "search")
		assert(Party.begin(town,cell,post,"search") != "")
		assert(town.open_land.has(cell))
		if id == Atlas.MOVEMENT:
			assert(town.total_stock().ration == 2)
		# Settlers II has no cap on goods in transit, so the FREIGHT relic
		# no longer changes it (open in DESIGN.md).
		if id == Atlas.FREIGHT:
			assert(town.manifest_limit() >= count_before)
		if id == Atlas.TRADE:
			assert(town.order().bring.log == order+1 and town.Book.ORDERS[0].bring.log == order)

func diplomacy() -> void:
	prepare(4)
	assert(Party.begin(town,cell,post,"offer") == "")
	assert(Watch.set_staff(town,post,1) != "")
	var supplies := Party.supplies(town.s)
	town.s.sites[G.HOME].stock.merge(supplies,true)
	for i in 1300:
		town.advance()
		if town.amount(post,"iron") > 0:
			break
	assert(town.s.mission.stage == "packing" and town.amount(post,"iron") == 1)
	assert(Party.cancel(town) == "")
	for i in 1500:
		town.advance()
		assert(town.total_stock().iron == 2 and town.total_stock().honey == 3)
		if town.amount(G.HOME,"iron") == 2 and town.amount(G.HOME,"honey") == 3:
			break
	assert(town.amount(G.HOME,"iron") == 2 and town.amount(post,"iron") == 0)
	assert(town.total_stock().honey == 3 and not town.relics.has(4))
	town.s.sites[G.HOME].stock.bread = 4
	assert(Party.begin(town,cell,post,"offer") == "")
	complete()
	assert(town.s.report.result == "offer")
	var ally: Dictionary = town.s.guards.back()
	assert(ally.origin == 1 and ally.station == G.HOME)
	assert(Watch.full_name(town.s,ally) == Town.Communities.citizen(1,Watch.identity(town.s,ally),true))
	assert(Watch.identity(town.s,{"origin":1}) == Watch.identity(town.s,ally))
	var resumed = copied()
	assert(resumed.s.guards.back() == ally)
	resumed.s.guards.back().origin = 8
	assert(not Watch.valid(resumed.s))
	assert(town.s.guards.size() == 5 and Atlas.joined(town.s) == 1)
	assert(town.rate("tanner") == 1.25)
	assert(town.total_stock().honey == 0 and town.total_stock().coin == 6)
	assert(Party.begin(town,cell,post,"battle",1) != "")

func support() -> void:
	prepare(5)
	quiet()
	var s:Dictionary=town.s
	var bow:Dictionary=s.guards[3]
	bow.arm="longbow"
	town.Residents.watch(s,bow,bow.resident)
	assert(Party.muster(s,post)==[0,3,1,2])
	assert(Party.strength(s,[3])==4 and Party.strength(s,[1,3])==9)
	assert(Party.strength(s,[1,3],false)==8)
	assert(Party.strength(s,[1,2,3])==13)
	assert(Party.pairs(Party.ranks(s,[1,2,3]))==1)
	bow.station=G.HOME
	assert(Party.begin(town,cell,post,"battle",2,[1,3])!="")
	assert(Party.strength(s,[1,3])==8)
	bow.station=post
	for i in 3:
		var e:={"defence":Atlas.DEFENCE[i]}
		assert(Party.opponent(e,"battle")==e.defence+i)
		assert(Party.opponent(e,"games")==e.defence)
		assert(Party.opponent(e,"battle",false)==e.defence)
	assert(Party.begin(town,cell,post,"battle",3,[3,0,2])=="")
	assert(s.mission.paired and Party.supplies(s)=={"ration":3})
	assert(Party.ranks(s,s.mission.crew)==[[1,2],[0]])
	s.sites[G.HOME].stock.ration=3
	complete()
	assert(town.s.report.result=="battle")
	for g in town.s.guards:
		assert(g.station==post and g.rank==0 and g.wins==(0 if g.id==1 else 1))
	assert(town.s.guards[3].arm=="longbow")

func battles() -> void:
	prepare(6)
	quiet()
	town.s.sites[G.HOME].stock.ration = 3
	assert(Party.begin(town,cell,post,"battle",5) != "")
	assert(Party.begin(town,cell,post,"battle",1) == "")
	complete()
	assert(town.s.report.result == "defeat" and town.total_stock().ration == 2)
	assert(town.s.landmarks[cell].attempts == 1 and not town.relics.has(6))
	assert(town.s.guards.all(func(g): return g.rank == 0))
	assert(Party.begin(town,cell,post,"offer") == "")
	assert(Party.cancel(town) == "")
	prepare(4)
	quiet()
	town.s.sites[G.HOME].stock.ration = 3
	assert(Party.begin(town,cell,post,"battle",3) == "")
	complete()
	assert(town.s.report.result == "battle" and town.total_stock().ration == 0)
	var veterans: Array = town.s.guards.filter(func(g): return g.rank == 0 and g.wins == 1)
	assert(veterans.size() == 3 and Watch.valid(town.s))
	assert(Party.strength(town.s,Party.volunteers(town.s,post)) == 12)
	assert(town.s.guards[3].wins == 0)
	assert(town.rate("tanner") == 1.25)
	relief(veterans.front().id)

func selection() -> void:
	assert(Party.estimate(4,9)==0.0 and Party.estimate(8,4)==1.0)
	assert(is_equal_approx(Party.estimate(4,4),.68256))
	for delta in range(-4,5):
		assert(Party.estimate(9+delta,9)>Party.estimate(8+delta,9))
	prepare(4)
	quiet()
	assert(Party.muster(town.s,post)==[0,1,2,3])
	for bad in [[1,1],[1,4],[1,-1],[0.0,1],[0],[0,2,3]]:
		assert(Party.begin(town,cell,post,"battle",2,bad)!="")
		assert(town.s.mission.is_empty())
	assert(Party.begin(town,cell,post,"offer",2,[1,3])!="")
	# Settlers II: the last one always stays, and the settings may keep more.
	assert(Party.begin(town,cell,post,"battle",4,[3,1,0,2])!="")
	assert(Party.army(town,cell).limit==3 and Party.army(town,cell).ids.size()==4)
	town.s.command.attack=3
	assert(Party.army(town,cell).limit==1)
	assert(Party.begin(town,cell,post,"battle",2,[3,1])!="")
	town.s.command.attack=5
	var ids := [3,1]
	assert(Party.begin(town,cell,post,"battle",2,ids)=="")
	ids.clear()
	assert(town.s.mission.crew==[3,1])
	town.s.sites[G.HOME].stock.ration=2
	complete()
	assert(town.s.report.result=="battle" and town.total_stock().ration==0)
	# A victory is remembered but earns no rank, as in Settlers II.
	assert(Party.muster(town.s,post)==[0,1,2,3])
	for g in town.s.guards:
		assert(g.rank==0 and g.wins==(1 if g.id in [1,3] else 0))

func relief(id: int) -> void:
	# Military sites stand four edges apart: take the legal post plot
	# nearest the Hall.
	var second := -1
	for n in town.open_land:
		if town.can_build(n,"post") != "":continue
		if second<0 or G.hops(n,G.HOME)<G.hops(second,G.HOME) or (G.hops(n,G.HOME)==G.hops(second,G.HOME) and n<second):second=n
	assert(second>=0 and town.build(second,"post") == "")
	# A Settlers II fort holds six: keep it at its four veterans so the
	# two recruits man the new post.
	assert(Watch.set_staff(town,post,4) == "")
	for i in 2:
		Watch.recruit(town.s,G.HOME,[],i+1)
	for i in 1900:
		town.advance()
		if Watch.roster(town.s,second).size()==2: break
	assert(Watch.roster(town.s,second).size() == 2)
	assert(Watch.relieve(town,post,id,-1) != "")
	assert(Watch.relieve(town,post,id,4) != "")
	Watch.recruit(town.s,G.HOME,[],3)
	swap(post,id,6)
	assert(town.s.guards[id].station==G.HOME)
	swap(second,4,id)
	# The coins of the victory have raised some of them meanwhile.
	for g in town.s.guards:g.rank=0
	assert(Party.strength(town.s,Party.volunteers(town.s,second))==4)
	assert(town.s.guards[id].station==second and town.s.guards[id].wins==1)

func swap(site: int, outgoing: int, reserve: int) -> void:
	var reach: Dictionary = town.territory.duplicate()
	var n := Watch.roster(town.s,site).size()
	assert(Watch.relieve(town,site,outgoing,reserve) == "")
	assert(Watch.incoming(town.s,site).id == reserve)
	assert(town.retire(site) != "" and Watch.set_staff(town,site,0) != "")
	# Relief finishes on foot even when the street vanishes under it.
	var changing=copied()
	var road: int=changing.s.guards[reserve].path[1]
	assert(changing.remove_road(road)=="")
	assert(not changing.s.has("cuts") and not changing.s.roads.has(road))
	for step in 800:
		changing.advance()
		assert(Watch.valid(changing.s))
		if changing.s.guards[outgoing].station==G.HOME and changing.s.guards[outgoing].path.is_empty():break
	assert(not changing.s.roads.has(road))
	assert(changing.s.guards[outgoing].station==G.HOME and changing.s.guards[outgoing].path.is_empty())
	assert(Watch.relieve(town,site,outgoing,reserve) != "")
	var invalid: Dictionary = town.s.duplicate(true)
	invalid.guards[reserve].replacing = reserve
	assert(not Watch.valid(invalid))
	var copy = copied()
	var arrived := false
	for i in 800:
		town.advance()
		copy.advance()
		assert(Watch.valid(town.s))
		assert(Watch.roster(town.s,site).size() == n and Watch.roster(town.s,site,true).size() == n)
		assert(town.territory == reach and town.coverage() == reach)
		if not arrived and town.s.guards[outgoing].station==G.HOME:
			assert(town.s.guards[outgoing].position == 0.0)
			assert(town.s.guards[reserve].path.is_empty() and town.s == copy.s)
			copy = copied()
			arrived = true
		if arrived and town.s.guards[outgoing].path.is_empty():
			break
	assert(arrived and town.s == copy.s and Watch.incoming(town.s,site).is_empty())
