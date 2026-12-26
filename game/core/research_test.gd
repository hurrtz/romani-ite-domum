extends SceneTree

# The academy: what a study costs and takes, what the campaign opens, and
# what each discovery changes, always beside the same island without it.
const Town=preload("voyage.gd")
const Research=preload("research.gd")
const Climate=Town.Climate
const Clash=preload("clash.gd")
const Skirmish=preload("skirmish.gd")
const Shift=preload("../tests/shift.gd")
const Crews=preload("../tests/crews.gd")
const Disk=preload("../storage/saves.gd")
const G=Town.G
const Book=Town.Book
const NONE:=[0,0,0,0,0,0]

func valid(state:Dictionary) -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":state,"center":Vector2.ZERO,"zoom":1.})

func town(made:=[],culture:=0,open:=[],options:={}):
	var sim:=Town.new()
	sim.begin_free(144,"village",culture,Town.Options.STANDARD.merged(options))
	Research.bring(sim,open)
	for id in made:Research.learn(sim,id)
	assert(valid(sim.s),str(made))
	return sim

func _init() -> void:
	tree()
	opening()
	record()
	study()
	switching()
	salvage()
	roads()
	saddles()
	building()
	garrisons()
	shields()
	warmth()
	orders()
	print("PASS the tree, the price of knowledge, one study at a time, what the campaign opens, ten discoveries beside an island without them, and refused records")
	quit()

func tree() -> void:
	for culture in 5:
		var seen:=[]
		for ids in Research.tree(culture):
			assert(ids.size() in [0,Research.BRANCH])
			for id in ids:
				var page:Dictionary=Research.PAGES[id]
				for other in page.get("after",[]):assert(other in seen,id)
				assert(id not in seen and Book.GOODS.has(page["with"]) and page["with"]!=Research.PARCHMENT and page.deed.ends_with("."))
				seen.append(id)
		assert(seen.size()==Research.size(culture))
	assert(range(5).all(func(people):return Research.size(people)==30))
	var s:Dictionary=town().s
	var minutes:=0
	var loads:=0
	for n in 30:
		s.research.made.resize(n)
		minutes+=Research.ticks(s)/Research.MINUTE
		loads+=Research.loads(s)
		if n in [5,9,14,19,29]:assert([minutes,loads]=={5:[66,33],9:[150,75],14:[300,150],19:[500,250],29:[1050,525]}[n],str([n,minutes,loads]))

# Free Play studies what the campaign has opened; everybody else all of it.
func opening() -> void:
	var s:Dictionary=town([],0,NONE).s
	assert(Research.choices(s)==[] and not Research.offered(s,"salvage"))
	s=town([],0,[2,0,0,0,0,0]).s
	assert(Research.choices(s)==["salvage"] and Research.offered(s,"roadbed") and not Research.offered(s,"saddles"))
	assert(Research.counted([2,0,0,0,0,5],0)==7 and Research.counted([2,5,5,5,5,5],1)==27)
	assert(Research.choices(town().s)==["salvage","nursery","marks","manure","signals","concrete","paving"] and Research.choices(town([],2).s)==["salvage","nursery","marks","manure","signals","turf","furs"])
	assert(Research.unlock(s) and Research.choices(s)==["salvage","nursery","marks","manure","signals","concrete","paving"] and not Research.unlock(s))
	# For nobody: no academy, for the opponents neither.
	for off in [0,1]:
		var sim:=Town.new()
		sim.begin_free(144,"battle",0,Town.Options.STANDARD.merged({"research":1} if off else {}),[{"level":2,"culture":2}])
		Research.bring(sim,NONE)
		assert(Research.on(sim.s)!=bool(off) and Research.on(sim.rivals[0].s)!=bool(off))
		assert(sim.can_build(G.at(-5,-1),Research.KIND)!="" if off else not sim.rivals[0].s.research.has("open"))
	# The letter of a chapter opens the first option, each wish one more, the
	# gate all of them and the people's own.
	var sim:=Town.new()
	sim.Lanterns.start(sim,0,0)
	Research.bring(sim,NONE)
	s=sim.s
	assert(Research.choices(s)==["salvage"] and valid(s))
	sim.notices.clear()
	s.chapter=3
	Research.advance(sim)
	assert(Research.opened(s,0)==3 and not Research.offered(s,"switchbacks") and Research.opened(s,Research.OWN)==0)
	assert(sim.notices.size()==1 and sim.notices[0].text=="Open for study from now on: Roadbed, Pack saddles.",str(sim.notices))
	Research.advance(sim)
	assert(sim.notices.size()==1)
	s.campaign.done=1
	Research.advance(sim)
	assert(Research.opened(s,0)==5 and Research.offered(s,"paving") and "Ordered roads" in sim.notices[1].text)

