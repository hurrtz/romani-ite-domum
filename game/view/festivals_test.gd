extends "../tests/play_scene.gd"

const Partner = preload("../tests/partner.gd")
const Party = preload("../core/expedition.gd")
const March = preload("march.gd")

func run() -> void:
	start()
	# Play five shorthanded games, then send a pair to force a fifth round.
	# Garrisons keep four edges from the Hall under Settlers II rules, so
	# only the reach of a citadel brings the second-tier hosts in range
	# from the starting shore.
	var pair := Partner.meet(game.sim,0,1,"citadel")
	Partner.ally(game.sim,pair)
	for i in 5:
		begin(pair,"games",1)
		home("rematch")
	begin(pair,"games",2)
	await check("rematch",pair.cell,[15,40,64,90,111])
	# The seeded rolls on the Settlers II shore still go the full five.
	assert(game.sim.s.mission.rounds==[true,true,false,false,false],str(game.sim.s.mission.rounds))
	home("rematch")
	# A mixed team of six against the strongest available hosts. On a
	# Celtic island the third neighbour is the Fjord village, whose third
	# order brings an extra mule.
	pair = Partner.meet(game.sim,4,2,"citadel")
	Partner.ally(game.sim,pair)
	for i in 3:
		begin(pair,"games",6)
		home("medal")
	begin(pair,"games",6)
	assert(Party.opponent(pair.place,"games")==20)
	await check("festival",pair.cell,[2,14,24,39,55,66])
	assert(game.sim.s.mission.rounds==[true,true,true],str(game.sim.s.mission.rounds))
	home("medal")
	pair.place = game.sim.s.landmarks[pair.cell]
	for i in 2:
		begin(pair,"caravan",0)
		home("caravan")
	begin(pair,"caravan",0)
	await check("livestock",pair.cell,[8,30,40,51,59])
	assert(game.sim.s.mission.pack=={"mule":2} and March.count(game.sim.s.mission)==3)
	var m: Dictionary = game.sim.s.mission
	# An edge takes 10/3 ticks at the Settlers II pace: look on ticks 1, 5
	# and 9, the second still passing behind the host's hall.
	for i in 36:
		game.sim.advance()
		if i in [1,5,9]:
			game.center = March.sample(m.route,Party.distance(m,0)).origin
			await frame("train%d"%i)
			var bounds: Rect2 = game.world.life.sight
			for member in March.count(m):
				assert(bounds.has_point(March.member(game.sim.s,m,member,0).origin))
			if i==5:
				assert(game.world.life.Visits.screened(G.pos(pair.cell),bounds))
	home("caravan")
	print("PASS mixed team, final round, extra donkey and stable scenes across a save")
	await finish()

func begin(pair: Dictionary, choice: String, size: int) -> void:
	var sim = game.sim
	assert(Party.begin(sim,pair.cell,pair.post,choice,size)=="")
	Partner.add(sim,Party.supplies(sim.s))
	for i in 2000:
		sim.advance()
		if sim.s.mission.stage=="meet":
			break
	assert(sim.s.mission.stage=="meet")

func check(label: String, cell: int, ticks: Array) -> void:
	game.center = G.pos(cell)+Vector2(0,-29)
	game.magnification = 3.2
	game.hidden_ui = true
	for i in 130:
		if game.sim.s.mission.stage!="meet":
			break
		if i in ticks:
			await frame("%s%d"%[label,i])
		if i==ticks[2]:
			await restore_shot("%s%d"%[label,i],label+"-reload")
		game.sim.advance()
	assert(game.sim.s.mission.stage=="back")

func home(result: String) -> void:
	for i in 1100:
		game.sim.advance()
		if game.sim.s.mission.is_empty():
			break
	assert(game.sim.s.mission.is_empty() and game.sim.s.report.result==result)
	game.reset_tools()
