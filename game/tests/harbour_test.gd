extends SceneTree

const Town = preload("../core/voyage.gd")
const Plan = preload("unification.gd")
const Crossing = preload("../core/crossing.gd")
const Disk = preload("../storage/saves.gd")

# Run the charter, Council and Long Crossing with a competing guild.
# Repeatedly split and remove a street while other jobs are in flight.
# Rebuild between its surviving endpoints.

# A point of the section between two flags where another flag fits.
static func middle(sim, west: int, east: int) -> int:
	for p in sim.s.carriers:
		if west not in [p.line.front(),p.line.back()] or east not in [p.line.front(),p.line.back()]:continue
		if p.line.size()<5:return -1
		for cell in p.line.slice(2,-2):
			if sim.flag_issue(cell)=="":return cell
	return -1

# The street nearest to the Hall that can take a flag in its middle:
# that point and the two ends.
func street(sim) -> Array:
	var best:=[]
	for p in sim.s.carriers:
		var spot:=middle(sim,p.line.front(),p.line.back())
		if spot>=0 and (not best or Town.G.hops(spot,Town.G.HOME)<Town.G.hops(best[0],Town.G.HOME)):
			best=[spot,p.line.front(),p.line.back()]
	return best

func _init() -> void:
	var sim := Town.new()
	# Settlers II spacing: the whole plan needs the large island.
	sim.begin(144,"race",0,{"size":2,"resources":2,"supplies":1})
	Plan.start(sim)
	var stage := 0
	var disk := Disk.new()
	var checks := 0
	var changes := 0
	var s := sim.s
	# Settlers II keeps a point between two flags, so the street needs four
	# edges. Take the one nearest to the Hall.
	var place:=street(sim)
	assert(place)
	var junction:int=place[0]
	var west:int=place[1]
	var east:int=place[2]
	assert(junction>=0 and s.markers.has_all([west,east]))
	for tick in 108000:
		sim.advance()
		if tick%10!=0:
			continue
		# Lay an opened street again before anything else is built, or a new
		# road may take the only way out of its flag.
		if s.roads.has(junction):Plan.expand(sim)
		if s.mission.is_empty() and stage < Plan.JOURNEYS.size() and Plan.order(sim,stage):
			stage += 1
		if s.ribbon and sim.of_kind("yard")<0:
			var site := Crossing.suggest(sim)
			assert(not site.is_empty() and site.kind=="yard")
			if site.has("flag"): assert(sim.add_flag(site.flag)=="")
			assert(sim.build(site.cell,site.kind)=="")
			# The final sailing consumes twelve loaves and eight fish.
			# Secure them ahead of regular ships and household suppers.
			s.sites[site.cell].priority=true
			# Forty ships and the crossing take more wood than one forester grows.
			Plan.Layout.grove(sim)
		# Fund the first trade fleet, then let the shipyard go first
		# until launch. Keep the port busy afterwards.
		s.sites[sim.of_kind("wharf")].priority=not s.ribbon or s.has("launch_tick")
		if sim.count("quarry",false)==1 and not sim.gathering_routes(sim.of_kind("quarry"),"quarry"):
			# Regular orders still need four blocks for ship repairs.
			Plan.Layout.western_quarry(sim)
		if not s.roads.has(junction):
			assert(s.markers.has_all([west,east]))
			assert(sim.pave(west,east)=="")
			junction=middle(sim,west,east)
			assert(junction>=0)
			changes+=1
		elif tick%520==0 and not sim.closing:
			var crowded:=false
			if not s.markers.has(junction):
				var refusal:String=sim.flag_issue(junction)
				assert(refusal in ["","Leave one point between flags"],refusal)
				crowded=refusal!=""
			if crowded or sim.Roadworks.doors(s,junction):
				# A new building has its door at this flag and would block
				# the way without it, or its own flag now stands beside the
				# open point. Move on to another street.
				place=street(sim)
				assert(place)
				junction=place[0]
				west=place[1]
				east=place[2]
			if s.markers.has(junction):
				# A party may be using the road or the household of its
				# scout. Obey the closure guard and retry next round.
				var why:=sim.remove_road(junction)
				if why:
					assert(s.mission and why in ["Wait for the scout to return","Wait for the expedition or reconnect its garrison first"],why)
				else:
					changes+=1
			else:
				assert(sim.add_flag(junction)=="")
				changes+=1
		if tick%600==0:
			var record := {"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}
			assert(disk.valid(record),"bad save "+str(s.tick))
			var totals := sim.total_stock()
			for good in Town.Book.GOODS:
				var flow := sim.stock_report(good)
				assert(flow.free+flow.booked+flow.moving+flow.held==totals[good])
			checks+=1
	var drills: int = s.guards.reduce(func(n,g):return n+g.rank,0)
	print("After three hours, %d sites, %d shipments, %d ships, %d market orders, %d promotions, %d road edits, %d checks" %
		[s.sites.size(),s.deliveries,s.orders,s.contracts,drills,changes,checks])
	assert(sim.winner() and s.has("launch_tick") and sim.relics.size()==6 and stage==6)
	assert(s.deliveries>5000 and s.contracts>20 and s.orders>40 and drills>30 and s.team>8)
	assert(changes>100 and checks==180)
	print("PASS three hours of settlement, exploration, rivalry, training, changing flags and the Long Crossing")
	quit()
