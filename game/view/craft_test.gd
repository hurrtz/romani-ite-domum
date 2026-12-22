extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Craft = preload("craft.gd")
const Workshop = preload("workshop.gd")
const Book = preload("../core/catalog.gd")
const STAGES := [0.0,.07,.22,.38,.54,.73,.84,.945]

func run() -> void:
	start()
	game.hidden_ui = true
	var zoom := 3.2
	var culture := -1
	var only := ""
	for opt in OS.get_cmdline_user_args():
		if opt.begins_with("--culture="):
			culture = opt.trim_prefix("--culture=").to_int()
		if opt=="--ordinary":
			zoom=game.DEFAULT_ZOOM
			game.hidden_ui=false
		if opt.begins_with("--only="):
			only = opt.trim_prefix("--only=")
	for kind in Craft.YARDS:
		if only and not kind in only.split(","):
			continue
		assert(kind in Book.NAMES and Workshop.ROLE.has(kind))
		var sheet = Craft.YARDS[kind]
		if kind=="saw":
			assert(Craft.HELD.saw.PER_BANK==sheet.PER_BANK and Craft.HELD.saw.TEXTURES.size()==sheet.TEXTURES.size())
			assert(Craft.HELD.saw.FOLK==sheet.FOLK)
		var frame_count := int(sheet.ROWS*sheet.COLUMNS/float(sheet.TEXTURES.size()))
		assert(sheet.COLUMNS==16 and frame_count>=80 and sheet.DENSITY==2 and sheet.PER_BANK==frame_count)
		for community in 4:
			var first := Craft.source(kind,community,0)
			var last := Craft.source(kind,community,1)
			assert(first==community*frame_count)
			assert(last==(community+1)*frame_count-1)
			assert(Craft.source(kind,community,.00001)==first+1)
		var sim = game.sim
		sim.begin(144,"village",culture if culture>=0 else Craft.YARDS.keys().find(kind)%4)
		var cell := G.at(4,2) if kind in Book.COASTAL or Book.SHORE_WORK.has(kind) else G.at(-2,2)
		# Settlers II: a mine stands on a mountain point with its ore.
		if kind in sim.Geology.MINES:cell=Shift.seam(sim,kind)
		assert(cell>=0,kind)
		if Book.NEAR_WORK.has(kind) and not sim.near_ground(cell,Book.NEAR_WORK[kind]):
			# Trees or granite within three points, as the trade needs.
			for n in preload("../core/trails.gd").rings(cell,3)[3]:
				if sim.s.land.get(n)=="" and not G.occupied(sim.s,n) and not sim.s.roads.has(n):
					sim.s.land[n]=Book.NEAR_WORK[kind]
					sim.refresh_land()
					break
			assert(sim.near_ground(cell,Book.NEAR_WORK[kind]))
		if kind in sim.Geology.MINES:
			# Building lays the road up the mountain to the mine's flag.
			assert(sim.build(cell,kind)=="")
			sim.s.sites[cell].ready=true
		else:sim.put(cell,kind,true)
		sim.reindex()
		var b: Dictionary = sim.s.sites[cell]
		if kind=="stall":
			assert(sim.Surplus.list_goods(sim,cell,"hide",16)=="")
			b.sale.pair=true
		if kind=="factor":
			assert(sim.commission(cell,0,true)=="")
		if kind=="pavilion":
			assert(sim.Fair.request(sim,cell,sim.s.culture)=="")
		if kind=="barracks":
			# Settlers II: recruits only fill empty beds of the watch, and the
			# village has none beyond the Hall's four guards. Add a fort.
			var fort:=-1
			for plot in G.near(G.HOME,8.):
				if fort<0 and sim.can_build(plot,"fort")=="":fort=plot
			assert(fort>=0)
			sim.put(fort,"fort",true)
			sim.reindex()
		# Inspect a funded batch at eight precise stages. Separately run
		# the village from normal supplies in workshop_town_test.
		b.stock = sim.needs(b).duplicate()
		Shift.staff(sim,cell)
		game.selected = cell
		game.close_up = zoom>game.DEFAULT_ZOOM
		game.magnification = zoom
		game.center = G.pos(cell)+Vector2(0,-12)
		for index in STAGES.size():
			if index==1 and kind=="pavilion":
				sim.work(cell)
				assert(sim.s.fair.stage=="open")
			b.progress = sim.work_seconds(b)*STAGES[index]
			await frame(kind+str(index))
			if not index:
				continue
			var pose := Craft.source(kind,sim.s.culture,STAGES[index])
			if kind=="pavilion":
				var places: Array=sheet.PLACES[pose%sheet.PER_BANK]
				assert(places.size()<=sim.Fair.EVENTS[sim.s.culture].cost.size())
				if STAGES[index]>.7:assert(places.size()==3)
			b.paused = true
			for i in 12: sim.work(cell)
			assert(Craft.source(kind,sim.s.culture,b.progress/sim.work_seconds(b))==pose)
			b.paused = false
		b.progress = sim.work_seconds(b)-sim.STEP
		# The last piece of the batch.
		if Craft.Batches.pieces(kind)>1:b.turned=Craft.Batches.pieces(kind)-1
		sim.work(cell)
		assert(b.progress==0 and b.output>0,str([kind,b.progress,b.output,sim.producing(cell)]))
	print("PASS workshop tools, material stages, paused clock and live output in four atlas banks")
	await finish()
