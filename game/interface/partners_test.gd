extends "../tests/play_scene.gd"

const Partner = preload("../tests/partner.gd")
const Party = preload("../core/expedition.gd")
var sim
var pair: Dictionary
var landmark: String

func run() -> void:
	start()
	sim = game.sim
	pair = Partner.meet(sim)
	Partner.ally(sim,pair)
	landmark = "landmark/%d" % pair.cell
	game.act(landmark)
	await frame("welcome")
	assert(game.council.post==pair.post and game.council.approach=="caravan")
	hit("stock/mule")
	await frame("supply")
	assert(game.modal=="stock" and game.commodity=="mule")
	game.act(landmark)
	await frame("trade")
	hit("send")
	assert(sim.s.mission.choice=="caravan" and not game.modal)
	game.act("council")
	await frame("waiting")
	assert(sim.s.mission.stage=="packing")
	hit("recall")
	await frame("again")
	assert(sim.s.mission.is_empty() and game.council.approach=="caravan")
	hit("send")
	var cargo := Party.Exchange.packs(pair.place,true)
	Partner.add(sim,Party.supplies(sim.s))
	await follow("caravan")
	assert(sim.s.report.result=="caravan" and pair.place.trades==1)
	for good in cargo:assert(sim.amount(pair.post,good)>=cargo[good])
	game.act(landmark)
	await frame("changed")
	hit("approach/games")
	await frame("games")
	hit("squad/-1")
	await frame("pair")
	hit("send")
	await frame("select")
	assert(game.modal=="battle" and sim.s.mission.is_empty())
	hit("review")
	await frame("review")
	assert(game.council.approach=="games")
	hit("send")
	await frame("choose")
	hit("strongest")
	await frame("all")
	hit("crew/0")
	await frame("named")
	assert(game.council.selected()==[1,2])
	hit("send")
	assert(sim.s.mission.choice=="games" and sim.s.mission.crew==[1,2])
	game.act("council")
	await frame("supplies")
	assert(Party.supplies(sim.s)=={"ration":2,"meal":1,"cider":1})
	hit("close")
	Partner.add(sim,Party.supplies(sim.s))
	await follow("games")
	assert(sim.s.report.result=="medal" and pair.place.medals==1)
	game.act(landmark)
	await frame("medal")
	hit("treasury")
	await frame("treasury")
	assert(game.modal=="treasury" and game.council.cell==pair.cell)
	game.act("inspect/"+str(pair.post))
	await frame("post")
	hit("garrison")
	await frame("guards")
	for g in sim.s.guards:
		assert(g.get("medals",0)==(1 if g.id in [1,2] else 0))
	assert(sim.Garrison.set_staff(sim,pair.post,0)=="")
	for i in 200:
		sim.advance()
	game.act(landmark)
	await frame("outside")
	assert(not game.hud.hits.any(func(r): return r[1]=="send"))
	hit("frontier")
	await frame("frontier")
	print("PASS allied trade, cancellation, live cargo, team selection, medal and border withdrawal")
	await finish()

func follow(choice: String) -> void:
	for i in 1500:
		sim.advance()
		if sim.s.mission.stage=="out":
			break
	assert(sim.s.mission.stage=="out")
	game.act("council")
	await frame(choice+"-outgoing")
	hit("journey")
	assert(game.council.following)
	for i in 1200:
		sim.advance()
		var m: Dictionary = sim.s.mission
		if m.is_empty():
			break
		if m.elapsed in [5,15,28,38,44,55,67]:
			game.center = game.Landscape.Life.Visits.point(m,0.0,sim.s)+Vector2(0,-8)
			await frame("%s-%s%d"%[choice,m.stage,m.elapsed])
			if m.stage=="back" and m.elapsed==5:
				game.act("council")
				await frame(choice+"-homeward")
				hit("journey")
	await frame(choice+"-arrived")
	assert(sim.s.mission.is_empty() and not game.council.following)
