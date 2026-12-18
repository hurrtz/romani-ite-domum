extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const Disk=preload("../storage/saves.gd")
var disk:=Disk.new()
var town:=Town.new()

func check() -> void:
	var data:={"version":disk.VERSION,"state":town.s.duplicate(true),"center":Vector2.ZERO,"zoom":1.0}
	assert(disk.valid(data))
	var copy:=Town.new()
	copy.restore(data.state)
	assert(copy.s==town.s and copy.territory==town.territory)
	copy.s.erase("second")
	assert(not disk.valid(data))

func _init() -> void:
	for mode in ["village","shore","race"]:
		for supply in 3:
			var opts:=Town.Options.STANDARD.duplicate()
			opts.supplies=supply
			town.begin(144,mode,1,opts)
			var s:=town.s
			var hall:=G.at(-9,4)
			assert(town.found_hall(G.HOME)!="")
			town.revealed=true
			var plan:=town.landing(hall)
			var people:int=s.people.size()
			var tools:Dictionary=s.equipment.duplicate()
			assert(plan.kind=="terrace" and town.found_hall(hall)=="")
			assert(town.found_hall(hall)!="" and town.retire(hall)!="")
			assert(town.count("hall")==2 and s.sites[hall].stock==s.sites[G.HOME].stock)
			assert(not is_same(s.sites[hall].stock,s.sites[G.HOME].stock))
			assert(not s.has("shells") and s.team==4 and s.mules[3].home==hall)
			assert(s.people.size()==people+20 and s.guards.size()==8)
			for k in tools:assert(s.equipment[k]==tools[k]*2)
			town.revealed=false
			assert(town.sees(hall) and town.territory.has(plan.home) and town.connected(plan.home))
			assert(town.route(G.HOME,hall).is_empty() and not town.open_trip(G.HOME,plan.home))
			if town.rival:assert(town.rival.count("hall")==1)
			check()
	bridge()
	print("PASS second landing on nine openings, separate stock and residents, working roads, supplies, returns and saves")
	quit()

func bridge() -> void:
	town.begin(144,"village")
	town.revealed=true
	var hall:=G.at(-9,4)
	var s:=town.s
	var plan:=town.landing(hall)
	assert(town.found_hall(hall)=="")
	var source:=G.at(-3,1)
	var path:=town.plan_road(source,plan.flag)
	assert(path.size()>3 and town.pave(source,plan.flag)=="")
	assert(town.open_trip(G.HOME,hall) and town.route(G.HOME,hall).size()>3)
	check()
	assert(town.remove_road(path[2])=="")
	for i in 200:
		if not town.closing:break
		town.advance()
	assert(not town.open_trip(G.HOME,hall) and town.connected(plan.home))
	check()
	# Follow an actual tool pickup, shipments, building crew and miller.
	var mill:=-1
	for plot in G.near(hall,4.0):
		if not town.can_build(plot,"saw"):
			mill=plot
			break
	assert(town.build(mill,"saw")=="" and town.depot(mill)==hall)
	# The isolated second Hall also takes all four planks even when
	# it starts above the former storage limit.
	s.sites[hall].stock.board=100
	var phases:={}
	for i in 2100:
		town.advance()
		for id in s.sites[plan.home].family:
			var p:Dictionary=s.people[id]
			if p.site!=mill or phases.has(p.phase):continue
			phases[p.phase]=true
			if p.phase in ["fetch","collect"]:assert(p.pickup==hall)
			if p.phase=="out":assert(p.path.front()==hall or p.path.front()==plan.home)
			check()
		for q in s.freight.values():
			if q.to==mill:assert(q.from==hall)
		if town.amount(hall,"board")>=104:break
	assert(phases.has_all(["fetch","collect","out","ready","back"]),str(phases))
	assert(town.amount(hall,"board")==104 and s.sites[mill].output==4)
	check()
