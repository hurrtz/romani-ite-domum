extends RefCounted

# A scripted player uses the day-one district and ordinary building, staffing
# and council orders. Settlers II has no homes: everybody lives in the Hall,
# and the charter's third milestone is a well. Keep the two nearer coastal plots for the charter.
const Sim = preload("../core/voyage.gd")
const Story = Sim.Lanterns
const G = Sim.G
const Crossing = preload("../core/crossing.gd")
const ORDERS := [
	["saw","mill","oven","well","fold","loom","wharf"],
	["lodge","quarry","forester","saw","hunter","well","tanner","pantry"],
	["fold","loom","ranch","butcher","tanner","stable","saltern"],
	["saltern","sandpit","potter","olive","oil","glassworks","factor","cheese","press","kitchen","inn"],
	["wharf","farm","farm","mine","hunter","kiln","foundry","pan","mint","ranch","butcher","tanner","brew","apiary","smith","barracks"]
]
var stops := []
var armoury:=["armourer","swordsmith","shieldmaker","cordwainer"]
var stage := 0
# Orders that found no legal plot yet, in their original order, and the
# picket raised to claim room for them.
var waiting := []
var outpost := -1
const Shift = preload("shift.gd")
const Layout = preload("workshop_town.gd")

# Plots this player keeps open whatever the order.
static func reserved(sim, cell: int, kind: String, shore:=true) -> bool:
	# Keep working clearings available for the next replanting.
	if sim.s.stumps.has(cell) or (sim.s.campaign.port==4 and cell in [G.at(-4,-1),G.at(-3,-1),G.at(-4,0)]):return true
	# Keep both ends of the passage to the eastern shore open.
	# A shieldmaker across its far end strands the last delegation.
	if sim.s.campaign.port==4 and cell in [G.at(3,4),G.at(1,7)]:return true
	# The Skylark needs a wide shore. Keep the southern one for its yard.
	if sim.s.campaign.port==4 and G.hops(cell,G.at(4,14))<=1:return true
	# The light may stand anywhere now, but this is the shore kept for it.
	if kind in Sim.Book.COASTAL or kind=="light" or not shore:return false
	# Keep the shore for the quay, the light and the salt pans: no inland
	# workshop on a seaside plot or beside a free one.
	if Sim.Lots.seaside(sim.s,cell):return true
	for d in G.FAN:
		var n:int=cell+d
		if sim.open_land.has(n) and Sim.Lots.seaside(sim.s,n) and sim.capacity(n)>=Sim.Blueprint.Size.MEDIUM:return true
	return false

# The legal plot a player would choose: the shortest new road, a plot no
# larger than needed, close to the Hall. Returns [plot, flag to plant or -1].
static func spot(sim, kind: String, shore:=true) -> Array:
	var site := -1
	var stop := -1
	var best := INF
	var size:int=Sim.Blueprint.size_of(kind)
	var open:Callable=Sim.Forester.quality(sim)
	for cell in sim.open_land:
		if reserved(sim,cell,kind,shore):continue
		if sim.can_build(cell,kind,false)!="":
			continue
		# A gold washer wants granite nearby and a beekeeper trees.
		var wanted:String=Sim.Book.NEAR_WORK.get(kind,"")
		if wanted and not G.within(cell,3).any(func(n):return sim.s.land.get(n)==wanted):continue
		# Salt pans work only near the coast.
		if Sim.Book.SHORE_WORK.has(kind) and not Sim.Fishery.shore(sim.s,cell,Sim.Book.SHORE_WORK[kind]-1):continue
		var route: Array = sim.spur(cell)
		var flag: int=Shift.branch(sim,cell) if route.is_empty() else -1
		if route.is_empty() and flag<0: continue
		var score := 3.0*(route.size() if route else 7)+G.offset(cell).length()
		# Leave larger plots for larger buildings.
		score+=12.0*maxi(0,mini(sim.capacity(cell),Sim.Blueprint.Size.LARGE)-size)
		if kind in ["lodge","forester","hunter"]:
			score+=G.offset(cell).distance_to(Vector2(-3,0))
		# Bees need trees for good, and those return on open meadow alone. Close
		# to the Hall streets and houses soon take all of it.
		if kind=="apiary":
			score-=4.0*G.within(cell,3).filter(func(n):return open.call(n)>=0 or (sim.s.land.get(n)=="tree" and Sim.Trails.vital(sim.s,sim.veins,n))).size()
		if score<best or (score==best and cell<site):
			best=score
			site=cell
			stop=flag
	return [site,stop] if site>=0 else []

static func place(sim, kind: String, wait:=false, shore:=true) -> int:
	if kind in Sim.Geology.MINES:
		var plot:=Shift.seam(sim,kind)
		if plot<0 and wait:return -1
		assert(plot>=0,"No seam for "+kind)
		var why: String = sim.build(plot,kind)
		assert(why=="",kind+" "+why)
		return plot
	var pick:=spot(sim,kind,shore)
	if pick.is_empty() and wait:return -1
	assert(pick,"No room for "+kind)
	if pick[1]>=0: assert(sim.add_flag(pick[1])=="")
	var reason: String = sim.build(pick[0],kind)
	assert(reason=="",kind+" "+reason)
	return pick[0]