func record() -> void:
	var plain:=Town.new()
	plain.begin_free(144,"village",0,Town.Options.STANDARD)
	assert(not plain.s.has("research") and valid(plain.s) and plain.can_build(G.at(-5,-1),Research.KIND)!="")
	var good:Dictionary=town(["salvage","roadbed"],0,[3,0,0,0,0,5]).s
	good.research.study="concrete"
	good.research.begun={"concrete":{"share":.25,"paid":2}}
	assert(valid(good))
	for change in [{"made":["roadbed"]},{"made":["salvage","salvage"]},{"made":["mead"]},{"made":{}},{"open":[1,2]},{"open":[6,0,0,0,0,0]},
		{"open":[1.,0,0,0,0,0]},{"study":"salvage"},{"study":"hypocaust"},{"study":"tortoise"},{"study":3},{"told":1},{"more":1},
		{"begun":{}},{"begun":{"concrete":{"share":1.,"paid":2}}},{"begun":{"concrete":{"share":.2,"paid":0}}},{"begun":{"salvage":{"share":.2,"paid":1}}}]:
		var state:Dictionary=good.duplicate(true)
		state.research.merge(change,true)
		assert(not valid(state),str(change))
	for sites in 2:
		var state:Dictionary=good.duplicate(true)
		state.sites[G.HOME].price={"stone":1}
		assert(not valid(state))
	var copy:=Town.new()
	copy.restore(bytes_to_var(var_to_bytes(good)))
	assert(copy.s.research==good.research)

# A working academy on the nearest plot, with plenty in the Hall.
func academy(sim) -> int:
	var cell:=-1
	for n in sim.open_land:
		if sim.can_build(n,Research.KIND)=="" and Shift.reach(sim,n) and (cell<0 or G.hops(n,G.HOME)<G.hops(cell,G.HOME)):cell=n
	assert(sim.build(cell,Research.KIND)=="")
	assert(sim.can_build(cell+5,Research.KIND)!="")
	var b:Dictionary=sim.s.sites[cell]
	for good in ["board","stone","leather","harness","glass"]:sim.s.sites[G.HOME].stock[good]=60
	assert(Shift.until(sim,func():return b.ready and sim.Assignments.ready(b),9000))
	return cell

func study() -> void:
	var sim=town()
	var s:Dictionary=sim.s
	var cell:=academy(sim)
	var b:Dictionary=s.sites[cell]
	assert(sim.status(cell)=="Choose what to study" and sim.missing(cell)=={} and sim.wanted(cell)=={})
	assert(Research.study(sim,"roadbed")=="This needs Salvage first" and Research.study(sim,"mead")!="")
	assert(Research.study(sim,"salvage")=="")
	assert(Research.bill(s,"salvage")=={"leather":2,"board":1} and sim.wanted(cell)=={"leather":2,"board":1})
	var held:int=sim.total_stock().leather
	assert(Shift.until(sim,func():return Research.paid(s,"salvage")==1,2000))
	assert(valid(s))
	var from:int=s.tick
	assert(Shift.until(sim,func():return "salvage" in s.research.made,3000))
	# With the goods at hand it takes six minutes and not a tick more.
	assert(absi(s.tick-from-6*Research.MINUTE)<=3,str(s.tick-from))
	assert(sim.total_stock().leather==held-2 and b.output==1 and not s.research.has("begun") and not s.research.has("study"))
	assert(s.reports.any(func(note):return note.message.begins_with("Salvage: ")) if s.has("reports") else true)
	assert(sim.wanted(cell)=={} and Research.study(sim,"salvage")=="This is known already")
	# The next one takes longer and more, whichever it is.
	assert(Research.ticks(s)==8*Research.MINUTE and Research.bill(s,"concrete")=={"leather":2,"stone":2})
	assert(valid(s))
	# Knowledge stays when the academy goes, and there is room for a new one.
	assert(sim.retire(cell)=="" and Research.has(s,"salvage") and valid(s))

