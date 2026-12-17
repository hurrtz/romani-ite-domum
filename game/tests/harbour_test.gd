extends SceneTree

const Town = preload("../core/voyage.gd")
const Plan = preload("unification.gd")
const Crossing = preload("../core/crossing.gd")
const Disk = preload("../storage/saves.gd")

# Run the charter, Council and Long Crossing with a competing guild.
# Repeatedly split and merge a stretch while other jobs are in flight.
func _init() -> void:
	var sim := Town.new()
	sim.begin(144,"race")
	Plan.start(sim)
	var stage := 0
	var disk := Disk.new()
	var checks := 0
	var trained := false
	var changes := 0
	var s := sim.s
	for tick in 36000:
		sim.advance()
		if tick%10!=0:
			continue
		Plan.expand(sim)
		if s.mission.is_empty() and stage < Plan.JOURNEYS.size() and Plan.order(sim,stage):
			stage += 1
		if s.ribbon and sim.of_kind("yard")<0:
			var site := Crossing.suggest(sim)
			assert(not site.is_empty() and site.kind=="yard")
			if site.has("flag"): assert(sim.add_flag(site.flag)=="")
			assert(sim.build(site.cell,site.kind)=="")
		if s.has("united_tick") and not trained:
			trained=true
			for b in s.sites.values():
				if b.kind in Town.Book.GARRISONS:
					b.train = true
		if tick%260==0:
			for r in s.roads:
				if sim.toggle_flag(r)=="":
					changes+=1
					break
		if tick%600==0:
			var record := {"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}
			assert(disk.valid(record),"bad save "+str(s.tick))
			var totals := sim.total_stock()
			for good in Town.Book.GOODS:
				var flow := sim.stock_report(good)
				assert(flow.free+flow.booked+flow.moving+flow.held==totals[good])
			checks+=1
	var drills: int = s.guards.reduce(func(n,g):return n+g.trained,0)
	print("After one hour, %d sites, %d shipments, %d ships, %d market orders, %d drills, %d road edits, %d checks" %
		[s.sites.size(),s.deliveries,s.orders,s.contracts,drills,changes,checks])
	assert(sim.winner() and s.has("launch_tick") and sim.relics.size()==6 and stage==6)
	assert(s.deliveries>5000 and s.contracts>20 and s.orders>40 and drills>30 and s.team>8)
	assert(changes>100 and checks==60)
	print("PASS one hour of settlement, exploration, rivalry, training, changing flags and the Long Crossing")
	quit()