# As in Settlers II a full district grows by its military buildings. Their
# reach does not depend on size, so one sentry in a watch post (a picket
# where no medium plot is left) claims the most land per guard. Raise it
# where it claims the most open land and wait until it is manned.
func expand(sim, toward:=-1, shore:=true) -> bool:
	var s:Dictionary=sim.s
	if outpost>=0 and s.sites.has(outpost):
		if not Sim.Garrison.roster(s,outpost):return true
		if s.sites[outpost].beds>1 and not stops.any(func(stop):return stop[1]==outpost):
			# The other guards are still marching in; the first soldier
			# already claims the whole radius. Send them home on arrival.
			if Sim.Garrison.staffing_problem(sim,outpost,1):return true
			assert(Sim.Garrison.set_staff(sim,outpost,1)=="")
	outpost=-1
	# Each garrison takes a guard from the Hall. Keep enough at home for
	# the landmark stops still ahead.
	var owed:=0
	for i in range(stage,stops.size()):owed+=maxi(1,stops[i][3])
	if stops and Sim.Garrison.roster(s,G.HOME).size()<=owed:return false
	var best:=0
	var site:=-1
	var stop:=-1
	var kind:=""
	for cell in sim.open_land:
		if reserved(sim,cell,"picket",shore and coast(sim)):continue
		for k in ["post","picket"]:
			if sim.can_build(cell,k,false)!="":continue
			var route: Array = sim.spur(cell)
			var flag: int=Shift.branch(sim,cell) if route.is_empty() else -1
			if route.is_empty() and flag<0: break
			var gain:=0
			for n in G.within(cell,Sim.Book.GARRISONS[k].reach):
				if s.land.get(n)=="" and not sim.veins.has(n) and not sim.territory.has(n):gain+=1
			# Towards a landmark, prefer the plot nearest to it.
			if toward>=0 and gain:gain=1000-roundi(10*G.distance(cell,toward))
			if gain>best or (gain==best and gain>0 and cell<site):
				best=gain
				site=cell
				stop=flag
				kind=k
			break
	if site<0:return false
	if stop>=0: assert(sim.add_flag(stop)=="")
	var why:String=sim.build(site,kind)
	assert(why=="",why)
	s.sites[site].priority=true
	outpost=site
	return true

# The shore stays reserved while a coastal building is still to come.
func coast(sim) -> bool:
	if waiting.any(func(kind):return kind in Sim.Book.COASTAL):return true
	match int(sim.s.campaign.port):
		0:return sim.of_kind("light")<0
		# The last island ends at a shipyard.
		4:return sim.of_kind("yard")<0
	return false

# Place the waiting orders that now fit. Otherwise claim more land.
func catch_up(sim) -> void:
	if sim.s.tick%50>=10:return
	# One order that needs a large plot must not hold up the smaller ones.
	for kind in waiting.duplicate():
		if place(sim,kind,true,coast(sim))>=0:waiting.erase(kind)
	settle(sim)
	var far:=stops.filter(func(stop):return stop[1]<0)
	if far:
		expand(sim,far.front()[0])
	elif waiting and not expand(sim) and spare_shore(sim) and not expand(sim,-1,false):
		# Nothing is left to claim. Give up one of the plots by the sea.
		for kind in waiting.duplicate():
			if place(sim,kind,true,false)<0:continue
			waiting.erase(kind)
			break

# Enough free plots for the light and the shipyard, and one to give away?
func spare_shore(sim) -> bool:
	# The light and the yard have conditions of their own before they may be
	# built. A sawmill has the size and none of them.
	return sim.open_land.keys().filter(func(cell):return Sim.Lots.seaside(sim.s,cell) and sim.can_build(cell,"saw",false)=="").size()>=4

# Build the garrison the Council suggests for each landmark once the
# border comes within its reach. Until then the stop waits (site -1).
func settle(sim) -> void:
	for i in stops.size():
		var stop:Array=stops[i]
		if stop[1]>=0:continue
		if stop[2]=="caravan":
			if stops[i-1][1]>=0:
				stop[1]=stops[i-1][1]
				stop[3]=stops[i-1][3]
			continue
		var idea := Sim.Landmarks.suggest(sim,stop[0])
		if not idea:continue
		if not idea.placed:
			var why: String = sim.build(idea.cell,idea.kind)
			assert(why=="",why)
		stop[1]=idea.cell
		stop[3]=idea.staff

