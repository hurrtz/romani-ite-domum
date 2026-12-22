extends SceneTree

const Sim = preload("voyage.gd")
const G = preload("grid.gd")
const Modest = preload("../tests/modest.gd")

# Settlers II site rules hold in every mode and the prepared village
# differs per seed, so each order takes a legal plot near the spot the
# old layout used, with an automatic road. Workshops fill the smallest
# plot that fits; the lighthouse plot is kept free until its turn.
var reserved:={}
# Settlers II farms sow within two points: keep that ground for them.
var fields_for:={}
var beacon:=-1

# Does the automatic street of this order keep off the lighthouse plot?
func clear(town,cell:int,kind:String) -> bool:
	return beacon<0 or beacon not in Sim.Entrances.plan(town,cell,true,Sim.Entrances.AUTO,kind)

func plot(town,kind:String,x:int,y:int) -> int:
	var goal:=G.at(x,y)
	# A building beside a field point would stop it being sown.
	var cells:Array=town.open_land.keys().filter(func(cell):return not reserved.has(cell) and not fields_for.has(cell) and not G.FAN.any(func(d):return fields_for.has(cell+d)))
	# Fill the smallest plot that fits so larger ones stay open.
	var room:={}
	for cell in cells:room[cell]=[town.capacity(cell),G.hops(cell,goal),cell]
	cells.sort_custom(func(a,b):return room[a]<room[b])
	for cell in cells:
		if town.can_build(cell,kind)=="" and clear(town,cell,kind):
			if kind=="farm" and sowable(town,cell)<3:continue
			if kind=="pier" and not town.Fishery.any(town.s,cell):continue
			# A grain field sown beside a coastal plot takes its room.
			if kind=="wharf" and town.s.sites.keys().any(func(c):return town.s.sites[c].kind=="farm" and G.hops(c,cell)<=3):continue
			return cell
	return -1

func place(town,kind:String,x:int,y:int) -> int:
	var cell:=plot(town,kind,x,y)
	for i in 3:
		if cell>=0:break
		if not expand(town):break
		cell=plot(town,kind,x,y)
	assert(cell>=0,"No plot for "+kind)
	var why:String=town.build(cell,kind)
	assert(why=="","%s %s" % [kind,why])
	if kind=="farm":
		for ring in Sim.Trails.rings(cell,2):
			for n in ring:
				if town.Fields.sowable(town,n):fields_for[n]=true
	return cell

func sowable(town,cell:int) -> int:
	var count:=0
	for ring in Sim.Trails.rings(cell,2):
		for n in ring:
			if n not in town.s.sites and G.hops(n,cell)==2 and town.Fields.sowable(town,n):count+=1
	return count

# Under Settlers II spacing the starting claim holds only a few medium
# plots. Raise a watch post, or a picket where only a small plot fits,
# on the legal plot that claims the most new medium ground, and wait
# until it is manned so the territory grows.
func expand(town) -> bool:
	var best:=-1
	var kind:=""
	var gain:=0
	for option in ["post","picket"]:
		var reach:float=Sim.Garrison.radius(option,Sim.Book.GARRISONS[option].capacity)
		for cell in town.open_land:
			if town.can_build(cell,option)!="" or not clear(town,cell,option):continue
			var room:=0
			for n in G.near(cell,reach):
				if not town.territory.has(n) and Sim.Lots.capacity(town.s,n)>=Sim.Blueprint.Size.MEDIUM:room+=1
			if room>gain or (room==gain and room>0 and cell<best and kind==option):
				best=cell
				gain=room
				kind=option
	if best<0:return false
	assert(town.build(best,kind)=="")
	# Without a barracks the four founding guards are all there is. Arm
	# Hall helpers for each new post, as a landing does.
	for i in Sim.Book.GARRISONS[kind].capacity:
		var helper:int=town.s.people.values().filter(func(p):return p.phase=="idle" and p.trade=="").front().id
		Sim.Garrison.recruit(town.s,G.HOME)
		Sim.Residents.watch(town.s,town.s.guards.back(),helper)
	var before:int=town.territory.size()
	var staff:int=Sim.Book.GARRISONS[kind].capacity
	for i in 4000:
		town.advance()
		if Sim.Garrison.roster(town.s,best).size()>=staff:break
	assert(town.territory.size()>before,str([kind,G.offset(best),Sim.Garrison.roster(town.s,best)]))
	return true

