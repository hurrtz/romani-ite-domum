extends "../tests/play_scene.gd"

const Atlas=preload("../core/landmarks.gd")
const Party=preload("../core/expedition.gd")
const Visits=preload("../view/visits.gd")
const Disk=preload("../storage/saves.gd")

func record(s:Dictionary) -> Dictionary:
	return {"version":Disk.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}

func run() -> void:
	start()
	var sim=game.sim
	sim.begin(144,"village")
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
	assert(Party.begin(sim,cell,plot.cell,"search")=="")
	for i in 50:sim.advance()
	assert(s.mission.scout==-1 and Party.progress(s)=="Waiting for a bow" and disk.valid(record(s)))
	assert(Party.cancel(sim)=="")
	s.equipment.bow=bows
	assert(Party.begin(sim,cell,plot.cell,"search")=="")
	var id:int=s.mission.scout
	var person:Dictionary=s.people[id]
	assert(person.phase=="fetch" and person.path.front()==person.home and person.path.back()==G.HOME)
	for i in 180:
		sim.advance()
		if person.phase=="out" and person.position>.3:break
	assert(person.role=="Scout" and person.tool=="bow" and person.path.back()==plot.cell)
	assert(Party.cancel(sim)=="" and s.equipment.bow==bows-1)
	for i in 360:
		sim.advance()
		if person.phase=="idle":break
	assert(person.phase=="idle" and s.equipment.bow==bows and not person.tool)
	assert(Party.begin(sim,cell,plot.cell,"search")=="")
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
	assert(person.phase=="back" and not person.tool and person.path.front()==G.HOME and person.path.back()==person.home)
	assert(s.equipment.bow==bows and sim.relics.has(Atlas.MOVEMENT))
	assert(sim.amount(G.HOME,"ration")==before+2 and s.landmarks[cell].hall==G.HOME)
	for i in 200:sim.advance()
	assert(person.phase=="idle" and disk.valid(record(s)))
	game.act("inspect/"+str(G.HOME))
	await frame("full")
	hit("relic/"+str(cell))
	await frame("details")
	assert(game.modal=="treasury" and game.council.cell==cell)
	print("PASS recovery from home, bow shortage, recall, post, chest, Hall check-in, activation, return and full mid-road replay")
	await finish()
