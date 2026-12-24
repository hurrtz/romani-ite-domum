extends RefCounted

const Town = preload("../core/voyage.gd")
const Party = Town.Expedition
const Exchange = Party.Exchange
const Plan = preload("unification.gd")
const Disk = preload("../storage/saves.gd")
const TRADE_TICKS := 41000

static func play(origin: int) -> RefCounted:
	var sim := Town.new()
	# Seventy-five buildings at Settlers II spacing need the large island.
	sim.begin(144,"village",origin,{"size":2,"resources":2,"supplies":1})
	Plan.start(sim)
	# Secure planks for the first workshops before competing for logs
	# with the charcoal burner. Release priority once the forges open.
	var saw: Dictionary = sim.s.sites[sim.of_kind("saw")]
	saw.priority = true
	var stage := 0
	var last := -1
	var sent:=0
	# By stage: those who came out of the village to fight.
	var foes:={}
	var disk := Disk.new()
	for i in 63000:
		sim.advance()
		if i%10 != 0:
			continue
		Plan.expand(sim)
		if sim.s.mission.has("hosts"):foes[stage]=sim.s.mission.hosts.size()
		if sim.of_kind("armourer")>=0:saw.priority=false
		if sim.s.mission.is_empty() and stage < Plan.JOURNEYS.size() and Plan.order(sim,stage):
			if sim.s.mission.choice=="battle":
				sent+=sim.s.mission.crew.size()
			stage += 1
			print("Journey %d begins after %.1f s with %d guards" % [stage,sim.s.tick*sim.STEP,sim.s.guards.size()])
		if sim.s.has("report") and sim.s.report.tick != last:
			last = sim.s.report.tick
			print(sim.s.report.label)
			assert(sim.s.report.result != "defeat")
			assert(disk.valid({"version":disk.VERSION,"state":sim.s,"center":Vector2.ZERO,"zoom":1.0}))
		# The last party can return while the eleventh recruit is still training.
		if sim.s.has("united_tick") and sim.s.ribbon and sim.s.sites[Plan.site(sim,Plan.CAMP)].output >= 11:
			break
	if not sim.s.has("united_tick") or not sim.s.ribbon:
		print(sim.s.mission," guard count ",sim.s.guards.size()," stage ",stage)
		for cell in sim.s.sites:
			print(sim.s.sites[cell].kind,"  ",sim.status(cell),"  ",sim.s.sites[cell].stock)
		print(sim.total_stock())
	assert(sim.s.has("united_tick") and sim.s.ribbon)
	assert(sim.relics.size()==6 and stage==6)
	# Everybody who came out was beaten, and perhaps a raider at our gate.
	assert(sent==7 and foes.size()==2 and sim.s.annals.beaten>=foes.values().reduce(func(a,b):return a+b),"%d sent, %s against us, %d beaten"%[sent,foes,sim.s.annals.beaten])
	assert(sim.s.sites[Plan.site(sim,Plan.CAMP)].output >= 11 and sim.s.guards.size()>=16)
	# The home community and the three neighbours on this island.
	for culture in range(5):
		if culture!=sim.s.culture and not sim.s.landmarks.values().any(func(e):return e.id==sim.Landmarks.CULTURE+culture):continue
		for kind in sim.Communities.SPECIALTIES[culture]:
			assert(sim.rate(kind) >= 1.25)
	print("%s united in %.1f min, mustered %d guards after %.1f min and %d deliveries" % [sim.Communities.NAMES[origin],sim.s.united_tick/600.0,sim.s.guards.size(),sim.s.tick/600.0,sim.s.deliveries])
	run_trades(sim)
	return sim

