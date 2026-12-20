extends RefCounted

# A scripted player uses the day-one district and ordinary building, staffing
# and council orders. Keep the two nearer coastal plots for the charter.
const Sim = preload("../core/voyage.gd")
const Story = Sim.Lanterns
const G = Sim.G
const Crossing = preload("../core/crossing.gd")
const ORDERS := [
	["saw","mill","oven","house","house","fold","loom","wharf"],
	["lodge","quarry","forester","saw","hunter","well","tanner","saltern","curer","court"],
	["fold","loom","ranch","tanner","stable","saltern"],
	["saltern","sandpit","court","potter","olive","oil","glassworks","factor","cheese","press","kitchen","inn"],
	["wharf","court","mine","kiln","foundry","pan","mint","ranch","tanner","brew","apiary","smith","barracks","court"]
]
var stops := []
var armoury:=["armourer","swordsmith","shieldmaker","cordwainer"]
var stage := 0

static func place(sim, kind: String, wait:=false) -> int:
	if kind in Sim.Geology.MINES:
		preload("shift.gd").survey(sim,G.at(-1,6))
	var site := -1
	var stop := -1
	var best := INF
	for cell in sim.open_land:
		# Keep working clearings available for the next replanting.
		if sim.s.stumps.has(cell) or (sim.s.campaign.port==4 and cell in [G.at(-4,-1),G.at(-3,-1),G.at(-4,0)]):continue
		# Keep both ends of the passage to the eastern shore open.
		# A shieldmaker across its far end strands the last delegation.
		if sim.s.campaign.port==4 and cell in [G.at(3,4),G.at(1,7)]:continue
		if cell==G.at(4,-1) and kind!="light" and sim.s.campaign.port in [0,4]:
			continue
		if kind not in Sim.Book.COASTAL and G.coast(sim.s.land,cell):
			continue
		if sim.can_build(cell,kind,false)!="":
			continue
		var route: Array = sim.spur(cell)
		var flag: int=sim.branch_point(cell) if route.is_empty() else -1
		if route.is_empty() and flag<0: continue
		var score := 3.0*(route.size() if route else 7)+G.offset(cell).length()
		if kind in ["lodge","forester","hunter"]:
			score+=G.offset(cell).distance_to(Vector2(-3,0))
		if score<best:
			best=score
			site=cell
			stop=flag
	if site<0 and wait:return -1
	assert(site>=0,"No room for "+kind)
	if stop>=0: assert(sim.add_flag(stop)=="")
	var reason: String = sim.build(site,kind)
	assert(reason=="",kind+" "+reason)
	return site

func plan(sim) -> void:
	var port: int = sim.s.campaign.port
	for x in [-2,2,3]:
		var crossing:=G.at(x,1)
		if sim.s.roads.has(crossing) and not sim.s.markers.has(crossing): assert(sim.add_flag(crossing)=="")
	if port in [2,4]:
		var known: Array = sim.s.landmarks.keys()
		for n in ([0,1] if port==2 else [1,3,5]):
			var cell: int = known[n]
			var idea := Sim.Landmarks.suggest(sim,cell)
			assert(idea)
			if not idea.placed:
				var why: String = sim.build(idea.cell,idea.kind)
				assert(why=="",why)
			stops.append([cell,idea.cell,"search" if n==0 else "offer",idea.staff])
		if port==2:
			stops.append([known[1],stops.back()[1],"caravan",stops.back()[3]])
	if port==4:
		# Keep the valley west of the barracks accessible once the
		# foundry, smithy and brewery occupy the first street.
		assert(sim.pave(G.at(0,5),G.at(-2,5))=="")
	for kind in ORDERS[port]:
		place(sim,kind)

func command(sim) -> void:
	var s: Dictionary = sim.s
	# After the last treaty stop supplying the barracks. Leave the grain
	# for bread and barter, and the remaining timber for the shipyard.
	if s.campaign.port==4 and s.has("united_tick"):
		for kind in ["brew","ranch","kiln"]:
			s.sites[sim.of_kind(kind)].paused=true
	# Once the foundry and the shipwright compete for the last timber,
	# use the same grain-for-logs trade available at the founding Hall.
	if s.campaign.port==4 and s.tick>6000 and s.tick%100<10 and sim.available(G.HOME,"log")<3 and sim.available(G.HOME,"grain")>=10:
		assert(sim.barter("log")=="")
	# The lighthouse can close the narrow coastal path. Let the third
	# envoy come back before choosing that site on the final island.
	if s.campaign.port in [0,4] and s.orders>=3 and sim.of_kind("light")<0:
		if not stops or (stage==stops.size() and not s.mission):
			place(sim,"light")
	if s.campaign.port==3:
		var factor: int = sim.of_kind("factor")
		var inn: int = sim.of_kind("inn")
		assert(inn>=0 and factor>=0)
		if s.sites[inn].ready and not s.sites[inn].get("banquet",false):
			var order: String = sim.order_menu(inn,true)
			assert(order=="",order)
		if s.sites[factor].ready and s.sites[factor].order<0 and not s.get("commissions",{}).has(Story.FESTIVAL):
			var order: String = sim.commission(factor,Story.FESTIVAL,false)
			assert(order=="",order)
	# Reserve the castle approaches. Open workshops as the watch extends the town.
	if s.campaign.port==4 and armoury and sim.on_watch(stops[0][1]) and s.tick%100<10:
		if place(sim,armoury.front(),true)>=0:armoury.pop_front()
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
	if target[1] not in Sim.Landmarks.posts(sim,target[0]) or Sim.Garrison.incoming(s,target[1]): return
	var why := Sim.Expedition.begin(sim,target[0],target[1],target[2])
	assert(why=="",why)
	stage+=1