# Turning to something else loses nothing.
func switching() -> void:
	var sim=town()
	var s:Dictionary=sim.s
	var cell:=academy(sim)
	assert(Research.study(sim,"salvage")=="")
	assert(Shift.until(sim,func():return Research.done(s,"salvage")>.4,4000))
	var share:=Research.done(s,"salvage")
	assert(Research.study(sim,"concrete")=="" and valid(s))
	assert(Shift.until(sim,func():return Research.done(s,"concrete")>.1,4000))
	assert(Research.done(s,"salvage")==share and valid(s))
	assert(Research.study(sim,"")=="" and sim.status(cell)=="Choose what to study")
	Shift.until(sim,func():return false,50)
	assert(Research.study(sim,"salvage")=="")
	assert(Shift.until(sim,func():return Research.has(s,"salvage"),3000))
	assert(Research.done(s,"concrete")>.1 and Research.paid(s,"concrete")==1)
	# Without parchment the scholar waits, and says so.
	s.sites[G.HOME].stock.leather=0
	assert(Research.study(sim,"concrete")=="")
	Shift.until(sim,func():return s.sites[cell].stock.get("leather",0)==0 and Research.paid(s,"concrete")>floori(Research.done(s,"concrete")*4.),10)
	var stuck:=Shift.until(sim,func():return sim.status(cell)=="Needs leather",9000)
	assert(stuck or Research.has(s,"concrete"))

func salvage() -> void:
	var piles:=[]
	for made in [[],["salvage"]]:
		var sim=town(made)
		var s:Dictionary=sim.s
		var cell:=-1
		for n in sim.open_land:
			if sim.can_build(n,"mill",false)=="" and Shift.reach(sim,n):
				cell=n
				break
		assert(sim.build(cell,"mill")=="")
		var flag:int=sim.front(cell)
		var bare:int=s.freight.size()
		# A site gives back what was delivered, as always.
		sim.put(cell,"mill",true,false,flag-cell)
		sim.reindex()
		var before:Dictionary=sim.total_stock()
		assert(sim.retire(cell)=="")
		var after:Dictionary=sim.total_stock()
		piles.append(after.get("board",0)-before.get("board",0)+after.get("stone",0)-before.get("stone",0))
		if made:
			var there:Array=s.freight.values().filter(func(q):return q.has("slot") and q.path[q.cursor]==flag)
			assert(there.size()==piles[1] and there.all(func(q):return q.to!=cell),str(there))
		assert(valid(s))
		assert(Shift.until(sim,func():return not s.freight.values().any(func(q):return q.path[q.cursor]==flag),6000))
		assert(valid(s))
	assert(piles==[0,Book.COST.mill.board/2+Book.COST.mill.stone/2],str(piles))

func roads() -> void:
	# Six of ten parts of the time are enough for a wide road, and after four
	# such stretches for stone.
	for made in [[],["salvage","roadbed"]]:
		var sim=town(made)
		var lane:Dictionary=sim.s.carriers[0]
		var Use=sim.Relay.Use
		for round in 4:
			for i in Use.WINDOW:Use.sample(sim,lane,i<Use.WINDOW*.65)
		var key:=G.edge(lane.line[0],lane.line[1])
		assert(sim.s.fortified.has(key)==(made!=[]) and sim.s.paving.has(key)==(made!=[]))
	# A slope costs half as much, the flat and paving stay as they were.
	var s:Dictionary=town().s
	var a:int=G.HOME+3
	s.rise=s.rise.duplicate()
	s.rise[a]=0
	s.rise[a+1]=10
	assert(G.tempo(s,[a,a+1])==20. and G.tempo(s,[a,a+1],false,true)==15. and G.tempo(s,[a,a+1],true,true)==10.)
	s.paving[G.edge(a,a+1)]=true
	assert(is_equal_approx(G.tempo(s,[a,a+1],false,true),10.))

