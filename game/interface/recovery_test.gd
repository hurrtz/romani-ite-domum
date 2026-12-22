extends "../tests/play_scene.gd"

const Atlas=preload("../core/landmarks.gd")
const Party=preload("../core/expedition.gd")
const Visits=preload("../view/visits.gd")
const Disk=preload("../storage/saves.gd")
const Modest = preload("../tests/modest.gd")

func record(s:Dictionary) -> Dictionary:
	return {"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}

# A saved resident search keeps the original loan and return route.
func legacy(sim,cell:int,site:int) -> void:
	var s:Dictionary=sim.s
	var trail:=Party.route(s,site,cell)
	s.mission={"cell":cell,"post":site,"choice":"search","crew":[],"route":trail,
		"stage":"packing","elapsed":0,"rounds":[],"result":"","grades":Party.Waytimes.profile(s,trail),"scout":-1}
	Party.offer_scout(sim,sim.Hiring.new(s))

func direct(sim) -> void:
	sim.begin_free(144,"village")
	Modest.shrink(sim)
	var s:Dictionary=sim.s
	assert(s.sites.size()==1)
	var cell:int=s.landmarks.keys().front()
	s.landmarks[cell].found=s.tick
	s.equipment.bow=0
	game.act("landmark/%d"%cell)
	await frame("found")
	assert(game.council.post==G.HOME)
	hit("send")
	assert(s.mission.post==G.HOME and s.mission.porter)
	assert(Party.cancel(sim)=="")
	assert(Party.begin(sim,cell,-1,"search")=="")
	var m:Dictionary=s.mission
	assert(m.route.front()==G.HOME and m.route[1]==sim.front(G.HOME) and m.route.back()==cell)
	assert(not m.has("scout") and Disk.new().valid(record(s)))
	var bad:=s.duplicate(true)
	bad.mission.scout=-1
	assert(not Disk.new().valid(record(bad)))
	var copy
	var before:int=sim.amount(G.HOME,"ration")
	for tick in 2400:
		sim.advance()
		if copy:
			copy.advance()
			assert(copy.s==s)
		if not s.mission:break
		assert(not sim.relics and s.landmarks[cell].resolved<0)
		if not copy and m.stage=="back" and m.elapsed==7:
			assert(Disk.new().valid(record(s)))
			copy=game.Sim.new()
			copy.restore(bytes_to_var(var_to_bytes(s)))
	assert(copy and not s.mission and s.landmarks[cell].hall==G.HOME)
	assert(sim.amount(G.HOME,"ration")==before+2 and s.equipment.bow==0)
	assert(sim.relics.has(Atlas.MOVEMENT) and Party.begin(sim,cell,G.HOME,"search")!="")

func run() -> void:
	start()
	var sim=game.sim
	await direct(sim)
	sim.begin(144,"village")
	Modest.shrink(sim)
	var s:Dictionary=sim.s
	var disk:=Disk.new()
	var cell:int=s.landmarks.keys().front()
	var plot:=Atlas.suggest(sim,cell)
	assert(sim.build(plot.cell,plot.kind)=="")
	for i in 2000:
		sim.advance()
		if s.landmarks[cell].found>=0 and not sim.Garrison.incoming(s,plot.cell):break
	for b in s.sites.values():b.paused=true
	for i in 420:sim.advance()
	assert(s.landmarks[cell].found>=0 and not s.mission)
	game.act("inspect/"+str(G.HOME))
	await frame("hall")
	hit("hallrelics")
	await frame("empty")
	var bows:int=s.equipment.bow
	assert(bows>0)
	s.equipment.bow=0
	legacy(sim,cell,plot.cell)
	for i in 50:sim.advance()
	assert(s.mission.scout==-1 and Party.progress(s)=="Waiting for a bow" and disk.valid(record(s)))
	assert(Party.cancel(sim)=="")
	s.equipment.bow=bows
	legacy(sim,cell,plot.cell)
	var id:int=s.mission.scout
	var person:Dictionary=s.people[id]
	# A Hall helper collects a new bow from the Hall stock.
	assert(person.phase=="collect" and person.home==G.HOME)
	for i in 180:
		sim.advance()
		if person.phase=="out" and person.position>.3:break
	assert(person.role=="Scout" and person.tool=="bow" and person.path.back()==plot.cell)
	assert(Party.cancel(sim)=="" and s.equipment.bow==bows-1)
	for i in 360:
		sim.advance()
		if person.phase=="idle":break
	# Tools are used up: the scout keeps his trade and his bow.
	assert(person.phase=="idle" and s.equipment.bow==bows-1 and person.tool=="bow" and person.trade=="Scout")
	legacy(sim,cell,plot.cell)
	id=s.mission.scout
	person=s.people[id]
	var phases:={}
	var copy
	var before:=int(sim.amount(G.HOME,"ration"))
	for i in 1500:
		sim.advance()
		if copy:
			copy.advance()
			assert(s==copy.s)
		if not s.mission:break
		if i%20==0:assert(disk.valid(record(s)))
		var m:Dictionary=s.mission
		assert(m.scout==id and not sim.relics and s.landmarks[cell].resolved<0)
		if m.stage=="packing":continue
		assert(person.trade=="Scout" and person.tool=="bow" and s.equipment.bow==bows-1)
		phases[m.stage]=true
		if m.stage=="delivery" and not copy and person.position>1.:
			assert(person.phase=="back" and person.path.front()==plot.cell and person.path.back()==G.HOME)
			assert(sim.amount(G.HOME,"ration")==before and Atlas.blocks(s,cell))
			assert(sim.remove_road(sim.front(plot.cell))!="" and Party.cancel(sim)!="")
			assert(disk.valid(record(s)))
			for field in ["scout","hall"]:
				var broken:=record(s.duplicate(true))
				broken.state.mission[field]=-1
				assert(not disk.valid(broken))
			copy=game.Sim.new()
			copy.restore(bytes_to_var(var_to_bytes(s)))
			game.act("journey")
			await frame("delivery")
			assert(Visits.point(m,0.,s)==game.world.life.Errands.locate(s,person,0.))
	assert(copy and phases.size()==4 and s.mission.is_empty())
	# The scout lives in the Hall and keeps his bow: tools are used up.
	assert(person.home==G.HOME and person.tool=="bow" and person.trade=="Scout")
	assert(s.equipment.bow==bows-1 and sim.relics.has(Atlas.MOVEMENT))
	assert(sim.amount(G.HOME,"ration")==before+2 and s.landmarks[cell].hall==G.HOME)
	for i in 200:sim.advance()
	assert(person.phase=="idle" and disk.valid(record(s)))
	game.act("inspect/"+str(G.HOME))
	await frame("full")
	hit("relic/"+str(cell))
	await frame("details")
	assert(game.modal=="treasury" and game.council.cell==cell)
	print("PASS direct Hall carrier recovery without a post and legacy recovery from home, bow shortage, recall, post, chest, Hall check-in, activation, return and full mid-road replay")
	await finish()
