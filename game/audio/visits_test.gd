extends SceneTree

const Partner = preload("../tests/partner.gd")
const Sim = preload("../core/voyage.gd")
const Party = preload("../core/expedition.gd")
const Work = preload("work.gd")
const G = Sim.G

func _init() -> void:
	for stride in [1,2,4,7]:
		var town := Sim.new()
		var pair := Partner.meet(town)
		scene(town,pair,"battle",stride)
		scene(town,pair,"caravan",stride)
		scene(town,pair,"games",stride)
		pair=Partner.meet(town,1,1)
		town.s.guards[1].arm="longbow"
		town.Residents.watch(town.s,town.s.guards[1],town.s.guards[1].resident)
		scene(town,pair,"battle",stride)
	print("PASS one sound per contest round, shells once and hoofbeats both ways with skipped ticks")
	quit()

func scene(town, pair: Dictionary, choice: String, stride: int) -> void:
	var team := 0 if choice=="caravan" else 3
	assert(Party.begin(town,pair.cell,pair.post,choice,team)=="")
	Partner.add(town,Party.supplies(town.s))
	var fx := Work.new()
	var events := []
	var heard := []
	var sections := {}
	fx.tick = town.s.tick
	for i in 2000:
		town.advance()
		if town.s.mission.is_empty():
			break
		if i%stride:
			continue
		events.clear()
		fx.visit(town.s,events)
		fx.tick = town.s.tick
		for item in events:
			heard.append(item[0])
			assert(item[0] in Work.CLIPS and item[2]==pair.cell)
			if item[0]=="hooves":
				sections[town.s.mission.stage] = true
			else:
				assert(item[1]==G.pos(pair.cell))
	assert(town.s.mission.is_empty())
	if choice=="battle":
		var clash:=["bow","shield"] if pair.place.defence>3 else ["shield"]
		assert(heard==clash+clash+clash,str(heard))
	elif choice=="caravan":
		assert(heard.count("coins")==1 and sections.has_all(["out","back"]))
		assert(heard.count("hooves")==heard.size()-1)
	else:
		assert(heard==["pull","applause","pull","applause","pull","applause"])