# Eight loads at a flag and one donkey: two leave at once, or three. One of
# them hangs from the pack saddle, the others are the usual pair.
func saddles() -> void:
	var most:=[]
	for made in [[],["salvage","roadbed","saddles"]]:
		var sim:=Town.new()
		sim.begin(144,"shore")
		Research.bring(sim)
		for id in made:Research.learn(sim,id)
		var s:Dictionary=sim.s
		var source:=G.at(-7,-6)
		var first:=G.at(-6,-5)
		var next:=G.at(-2,-1)
		assert(sim.pave(G.at(0,1),next)=="" and sim.pave(next,first)=="")
		s.land[source]=""
		sim.put(source,"lodge",true)
		for b in s.sites.values():b.paused=true
		s.sites[source].stock.grain=8
		s.sites[G.HOME].stock.mule=3
		s.sites[G.HOME].stock.harness=2
		sim.reindex()
		var lane:Dictionary=s.carriers[sim.sections.owner[G.edge(first,first+G.SIDE+1)]]
		for i in sim.Relay.Use.WINDOW:sim.Relay.Use.sample(sim,lane,true)
		Crews.post(sim,lane)
		for i in 145:Crews.move(sim)
		assert(lane.mule)
		for i in 8:
			var key:int=s.serial
			sim.request(source,G.HOME,"grain")
			sim.Relay.pickup(s,s.freight[key])
			sim.Relay.pass_edge(sim,s.freight[key])
			sim.Relay.unload(s,key)
		var top:=0
		for i in 900:
			sim.advance()
			if lane.loaded:top=maxi(top,sim.Relay.FlagStore.manifest(lane).size())
			if i%30==0:assert(valid(s),str(i))
		most.append(top)
		assert(s.deliveries>=6)
	assert(most==[2,3],str(most))

func building() -> void:
	assert(Research.lean("citadel",["concrete"]).stone==Book.COST.citadel.stone-roundi(Book.COST.citadel.stone/3.) and Research.lean("mill",["concrete"])==Book.COST.mill)
	var spans:=[]
	for made in [[],["concrete","crane"]]:
		var sim=town(made)
		var s:Dictionary=sim.s
		var cell:=-1
		for n in sim.open_land:
			if sim.can_build(n,"farm",false)=="" and Shift.reach(sim,n):
				cell=n
				break
		assert(sim.build(cell,"farm")=="")
		var b:Dictionary=s.sites[cell]
		assert(Book.cost(b)==(Research.lean("farm",["concrete"]) if made else Book.COST.farm) and sim.needs(b)==Book.cost(b) and valid(s))
		assert(Shift.until(sim,func():return not sim.Blueprint.grading(b) and sim.missing(cell).is_empty() and sim.Assignments.ready(b),9000))
		var from:int=s.tick
		assert(Shift.until(sim,func():return b.ready,3000))
		spans.append(s.tick-from)
		assert(valid(s))
	assert(absf(spans[0]/float(spans[1])-Research.CRANE)<.03,str(spans))

func garrisons() -> void:
	var sim=town()
	var s:Dictionary=sim.s
	var cell:=-1
	for n in sim.open_land:
		if sim.can_build(n,"fort",false)=="" and Shift.reach(sim,n):
			cell=n
			break
	assert(sim.build(cell,"fort")=="")
	sim.put(cell,"fort",true,false,sim.front(cell)-cell)
	sim.reindex()
	var room:int=Book.GARRISONS.fort.capacity
	assert(s.sites[cell].beds==room and sim.Garrison.staffing_problem(sim,cell,room+1)!="")
	Research.learn(sim,"concrete")
	Research.learn(sim,"walls")
	assert(s.sites[cell].beds==room+1 and valid(s))
	assert(sim.Garrison.set_staff(sim,cell,room+1)=="")
	assert(Shift.until(sim,func():return sim.Garrison.roster(s,cell).size()==room+1,6000),str(sim.Garrison.roster(s,cell).size()))
	assert(valid(s))

# The first hit of a fight glances off, once for everybody.
func shields() -> void:
	var made:=["concrete","walls","tortoise"]
	var wins:=[0,0]
	for trained in 2:
		var ours=town(made if trained else [])
		var theirs=town([],2)
		var one:int=ours.s.guards[0].id
		var two:int=theirs.s.guards[0].id
		assert(Clash.force(ours.s,[one])==Clash.HEALTH[0]+trained and Clash.force(theirs.s,[two])==Clash.HEALTH[0])
		for n in 400:
			var fight:=Skirmish.fresh()
			var a:=Skirmish.side(ours,[one])
			var b:=Skirmish.side(theirs,[two])
			ours.s.seed=n
			Skirmish.step(null,0,fight,a,b,1,10)
			var d:Dictionary=fight.duels[0]
			assert(d.get("cover",0)==trained and Skirmish.valid(fight,a,b,1,10))
			var left:=Skirmish.result(a,b,d)
			assert(left.x<=Clash.HEALTH[0] and (left.x==0)!=(left.y==0))
			wins[trained]+=int(left.x>0)
			assert(Skirmish.shield(fight,ours.s,-1,one)==0)
			ours.s.guards[one].erase("outside")
			theirs.s.guards[two].erase("outside")
	# Three against three is even, four against three wins about 66 in 100.
	assert(absi(wins[0]-200)<40 and absi(wins[1]-262)<40,str(wins))