func timber() -> void:
	for culture in preload("res://core/communities.gd").NAMES.size():
		var town:=Sim.new()
		town.begin(144,"shore",culture,{"size":1,"resources":0,"supplies":0})
		Modest.shrink(town,true)
		# Planks and stones for the first four buildings and nothing else.
		assert(town.s.sites[G.HOME].stock=={"board":8,"stone":2} and not town.s.has("shells"))
		var forester:=-1
		for order in [[-3,0,"lodge"],[-4,1,"forester"],[0,-3,"quarry"],[-2,2,"saw"]]:
			var cell:=place(town,order[2],order[0],order[1])
			if order[2]=="forester":forester=cell
		var kept:=false
		for tick in 3600:
			town.advance()
			kept=kept or town.s.has("emergency")
			# With so little timber the woodcutter and the sawmill come first.
			if not (town.s.sites[town.of_kind("lodge")].ready and town.s.sites[town.of_kind("saw")].ready):
				assert(not town.s.sites[forester].ready)
			if town.s.made.get("board",0)>0 and town.s.sites[forester].ready:break
		assert(kept and town.s.made.get("board",0)>=1 and town.s.made.log>=1)
		assert(town.s.sites[forester].ready and not town.s.has("shells"))

func _init() -> void:
	timber()
	# Seeds 9, 5027 and the 2109 shore leave almost no medium plot within
	# reach of the first claim under Settlers II rules; 24 and 29 are
	# roomier islands.
	for scenario in [[144,"village"],[24,"village"],[29,"village"],[144,"shore"],[24,"shore"],[144,"race"]]:
		var world_seed: int = scenario[0]
		var town := Sim.new()
		fields_for={}
		town.begin(world_seed,scenario[1])
		# Keep the prepared farm's meadow for its grain fields.
		for cell in town.s.sites:
			if town.s.sites[cell].kind!="farm":continue
			for ring in Sim.Trails.rings(cell,2):
				for n in ring:
					if town.Fields.sowable(town,n):fields_for[n]=true
		if town.s.mode == "shore":
			# The shore starts with the Hall and the main street.
			place(town,"lodge",-3,0)
			place(town,"quarry",0,-3)
			assert(town.next_kind()=="forester" and town.current_hint().contains("replant"))
			place(town,"forester",-4,1)
			assert(town.next_kind()=="saw")
			place(town,"farm",3,3)
			place(town,"pier",5,1)
		# Keep a seaside plot and its neighbours for the lighthouse.
		reserved={}
		beacon=-1
		beacon=plot(town,"wharf",0,0)
		assert(beacon>=0)
		reserved[beacon]=true
		for d in G.STEPS:reserved[beacon+d]=true
		var well:=-1
		# Coastal plots are scarce, so the quay follows the sawmill, whose
		# planks pay for any watch post the settlement needs.
		for order in [[-2,2,"saw"],[4,2,"wharf"],[0,3,"mill"],[0,2,"oven"],[-2,0,"fold"],[1,4,"loom"],[2,2,"well"]]:
			var cell:=place(town,order[2],order[0],order[1])
			if order[2]=="well":well=cell
		assert(town.build(G.at(4, -1), "light") != "")
		assert(Sim.Lots.seaside(town.s,beacon) and town.capacity(beacon)>=Sim.Blueprint.Size.MEDIUM,str([Sim.Lots.seaside(town.s,beacon),town.capacity(beacon),beacon,town.s.get("fields",{}).keys(),town.s.land.get(beacon)]))
		beacon=-1
		for i in range(18000):
			town.advance()
			if town.s.orders >= 3 and town.of_kind("light") < 0:
				var found := false
				for attempt in 3:
					for cell in town.open_land.keys():
						if town.build(cell, "light") == "":
							found = true
							break
					if found:break
					# A free stretch of coast may lie beyond the claim.
					if not expand(town):break
				assert(found)
			if town.s.ribbon:
				break
		assert(town.s.ribbon, "Chapter %d, orders %d, made %s" % [town.s.chapter, town.s.orders, town.s.made])
		assert(town.s.last_sailing > 0 and town.s.last_sailing <= town.s.tick)
		assert(not town.s.has("shells"))
		if town.s.mode == "race":
			assert(town.winner() == "You won",str([town.s.finished_tick,town.rival.s.get("finished_tick",-1)]))
		assert(town.s.deliveries > 100)
		print("%s charter %d completed in %.1f s with %d deliveries" % [town.s.mode,world_seed, town.s.tick * Sim.STEP, town.s.deliveries])
		# A lean settlement may have spent its planks on the beacon.
		for i in 2400:
			if town.available(G.HOME,"board")>=4:break
			town.advance()
		var before:=town.amount(G.HOME,"board")
		var cloth:=town.amount(G.HOME,"cloth")
		assert(town.barter("cloth")=="")
		assert(town.amount(G.HOME,"board")==before-4 and town.amount(G.HOME,"cloth")==cloth+1)
		assert(town.retire(G.HOME) != "")
		var wells:=town.count("well")
		assert(town.retire(well) == "")
		for i in range(1800):
			town.advance()
			if not town.s.sites.has(well): break
		assert(town.count("well") == wells-1)
		assert(town.s.carriers.size() == town.sections.lines.size())
	print("PASS charter completion, imports and salvage")
	quit()
