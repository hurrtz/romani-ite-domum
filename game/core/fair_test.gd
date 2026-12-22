extends SceneTree

const Town=preload("voyage.gd")
const Fair=Town.Fair
const Plan=preload("../tests/fairgrounds.gd")
const Shift=Plan.Shift
const G=Town.G
const Disk=preload("../storage/saves.gd")
var disk:=Disk.new()
var checks:=0

func valid(s: Dictionary) -> bool:
	return disk.valid({"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0})

func _init() -> void:
	for culture in Fair.EVENTS.size():
		local(culture)
		visit(culture)
	cancel()
	print("PASS five local and five visiting fairs, repeat rewards, invitations, road protection, cancellation, delivery conservation and %d checkpoint comparisons"%checks)
	quit()

func local(culture: int) -> void:
	var sim:=Town.new()
	sim.begin(144,"shore",culture)
	var s:=sim.s
	var site:=Plan.pavilion(sim)
	var b: Dictionary=s.sites[site]
	var other:=Plan.pavilion(sim)
	for home in s.sites.values():
		if home.has("family"):home.paused=true
	for i in 200:sim.advance()
	assert(not b.has("crew") and not b.progress and not s.has("fair"))
	assert(Fair.request(sim,G.HOME,culture)!="")
	assert(Fair.request(sim,site,Fair.EVENTS.size())!="")
	assert(Fair.request(sim,site,(culture+1)%Fair.EVENTS.size())!="")
	var cost: Dictionary=Fair.EVENTS[culture].cost
	var limit:=sim.manifest_limit()
	var saw:=sim.rate("saw")
	var cook:=sim.rate("kitchen")
	var forge:=sim.rate("foundry")
	for round_id in 2:
		var before:=sim.total_stock()
		Plan.Partner.add(sim,cost)
		b.paused=true
		assert(Fair.request(sim,site,culture)=="")
		assert(Fair.request(sim,other,culture)!="" and Fair.cancel(sim,other)!="")
		assert(sim.needs(b)==cost and not sim.needs(s.sites[other]))
		for i in 50:sim.advance()
		assert(sim.missing(site,true)==cost and not b.has("crew"))
		b.paused=false
		assert(Shift.until(sim,func():return s.fair.stage=="open",3500),str([culture,s.fair,sim.status(site)]))
		assert(b.crew.size()==2 and b.present==3 and sim.total_stock()==before)
		assert(s.people[b.crew[0]].tool=="keyring" and s.people[b.crew[1]].tool=="lute")
		assert(Fair.cancel(sim,site)!="" and sim.retire(site)!="" and not b.closing)
		var hosts: Array=b.crew.duplicate()
		assert(valid(s))
		assert(Shift.until(sim,func():return not s.has("fair"),210))
		before.iron+=1
		assert(s.tick>0 and sim.total_stock()==before and sim.amount(site,"iron")>=1)
		assert(b.output==round_id+1 and s.fairs=={culture:round_id+1} and not b.has("crew"))
		var report: String=Fair.EVENTS[culture].report if not round_id else "after_fair"
		assert(sim.notices.any(func(n):return n.event==report and n.text.contains("Iron")))
		for id in hosts:assert(s.people[id].phase=="back")
		# Settlers II has no cap on goods in transit; the fair's transit
		# bonus no longer changes it (open in DESIGN.md).
		assert(sim.manifest_limit()==limit)
		assert(is_equal_approx(sim.rate("saw"),saw*(1.2 if culture==0 else 1.)))
		assert(is_equal_approx(sim.rate("kitchen"),cook*(1.2 if culture==3 else 1.)))
		assert(is_equal_approx(sim.rate("foundry"),forge*(1.2 if culture==4 else 1.)))
		assert(s.equipment.keyring==0 and s.equipment.lute==0 and valid(s))
	assert(sim.retire(site)=="")
	assert(Shift.until(sim,func():return not s.sites.has(site),3500))
	assert(s.fairs[culture]==2 and valid(s))

func cancel() -> void:
	var sim:=Town.new()
	sim.begin(144,"shore")
	var s:=sim.s
	var site:=Plan.pavilion(sim)
	var b: Dictionary=s.sites[site]
	for home in s.sites.values():
		if home.has("family"):home.paused=true
	var cost: Dictionary=Fair.EVENTS[0].cost
	Plan.Partner.add(sim,cost)
	var before:=sim.total_stock()
	assert(Fair.request(sim,site,0)=="")
	assert(Shift.until(sim,func():return b.stock and s.freight.values().any(func(q):return q.aboard)))
	assert(Fair.cancel(sim,site)=="")
	assert(not sim.needs(b) and not s.has("fair") and not b.has("crew"))
	assert(Shift.until(sim,func():return not s.freight and not b.stock.values().any(func(n):return n>0),3500))
	for good in cost:assert(sim.available(G.HOME,good)==cost[good])
	assert(sim.total_stock()==before and valid(s))
	assert(Fair.request(sim,site,0)=="")
	assert(Shift.until(sim,func():return b.has("crew"),3500))
	assert(Fair.cancel(sim,site)=="" and not b.has("crew") and not s.has("fairs"))
	assert(Fair.request(sim,site,0)=="")
	assert(sim.retire(site)=="" and not s.has("fair") and b.closing)
	assert(Shift.until(sim,func():return not s.sites.has(site),3500))
	assert(not s.has("fairs") and valid(s))

func visit(culture: int) -> void:
	var sim:=Town.new()
	var pair:=Plan.neighbours(sim,culture,culture%2==0)
	var s:=sim.s
	var site: int=pair.site
	var guest: int=pair.guest
	var b: Dictionary=s.sites[site]
	var iron:int=sim.total_stock().iron
	assert(Fair.request(sim,site,guest)=="")
	Plan.Partner.add(sim,Fair.EVENTS[guest].cost)
	var stages:={}
	var replay:=Town.new()
	replay.restore(s.duplicate(true))
	for i in 4500:
		sim.advance()
		replay.advance()
		if not s.has("fair"):break
		var f: Dictionary=s.fair
		if not stages.has(f.stage) or s.tick%97==0:
			assert(s==replay.s and valid(s),str([culture,s.tick,f,sim.status(site)]))
			checks+=1
			replay.restore(bytes_to_var(var_to_bytes(s)))
		if stages.has(f.stage):continue
		stages[f.stage]=s.tick
		for bad in [["site",G.HOME],["guest",42],["stage","gone"],["since",s.tick+1],["edge",-1],["path",[site]]]:
			var broken: Dictionary=s.duplicate(true)
			broken.fair[bad[0]]=bad[1]
			assert(not valid(broken),str(bad))
		if f.stage=="supply":continue
		assert(Fair.cancel(sim,site)!="" and sim.retire(site)!="")
		assert(sim.remove_road(f.path[1]).contains("fair"))
		if culture==0 and f.stage=="arriving":interruption(sim,site)
		assert(f.path.front()==site and f.path[1]==sim.front(site) and f.path.back()==pair.cell)
		assert(f.path.size()>=3 and sim.field_trips()[site]==f.path)
		for j in range(1,f.edge+1):assert(sim.sections.owner.has(G.edge(f.path[j-1],f.path[j])))
		for tile in f.path.slice(1,-1):
			if not sim.site_issue(tile,"house",false):assert(sim.can_build(tile,"house",false).contains("guests"))
		var broken: Dictionary=s.duplicate(true)
		broken.fair.path[1]=G.HOME
		assert(not valid(broken))
		if f.stage=="arriving":
			assert(sim.needs(b) and sim.missing(site).is_empty() and not b.progress)
			broken=s.duplicate(true)
			broken.sites[site].stock.clear()
			assert(not valid(broken))
		elif f.stage=="open":
			assert(not sim.needs(b) and b.progress==Town.STEP and not b.output)
			assert(s.tick-stages.arriving==Fair.duration(f,"arriving"))
		else:
			assert(not b.has("crew") and b.output==1 and s.tick-stages.open==Fair.SECONDS*Town.HZ-1)
	assert(s==replay.s and not s.has("fair") and valid(s))
	assert(stages.size()==4 and s.fairs=={guest:1} and b.output==1 and sim.total_stock().iron==iron+1)
	assert(not sim.field_trips().has(site))
	var wrong: Dictionary=s.duplicate(true)
	wrong.fairs[guest]=2+s.tick
	assert(not valid(wrong))

func interruption(sim, site:int) -> void:
	var copy:=Town.new()
	copy.restore(sim.s.duplicate(true))
	var gate:=copy.front(site)
	# The flag stays while its building holds a fair. The road beyond it
	# can go at any time.
	assert(copy.remove_road(gate).contains("fair") and copy.s.markers.has(gate))
	var gap:int=copy.route(site,G.HOME)[2]
	assert(copy.remove_road(gap)=="" and not copy.s.roads.has(gap) and not copy.connected(site))
	assert(valid(copy.s))
	var replay:=Town.new()
	replay.restore(bytes_to_var(var_to_bytes(copy.s)))
	for i in 2000:
		copy.advance()
		replay.advance()
		if i%50==0:assert(valid(copy.s))
		if not copy.s.has("fair"):break
	assert(copy.s==replay.s and not copy.s.has("fair") and valid(copy.s))
	assert(copy.s.sites[site].output==1 and not copy.s.sites[site].has("crew"))
