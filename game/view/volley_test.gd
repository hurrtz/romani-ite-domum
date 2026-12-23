extends "../tests/play_scene.gd"

const Partner=preload("../tests/partner.gd")
const Party=preload("../core/expedition.gd")

func run() -> void:
	start()
	var pair:=Partner.meet(game.sim,0,1)
	var s:Dictionary=game.sim.s
	var bow:Dictionary=s.guards[1]
	bow.arm="longbow"
	game.sim.Residents.watch(s,bow,bow.resident)
	game.world_click(pair.cell)
	await frame("village")
	hit("open/attack/%d"%pair.cell)
	await frame("lineup")
	assert(Party.strength(s,game.hud.top().page.chosen())==13)
	assert(Party.opponent(pair.place,"battle")==9)
	hit(".go")
	assert(not game.hud.panes)
	Partner.add(game.sim,Party.supplies(s))
	for i in 2000:
		game.sim.advance()
		if s.mission.stage=="meet":break
	assert(s.mission.stage=="meet")
	game.center=G.pos(pair.cell)+Vector2(0,-14)
	game.magnification=3.2
	game.hidden_ui=true
	var Duel:=Party.Duel
	for i in 3*Duel.TICKS:
		var now:=i%Duel.TICKS
		if i in [0,3,6,10] or i<Duel.TICKS*2 and now in [4,8,18,20,28,36,44,60,68,74,79]:
			await frame("clash%d"%i)
		if i==8:await restore_shot("clash8","restored")
		game.sim.advance()
	assert(game.sim.s.mission.rounds==[true,true,true])
	print("PASS paired bow support in the attack window and on both sides, restored during flight")
	await finish()