# Keep the settlement running. These orders must contend with ships,
# markets, hungry cottages and the inn, using just the player's economy.
static func run_trades(sim) -> void:
	var s: Dictionary = sim.s
	var start: int = s.tick
	var ships: int = s.orders
	var market: int = s.contracts
	var ledger: Array = s.landmarks.keys()
	s.sites[Plan.site(sim,Plan.CAMP)].paused=true
	# With every village united no enemy is left, and each garrison goes down
	# to one guard. Whoever wants friendly matches orders more of them.
	for zone in ["inner","middle"]:assert(Plan.Watch.Command.change(sim,zone,8)=="")
	Plan.Layout.southern_road(sim)
	# Reserve the first cuts for provisions.
	for kind in ["quartermaster","dairy","cheese","kitchen"]:
		s.sites[sim.of_kind(kind)].priority=true
	var inn: int = sim.of_kind("inn")
	assert(sim.order_menu(inn,true)=="")
	for round_index in 3:
		if round_index==1:
			visit(sim,ledger[1],Plan.base(sim,ledger[1],2),true,start+TRADE_TICKS)
		for index in 3:
			var cell: int = ledger[1+index*2]
			var post: int = Plan.base(sim,cell)
			visit(sim,cell,post,false,start+TRADE_TICKS)
			assert(s.landmarks[cell].trades==round_index+1)
	assert(s.landmarks[ledger[1]].medals==1)
	assert(s.banquet_served and s.contracts>market and s.orders>ships)
	assert(s.tick-start<=TRADE_TICKS)
	print("Nine caravans and a match after %.2f min total, %d goods made, %d ships and %d market orders" % [s.tick/600.0,s.made.size(),s.orders,s.contracts])
	# The west street can finish after the final caravan. Keep the
	# journey time bound above and test its supply clock independently.
	# The recruits and workshops draw on the Hall's helpers; Settlers II
	# has no homes to add.
	for kind in ["joiner","oil"]:s.sites[sim.of_kind(kind)].priority=true
	var depot: Dictionary = s.sites[sim.of_kind("quartermaster")]
	for i in 9000:
		if depot.output>=10 and Plan.Layout.village_goods(sim) and s.get("rigged",0):
			break
		sim.advance()
		Plan.Layout.tools(sim,16)
	for kind in ["joiner","oil"]:s.sites[sim.of_kind(kind)].priority=false
	assert(Disk.new().valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}))
	assert(depot.output>=10 and s.get("rigged",0)>0)
	print("All %d goods, %d packs and %d fitted teams at %.2f min" % [s.made.size(),depot.output,s.rigged,s.tick/600.0])

static func visit(sim, cell: int, post: int, games: bool, deadline: int) -> void:
	var s: Dictionary = sim.s
	var e: Dictionary = s.landmarks[cell]
	var choice := "games" if games else "caravan"
	var returns:=Exchange.packs(e,true)
	var order := Party.begin(sim,cell,post,choice,2 if games else 0)
	assert(order=="",order)
	var verified := {}
	var disk := Disk.new()
	# The first caravan can wait for the entire cheese trade to be built.
	# Charge its construction and all ten trips to the same budget.
	while s.tick<deadline:
		sim.advance()
		Plan.Layout.tools(sim,16)
		if s.mission.is_empty():
			if not games:
				for good in returns:assert(sim.amount(post,good)>=returns[good])
			break
		var stage: String = s.mission.stage
		if verified.has(stage):
			continue
		verified[stage]=true
		assert(disk.valid({"version":disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}))
		var inventory: Dictionary = sim.total_stock()
		for good in inventory:
			var r: Dictionary = sim.stock_report(good)
			assert(r.free+r.moving+r.booked+r.held==inventory[good])
	if not s.mission.is_empty():
		print(sim.total_stock())
	assert(s.mission.is_empty(),"Overdue at %d, %s, waiting for %s" % [cell,s.mission.get("stage",""),sim.missing(post)])
	assert(verified.has_all(["out","meet","back"]))
	assert(s.report.cell==cell and s.report.result==("medal" if games else "caravan"))
	assert(sim.relics.size()==6)