func plan(sim) -> void:
	var port: int = sim.s.campaign.port
	if port in [2,4]:
		var known: Array = sim.s.landmarks.keys()
		# Each landmark gets the garrison the Council suggests as soon as
		# the border is close enough; see settle().
		for n in ([0,1] if port==2 else [1,3,5]):
			stops.append([known[n],-1,"search" if n==0 else "offer",0])
		if port==2:
			stops.append([known[1],-1,"caravan",0])
		settle(sim)
	# The old port 4 street to the western valley started off any flag.
	# Under the Settlers II rules every workshop gets its own spur instead.
	for kind in ORDERS[port]:
		if waiting or place(sim,kind,true,coast(sim) or ORDERS[port].slice(ORDERS[port].find(kind)).any(func(k):return k in Sim.Book.COASTAL))<0:waiting.append(kind)
	catch_up(sim)

# Straight for the gate, whatever the letter asks.
func march(sim) -> void:
	if sim.s.tick%50<10:expand(sim,sim.s.campaign.gate,false)

# The post now rising will claim the gate.
func arriving(sim) -> bool:
	if outpost<0 or not sim.s.sites.has(outpost):return false
	return G.hops(outpost,sim.s.campaign.gate)<=Sim.Garrison.radius(sim.s.sites[outpost].kind,1)

func command(sim) -> void:
	var s: Dictionary = sim.s
	Layout.steward(sim)
	catch_up(sim)
	# First everything the letter asks for, then guardhouse after
	# guardhouse until the border takes in the gate.
	if s.campaign.done<0 and Story.outstanding(s)<0:march(sim)
	# After the last treaty stop supplying the barracks. Leave the grain
	# for bread and barter, and the remaining timber for the shipyard.
	if s.campaign.port==4 and s.has("united_tick"):
		for kind in ["brew","ranch","kiln"]:
			if sim.of_kind(kind)>=0:s.sites[sim.of_kind(kind)].paused=true
	# Once the foundry and the shipwright compete for the last timber,
	# use the same grain-for-logs trade available at the founding Hall.
	if s.campaign.port==4 and s.tick>6000 and s.tick%100<10 and sim.available(G.HOME,"log")<3 and sim.available(G.HOME,"grain")>=10:
		assert(sim.barter("log")=="")
	# The lighthouse can close the narrow coastal path. Let the third
	# envoy come back before choosing that site on the final island.
	if s.campaign.port in [0,4] and s.orders>=3 and sim.of_kind("light")<0:
		if not stops or (stage==stops.size() and not s.mission):
			if "light" not in waiting:waiting.append("light")
	if s.campaign.port==3:
		var factor: int = sim.of_kind("factor")
		var inn: int = sim.of_kind("inn")
		# Both may still wait for land.
		assert((inn>=0 and factor>=0) or waiting.has("inn") or waiting.has("factor"))
		if inn>=0 and s.sites[inn].ready and not s.sites[inn].get("banquet",false):
			var order: String = sim.order_menu(inn,true)
			assert(order=="",order)
		if factor>=0 and s.sites[factor].ready and s.sites[factor].order<0 and not s.get("commissions",{}).has(Story.FESTIVAL):
			var order: String = sim.commission(factor,Story.FESTIVAL,false)
			assert(order=="",order)
	# Reserve the castle approaches. Open workshops as the watch extends the town.
	if s.campaign.port==4 and armoury and stops[0][1]>=0 and sim.on_watch(stops[0][1]) and s.tick%100<10:
		if place(sim,armoury.front(),true,coast(sim))>=0:armoury.pop_front()
	if s.campaign.port==4 and s.ribbon and sim.of_kind("yard")<0:
		var site := Crossing.suggest(sim)
		if site and not site.placed:
			if site.has("flag"): assert(sim.add_flag(site.flag)=="")
			var why: String = sim.build(site.cell,site.kind)
			assert(why=="",why)
			# Reserve logs and flour for the planks and bread needed
			# aboard. Suspend other sailings while fitting out the Skylark.
			s.sites[sim.of_kind("wharf")].paused=true
			s.sites[sim.of_kind("saw")].priority=true
			s.sites[sim.of_kind("oven")].priority=true
			s.sites[site.cell].priority=true
	for stop in stops:
		if stop[1]<0:continue
		var garrison: Dictionary = s.sites[stop[1]]
		if garrison.ready and garrison.beds>stop[3] and Sim.Garrison.incoming(s,stop[1]).is_empty() and not s.mission:
			# Replacement duty and the first march are separate. A recall
			# must wait until the guards being recalled reach their post.
			if Sim.Garrison.marching(s,stop[1]) and Sim.Garrison.roster(s,stop[1],true).size()>stop[3]:
				continue
			var why := Sim.Garrison.set_staff(sim,stop[1],stop[3])
			assert(why=="",why)
	if stage>=stops.size() or s.mission:return
	var target: Array = stops[stage]
	if target[1]<0 or target[1] not in Sim.Landmarks.posts(sim,target[0]) or Sim.Garrison.incoming(s,target[1]): return
	var why := Sim.Expedition.begin(sim,target[0],target[1],target[2])
	assert(why=="",why)
	stage+=1
