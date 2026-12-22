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
	var list:Array=copy.s.landings
	if list.size()==1:
		var old:=data.duplicate(true)
		old.state.second=old.state.landings.pop_front()
		assert(not disk.valid(old))
		old.state.erase("landings")
		assert(not disk.valid(old))
	for bad in [list+[G.HOME],list+[list.front()],[town.front(G.HOME)],["hall"],[],42]:
		copy.s.landings=bad
		assert(not disk.valid(data))
	copy.s.erase("landings")
	assert(not disk.valid(data))

func _init() -> void:
	for mode in ["village","shore","race"]:
		for supply in 3:
			var opts:=Town.Options.STANDARD.duplicate()
			opts.supplies=supply
			town.begin(144,mode,1,opts)
			var s:=town.s
			var hall:=G.at(-11,3)
			assert(town.found_hall(G.HOME)!="")
			town.revealed=true
			var plan:=town.landing(hall)
			var people:int=s.people.size()
			var tools:Dictionary=s.equipment.duplicate()
			var guards:int=s.guards.size()
			var donkeys:int=s.team
			var first:=opening(s,G.HOME)
			assert(plan.cell==hall and town.found_hall(hall)=="")
			assert(town.found_hall(hall)!="" and town.retire(hall)!="")
			# Every Hall opens as the first one did: wares, helpers,
			# specialists, soldiers, donkeys and tools.
			assert(town.count("hall")==2 and opening(s,hall)==first,str([opening(s,hall),first]))
			assert(not is_same(s.sites[hall].stock,s.sites[G.HOME].stock))
			assert(first.guards==46 and first.trades[""]==52 and first.stock.meat>0)
			assert(not s.has("shells") and s.team==donkeys*2 and s.mules[-1].home==hall)
			assert(s.people.size()==people*2,str([s.people.size(),people]))
			assert(s.sites[hall].family.all(func(id):return s.people[id].home==hall))
			assert(s.guards.size()==guards*2)
			for k in tools:assert(s.equipment[k]==tools[k]*2,k)
			town.revealed=false
			assert(town.sees(hall) and town.territory.has(plan.flag) and town.connected(hall))
			assert(town.route(G.HOME,hall).is_empty() and not town.open_trip(G.HOME,hall))
			if town.rival:assert(town.rival.count("hall")==1)
			check()
	repeated()
	bridge()
	print("PASS four Hall roots, old saves rejected, landings on nine openings, separate stock and residents, working roads, supplies, returns and saves")
	quit()

func opening(s:Dictionary,hall:int) -> Dictionary:
	var trades:={}
	for id in s.sites[hall].family:
		var trade:String=s.people[id].trade
		trades[trade]=trades.get(trade,0)+1
	return {"stock":s.sites[hall].stock,"trades":trades,
		"guards":s.guards.filter(func(g):return g.station==hall and g.rank==0).size(),
		"donkeys":s.mules.filter(func(m):return m.home==hall).size()}

func repeated() -> void:
	town.begin_free(144,"shore")
	town.revealed=true
	var roots:=[G.HOME]
	# Spend some of the first Hall's goods. A new Hall gets the opening
	# amounts, not what is left.
	var initial:Dictionary=town.s.sites[G.HOME].stock.duplicate()
	town.s.sites[G.HOME].stock.board-=20
	town.s.sites[G.HOME].stock.erase("meat")
	var left:Dictionary=town.s.sites[G.HOME].stock.duplicate()
	var donkeys:int=town.s.team
	for i in 3:
		var site:Dictionary={}
		for cell in town.s.land:
			site=town.landing(cell)
			if site:break
		assert(site)
		assert(town.found_hall(site.cell)=="")
		roots.append(site.cell)
		assert(G.halls(town.s)==roots)
		assert(town.s.sites[site.cell].stock==initial)
		for good in initial:assert(town.hall_stock(good)==left.get(good,0)+initial[good]*(roots.size()-1))
		assert(town.s.team==donkeys*roots.size() and town.s.mules.back().home==site.cell)
		assert(town.depot(site.cell)==site.cell and town.depot(site.flag)==site.cell)
		assert(town.connected(site.cell) and not town.open_trip(site.cell,roots[-2]))
		for root in roots:assert(town.retire(root)!="")
		check()
	for i in 20:town.advance()
	check()

func bridge() -> void:
	town.begin(144,"village")
	town.revealed=true
	var hall:=G.at(-11,3)
	var s:=town.s
	var plan:=town.landing(hall)
	assert(town.found_hall(hall)=="")
	var source:=G.at(-3,1)
	var path:=town.plan_road(source,plan.flag)
	assert(path.size()>3 and town.pave(source,plan.flag)=="")
	assert(town.open_trip(G.HOME,hall) and town.route(G.HOME,hall).size()>3)
	check()
	for i in 150:town.advance()
	var lane:Dictionary=s.carriers[town.sections.owner[G.edge(path[1],path[2])]]
	var worker:Dictionary=s.people[lane.crew.front()]
	assert(worker.phase=="ready")
	var spot:=G.unproject(G.point(lane.line,town.Posts.middle(lane.line)))
	var nearest:=hall if G.squared(spot-G.offset(hall))<G.squared(spot) else G.HOME
	assert(town.remove_road(path[2])=="")
	assert(not s.roads.has(path[2]) and worker.phase=="back" and worker.home==nearest)
	assert(spot.distance_to(G.unproject(G.point(worker.path,worker.position)))<.001)
	assert(worker.path[-2]==town.front(nearest))
	check()
	for i in 200:town.advance()
	# A released carrier stays on as a helper of the nearest Hall.
	assert(s.people.get(worker.id)==worker and worker.phase=="idle" and worker.home==nearest)
	assert(not town.open_trip(G.HOME,hall) and town.connected(hall))
	check()
	# Follow an actual tool pickup, shipments, building crew and miller.
	var mill:=-1
	for plot in G.near(hall,4.0):
		if not town.can_build(plot,"saw"):
			mill=plot
			break
	assert(town.build(mill,"saw")=="" and town.depot(mill)==hall)
	# The isolated second Hall also takes its planks even when
	# it starts above the former storage limit.
	s.sites[hall].stock.board=100
	var phases:={}
	for i in 2100:
		town.advance()
		for id in s.sites[hall].family:
			var p:Dictionary=s.people[id]
			if p.site!=mill or phases.has(p.phase):continue
			phases[p.phase]=true
			if p.phase=="collect":assert(p.pickup==hall)
			if p.phase=="out":assert(p.path.front()==hall)
			check()
		for q in s.freight.values():
			if q.to==mill:assert(q.from==hall)
		if town.amount(hall,"board")>=102:break
	assert(phases.has_all(["collect","out","ready"]),str(phases))
	# One plank from each log, as in Settlers II.
	assert(town.amount(hall,"board")==102 and s.sites[mill].output==4,str([town.amount(hall,"board"),s.sites[mill].output]))
	check()
