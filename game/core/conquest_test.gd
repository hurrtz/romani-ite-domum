extends SceneTree

# What stands on land that changes hands goes over to the new owner, and a
# Hall that is taken stays with all it holds (owner, 2026-12-26).
const Forts=preload("../tests/forts.gd")
const Town=Forts.Town
const G=Forts.G
const War=Town.Invasion
const Watch=Town.Garrison
const Research=Town.Research
const Disk=preload("../storage/saves.gd")

func _init() -> void:
	garrison()
	hall()
	fallen()
	colony()
	underway()
	long_report()
	foreign_houses()
	exhausted()
	print("PASS conquered houses, Halls and colonies, their people, their craft and their learning")
	quit()

func copy(town):
	var envelope:={"version":Disk.VERSION,"state":town.s,"center":Vector2.ZERO,"zoom":1.}
	var data:Dictionary=bytes_to_var(var_to_bytes(Disk.new().prepare(envelope)))
	assert(data and Disk.Battle.unpack(data.state) and Disk.new().valid(data),"Invalid battle at %d"%town.s.tick)
	var twin:=Town.new()
	twin.restore(data.state)
	return twin

# A finished house of this town, as near to a point as it goes.
func raise(town,kind:String,near:int,stock:={},inside:=Callable()) -> int:
	var cells:Array=town.open_land.keys()
	cells.sort_custom(func(a,b):return G.hops(a,near)<G.hops(b,near) if G.hops(a,near)!=G.hops(b,near) else a<b)
	for n in cells:
		if inside and not inside.call(n) or town.can_build(n,kind)!="":continue
		assert(town.build(n,kind)=="")
		town.s.sites[n].ready=true
		town.s.sites[n].progress=0.
		town.s.sites[n].stock=stock.duplicate()
		town.reindex()
		return n
	assert(false,"No room for "+kind)
	return -1

func strike(town,enemy,cell:int,count:=9) -> void:
	for g in town.s.guards:g.rank=4
	assert(War.send(town,enemy,cell,mini(count,War.pool(town,enemy,cell).ids.size()))=="")

func until(town,test:Callable,limit:=2500) -> bool:
	for i in limit:
		if test.call():return true
		town.advance()
	return test.call()

# Behind the border that moves with a garrison.
func garrison() -> void:
	for ours in [true,false]:
		var both:=Forts.setup(6,1) if ours else Forts.setup(1,6)
		var winner=both[0 if ours else 1]
		var loser=both[1 if ours else 0]
		var world=both[0]
		var from:int=both[2 if ours else 3]
		var fort:int=both[3 if ours else 2]
		for t in both.slice(0,2):Research.bring(t) if not Research.on(t.s) else null
		# Behind the garrison, where nobody else is nearer.
		var base:=G.home(loser.s)
		var side:=func(n):return G.hops(n,fort)<=3 and G.hops(n,base)>G.hops(fort,base)
		var well:=raise(loser,"well",fort,{"water":4},side)
		var hut:=raise(loser,"lodge",fort,{"log":2},side)
		var site:int=-1
		for n in G.within(fort,3):
			if loser.can_build(n,"forester")=="":
				assert(loser.build(n,"forester")=="")
				site=n
				break
		world.update_borders()
		if not ours:
			enemy_ready(winner,world)
		strike(winner,loser,fort)
		var people:int=loser.s.people.size()
		var last:={}
		while not winner.s.sites.has(fort) and world.s.tick<4000:
			last=loser.s.sites[well].stock.duplicate()
			world.advance()
		var mine:Dictionary=winner.s.sites
		assert(mine[fort].secured and mine[fort].origin==loser.s.culture and not loser.s.sites.has(fort))
		for n in [well,hut]:
			if not winner.territory.has(n) or winner.border.has(n) or winner.border.has(n+mine.get(n,{"facing":0}).facing):continue
			assert(mine.has(n) and mine[n].ready and mine[n].origin==loser.s.culture and not mine[n].has("crew"))
			assert(not loser.s.sites.has(n) and not loser.s.get("burns",{}).has(n) and winner.s.roads.has(winner.front(n)))
		assert(mine.has(well) or mine.has(hut),"Nothing went over")
		if mine.has(well):assert(mine[well].stock==last)
		assert(not mine.has(site) and (not winner.territory.has(site) or loser.s.sites.get(site,{}).get("closing",true)))
		# Whoever worked there is on the way home or lost, and nobody is gone.
		assert(loser.s.people.size()>=people-1)
		var twin=copy(world)
		for i in 300:
			world.advance()
			twin.advance()
		assert(world.s.people.keys()==twin.s.people.keys() and world.s.sites.keys()==twin.s.sites.keys() and world.s.tick==twin.s.tick)
		copy(world)

func enemy_ready(army,world) -> void:
	army.s.regroup=1<<40
	for n in world.s.land:army.s.sight[n]=Town.Vision.HERE

