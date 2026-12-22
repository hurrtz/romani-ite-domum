extends "../tests/play_scene.gd"

const Book=preload("../core/catalog.gd")
const Pen=preload("../view/brush.gd")
const Labels=preload("site_labels.gd")

func run() -> void:
	start()
	assert(Pen.Measurements.CIVIC.size()==Book.CIVIC.size())
	for kind in Book.CIVIC:
		var culture:int=Book.CIVIC[kind].shore
		var town=game.Sim.new()
		town.begin(144,"village",culture)
		# The legal plot facing east nearest the old south-eastern address.
		var site:=-1
		for cell in town.open_land:
			if town.can_build(cell,kind,false,1)!="":continue
			if site<0 or G.distance(cell,G.at(4,6))<G.distance(site,G.at(4,6)):site=cell
		assert(site>=0,kind)
		game.replace_game(town,G.pos(site)-Vector2(0,51),2.75)
		game.set_speed(0)
		game.act("palette/Civic")
		await frame(kind+"-choices")
		var cards:=0
		for row in game.hud.hits:
			if row[1].begins_with("choose/") and row[1].trim_prefix("choose/") in Book.CIVIC:
				var id:String=row[1].trim_prefix("choose/")
				assert(Book.CIVIC[id].shore==culture)
				assert(Pen.Measurements.CIVIC[id] in [0,1])
				cards+=1
		assert(cards==2)
		hit("choose/"+kind)
		assert(game.tool=="build" and game.kind==kind)
		assert(game.plans.plots(town,kind,false).has(site))
		game.act("orient/1")
		game.world_click(site,false)
		assert(town.s.sites[site].kind==kind and not town.connected(site))
		# Join its flag to the nearest street flag that a road can reach.
		var flags:Array=town.s.markers.keys().filter(func(m):return m!=town.front(site))
		flags.sort_custom(func(a,b):return G.distance(a,site)<G.distance(b,site))
		assert(flags.any(func(m):return town.pave(town.front(site),m)==""))
		# The matching simulation trial covers the complete work clock.
		town.put(site,kind,true,true,1)
		town.reindex()
		game.act("inspect/"+str(site))
		await frame(kind)
		assert(Labels.detail(town,site).contains("25%"))
		assert(Pen.covers(town.s,site,Vector2(0,-39)))
		assert(game.pick(game.screen(G.pos(site)))==site)
		hit("hold")
		assert(Labels.detail(town,site)=="Paused")
		hit("hold")
		assert(not town.s.sites[site].paused)
		game.reset_tools()
		town.s.sites[site].facing=-1
		await frame(kind+"-rear")
	print("PASS two civic designs per shore, menu, entrance, price, placement, inspection, rear elevations and map picking")
	await finish()
