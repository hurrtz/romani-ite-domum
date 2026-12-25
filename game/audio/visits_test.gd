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
		pair=Partner.meet(town)
		Partner.ally(town,pair)
		scene(town,pair,"caravan",stride)
		scene(town,pair,"games",stride)
		pair=Partner.meet(town,1,1)
		scene(town,pair,"battle",stride)
	print("PASS every blow, one sound per contest round, one exchange and hoofbeats both ways with skipped ticks")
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
	var blows := {}
	var known := {}
	for i in 2000:
		town.advance()
		var m: Dictionary = town.s.mission
		for f in Work.Fray.fights(town):
			for d in f.fight.duels:
				if known.has(d.key):continue
				known[d.key]=true
				for contact in Party.Duel.contacts(Party.Skirmish.plan(f.sides[0],f.sides[1],d)):blows[contact[1]] = blows.get(contact[1],0)+1
		if town.s.mission.is_empty():
			break
		if i%stride:
			continue
		events.clear()
		fx.visit(town.s,events)
		fx.clashes(town,events)
		fx.tick = town.s.tick
		for item in events:
			heard.append(item[0])
			assert(item[0] in Work.CLIPS and item[2]==pair.cell)
			if item[0]=="hooves":
				sections[town.s.mission.stage] = true
			elif choice!="battle":
				assert(item[1]==G.pos(pair.cell))
	assert(town.s.mission.is_empty())
	if choice=="battle":
		# One sound for each blow, by what it meets, and one for each fall.
		# Two duels in the same step may sound at once.
		assert(blows.topple>=1 and blows.shield>=2)
		for sound in blows:assert(heard.count(sound)==blows[sound],"%s: %d of %d"%[sound,heard.count(sound),blows[sound]])
		assert(heard.size()==blows.values().reduce(func(a,b):return a+b),str(heard))
	elif choice=="caravan":
		assert(heard.count("page")==1 and sections.has_all(["out","back"]))
		assert(heard.count("hooves")==heard.size()-1)
	else:
		assert(heard==["pull","applause","pull","applause","pull","applause"])
