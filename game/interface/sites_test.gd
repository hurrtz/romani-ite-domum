extends "../tests/play_scene.gd"

func press(code:Key) -> void:
	var event:=InputEventKey.new()
	event.pressed=true
	event.keycode=code
	game._input(event)

func run() -> void:
	start()
	var sim=game.sim
	sim.begin(144,"village")
	game.center=G.pos(G.at(-2,1))
	game.magnification=1.35
	await frame("town")
	press(KEY_P)
	assert(game.tool=="plots")
	await frame("survey")
	var ground:Dictionary=game.plans.plots(sim,"",true)
	var total:=[0,0,0,0]
	for site in sim.territory:
		assert(ground.has(site)==sim.can_build(site,"well").is_empty())
		if ground.has(site):
			assert(ground[site]==sim.capacity(site))
			total[ground[site]]+=1
	assert(total.slice(1).min()>0)
	var site:=G.at(-5,3)
	assert(ground[site]==1)
	click(game.screen(G.pos(site)))
	assert(game.palette and game.chosen_plot==site and game.suggested==site)
	await frame("site")
	hit("group/Village")
	await frame("village")
	hit("atplot/terrace")
	assert(game.message.contains("needs Large") and game.palette and game.tool=="")
	await frame("steep")
	hit("atplot/house")
	assert(game.tool=="build" and game.suggested==site and game.chosen_plot==site)
	assert(not sim.s.sites.has(site))
	await frame("choose")
	press(KEY_R)
	assert(game.facing in G.STEPS)
	game.act("orient/0")
	press(KEY_ENTER)
	assert(sim.s.sites[site].kind=="house" and game.chosen_plot<0 and game.tool=="")
	await frame("planned")
	press(KEY_B)
	await frame("free")
	hit("plots")
	assert(game.tool=="plots" and not game.palette)
	press(KEY_P)
	assert(game.tool=="" and game.chosen_plot<0)
	game.act("choose/terrace")
	await frame("large")
	for cell in game.plans.plots(sim,"terrace",true):assert(sim.capacity(cell)==3)
	print("PASS P and site map, ground sizes %s, rejection, rotation, Enter, building first" % str(total))
	await finish()
