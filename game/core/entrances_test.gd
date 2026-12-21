extends SceneTree

const Town=preload("voyage.gd")
const G=Town.G
const Doors=Town.Entrances
const Slot=preload("../storage/saves.gd")

func check(town, all_connected:=true) -> void:
	var s: Dictionary=town.s
	assert(Doors.valid(s))
	for site in s.sites:
		var flag:int=town.front(site)
		assert(s.markers.has(flag))
		assert(town.sections.ends.get(site,[]).size()==1)
		for d in G.STEPS:
			var opened: bool=town.sections.owner.has(G.edge(site,site+d))
			assert(opened==(site+d==flag))
		if all_connected:
			assert(town.connected(site))
			if site==G.HOME:continue
			var road:Array=town.route(site,G.HOME)
			assert(road[1]==flag and road[-2]==town.front(G.HOME))
			for n in road.slice(1,-1):assert(s.roads.has(n))

func openings() -> void:
	var town:=Town.new()
	for seed_value in [9,104,144,9658]:
		for mode in ["village","shore","race"]:
			town.begin(seed_value,mode)
			check(town)
			if town.rival:check(town.rival)
	for i in town.Lanterns.PORTS.size():
		town.Lanterns.start(town,i,0)
		check(town)

func choose(side: int, auto_road: bool) -> void:
	var town:=Town.new()
	town.begin(144,"shore")
	# Flags never touch, so the well needs a plot with room for a door
	# flag and a road on all six sides: south-east of the shore street.
	var site:=G.at(4,6)
	var flag:=site+side
	var s:=town.s
	s.sites[G.HOME].stock=Town.Book.COST.well.duplicate()
	var before:=hash(s)
	var route:=Doors.plan(town,site,auto_road,side)
	assert(route.size()>=2 and route[1]==flag and hash(s)==before)
	assert(town.build(site,"well",auto_road,side)=="")
	assert(s.markers.has(flag) and town.front(site)==flag)
	assert(town.connected(site)==auto_road)
	check(town,auto_road)
	if not auto_road:
		var plan:=town.plan_road(site,G.HOME)
		assert(plan[1]==flag and plan[-2]==town.front(G.HOME))
		assert(town.pave(site,G.HOME)=="")
	check(town)
	# Only neighbours a point apart from every flag may take one.
	var temporary:=[]
	for d in G.STEPS:
		if d==side or s.markers.has(site+d) or town.flag_issue(site+d)!="": continue
		assert(town.add_flag(site+d)=="")
		temporary.append(site+d)
	assert(temporary.size()>=1)
	check(town)
	for marker in temporary:assert(town.remove_road(marker,true)=="")
	assert(town.remove_road(flag,true)=="")
	assert(town.front(site)==flag and not town.connected(site) and not s.roads.has(flag))
	assert(town.sections.ends.get(site,[]).is_empty())
	assert(town.can_build(flag,"house",false).contains("entrance"))
	assert(town.pave(G.HOME,site)=="")
	check(town)
	var built:=false
	for i in 2000:
		town.advance()
		for p in s.people.values():
			if p.path.size()<2:continue
			assert(site not in p.path.slice(1,-1) and G.HOME not in p.path.slice(1,-1))
			if p.path.back()==site:assert(p.path[-2]==flag)
			if p.path.front()==site:assert(p.path[1]==flag)
		if s.sites[site].ready:
			built=true
			break
	assert(built)
	check(town)
	assert(Slot.new().valid({"version":Slot.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}))

func _init() -> void:
	openings()
	for side in G.STEPS:
		assert(Doors.turn(Doors.turn(side,1),-1)==side)
		for automatic in [false,true]:choose(side,automatic)
	var town:=Town.new()
	town.begin(144,"village")
	var hall:=town.front(G.HOME)
	# The points around the Hall are its door, its wings or touch a flag.
	# Place the extra flag on the nearest point that takes one.
	var spare:=-1
	for n in G.near(G.HOME,3.):
		if town.flag_issue(n)=="" and (spare<0 or G.hops(n,G.HOME)<G.hops(spare,G.HOME) or (G.hops(n,G.HOME)==G.hops(spare,G.HOME) and n<spare)):spare=n
	assert(spare>=0 and town.add_flag(spare)=="")
	check(town)
	assert(town.remove_road(hall)=="")
	assert(not town.connected(town.of_kind("terrace")))
	assert(not town.can_build(hall,"house").is_empty())
	# The terrace door is boxed in by streets whose junctions need flags,
	# so lead a road from the main street flag that serves the terrace back
	# to the Hall's dormant door.
	assert(town.pave(G.at(2,1),G.HOME)=="")
	assert(town.connected(town.of_kind("terrace")))
	check(town,false)
	print("PASS one flag per building for every opening, twelve planned wells, six orientations, dormant doors and reconnection")
	quit()
