extends "../tests/play_scene.gd"

const Store=preload("../core/flag_store.gd")
const Crews=preload("../tests/crews.gd")
# The transport order lifts the wool last.
const GOODS:=["stone","board","grain","fish","ale","log","bread","log","wool"]

func run() -> void:
	start()
	var sim=game.sim
	sim.begin(144,"shore")
	var s: Dictionary=sim.s
	for b in s.sites.values(): b.paused=true
	var start_flag:=G.at(-3,1)
	var end:=G.at(0,1)
	var door:=G.at(-3,0)
	# Roads start at a flag; the lodge door gets its own flag first.
	assert(sim.add_flag(start_flag)=="")
	assert(sim.pave(start_flag,end)=="")
	sim.put(door,"lodge",true)
	s.sites[door].paused=true
	sim.reindex()
	# The door brings its goods as far as the flag. Nobody works the road.
	Crews.post(sim,s.carriers[sim.sections.owner[G.edge(start_flag,door)]])
	game.center=G.pos(start_flag)+Vector2(42,-30)
	game.magnification=3.0
	game.selected=start_flag
	for good in GOODS:
		s.sites[door].stock[good]=sim.amount(door,good)+1
		sim.request(door,G.HOME,good)
	var last: int=s.serial-1
	var inbound:=false
	for i in 500:
		Crews.move(sim)
		var places:=Store.new(s)
		if places.count(start_flag)<Store.CAPACITY: continue
		if places.waiting[start_flag].size()==8: break
		if not inbound:
			assert(game.shipment.delay(sim,last).title=="Places reserved")
			await frame("reserved")
			inbound=true
	for i in 10: Crews.move(sim)
	var places:=Store.new(s)
	assert(inbound and places.waiting[start_flag].size()==8)
	await frame("eight")
	game.act("parcel/"+str(last))
	await frame("full")
	assert(game.shipment.delay(sim,last).title=="Flag full")
	hit("inspect/"+str(start_flag))
	await frame("return")
	assert(game.selected==start_flag and game.shipment.key<0)
	var key: int=places.waiting[start_flag][0]
	var slots:={}
	for row in game.hud.hits:
		if row[1].begins_with("parcel/"): slots[row[1]]=row[0].position
	for id in places.waiting[start_flag]:
		assert(game.hud.hits.any(func(row):return row[1]=="parcel/"+str(id)))
	hit("parcel/"+str(key))
	await frame("inspect")
	assert(game.shipment.key==key and game.shipment.good==s.freight[key].good)
	assert(game.shipment.delay(sim,key).title=="Waiting for carrier")
	# The delay leads to the road, where the carrier will work.
	var road:=G.at(-2,1)
	hit("inspect/"+str(road))
	await frame("blocked")
	assert(game.selected==road and game.shipment.key<0)
	assert(not game.hud.hits.any(func(row):return row[1].begins_with("quota/")))
	game.act("inspect/"+str(start_flag))
	# The first returning resident can already collect a light parcel.
	# Follow the first actual lift, even if a heavy order was older.
	var approach:=false
	key=-1
	for i in 220:
		sim.advance()
		if key<0:
			for id in places.waiting[start_flag]:
				if s.freight[id].runner>=0: key=id
		if key<0: continue
		var q: Dictionary=s.freight[key]
		var p: Dictionary=s.carriers[q.runner]
		if not approach and not p.loaded and p.position>0.0:
			approach=true
			assert(Store.new(s).waiting[start_flag].size()==8)
			await frame("approach")
		if p.loaded:
			assert(approach and Store.new(s).waiting[start_flag].size()==7)
			await frame("seven")
			var unchanged:=0
			for row in game.hud.hits:
				if row[1].begins_with("parcel/"):
					assert(row[1]!="parcel/"+str(key))
					if row[1]=="parcel/"+str(last): continue
					assert(slots[row[1]]==row[0].position)
					unchanged+=1
			assert(unchanged==7)
			break
	assert(approach and Store.new(s).waiting[start_flag].size()==7)
	print("PASS select all eight actual parcels, follow one, wait for the carrier, keep the place during approach and release at pickup")
	await finish()