# A road paved to order, from the Hall and back, and everything that can come
# between.
func orders() -> void:
	var Patrol:=Town.Patrol
	var sim=town()
	var s:Dictionary=sim.s
	var from:int=sim.front(G.HOME)
	var line:=[]
	for goal in G.within(from,7):
		if G.hops(from,goal)!=5:continue
		line=G.path(from,goal,sim.Entrances.ground(sim),{},false,{},null,s)
		if line.size()==6 and sim.lay_road(line)=="":break
	var middle:int=line[2]
	assert(Patrol.pave(sim,middle).begins_with("Nobody here"))
	Research.learn(sim,"paving")
	assert(Patrol.pave(sim,G.at(-9,-9))=="Choose a road" and Patrol.slabs(s,line)==3)
	var stock:Dictionary=s.sites[G.HOME].stock
	var stone:int=stock.stone
	stock.stone=2
	assert(Patrol.pave(sim,middle)=="Paving this road takes 3 stone" and not s.has("patrols"))
	stock.stone=stone
	var spades:int=s.equipment.spade
	assert(Patrol.pave(sim,middle)=="" and stock.stone==stone-3)
	assert(Patrol.pave(sim,middle)=="Somebody is at work on this road already")
	assert(Patrol.pave(sim,line[1]).begins_with("Somebody") and valid(s))
	# Called back before the first stone, everything returns to the store.
	Patrol.recall(sim,from)
	assert(stock.stone==stone and not s.has("patrols") and valid(s))
	assert(Shift.until(sim,func():return s.people.values().all(func(p):return p.duty!="field" or p.phase=="idle"),900))
	assert(Patrol.pave(sim,middle)=="")
	var seen:={}
	var most:=0
	while s.has("patrols"):
		var trip:Dictionary=s.patrols.values()[0]
		var step:="%s %d"%[trip.phase,trip.laid]
		if not seen.has(step):
			seen[step]=true
			assert(valid(s),step)
			var copy:=Town.new()
			copy.restore(bytes_to_var(var_to_bytes(s)))
			copy.advance()
			sim.advance()
			assert(copy.s==s,step)
			# Never more stone on the road than was laid.
			assert(s.paving.size()==trip.laid/2 or trip.phase=="back",step)
			assert(Patrol.halves(s).size()==trip.laid%2 or trip.phase=="back",step)
		else:sim.advance()
		most+=1
		assert(most<2000)
	assert(seen.has_all(["road 0","work 0","out 1","work 1","work 9","back 10"]),str(seen))
	assert(range(1,6).all(func(i):return s.paving.has(G.edge(line[i-1],line[i])) and s.fortified.has(G.edge(line[i-1],line[i]))))
	assert(stock.stone==stone-3 and s.equipment.spade==spades and Patrol.pave(sim,middle)=="This road is paved already" and valid(s))
	broken(sim,from)

# The road is pulled up while somebody is at work on it.
func broken(sim,from:int) -> void:
	var s:Dictionary=sim.s
	var line:=[]
	for goal in G.within(from,7):
		if G.hops(from,goal)!=4 or s.roads.has(goal):continue
		line=G.path(from,goal,sim.Entrances.ground(sim),{},false,{},null,s)
		if line.size()==5 and sim.lay_road(line)=="":break
	var stock:Dictionary=s.sites[G.HOME].stock
	assert(sim.Patrol.pave(sim,line[1])=="")
	var trip:Dictionary=s.patrols.values()[0]
	assert(Shift.until(sim,func():return trip.laid==3,2000))
	assert(sim.remove_road(line[2])=="")
	assert(valid(s))
	assert(Shift.until(sim,func():return not s.has("patrols"),2000) and valid(s))
	assert(not s.paving.has(G.edge(line[0],line[1])))

func warmth() -> void:
	for made in [[],["salvage","hypocaust"]]:
		var sim=town(made,0,[],{"seasons":true})
		var cell:int=G.HOME+4
		assert(Climate.reach(sim.s,cell)==(12 if made else 9) and Climate.reach(sim.s,G.HOME)==9)
		assert(Climate.around(sim.s,[cell]).has(cell+12)==(made!=[]))
