extends SceneTree

const G = preload("grid.gd")
const Sim = preload("voyage.gd")
const Trace = preload("supply_trace.gd")
const Layout = preload("../tests/workshop_town.gd")
var town := Sim.new()
var fort := -1
# Free points beside flags of the prepared village, each facing its flag.
var foundry := G.at(1,3)
# Settlers II: a mine stands on mountain ground, here south-west.
var mine := G.at(-3,5)
var oven := G.at(-2,2)
var mill := G.at(4,2)

func row(cell: int, good: String) -> Dictionary:
	for item in Trace.orders(town,cell):
		if item.good==good:
			return item
	assert(false,"No requirement for "+good)
	return {}

func last(cell: int, good: String) -> Dictionary:
	return row(cell,good).steps.back()

func _init() -> void:
	town.begin(144,"village")
	var s: Dictionary=town.s
	# The nearest large plot four edges or more from the Hall.
	for plot in G.near(G.HOME,7.5):
		if town.can_build(plot,"citadel")=="":
			fort=plot
			break
	assert(town.build(fort,"quartermaster")=="")
	assert(last(fort,"iron").state=="plan")
	assert(last(fort,"iron").kind=="foundry")
	# Settlers II puts no cap on goods under way: the Hall's boards are free.
	assert(last(fort,"board").state=="free" and last(fort,"board").kind=="hall")
	# Fixtures with no stock, all on the existing starter street.
	s.freight.clear()
	s.sites[G.HOME].stock.clear()
	for cell in s.sites:
		s.sites[cell].stock.clear()
	town.put(foundry,"foundry",false,true,-1)
	town.reindex()
	assert(last(fort,"iron").kind=="saw")
	assert(row(fort,"iron").steps.front().state=="build")
	s.sites[foundry].ready=true
	assert(town.build(mine,"mine")=="")
	s.sites[mine].ready=true
	town.put(oven,"oven",true,true,-G.SIDE-1)
	s.sites[oven].stock.water=1
	town.put(mill,"mill",true,true,-G.SIDE)
	town.reindex()
	assert(town.connected(mine))
	# The miners eat whatever the island makes: here the pier's fish first.
	assert(row(fort,"iron").steps.map(func(p):return p.kind)==["foundry","mine","pier"])
	for b in town.s.sites.values():
		if b.kind in ["pier","hunter"]:b.paused=true
	var ladder: Array=row(fort,"iron").steps
	assert(ladder.map(func(p):return p.kind)==["foundry","mine","oven","mill","farm"])
	assert(ladder.back().state=="crew")
	preload("../tests/shift.gd").staff(town,town.of_kind("farm"))
	assert(last(fort,"iron").state=="working")
	s.sites[oven].paused=true
	assert(last(fort,"iron").cell==oven and last(fort,"iron").state=="paused")
	s.sites[oven].paused=false
	assert(town.Assignments.offer(town,town.Hiring.new(s),mill,s.sites[mill]))
	s.sites[mill].stock.grain=1
	assert(last(fort,"iron").state=="crew")
	s.sites[mill].stock.flour=1
	# A staffed workshop carries its goods out to the flag itself; an
	# unstaffed one is still a free source, even when paused.
	town.Assignments.release(town,s.sites[mill])
	s.sites[mill].paused=true
	assert(last(fort,"iron").state=="free" and last(fort,"iron").cell==mill)
	town.request(mill,oven,"flour")
	assert(last(fort,"iron").state=="pickup" and last(fort,"iron").parcel==s.serial-1)
	# A legal kiln plot with no road beside it.
	var spare:=-1
	for cell in G.near(G.HOME,10.):
		if town.can_build(cell,"kiln")=="" and not G.STEPS.any(func(d):return s.roads.has(cell+d)):
			spare=cell
			break
	town.put(spare,"kiln",true)
	town.reindex()
	assert(not town.connected(spare))
	assert(last(foundry,"coal").state=="road")
	# Beside the Hall, sharing the main street flag at (2,1).
	var nearby:=G.at(1,0)
	town.put(nearby,"kiln",true,true,G.SIDE+1)
	town.reindex()
	assert(last(foundry,"coal").kind=="lodge")
	var logger:=town.of_kind("lodge")
	var hut:=town.of_kind("forester")
	for cell in s.land:
		if s.land[cell]=="tree":
			s.stumps[cell]=0
			s.land[cell]=""
	town.refresh_land()
	s.sites[hut].paused=true
	assert(last(nearby,"log").state=="forester" and last(nearby,"log").hut==hut)
	s.sites[hut].paused=false
	assert(last(nearby,"log").state=="trees")
	s.sites[logger].stock.log=1
	town.request(logger,G.HOME,"log")
	assert(last(nearby,"log").state=="inbound")
	town.Assignments.release(town,s.sites[mill])
	town.put(mill,"hunter",true)
	town.put(oven,"tanner",true)
	s.freight.clear()
	s.wildlife.clear()
	assert(last(oven,"hide").state=="wildlife")
	s.sites[mill].stock.meat=town.LOCAL_LIMIT
	assert(last(oven,"hide").state=="full" and last(oven,"hide").rack=="meat")
	town.put(nearby,"butcher",true)
	s.sites[nearby].stock={"cattle":1}
	assert(last(oven,"hide").state=="crew" and last(oven,"hide").cell==nearby)
	preload("../tests/shift.gd").staff(town,nearby)
	assert(last(oven,"hide").state=="working" and last(oven,"hide").cell==nearby)
	town.Assignments.release(town,s.sites[nearby])
	town.put(nearby,"store",true)
	s.sites[nearby].stocking="hide"
	s.sites[nearby].stock.hide=3
	assert(last(oven,"hide").cell==nearby and last(oven,"hide").units==3)
	# A source still under construction leads on to its missing materials.
	s.sites[mill].paused=true
	town.put(nearby,"butcher",false)
	var steps:=Trace.follow(town,oven,"hide")
	assert(steps.any(func(step):return step.state=="build" and step.cell==nearby),str(steps))
	real_orders()
	print("PASS tracing delays, source choice, forest, game, alternative supplies, incoming parcels and no change to dispatch")
	quit()

func real_orders() -> void:
	town.begin(144,"village")
	Layout.plan(town)
	var seen := {}
	var partial := false
	# Watch the supply chain until its first operating workshop needs
	# inputs. One Hall door changes how quickly the district can open.
	var states:=["free","pickup","moving","working","supply"]
	for i in 24000:
		town.advance()
		if i%23:
			continue
		var before := hash(town.s)
		for cell in town.s.sites:
			var needs:=town.missing(cell)
			var rows:=Trace.orders(town,cell)
			assert(rows.size()==needs.size())
			for r in rows:
				assert(r.need-r.here==needs[r.good] and r.short==maxi(0,needs[r.good]-r.due))
				assert((r.parcel>=0)==(r.due>0))
				if r.parcel>=0:
					var item: Dictionary=town.s.freight[r.parcel]
					assert(item.good==r.good and item.to==cell)
					partial=partial or r.short>0
				for step in r.steps:
					seen[step.state]=true
					assert(step.state!="loop")
					if step.has("parcel"):
						var load: Dictionary=town.s.freight[step.parcel]
						assert(load.good==step.good)
						assert(load.to==(G.HOME if step.state=="inbound" else step.to))
		assert(before==hash(town.s))
		if partial and seen.has_all(states):break
	assert(partial and seen.has_all(states),str([partial,town.s.tick,seen]))
