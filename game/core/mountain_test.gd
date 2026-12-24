extends SceneTree

# Mountain and fire and what the Saffron League alone finds out, always
# beside the same island without it (research.gd).
const Town=preload("voyage.gd")
const Research=preload("research.gd")
const Geology=Town.Geology
const Shift=preload("../tests/shift.gd")
const Disk=preload("../storage/saves.gd")
const Batches=preload("batches.gd")
const Exchange=preload("exchange.gd")
const Plans=preload("blueprints.gd")
const Patrol=Town.Patrol
const G=Town.G
const Book=Town.Book
const LEAGUE:=1

func valid(state:Dictionary) -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":state,"center":Vector2.ZERO,"zoom":1.})

func town(made:=[],options:={}):
	var sim:=Town.new()
	sim.begin_free(144,"village",LEAGUE,Town.Options.STANDARD.merged({"size":2}.merged(options,true),true))
	Research.bring(sim)
	for id in made:Research.learn(sim,id)
	assert(valid(sim.s),str(made))
	return sim

func _init() -> void:
	marks()
	rations()
	galleries()
	kilns()
	bellows()
	brick()
	sluices()
	manuscripts()
	quilted()
	caravan()
	print("PASS signs that stay, a meal for two loads, deep galleries, four coal from a log, half the coal for iron, cheaper houses, a gold wash without food, shorter studies, cloth for mail and richer caravans")
	quit()

# A workshop with all it needs for many batches and nobody who brings more.
func shop(sim,kind:String,stock:Dictionary) -> Dictionary:
	var cell:int=Shift.fit(sim,kind,Town.Entrances.AUTO)
	alone(sim,cell)
	sim.s.sites[cell].stock=stock.duplicate()
	return sim.s.sites[cell]

func alone(sim,cell:int) -> void:
	for n in sim.s.sites:
		if n!=cell:
			sim.s.sites[n].paused=true
			for good in ["fish","meat","bread","coal","ore","log","mail","cloth"]:sim.s.sites[n].stock.erase(good)

func after(sim,b:Dictionary,pieces:int,limit:=9000) -> void:
	assert(Shift.until(sim,func():return b.output>=pieces,limit),"%s made %d"%[b.kind,b.output])
	assert(valid(sim.s),b.kind)

func pit(sim) -> int:
	for n in sim.veins:
		if sim.can_build(n,"mine",false)=="" and Shift.reach(sim,n):return n
	return -1

func shaft(sim) -> Dictionary:
	var cell:=pit(sim)
	assert(cell>=0)
	assert(sim.build(cell,"mine")=="")
	sim.put(cell,"mine",true,false,sim.front(cell)-cell)
	sim.reindex()
	for n in Geology.reach(cell):
		if sim.veins.has(n):sim.s.deposits[n]=1*16+15
	alone(sim,cell)
	return sim.s.sites[cell]

func marks() -> void:
	for made in [[],["marks"]]:
		var sim=town(made)
		var s:Dictionary=sim.s
		var cell:int=sim.veins.keys().filter(func(n):return Patrol.good(s,n)).front()
		s.signs={cell:{"ore":"mine","units":3,"until":s.tick+5}}
		assert(Patrol.signs(s).has(cell) and valid(s))
		for i in 10:sim.advance()
		assert(Patrol.signs(s).has(cell)==(made!=[]) and Patrol.good(s,cell)==made.is_empty() and valid(s))
		# A sign goes where something is built.
		s.markers[cell]=true
		assert(not Patrol.signs(s).has(cell))

func rations() -> void:
	var eaten:=[]
	for made in [[],["marks","rations"]]:
		var sim=town(made)
		var b:=shaft(sim)
		b.stock={"bread":4,"fish":2}
		after(sim,b,4)
		eaten.append(6-b.stock.get("bread",0)-b.stock.get("fish",0))
		assert(made or not b.has("spared"))
	assert(eaten==[4,2],str(eaten))

func galleries() -> void:
	var spent:=[]
	for made in [[],["marks","rations","galleries"]]:
		var sim=town(made)
		var b:=shaft(sim)
		var cell:int=sim.s.sites.find_key(b)
		b.stock={"bread":6}
		after(sim,b,1)
		var from:int=sim.s.tick
		after(sim,b,2)
		var usual:int=sim.s.tick-from
		for n in Geology.reach(cell):
			if sim.veins.has(n):sim.s.deposits[n]=0
		assert(Geology.left(sim.s,cell)==0 and Geology.idle(sim.s,cell)==made.is_empty())
		if not made:
			for i in 1500:sim.advance()
			assert(b.output<=3 and sim.status(cell)=="Seam depleted")
			continue
		after(sim,b,3)
		from=sim.s.tick
		after(sim,b,4)
		var long:int=sim.s.tick-from
		assert(b.has("deep") and Shift.until(sim,func():return b.progress>1.) and sim.status(cell)=="Digging in the deep galleries",sim.status(cell))
		assert(long>3.5*usual and long<4.5*usual,str([usual,long]))
		# The miners do not work more slowly, they strike more often.
		assert(Batches.length(Batches.runs("mine",0,Batches.DEEP))>3.5*Batches.length(Batches.runs("mine",0)))

