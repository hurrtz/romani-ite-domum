extends "../tests/play_scene.gd"

const Plan = preload("../tests/unification.gd")
const Atlas = preload("../core/landmarks.gd")

func run() -> void:
	start()
	var sim = game.sim
	# Its forts reach all six discoveries early.
	sim.begin(145,"village")
	await frame("entry")
	hit("council")
	await frame("rumours")
	hit("treasury")
	await frame("empty")
	var cells: Array = sim.s.landmarks.keys()
	for cell in cells:
		hit("exhibit/%d"%cell)
		await frame("rumour")
		assert(game.council.cell == cell and game.modal == "treasury")
	hit("landmark/%d"%cells.back())
	await frame("from-rumour")
	assert(game.modal == "council" and not game.council.suggestion.is_empty())
	hit("close")
	Plan.start(sim)
	var stage := 0
	var saw_return := false
	# The plan ends near step 7,600.
	for i in 20000:
		sim.advance()
		if i%10:
			continue
		Plan.expand(sim)
		if sim.s.mission.is_empty() and stage < Plan.JOURNEYS.size() and Plan.order(sim,stage):
			stage += 1
		# The relics are the subject here, not the trades: the Hall has
		# whatever a gift still lacks.
		if sim.s.mission.get("stage")=="packing":
			var lacking:Dictionary=sim.missing(sim.s.mission.post)
			for good in lacking:
				var hall:Dictionary=sim.s.sites[sim.G.HOME].stock
				hall[good]=maxi(hall.get(good,0),lacking[good])
		if stage==1 and not saw_return and sim.s.mission.get("stage")=="back":
			game.act("council")
			await frame("coming")
			hit("treasury")
			await frame("still-out")
			assert(sim.relics.is_empty())
			hit("close")
			saw_return = true
		if sim.s.has("united_tick") and sim.relics.size()==6:
			break
	assert(saw_return and sim.relics.size()==6)
	game.act("council")
	await frame("united")
	hit("treasury")
	await frame("treasures")
	for cell in cells:
		hit("exhibit/%d"%cell)
		var place: Dictionary = sim.s.landmarks[cell]
		await frame("relic%d"%place.id)
		assert(game.council.cell == cell and game.modal == "treasury")
		if place.id >= Atlas.CULTURE:
			for kind in sim.Communities.SPECIALTIES[place.id-Atlas.CULTURE]:
				assert(sim.rate(kind) >= 1.25)
	var last: int = cells.back()
	var craft: String = sim.Communities.SPECIALTIES[sim.s.landmarks[last].id-Atlas.CULTURE][0]
	var shop: int = sim.of_kind(craft)
	hit("inspect/%d"%shop)
	assert(game.selected==shop and game.modal=="")
	game.act("landmark/%d"%last)
	await frame("again")
	hit("treasury")
	await frame("offer")
	hit("ledger")
	assert(game.modal=="ledger")
	game.act("close")
	sim.begin(144,"race")
	game.act("visit")
	game.act("treasury")
	assert(game.modal=="")
	print("PASS six treasury exhibits, locked rumours, effects on return, seal and workshop shortcuts")
	await finish()
