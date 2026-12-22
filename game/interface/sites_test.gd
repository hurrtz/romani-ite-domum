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
	# Every special plot of the prepared village is also large. A street
	# north-west from the lodge flag narrows the plot at (-5,-3) to large only.
	assert(sim.pave(G.at(-3,1),G.at(-6,-3))=="")
	game.center=G.pos(G.at(-2,1))
	game.magnification=1.35
	await frame("town")
	press(KEY_SPACE)
	assert(game.tool=="plots" and game.speed==0)
	await frame("survey")
	game.hover=G.at(-2,3)
	assert(not game.hud.offers_world_tip())
	game.tool="build"
	assert(game.hud.offers_world_tip())
	game.tool="plots"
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
	var behind:=G.at(-1,-2)
	assert(ground.has(behind),"no plot behind the Hall")
	assert(not shown.has(behind) and shown.size()*2>ground.size(),str([shown.has(behind),shown.size(),ground.size()]))
	var pole:=-1
	for cell in shown:
		assert(not game.plans.covered(sim,cell))
		if not shown[cell]:
			assert(not ground.has(cell) and sim.open_land.has(cell))
			pole=cell
		elif shown[cell]==game.plans.SiteMark.MINE:assert(sim.veins.has(cell) and not ground.has(cell))
		else:assert(ground.has(cell))
	assert(pole>=0)
	for cell in ground:assert(shown.has(cell)!=game.plans.covered(sim,cell))
	game.palette=true
	game.tool=""
	assert(game.pick(game.world.to_global(game.plans.pin_at(behind)))==G.HOME)
	assert(game.pick(game.world.to_global(game.plans.pin_at(G.at(-2,3))))==G.at(-2,3))
	game.palette=false
	game.tool="plots"
	var site:=G.at(-2,3)
	assert(ground[site]==1)
	var icon:Rect2=game.plans.SiteMark.rect(game.plans.mark_position(sim,site),ground[site],game.magnification)
	click(game.world.to_global(icon.get_center()))
	assert(game.modal=="site" and not game.palette and game.chosen_plot==site and game.suggested==site)
	await frame("site")
	hit("sitesize/1")
	await frame("small")
	assert(game.modal=="catalogue" and game.site_actions.shelves.keys()==[1])
	assert(not game.hud.hits.any(func(row):return row[1]=="atplot/farm"))
	var zoom:float=game.magnification
	var wheel:=InputEventMouseButton.new()
	wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed=true
	game._input(wheel)
	assert(game.site_actions.offset==1 and game.magnification==zoom)
	press(KEY_UP)
	assert(game.site_actions.offset==0)
	await frame("small-first")
	# Settlers II has no homes; a well takes the small plot.
	hit("atplot/well")
	assert(game.tool=="build" and game.suggested==site and game.chosen_plot==site)
	assert(not sim.s.sites.has(site))
	await frame("choose")
	press(KEY_R)
	assert(game.facing in G.STEPS)
	game.act("orient/0")
	press(KEY_ENTER)
	# Settlers II keeps the sites on show while the player builds.
	assert(sim.s.sites[site].kind=="well" and game.chosen_plot<0 and game.tool=="plots" and game.sites)
	await frame("planned")
	game.act("road")
	assert(game.tool=="road" and game.sites)
	game.act("road")
	assert(game.tool=="plots")
	game.cancel()
	assert(game.sites and game.tool=="plots" and game.modal=="")
	press(KEY_B)
	await frame("free")
	hit("plots")
	assert(game.tool=="plots" and not game.palette)
	press(KEY_SPACE)
	assert(game.tool=="" and not game.sites and game.chosen_plot<0)
	game.act("choose/farm")
	await frame("large")
	for cell in game.plans.plots(sim,"farm",true):assert(sim.capacity(cell)>=3)
	# The well just placed may have put its entrance on the original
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
		assert(game.modal=="site" and game.chosen_plot==spot,str([spot,pole,G.offset(spot),game.chosen_plot,game.selected,game.tool,game.plans.marks(sim,"",false).get(spot)]))
		await frame("flag-menu-"+str(spot))
		if spot==pole:assert(not game.hud.hits.any(func(row):return row[1]=="sitesize/1"))
		hit("plotflag")
		assert(sim.s.markers.has(spot) and game.selected==spot and not game.palette)
	for open in G.near(G.at(0,6),4.):
		if sim.capacity(open)<4 or game.plans.covered(sim,open):continue
		game.world_click(open,false)
		break
	game.act("sitesize/1")
	assert(game.modal=="catalogue" and game.site_actions.shelves.keys()==[1,2,3,4])
	press(KEY_RIGHT)
	assert(game.site_actions.tab==2)
	press(KEY_RIGHT)
	await frame("large-sites")
	assert(game.site_actions.tab==3 and "farm" in game.site_actions.shelves[3])
	hit("siteback")
	assert(game.modal=="site")
	press(KEY_ESCAPE)
	assert(game.modal=="" and game.chosen_plot<0)
	sim.begin_free(144,"village")
	game.tool="plots"
	game.plans.plots(sim,"",false)
	assert(game.plans.seams)
	var seam:int=-1
	for n in game.plans.seams:
		if sim.Entrances.choices(sim,n,0):
			seam=n
			break
	assert(seam>=0)
	assert(game.plans.marks(sim,"",false)[seam]==game.plans.SiteMark.MINE)
	assert(game.plans.marks(sim,"mine",true).values().all(func(n):return n==game.plans.SiteMark.MINE))
	# Any mine stands on any mountain point, without a survey (Settlers II).
	game.site_actions.open(game,seam)
	assert(game.site_actions.ceiling==1 and game.site_actions.shelves[1].size()==sim.Geology.MINES.size())
	assert(game.site_actions.shelves[1].all(func(kind):return kind in sim.Geology.MINES))
	await frame("seam")
	# The one open doorstep lies over the border. A new flag on the
	# foundation itself cannot provide an entrance for that building.
	# Under the Settlers II site rules few islands hold such a plot.
	var edge:=-1
	for number in range(144,204):
		sim.begin_free(number,"village",0,{"size":0,"resources":2,"supplies":0,"landscape":1})
		for cell in sim.open_land:
			if sim.capacity(cell)>0 and not sim.Entrances.choices(sim,cell,0):edge=cell
		if edge>=0:break
	assert(edge>=0)
	game.site_actions.open(game,edge)
	assert(game.site_actions.ceiling==0 and game.site_actions.limitation.contains("inside your border"))
	await frame("border-flag")
	assert(game.hud.hits.any(func(row):return row[1]=="plotflag"))
	assert(not game.hud.hits.any(func(row):return row[1]=="sitesize/1"))
	print("PASS Space and site map, ground sizes %s, no badge on a building, rejection, rotation, Enter, building first" % str(total))
	await finish()