func kilns() -> void:
	var coal:=[]
	for made in [[],["nursery","kilns"]]:
		var sim=town(made)
		var b:=shop(sim,"kiln",{"log":4})
		after(sim,b,9)
		coal.append(b.output)
		assert(b.stock.log==(1 if not made else 1) or made and b.output==12,str(b))
	assert(coal[0]==9 and coal[1]==12,str(coal))

func bellows() -> void:
	var used:=[]
	for made in [[],["nursery","kilns","bellows"]]:
		var sim=town(made)
		var b:=shop(sim,"foundry",{"ore":6,"coal":6})
		after(sim,b,4)
		used.append([6-b.stock.ore,6-b.stock.get("coal",0)])
		# It goes on ordering coal while a batch does without.
		if made:
			b.spared=true
			b.progress=0.
			assert(sim.wanted(sim.s.sites.find_key(b)).coal==sim.SHELF and sim.needs(b)=={"ore":1})
	assert(used==[[4,4],[4,2]],str(used))

func brick() -> void:
	var sim=town(["brick"])
	assert(Research.price(sim.s,"lodge").get("board",0)==Book.COST.lodge.board-1)
	assert(Research.price(sim.s,"smith").board==Book.COST.smith.board-1)
	for kind in ["farm","mine","hall","citadel"]:
		if Book.COST.has(kind) and (kind=="mine" or Plans.size_of(kind)>=Plans.Size.LARGE):assert(Research.price(sim.s,kind)==Book.COST[kind],kind)
	var cell:int=-1
	for n in sim.open_land:
		if sim.can_build(n,"lodge",false)=="" and Shift.reach(sim,n):
			cell=n
			break
	assert(sim.build(cell,"lodge")=="" and sim.needs(sim.s.sites[cell]).get("board",0)==Book.COST.lodge.board-1 and valid(sim.s))
	assert(Shift.until(sim,func():return sim.s.sites[cell].ready,4000) and valid(sim.s))

func sluices() -> void:
	for made in [[],["brick","sluices"]]:
		var sim=town(made)
		var b:=shop(sim,"pan",{"water":4})
		sim.s.land[G.HOME+3]=sim.s.land.get(G.HOME+3,"")
		var cell:int=sim.s.sites.find_key(b)
		assert(sim.needs(b).has("fish")==made.is_empty() and sim.wanted(cell).has("fish")==made.is_empty())
		assert(sim.missing(cell).is_empty()==(made!=[]))

func manuscripts() -> void:
	var plain=town(["brick","sluices"])
	var quick=town(["brick","manuscripts"])
	assert(Research.ticks(plain.s)==10*Research.MINUTE and Research.ticks(quick.s)==7.5*Research.MINUTE)
	assert(Research.loads(plain.s)==Research.loads(quick.s))

func quilted() -> void:
	for made in [[],["quilted"]]:
		var sim=town(made)
		var kit:=Book.RECRUIT.duplicate()
		kit.sword=1
		kit.erase("mail")
		kit.cloth=1
		var b:=shop(sim,"barracks",kit)
		var cell:int=sim.s.sites.find_key(b)
		assert(sim.missing(cell)==({} if made else {"mail":1}),str(sim.missing(cell)))
		if not made:continue
		var soldiers:int=sim.Garrison.living(sim.s).size()
		after(sim,b,1)
		assert(sim.Garrison.living(sim.s).size()==soldiers+1 and b.stock.cloth==0)
		# Mail comes first where there is any, cloth where only that can be had.
		assert(sim.batch(cell).has("mail"))
		sim.receive(sim.s.sites[G.HOME],{"cloth":1})
		sim.reindex()
		assert(sim.batch(cell).has("cloth") and not sim.batch(cell).has("mail") and sim.wanted(cell).has("cloth"))
		sim.receive(sim.s.sites[G.HOME],{"mail":1})
		sim.reindex()
		assert(sim.batch(cell).has("mail"))

func caravan() -> void:
	var plain=town()
	var rich=town(["caravan"])
	for e in plain.s.landmarks.values().filter(func(e):return e.id>=Exchange.Atlas.CULTURE):
		var usual:Dictionary=Exchange.packs(e,true,plain.s)
		var more:Dictionary=Exchange.packs(e,true,rich.s)
		var brought:Dictionary=Exchange.deal(e).bring
		for good in brought:assert(more[good]==usual[good]+1)
		assert(Exchange.packs(e,false,rich.s)==Exchange.packs(e,false,plain.s) and Exchange.brings(rich.s,e).size()==brought.size())
