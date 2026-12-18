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
	press(KEY_SPACE)
	assert(game.tool=="plots" and game.speed==0)
	await frame("survey")
	var ground:Dictionary=game.plans.plots(sim,"",game.auto_road)
	var total:=[0,0,0,0,0]
	for site in sim.territory:
		assert(ground.has(site)==sim.can_build(site,"well",game.auto_road).is_empty())
		if ground.has(site):
			assert(ground[site]==sim.capacity(site))
			total[ground[site]]+=1
	assert(total.slice(1).min()>0)
	# No badge stands on a building's picture. The plot behind the Hall
	# stays valid, and a click on the Hall there is not a click on it.
	var shown:Dictionary=game.plans.marks(sim,"",game.auto_road)
	var behind:=G.at(-1,-1)
	assert(ground.has(behind),"no plot behind the Hall")
	assert(not shown.has(behind) and shown.size()*2>ground.size(),str([shown.has(behind),shown.size(),ground.size()]))
	var pole:=-1
	for cell in shown:
		assert(not game.plans.covered(sim,cell))
		if not shown[cell]:
			assert(not ground.has(cell) and sim.open_land.has(cell))
			pole=cell
		else:assert(ground.has(cell))
	assert(pole>=0)
	for cell in ground:assert(shown.has(cell)!=game.plans.covered(sim,cell))
	game.palette=true
	game.tool=""
	assert(game.pick(game.world.to_global(game.plans.pin_at(behind)))==G.HOME)
	assert(game.pick(game.world.to_global(game.plans.pin_at(G.at(-5,3))))==G.at(-5,3))
	game.palette=false
	game.tool="plots"
	var site:=G.at(-5,3)
	assert(ground[site]==1)
	var icon:Rect2=game.plans.SiteMark.rect(game.plans.mark_position(sim,site),ground[site],game.magnification)
	click(game.world.to_global(icon.get_center()))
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
	press(KEY_SPACE)
	assert(game.tool=="" and game.chosen_plot<0)
	game.act("choose/terrace")
	await frame("large")
	for cell in game.plans.plots(sim,"terrace",true):assert(sim.capacity(cell)>=3)
	# The house just placed may have put its entrance on the original
	# flag-only plot. Return to the same untouched map for both clicks.
	game.reset_tools()
	sim.begin(144,"village")
	for spot in [pole,behind]:
		game.act("plots")
		game.center=G.pos(spot)
		await frame("flag-choice-"+str(spot))
		if spot==pole:
			click(game.world.to_global(game.plans.SiteMark.rect(game.plans.mark_position(sim,pole),0,game.magnification).get_center()))
		else:game.world_click(spot,false)
		assert(game.palette and game.chosen_plot==spot,str([spot,pole,G.offset(spot),game.chosen_plot,game.selected,game.tool,game.plans.marks(sim,"",false).get(spot)]))
		await frame("flag-menu-"+str(spot))
		hit("plotflag")
		assert(sim.s.markers.has(spot) and game.selected==spot and not game.palette)
	print("PASS Space and site map, ground sizes %s, no badge on a building, rejection, rotation, Enter, building first" % str(total))
	await finish()