# The founding Hall and all that stands around it.
func hall() -> void:
	var both:=Forts.setup(6,0)
	var town=both[0]
	var enemy=both[1]
	var home:int=enemy.s.home
	Research.bring(town)
	var kept:={}
	for kind in ["store","barracks","academy","tidehall","farm"]:kept[raise(enemy,kind,home,{"board":3})]=kind
	for g in enemy.s.guards:War.Clash.slay(enemy,g)
	town.update_borders()
	enemy.s.equipment.saw=7
	var tools:Dictionary=town.s.equipment.duplicate()
	var stock:Dictionary=enemy.s.sites[home].stock.duplicate()
	var donkeys:int=enemy.s.mules.filter(func(p):return p.home==home and p.phase=="idle").size()
	var team:int=town.s.team
	var folk:int=enemy.s.people.size()
	assert(donkeys>0 and folk>20)
	strike(town,enemy,home)
	var men:int=town.s.marches[0].crew.size()
	# Whatever lay in the houses at the last moment.
	var last:={}
	while town.rivals and town.s.tick<4000:
		for n in kept:last[n]=enemy.s.sites[n].stock.duplicate()
		town.advance()
	var s:Dictionary=town.s
	assert(not town.rivals)
	assert(s.landings==[home] and s.defeated.size()==1 and not s.has("lost") and not s.get("burns",{}).has(home))
	assert(s.sites[home].origin==2 and s.sites[home].stock.board>=stock.board-3 and not s.sites[home].family)
	assert(s.equipment.saw==tools.saw+7 and s.team==team+donkeys and s.mules.size()==s.team)
	assert(Watch.roster(s,home).size()==mini(men,Town.Book.GARRISONS.citadel.capacity) and town.territory.has(home))
	for n in kept:assert(s.sites[n].kind==kept[n] and s.sites[n].origin==2 and s.sites[n].stock==last[n],kept[n])
	# The people run out of the doors one after the other, and in the end
	# they lie dead on the island.
	assert(s.strays.size()>20 and s.strays.any(func(one):return one.since>s.tick))
	assert(s.strays.all(func(one):return one.path.size()>one.flight and one.origin==2))
	var number:int=s.strays.size()
	copy(town)
	var seen:=0
	for i in 1500:
		town.advance()
		if i%250==0:copy(town)
		seen=maxi(seen,s.get("graves",[]).filter(func(body):return body.has("trade")).size())
		if not s.has("strays"):break
	assert(not s.has("strays") and seen==number)
	assert(s.graves.any(func(body):return body.trade=="") or s.graves.any(func(body):return body.trade!=""))
	# From now on the Hall works like any other of ours.
	assert(home in G.hubs(s) and town.linked.has(town.front(home)))
	assert(until(town,func():return not s.sites[home].family.is_empty(),1000))

# An opponent in the Hall of the player.
func fallen() -> void:
	var both:=Forts.setup(0,6)
	var town=both[0]
	var enemy=both[1]
	var well:=raise(town,"well",G.HOME,{"water":2})
	town.update_borders()
	enemy_ready(enemy,town)
	for g in town.s.guards:War.Clash.slay(town,g)
	strike(enemy,town,G.HOME)
	assert(until(town,func():return town.s.has("lost")))
	assert(enemy.s.landings==[G.HOME] and enemy.s.sites[well].origin==0)
	assert(town.s.sites.size()==1 and town.s.sites[G.HOME].taken and not town.s.roads and not town.territory)
	assert(town.s.strays and not town.s.get("burns",{}).has(G.HOME) and town.winner()=="Your Hall fell")
	var twin=copy(town)
	for i in 400:
		town.advance()
		twin.advance()
	assert(town.rivals[0].s.sites.keys()==twin.rivals[0].s.sites.keys() and town.s.graves==twin.s.graves)
	copy(town)
	var bad:Dictionary=Disk.new().prepare({"version":Disk.VERSION,"state":town.s,"center":Vector2.ZERO,"zoom":1.}).state.duplicate(true)
	bad.sites[G.HOME].erase("taken")
	assert(not Disk.new().valid({"version":Disk.VERSION,"state":bad,"center":Vector2.ZERO,"zoom":1.}))

# A Hall that is not the founding one changes hands, and its town lives on.
func colony() -> void:
	var both:=Forts.setup(1,6)
	var town=both[0]
	var enemy=both[1]
	var spot:=-1
	var near:=G.within(both[3],14)
	near.sort_custom(func(a,b):return G.hops(a,both[3])<G.hops(b,both[3]))
	for n in near:
		if town.found_hall(n)=="":
			spot=n
			break
	assert(spot>=0)
	town.update_borders()
	enemy_ready(enemy,town)
	for g in Watch.roster(town.s,spot):War.Clash.slay(town,g)
	var goods:int=town.s.sites[spot].stock.board
	strike(enemy,town,spot)
	assert(until(town,func():return enemy.s.sites.has(spot)))
	assert(enemy.s.landings==[spot] and not town.s.has("landings") and not town.s.has("lost"))
	assert(enemy.s.sites[spot].stock.board>=goods-3 and enemy.s.sites[spot].origin==0 and town.s.sites.has(G.HOME))
	copy(town)
	for i in 400:town.advance()
	copy(town)

