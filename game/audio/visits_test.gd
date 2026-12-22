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
	print("PASS one sound per contest round, one exchange and hoofbeats both ways with skipped ticks")
	quit()

func scene(town, pair: Dictionary, choice: String, stride: int) -> void:
	var team := 0 if choice=="caravan" else 3
	# Only the visit itself is heard here, no blow in return.
	town.s.lull=town.s.tick+town.Counterattack.LULL
	assert(Party.begin(town,pair.cell,pair.post,choice,team)=="")
	Partner.add(town,Party.supplies(town.s))
	var fx := Work.new()
	var events := []
	var heard := []
	var sections := {}
	fx.tick = town.s.tick
	var blows := 0
	var fought := -1
	for i in 2000:
		town.advance()
		var m: Dictionary = town.s.mission
		if choice=="battle" and m.get("stage")=="meet" and m.rounds.size()!=fought:
			fought = m.rounds.size()
			blows += Party.Duel.contacts(Party.duel(town.s,m,pair.place,fought)).size()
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
		# One sound for each blow that meets a shield, a blade or a body.
		assert(heard.count("shield")==blows and blows>=12)
		assert(heard.has("bow")==(pair.place.defence>3) and heard.count("shield")+heard.count("bow")==heard.size())
	elif choice=="caravan":
		assert(heard.count("page")==1 and sections.has_all(["out","back"]))
		assert(heard.count("hooves")==heard.size()-1)
	else:
		assert(heard==["pull","applause","pull","applause","pull","applause"])
