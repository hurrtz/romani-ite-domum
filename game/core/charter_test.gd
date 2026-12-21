extends SceneTree

const Sim = preload("voyage.gd")
const G = preload("grid.gd")

# Settlers II site rules hold in every mode and the prepared village
# differs per seed, so each order takes a legal plot near the spot the
# old layout used, with an automatic road. Workshops fill the smallest
# plot that fits; the lighthouse plot is kept free until its turn.
var reserved:={}
var beacon:=-1

# Does the automatic street of this order keep off the lighthouse plot?
func clear(town,cell:int,kind:String) -> bool:
	return beacon<0 or beacon not in Sim.Entrances.plan(town,cell,true,Sim.Entrances.AUTO,kind)

func plot(town,kind:String,x:int,y:int) -> int:
	var goal:=G.at(x,y)
	var cells:Array=town.open_land.keys().filter(func(cell):return not reserved.has(cell))
	# Fill the smallest plot that fits so larger ones stay open.
	var room:={}
	for cell in cells:room[cell]=[town.capacity(cell),G.hops(cell,goal),cell]
	cells.sort_custom(func(a,b):return room[a]<room[b])
	for cell in cells:
		if town.can_build(cell,kind)=="" and clear(town,cell,kind):return cell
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
	return cell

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
		assert(town.s.sites[G.HOME].stock.is_empty() and not town.s.has("shells"))
		var forester:=-1
		for order in [[-3,0,"lodge"],[-4,1,"forester"],[0,-3,"quarry"],[-2,2,"saw"]]:
			var cell:=place(town,order[2],order[0],order[1])
			if order[2]=="forester":forester=cell
		for tick in 3600:
			town.advance()
			if town.s.made.get("board",0)>0:break
		assert(town.s.made.get("board",0)==2 and town.s.made.log>=5 and town.s.made.stone>=1)
		assert(town.s.sites[forester].ready and not town.s.has("shells"))

func _init() -> void:
	timber()
	# Seeds 9, 5027 and the 2109 shore leave almost no medium plot within
	# reach of the first claim under Settlers II rules; 24 and 29 are
	# roomier islands.
	for scenario in [[144,"village"],[24,"village"],[29,"village"],[144,"shore"],[24,"shore"],[144,"race"]]:
		var world_seed: int = scenario[0]
		var town := Sim.new()
		town.begin(world_seed,scenario[1])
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
		assert(Sim.Lots.seaside(town.s,beacon) and town.capacity(beacon)>=Sim.Blueprint.Size.MEDIUM)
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
		var wq:int=town.of_kind("wharf")
		var dbg:=[town.s.mode,world_seed]
		dbg+=[town.total_stock().get("stone",0),town.amount(G.HOME,"stone")]
		for c in town.s.sites:
			var sb:Dictionary=town.s.sites[c]
			if sb.kind=="quarry" or sb.stock.get("stone",0)>0 or (not sb.ready and town.missing(c).has("stone")):dbg.append([sb.kind,G.offset(c),sb.ready,sb.stock,town.status(c) if sb.ready else "site",sb.get("crew",[]).size()])
		var flagged:=0
		for q in town.s.freight.values():
			if q.good=="stone":
				flagged+=1
				var at:int=q.path[q.cursor]
				var nxt:int=q.path[q.cursor+1]
				var lane:int=town.sections.owner.get(G.edge(at,nxt),-1)
				var ld:Dictionary=town.s.carriers[lane] if lane>=0 else {}
				if flagged==1 and lane>=0:
					var line:Array=town.sections.lines[lane]
					var far:int=line.back() if line.front()==at else line.front()
					var there:=[]
					for q2 in town.s.freight.values():
						if q2.has("slot") and q2.path[q2.cursor]==far:there.append([q2.good,G.offset(q2.path[q2.cursor+1]),G.offset(q2.to),q2.runner])
					dbg.append(["lane",line.map(func(c):return G.offset(c)),"far",G.offset(far),"marker",town.s.markers.has(far),"site",town.s.sites.has(far),"carrier",town.s.people[ld.crew[0]].phase if ld.crew else "none",ld.get("forward"),ld.get("position"),ld.get("wait"),"at far",there])
				dbg.append([G.offset(at),G.offset(nxt),q.cursor,q.path.size(),q.runner,q.aboard,q.get("slot",-9),lane,ld.get("crew",[]),ld.get("boat",false),ld.get("job",-2),town.s.markers.has(at)])
		dbg.append(["stone freight",flagged])
		if wq>=0:dbg+=[town.s.sites[wq].ready,town.s.sites[wq].stock,town.missing(wq),town.connected(wq),town.s.sites[wq].get("crew",[]),town.s.sites[wq].get("vacancy",""),town.s.sites[wq].get("paused",false)]
		assert(town.s.ribbon, "Chapter %d, orders %d, made %s %s" % [town.s.chapter, town.s.orders, town.s.made,dbg])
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