# What a house sent off before it was taken arrives all the same, a tool too.
func underway() -> void:
	for load in [["saw","board"],["smith","kit/axe"]]:
		var town=Forts.setup(6,0)[0]
		var s:Dictionary=town.s
		var site:=raise(town,load[0],G.HOME,{load[1]:1},func(n):return G.hops(n,G.HOME)>5)
		var axes:int=s.equipment.axe
		# A flag half way, so that part of the road stays when the house goes.
		var half:=4
		assert(town.add_flag(town.route(site,G.HOME)[half])=="",load[0])
		var key:int=town.set_out(site,load[1])
		assert(key>=0,load[0])
		assert(until(town,func():return s.freight[key].cursor>=half),load[0])
		var passed:Dictionary=town.cede([site])
		assert(passed.keys()==[site] and not s.sites.has(site) and s.freight[key].from==G.HOME)
		copy(town)
		assert(until(town,func():return not s.freight.has(key)))
		assert(s.carriers.any(func(p):return p.has("receipt") and p.receipt.loads.any(func(item):return item.order==key)))
		if load[1]=="kit/axe":assert(s.equipment.axe==axes+1)
		copy(town)

# However much falls to us at once, the report stays short enough to save.
func long_report() -> void:
	var town=Forts.setup(6,0)[0]
	var s:Dictionary=town.s
	Research.bring(town)
	var won:=[]
	for kind in ["forester","store","academy","forester","well","tanner","mill","hunter","butcher"]:won.append(raise(town,kind,G.HOME))
	town.won(won)
	var words:String=s.reports[0].message
	assert(words.begins_with("9 buildings on the new land are yours: ") and " more. A road is all they need." in words,words)
	assert(words.length()<=Town.Reports.Longest and "academy" in words)
	town.won(won.slice(0,1))
	assert(s.reports[0].message=="1 building on the new land is yours: forester’s hut. A road is all it needs.",s.reports[0].message)
	Town.Reports.record(s,"Watch",G.HOME,"a".repeat(400))
	copy(town)

# What only its builders can do goes on in a house that was taken.
func foreign_houses() -> void:
	var both:=Forts.setup(6,0)
	var town=both[0]
	var s:Dictionary=town.s
	Research.bring(town)
	# A pier works faster beside a hall of tides, in this town as well.
	var before:float=town.rate("pier")
	var tides:=raise(town,"well",G.HOME)
	s.sites[tides].merge({"kind":"tidehall","origin":2},true)
	town.reindex()
	assert(town.connected(tides) and is_equal_approx(town.rate("pier"),before*1.25))
	assert(town.site_issue(tides,"tidehall")=="This landmark belongs to another community")
	# An academy teaches everything we know of, and what its builders know.
	assert(Research.study(town,"turf")!="")
	var school:=raise(town,"academy",G.HOME)
	assert(Research.columns(s)==range(6) and Research.study(town,"turf")!="")
	var second:=raise(town,"well",G.HOME)
	s.sites[second].merge({"kind":"academy","origin":2},true)
	town.reindex()
	assert(Research.columns(s)==range(6)+[8] and Research.study(town,"turf")=="")
	assert(Research.lesson(s,second)=="turf" and not Research.lesson(s,school) and not Research.wanted(town,school) and Research.wanted(town,second))
	assert("Fjord" in Research.status(town,school))
	copy(town)
	Research.learn(town,"turf")
	assert(not Research.price(s,"post").has("stone"))
	# With concrete, both hold: each building has the price of all we know.
	Research.learn(town,"concrete")
	assert(not Research.price(s,"post").has("stone") and Research.price(s,"citadel").stone<Town.Book.COST.citadel.stone)
	s.research.erase("study")
	assert(Research.study(town,"furs")=="")
	town.raze(second)
	assert(not Research.subject(s) and Research.study(town,"furs")!="" and 8 in Research.columns(s))
	copy(town)
	# A drill hall trains soldiers of the people who built it.
	var drill:=raise(town,"barracks",G.HOME,Town.Book.outfit({}))
	s.sites[drill].origin=2
	var there:int=s.guards.size()
	assert(until(town,func():return s.sites[drill].output>0,3000))
	var g:Dictionary=s.guards.filter(func(one):return one.get("origin",0)==2).front()
	assert(g.has("resident") and s.people.has(g.resident) and s.guards.size()==there+1)
	assert(Watch.identity(s,g)==g.resident and Watch.full_name(s,g))
	copy(town)

# Who finds no way home lies where they drop.
func exhausted() -> void:
	var both:=Forts.setup(1,1)
	var town=both[0]
	var p:Dictionary=town.s.people.values().filter(func(one):return one.phase=="idle").front()
	var spot:=-1
	for n in town.open_land:
		if G.hops(n,G.HOME)>4 and town.open_land.has(n+1) and not town.s.roads.has(n+1):
			spot=n
			break
	town.Residents.leave(town.s,p,"back",[spot,spot+1])
	p.perish=true
	town.Residents.Withdrawal.remember(p,town.sections.owner)
	assert(until(town,func():return not town.s.people.has(p.id),60))
	var body:Dictionary=town.s.graves.back()
	assert(body.cell==spot+1 and body.trade==p.trade and body.face==p.id and body.origin==0)
	copy(town)
